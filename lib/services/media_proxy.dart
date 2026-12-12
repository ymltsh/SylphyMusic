import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:synchronized/synchronized.dart';
import 'package:uuid/uuid.dart';

import '../core/models.dart';
import '../data/app_db.dart';
import 'cache.dart';
import 'diagnostic_logs.dart';
import 'sources.dart';
import 'openlist_lite.dart';
import 'byte_range.dart';

class MediaProxy {
  MediaProxy(
    this.db,
    this.cache,
    this.factory, {
    this.diagnostics,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const ticketValidity = Duration(hours: 2);
  final AppDb db;
  final CacheManager cache;
  final AdapterFactory factory;
  final DiagnosticLogs? diagnostics;
  final DateTime Function() _clock;
  final Lock _lifecycleLock = Lock();
  bool _disposed = false;
  HttpServer? _server;
  final Set<Future<void>> _handlers = {};
  final Map<HttpClient, String> _clients = {};
  final Map<String, int> _epochs = {};
  void revokeSource(String id) {
    _epochs[id] = (_epochs[id] ?? 0) + 1;
    _tickets.removeWhere((_, ticket) => ticket.profile.id == id);
    for (final entry in _clients.entries.toList()) {
      if (entry.value == id) entry.key.close(force: true);
    }
  }

  final Map<String, String> _failures = {};
  String? failureFor(TrackRef ref) => _failures[ref.key];
  final Map<String, ({Track track, SourceProfile profile, DateTime expires})>
  _tickets = {};
  int get port => _server?.port ?? 0;

  Future<void> _bind() async {
    final server = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      0,
      shared: false,
    );
    _server = server;
    diagnostics?.record('proxy', 'server_listening');
    server.listen((req) {
      final handler = _handle(req);
      _handlers.add(handler);
      unawaited(handler.whenComplete(() => _handlers.remove(handler)));
    });
  }

  Future<void> start() => _lifecycleLock.synchronized(() async {
    if (_disposed) throw StateError('媒体代理已关闭');
    if (_server == null) await _bind();
  });

  /// Probe the actual HTTP listener, not merely the nonzero port. This does
  /// not assert that Emby or an existing upstream transfer is healthy.
  Future<bool> ping() async {
    final server = _server;
    if (_disposed || server == null) return false;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 2);
    try {
      final request = await client
          .getUrl(Uri.parse('http://127.0.0.1:${server.port}/health'))
          .timeout(const Duration(seconds: 2));
      final response = await request.close().timeout(
        const Duration(seconds: 2),
      );
      if (response.statusCode != HttpStatus.ok) return false;
      final body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 2));
      return body == 'proxy ok';
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  /// Serialized against start/dispose. Old tickets are intentionally invalid:
  /// the playback coordinator must open a fresh ticket after a restart.
  Future<void> restart() => _lifecycleLock.synchronized(() async {
    if (_disposed) throw StateError('媒体代理已关闭');
    diagnostics?.record('proxy', 'restart_started');
    final old = _server;
    _server = null;
    _tickets.clear();
    for (final client in _clients.keys.toList()) {
      client.close(force: true);
    }
    try {
      await old?.close(force: true);
      await _bind();
      diagnostics?.record('proxy', 'restart_completed');
    } catch (e) {
      diagnostics?.record(
        'proxy',
        'restart_failed',
        details: {'type': e.runtimeType.toString()},
      );
      rethrow;
    }
  });

  Uri ticket(Track track, SourceProfile profile) {
    _failures.remove(track.ref.key);
    if (_server == null) throw StateError('媒体代理未启动');
    final now = _clock();
    // Retain bounded expired metadata so an old mpv Range request can still
    // be classified as local expiry rather than an upstream authentication error.
    // Retained tickets are NEVER accepted after their real expiry.
    _tickets.removeWhere(
      (_, value) => value.expires.add(ticketValidity).isBefore(now),
    );
    final id = '${const Uuid().v4()}-${const Uuid().v4()}';
    _tickets[id] = (
      track: track,
      profile: profile,
      expires: now.add(ticketValidity),
    );
    return Uri.parse('http://127.0.0.1:$port/audio/$id');
  }

  Future<void> _handle(HttpRequest req) async {
    diagnostics?.record('proxy', 'request_started');
    try {
      // Only bound to loopback. No authentication, media data or track details
      // are exposed through this deliberately small health endpoint.
      if (req.uri.path == '/health' && req.uri.query.isEmpty) {
        if (req.method != 'GET') {
          req.response.statusCode = HttpStatus.methodNotAllowed;
          return;
        }
        req.response.headers.contentType = ContentType.text;
        req.response.write('proxy ok');
        return;
      }
      if (req.method != 'GET' && req.method != 'HEAD') {
        req.response.statusCode = HttpStatus.methodNotAllowed;
        return;
      }
      final parts = req.uri.pathSegments;
      if (parts.length != 2 || parts[0] != 'audio') {
        req.response.statusCode = HttpStatus.notFound;
        return;
      }
      final ticket = _tickets[parts[1]];
      if (ticket == null || ticket.expires.isBefore(_clock())) {
        if (ticket != null) {
          // An expired local ticket is recoverable; it is not an upstream 403.
          _failures[ticket.track.ref.key] = 'local_ticket_expired';
        }
        diagnostics?.record(
          'proxy',
          'ticket_rejected',
          details: {'type': ticket == null ? 'unknown' : 'expired'},
        );
        req.response.statusCode = HttpStatus.forbidden;
        return;
      }
      final ref = ticket.track.ref;
      final epoch = _epochs[ref.sourceId] ?? 0;
      final source = await db.source(ref.sourceId);
      if (source == null ||
          !source.enabled ||
          source.url != ticket.profile.url ||
          source.username != ticket.profile.username) {
        req.response.statusCode = HttpStatus.forbidden;
        return;
      }
      final range = req.headers.value(HttpHeaders.rangeHeader);
      final cached = await cache.find(ref, touch: true);
      if (epoch != (_epochs[ref.sourceId] ?? 0)) {
        req.response.statusCode = HttpStatus.forbidden;
        return;
      }
      if (cached != null) {
        diagnostics?.record('proxy', 'cache_hit');
        await _fileResponse(req, ref, cached.file, cached.bytes, range);
        return;
      }
      await _remoteResponse(req, ticket.track, ticket.profile, range);
    } catch (e) {
      final parts = req.uri.pathSegments;
      final track = parts.length == 2 ? _tickets[parts[1]]?.track : null;
      diagnostics?.record(
        'proxy',
        'request_failed',
        details: {'type': e.runtimeType.toString()},
      );
      if (track != null) {
        _failures[track.ref.key] = e is HandshakeException ? 'tls' : 'network';
      }
      try {
        req.response.statusCode = HttpStatus.badGateway;
        req.response.write('上游音频读取失败');
      } catch (_) {}
    } finally {
      final status = req.response.statusCode;
      try {
        await req.response.close();
      } catch (_) {}
      diagnostics?.record(
        'proxy',
        'request_finished',
        details: {'http_status': status},
      );
    }
  }

  Future<void> _fileResponse(
    HttpRequest req,
    TrackRef ref,
    File file,
    int length,
    String? range,
  ) async {
    final selected = ByteRange.parse(range, length);
    if (selected == null) {
      req.response.statusCode = HttpStatus.requestedRangeNotSatisfiable;
      req.response.headers.set('Content-Range', 'bytes */$length');
      return;
    }
    final offset = selected.start, end = selected.end;
    req.response.headers.set('Accept-Ranges', 'bytes');
    req.response.headers.contentType = ContentType.binary;
    req.response.contentLength = end - offset + 1;
    if (range != null) {
      req.response.statusCode = HttpStatus.partialContent;
      req.response.headers.set('Content-Range', 'bytes $offset-$end/$length');
    }
    if (req.method == 'HEAD') return;
    cache.lease(ref);
    try {
      await req.response.addStream(file.openRead(offset, end + 1));
    } finally {
      cache.release(ref);
    }
  }

  Future<void> _remoteResponse(
    HttpRequest req,
    Track track,
    SourceProfile profile,
    String? range,
  ) async {
    final adapter = factory.createRead(profile);
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20);
    _clients[client] = profile.id;
    if (range != null && !RegExp(r'^bytes=(\d*)-(\d*)$').hasMatch(range)) {
      req.response.statusCode = HttpStatus.requestedRangeNotSatisfiable;
      adapter.close();
      client.close(force: true);
      _clients.remove(client);
      return;
    }
    final openListLease = 'proxy:${const Uuid().v4()}';
    try {
      await OpenListLite.acquireTask(profile.url, openListLease);
      final uri = await adapter
          .mediaUrl(track)
          .timeout(const Duration(seconds: 10));
      final preview = cache.preview(track.ref);
      final selected = preview == null
          ? null
          : ByteRange.parse(range, preview.total);
      final reusable =
          preview != null &&
          selected != null &&
          selected.start < preview.bytes.length;
      if (reusable && selected.end < preview.bytes.length) {
        req.response.statusCode = range == null ? 200 : 206;
        req.response.contentLength = selected.length;
        req.response.headers.set('Accept-Ranges', 'bytes');
        req.response.headers.set('ETag', preview.etag);
        req.response.headers.contentType = preview.contentType;
        if (range != null) {
          req.response.headers.set(
            'Content-Range',
            'bytes ${selected.start}-${selected.end}/${preview.total}',
          );
        }
        if (req.method != 'HEAD') {
          req.response.add(
            preview.bytes.sublist(selected.start, selected.end + 1),
          );
        }
        return;
      }
      diagnostics?.record('proxy', 'upstream_open_started');
      final outgoing = await client
          .openUrl(req.method, uri)
          .timeout(const Duration(seconds: 15));
      outgoing.followRedirects = false;
      (await adapter.mediaHeaders().timeout(const Duration(seconds: 10)))
          .forEach((k, v) => outgoing.headers.set(k, v));
      outgoing.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
      if (reusable) {
        outgoing.headers.set(
          HttpHeaders.rangeHeader,
          'bytes=${preview.bytes.length}-${selected.end}',
        );
        outgoing.headers.set(HttpHeaders.ifRangeHeader, preview.etag);
      } else if (range != null) {
        outgoing.headers.set(HttpHeaders.rangeHeader, range);
      }
      diagnostics?.record('proxy', 'upstream_waiting_headers');
      final upstream = await outgoing.close().timeout(
        const Duration(seconds: 25),
      );
      diagnostics?.record(
        'proxy',
        'upstream_headers',
        details: {'http_status': upstream.statusCode},
      );
      if (upstream.statusCode != 200 && upstream.statusCode != 206) {
        _failures[track.ref.key] = '${upstream.statusCode}';
        req.response.statusCode = upstream.statusCode;
        return;
      }
      final encoding = upstream.headers.value(
        HttpHeaders.contentEncodingHeader,
      );
      if (encoding != null && encoding != 'identity') {
        req.response.statusCode = HttpStatus.badGateway;
        return;
      }
      if (reusable &&
          (upstream.statusCode != 206 ||
              upstream.headers.value('etag') != preview.etag ||
              upstream.headers.value('content-range') !=
                  'bytes ${preview.bytes.length}-${selected.end}/${preview.total}')) {
        cache.invalidatePreview();
        diagnostics?.record('proxy', 'preview_mismatch');
        client.close(force: true);
        await _remoteResponse(req, track, profile, range);
        return;
      }
      if (!reusable && range != null && upstream.statusCode != 206) {
        req.response.statusCode = HttpStatus.requestedRangeNotSatisfiable;
        return;
      }
      final cr = upstream.headers.value('content-range');
      final match = RegExp(r'^bytes (\d+)-(\d+)/(\d+)$').firstMatch(cr ?? '');
      if (!reusable && upstream.statusCode == 206) {
        final expected = match == null
            ? null
            : ByteRange.parse(range, int.parse(match.group(3)!));
        if (expected == null ||
            expected.start != int.parse(match!.group(1)!) ||
            expected.end != int.parse(match.group(2)!)) {
          req.response.statusCode = HttpStatus.badGateway;
          return;
        }
      }
      req.response.statusCode = reusable
          ? (range == null ? 200 : 206)
          : upstream.statusCode;
      req.response.headers.set(
        'Accept-Ranges',
        upstream.headers.value('accept-ranges') ?? 'bytes',
      );
      req.response.headers.contentType =
          upstream.headers.contentType ?? ContentType('audio', 'mpeg');
      if (reusable) {
        req.response.contentLength = selected.length;
        if (range != null) {
          req.response.headers.set(
            'Content-Range',
            'bytes ${selected.start}-${selected.end}/${preview.total}',
          );
        }
      } else if (cr != null) {
        req.response.headers.set('Content-Range', cr);
      }
      if (!reusable && upstream.contentLength >= 0) {
        req.response.contentLength = upstream.contentLength;
      }
      if (req.method == 'HEAD') return;
      Stream<List<int>> combined() async* {
        if (reusable) yield preview.bytes.sublist(selected.start);
        var firstChunk = true;
        await for (final bytes in upstream.timeout(
          const Duration(seconds: 25),
        )) {
          if (firstChunk) {
            diagnostics?.record('proxy', 'upstream_first_chunk');
            firstChunk = false;
          }
          yield bytes;
        }
      }

      final full = reusable
          ? selected.start == 0 && selected.end == preview.total - 1
          : upstream.statusCode == 200 ||
                (match != null &&
                    match.group(1) == '0' &&
                    int.parse(match.group(2)!) + 1 ==
                        int.parse(match.group(3)!));
      if (full) {
        await cache.captureRelay(
          track.ref,
          combined(),
          (bytes) async {
            try {
              req.response.add(bytes);
              await req.response.flush().timeout(const Duration(seconds: 15));
            } catch (_) {
              diagnostics?.record('proxy', 'downstream_write_failed');
              rethrow;
            }
          },
          expected: reusable ? selected.length : upstream.contentLength,
          full: full,
          tag: upstream.headers.value('etag') ?? '',
          onCancel: () => client.close(force: true),
          metadataVersion: track.resourceVersion,
        );
      } else {
        await req.response.addStream(combined());
      }
    } finally {
      client.close(force: true);
      _clients.remove(client);
      adapter.close();
      await OpenListLite.releaseTask(profile.url, openListLease);
    }
  }

  Future<void> dispose() => _lifecycleLock.synchronized(() async {
    if (_disposed) return;
    _disposed = true;
    cache.cancelAll(permanent: true);
    for (final client in _clients.keys.toList()) {
      client.close(force: true);
    }
    _failures.clear();
    _tickets.clear();
    final old = _server;
    _server = null;
    await old?.close(force: true);
    await Future.wait(_handlers.toList());
  });
}
