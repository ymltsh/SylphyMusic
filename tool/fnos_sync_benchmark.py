#!/usr/bin/env python3
"""Repeatable local fnOS scan benchmark; server CPU is outside client metrics.

Run from this repo or pass --worktree with a second checkout containing the
same two benchmark files. Install the pinned Flutter dependencies first.
No live NAS, credentials, device, or listening-performance claims.
"""
import argparse
import collections
import http.server
import json
import os
from pathlib import Path
import socket
import subprocess
import threading
import time
from urllib.parse import parse_qs, urlsplit


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--worktree", type=Path, default=Path.cwd())
    parser.add_argument("--flutter", default="flutter")
    parser.add_argument("--tracks", type=int, default=100003)
    parser.add_argument("--rtt-ms", type=float, default=2)
    parser.add_argument("--vault-us", type=int, default=1000)
    parser.add_argument("--max-page-size", type=int, default=1000)
    parser.add_argument(
        "--stream", action="store_true",
        help="Concurrent 400 KiB/s loopback byte stream (no audio decode/playback)",
    )
    args = parser.parse_args()
    if min(args.tracks, args.max_page_size) <= 0 or min(args.rtt_ms, args.vault_us) < 0:
        parser.error("positive track and page counts, nonnegative delays required")
    if args.tracks >= 100_000_000:
        parser.error("too many tracks for the 8-digit fixture IDs")

    # Pre-encode records outside the measured scan; rows still have real
    # metadata shape and multibyte data. Body counters exclude HTTP framing.
    rows = [
        json.dumps({
            "guid": f"track-{i:08}", "title": f"合成歌曲 {i}",
            "artist": {"name": f"歌手 {i % 4000}"},
            "album": {"guid": f"album-{i // 12}", "name": f"专辑 {i // 12}"},
            "duration": 181, "trackIndex": i % 12 + 1,
            "audio": {"format": "flac", "sampleRate": 44100, "bitDepth": 16},
        }, ensure_ascii=False, separators=(",", ":")).encode()
        for i in range(args.tracks)
    ]
    header = b'{"code":0,"data":{"total":' + str(args.tracks).encode() + b',"list":['
    count = collections.Counter()
    page_sizes = collections.Counter()
    lock = threading.Lock()

    class Handler(http.server.BaseHTTPRequestHandler):
        protocol_version = "HTTP/1.1"

        def setup(self):
            self.request.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
            super().setup()

        def log_message(self, *_):
            pass

        def do_GET(self):
            url = urlsplit(self.path)
            if url.path == "/fixture-audio" and args.stream:
                self.stream_bytes()
                return
            query = parse_qs(url.query)
            with lock:
                count["requests"] += 1
            if self.headers.get("Cookie") != "music-token=benchmark-token":
                self.send_error(401)
                return
            if url.path != "/music/api/v1/track/list":
                self.send_error(404)
                return
            try:
                page = int(query["page"][0])
                size = int(query["size"][0])
                if not (page > 0 and size > 0):
                    raise ValueError("invalid pagination")
            except (IndexError, KeyError, ValueError):
                self.send_error(400)
                return
            if args.rtt_ms:
                time.sleep(args.rtt_ms / 1000)
            with lock:
                page_sizes[size] += 1
            if size > args.max_page_size:
                self.send_error(400)
                return
            start = (page - 1) * size
            payload = header + b",".join(rows[start:start + size]) + b"]}}"
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(payload)))
            self.end_headers()
            try:
                self.wfile.write(payload)
            except (BrokenPipeError, ConnectionResetError):
                pass
            else:
                with lock:
                    count["response_body_bytes"] += len(payload)

        def stream_bytes(self):
            self.send_response(200)
            self.send_header("Content-Type", "application/octet-stream")
            self.send_header("Transfer-Encoding", "chunked")
            self.end_headers()
            chunk = b"2000\r\n" + bytes(8192) + b"\r\n"
            next_at = time.monotonic()
            try:
                while True:
                    self.wfile.write(chunk)
                    next_at += .02
                    time.sleep(max(0, next_at - time.monotonic()))
            except (BrokenPipeError, ConnectionResetError):
                self.close_connection = True

    with http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler) as server:
        worker = threading.Thread(target=server.serve_forever, daemon=True)
        worker.start()
        env = {
            **os.environ,
            "SYLPHY_BENCH_URL": f"http://127.0.0.1:{server.server_port}/music",
            "SYLPHY_BENCH_TRACKS": str(args.tracks),
            "SYLPHY_BENCH_STREAM": "1" if args.stream else "0",
            "SYLPHY_BENCH_VAULT_US": str(args.vault_us),
            "SYLPHY_BENCH_TICKS_PER_SECOND": str(
                os.sysconf("SC_CLK_TCK") if os.name == "posix" else 100
            ),
        }
        try:
            result = subprocess.run(
                [args.flutter, "test", "--no-pub", "--reporter", "expanded",
                 "tool/fnos_sync_benchmark_test.dart"],
                cwd=args.worktree, env=env, capture_output=True, text=True,
                timeout=540, check=False,
            )
        finally:
            server.shutdown()
            worker.join()
    if result.returncode:
        print(result.stdout, end="")
        print(result.stderr, end="")
        raise SystemExit(result.returncode)
    prefix = "FNOS_BENCH_RESULT "
    outputs = [line for line in result.stdout.splitlines() if line.startswith(prefix)]
    if len(outputs) != 1:
        raise RuntimeError(f"Expected one verified benchmark result: {result.stdout}")
    metrics = json.loads(outputs[0][len(prefix):])
    print(json.dumps({
        **metrics, "http_requests": count["requests"],
        "http_response_body_bytes": count["response_body_bytes"],
        "page_sizes": dict(page_sizes), "synthetic_rtt_ms": args.rtt_ms,
        "synthetic_vault_us": args.vault_us, "server_max_page_size": args.max_page_size,
    }, ensure_ascii=False, sort_keys=True))


if __name__ == "__main__":
    main()
