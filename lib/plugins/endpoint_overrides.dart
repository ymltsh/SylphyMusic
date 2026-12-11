/// Ephemeral, source-scoped routing state. No LAN/WAN policy, probing,
/// persisted SourceProfile mutations or credentials.
class EndpointLease {
  EndpointLease._(this.sourceId, this.owner, this.revision, this.endpoint);
  final String sourceId, owner;
  final int revision;
  final Uri endpoint;
}

class EndpointOverrides {
  final _revisions = <String, int>{};
  final _active = <String, EndpointLease>{};

  int revision(String sourceId) => _revisions[sourceId] ?? 0;

  /// Trusted host only: after authorization and same-source verification
  /// (or explicit endpoint-specific trust), recheck session and source state.
  bool commit({
    required String sourceId,
    required String owner,
    required int expectedRevision,
    required Uri verifiedEndpoint,
  }) {
    if (sourceId.isEmpty || owner.isEmpty) throw ArgumentError('Empty identity');
    if (!['http', 'https'].contains(verifiedEndpoint.scheme) ||
        !verifiedEndpoint.hasAuthority || verifiedEndpoint.host.isEmpty ||
        verifiedEndpoint.userInfo.isNotEmpty || verifiedEndpoint.hasQuery ||
        verifiedEndpoint.hasFragment) {
      throw ArgumentError('Invalid endpoint');
    }
    if (revision(sourceId) != expectedRevision) return false;
    final old = _active[sourceId];
    if (old != null && old.owner != owner) return false;
    final next = expectedRevision + 1;
    _revisions[sourceId] = next;
    _active[sourceId] = EndpointLease._(sourceId, owner, next, verifiedEndpoint);
    return true;
  }

  Uri resolve(String sourceId, Uri configured) =>
      _active[sourceId]?.endpoint ?? configured;

  /// Call on source edit, disable, removal or credential change.
  void invalidate(String sourceId) {
    _active.remove(sourceId);
    _revisions[sourceId] = revision(sourceId) + 1;
  }

  /// Revoke the plugin session before accepting any further results.
  void releaseOwner(String owner) {
    final ids = _active.values
        .where((lease) => lease.owner == owner)
        .map((lease) => lease.sourceId)
        .toList();
    for (final id in ids) {
      invalidate(id);
    }
  }
}
