class TvQrLoginPayload {
  const TvQrLoginPayload({required this.requestId, required this.challenge});

  final String requestId;
  final String challenge;

  static final RegExp _requestIdPattern = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false,
  );
  static final RegExp _challengePattern = RegExp(r'^[0-9a-f]{64}$');

  static TvQrLoginPayload? tryParse(String? rawValue) {
    final value = rawValue?.trim();
    if (value == null || value.isEmpty) return null;

    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.scheme.toLowerCase() != 'yangontv' ||
        uri.host.toLowerCase() != 'tv-login' ||
        uri.path.isNotEmpty ||
        uri.hasFragment) {
      return null;
    }

    final parameters = uri.queryParametersAll;
    if (parameters.keys.toSet().difference({'request_id', 'challenge'}).isNotEmpty) {
      return null;
    }
    final requestIds = parameters['request_id'];
    final challenges = parameters['challenge'];
    if (requestIds == null ||
        requestIds.length != 1 ||
        challenges == null ||
        challenges.length != 1) {
      return null;
    }

    final requestId = requestIds.single;
    final challenge = challenges.single;
    if (!_requestIdPattern.hasMatch(requestId) ||
        !_challengePattern.hasMatch(challenge)) {
      return null;
    }

    return TvQrLoginPayload(requestId: requestId, challenge: challenge);
  }
}
