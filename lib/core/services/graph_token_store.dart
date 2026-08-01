/// Holds the current Microsoft Graph access token in memory for the session.
///
/// Firebase Auth surfaces the provider's OAuth access token only on the
/// sign-in / reauth `UserCredential` — it is never persisted and cannot be
/// refreshed silently the way a Firebase ID token can. So we stash it here when
/// the user signs in with (or links) Microsoft, and treat it as short-lived:
/// once it lapses, [AuthService] transparently re-acquires a fresh one via a
/// reauthenticate flow.
class GraphTokenStore {
  GraphTokenStore._();
  static final GraphTokenStore instance = GraphTokenStore._();

  String? _token;
  DateTime? _expiresAt;

  /// Microsoft Graph tokens live ~60–75 min; we treat them as valid for a
  /// slightly shorter window so a call never fires with a token about to lapse.
  static const _assumedTtl = Duration(minutes: 50);

  void set(String token, {Duration? ttl}) {
    _token = token;
    _expiresAt = DateTime.now().add(ttl ?? _assumedTtl);
  }

  void clear() {
    _token = null;
    _expiresAt = null;
  }

  bool get isValid =>
      _token != null &&
      _expiresAt != null &&
      DateTime.now().isBefore(_expiresAt!);

  /// The cached token if it hasn't lapsed, else null.
  String? get tokenIfValid => isValid ? _token : null;

  /// True once we've held a token this session (even if now expired) — lets the
  /// UI tell "never connected Outlook" apart from "token just needs a refresh".
  bool get everConnected => _token != null;
}
