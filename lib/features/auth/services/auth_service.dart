import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb, debugPrint;
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/constants/firestore_collections.dart';
import '../../../core/services/graph_token_store.dart';
import '../models/app_user.dart';

/// Handles all Firebase Auth + Google Sign-In + user-profile persistence.
/// No UI here — pure service layer.
class AuthService {
  AuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    GoogleSignIn? googleSignIn,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance,
        // Never construct GoogleSignIn on web: its constructor eagerly calls
        // initWithParams, which asserts a client_id we don't configure (web
        // signs in via FirebaseAuth.signInWithPopup instead). Building it would
        // throw an uncaught init error on every web startup.
        _googleSignIn = googleSignIn ?? (kIsWeb ? null : GoogleSignIn());

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final GoogleSignIn? _googleSignIn;

  /// Emits the current Firebase user (or null) on auth changes.
  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  /// Google Sign-In -> Firebase credential -> upsert Firestore profile.
  /// Returns null if the user cancels the Google chooser.
  ///
  /// Web uses Firebase's popup OAuth flow (the mobile `google_sign_in`
  /// interactive flow isn't supported in browsers); native uses the
  /// google_sign_in plugin + Firebase credential exchange.
  Future<AppUser?> signInWithGoogle() async {
    final User? user =
        kIsWeb ? await _signInWebPopup() : await _signInNative();
    if (user == null) return null; // user cancelled
    return _upsertUser(user);
  }

  Future<User?> _signInWebPopup() async {
    final provider = GoogleAuthProvider()
      ..setCustomParameters({'prompt': 'select_account'});
    try {
      final cred = await _auth.signInWithPopup(provider);
      return cred.user;
    } on FirebaseAuthException catch (e) {
      // Closing the popup is a cancellation, not an error.
      if (e.code == 'popup-closed-by-user' ||
          e.code == 'cancelled-popup-request') {
        return null;
      }
      rethrow;
    }
  }

  Future<User?> _signInNative() async {
    final GoogleSignInAccount? googleUser = await _googleSignIn!.signIn();
    if (googleUser == null) return null; // user cancelled

    final GoogleSignInAuthentication googleAuth =
        await googleUser.authentication;

    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final userCred = await _auth.signInWithCredential(credential);
    final user = userCred.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'no-user',
        message: 'Sign-in succeeded but no user was returned.',
      );
    }
    return user;
  }

  // ---- Microsoft / Outlook -------------------------------------------------

  /// Graph delegated scopes we request. `Calendars.Read` powers the home
  /// calendar; `offline_access` lets Microsoft mint refreshable tokens; the
  /// rest are the standard OIDC profile claims Firebase needs.
  static const List<String> _microsoftScopes = [
    'openid',
    'profile',
    'email',
    'offline_access',
    'User.Read',
    'Calendars.Read',
  ];

  OAuthProvider _microsoftProvider() {
    final provider = OAuthProvider('microsoft.com');
    for (final s in _microsoftScopes) {
      provider.addScope(s);
    }
    // `common` accepts both work/school and personal Microsoft accounts. Lock
    // this to a directory (tenant) id here to restrict sign-in to your org.
    provider.setCustomParameters({'prompt': 'select_account', 'tenant': 'common'});
    return provider;
  }

  /// Interactive Microsoft sign-in. Captures the Graph access token from the
  /// credential so the calendar can call Graph immediately, then upserts the
  /// Firestore profile. Returns null if the user cancels.
  Future<AppUser?> signInWithMicrosoft() async {
    final provider = _microsoftProvider();
    try {
      final UserCredential cred = kIsWeb
          ? await _auth.signInWithPopup(provider)
          : await _auth.signInWithProvider(provider);
      _captureGraphToken(cred);
      final user = cred.user;
      if (user == null) {
        throw FirebaseAuthException(
          code: 'no-user',
          message: 'Sign-in succeeded but no user was returned.',
        );
      }
      return _upsertUser(user);
    } on FirebaseAuthException catch (e) {
      // A closed popup / cancelled web flow is not an error.
      if (e.code == 'popup-closed-by-user' ||
          e.code == 'cancelled-popup-request' ||
          e.code == 'web-context-canceled' ||
          e.code == 'canceled') {
        return null;
      }
      rethrow;
    }
  }

  /// Obtain a Graph token for a user already signed in with another provider
  /// (e.g. Google): links Microsoft to their account, or reauthenticates if
  /// it's already linked. Returns true on success.
  Future<bool> connectOutlook() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    final provider = _microsoftProvider();
    try {
      final UserCredential cred = kIsWeb
          ? await user.linkWithPopup(provider)
          : await user.linkWithProvider(provider);
      _captureGraphToken(cred);
      return GraphTokenStore.instance.isValid;
    } on FirebaseAuthException catch (e) {
      // Already linked → just reauthenticate to mint a fresh Graph token.
      if (e.code == 'provider-already-linked' ||
          e.code == 'credential-already-in-use') {
        return _reauthForGraph();
      }
      if (_isCancellation(e)) return false;
      rethrow;
    }
  }

  /// Return a valid Graph access token, refreshing via a (usually silent)
  /// reauthenticate if the cached one has lapsed. Null if Microsoft isn't
  /// available for this user or the refresh is declined.
  Future<String?> ensureGraphToken() async {
    final cached = GraphTokenStore.instance.tokenIfValid;
    if (cached != null) return cached;
    if (_auth.currentUser == null) return null;
    final ok = await _reauthForGraph();
    return ok ? GraphTokenStore.instance.tokenIfValid : null;
  }

  /// Force a brand-new Graph token even if a cached one looks valid — used when
  /// Graph rejects the cached token (revoked / scope change).
  Future<String?> refreshGraphToken() async {
    GraphTokenStore.instance.clear();
    return ensureGraphToken();
  }

  Future<bool> _reauthForGraph() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    final provider = _microsoftProvider();
    try {
      final UserCredential cred = kIsWeb
          ? await user.reauthenticateWithPopup(provider)
          : await user.reauthenticateWithProvider(provider);
      _captureGraphToken(cred);
      return GraphTokenStore.instance.isValid;
    } on FirebaseAuthException catch (e) {
      if (kDebugMode) debugPrint('reauthForGraph failed: ${e.code}');
      return false;
    }
  }

  void _captureGraphToken(UserCredential cred) {
    final credential = cred.credential;
    if (credential is OAuthCredential) {
      final token = credential.accessToken;
      if (token != null && token.isNotEmpty) {
        GraphTokenStore.instance.set(token);
      }
    }
  }

  bool _isCancellation(FirebaseAuthException e) =>
      e.code == 'popup-closed-by-user' ||
      e.code == 'cancelled-popup-request' ||
      e.code == 'web-context-canceled' ||
      e.code == 'canceled';

  /// Create the user doc on first login, or refresh basic fields on return.
  /// New users default to the `member` role.
  Future<AppUser> _upsertUser(User user) async {
    final docRef =
        _db.collection(FirestoreCollections.users).doc(user.uid);
    final snapshot = await docRef.get();

    final base = AppUser(
      uid: user.uid,
      name: user.displayName ?? user.email ?? 'Unknown',
      email: user.email ?? '',
      photoUrl: user.photoURL,
      role: UserRole.member,
    );

    if (snapshot.exists) {
      await docRef.set(base.toUpdateMap(), SetOptions(merge: true));
    } else {
      await docRef.set(base.toCreateMap());
    }

    final fresh = await docRef.get();
    return AppUser.fromDoc(fresh);
  }

  /// Fetch the Firestore profile for a uid (used on app start).
  Future<AppUser?> fetchUser(String uid) async {
    final doc =
        await _db.collection(FirestoreCollections.users).doc(uid).get();
    return doc.exists ? AppUser.fromDoc(doc) : null;
  }

  /// Self-healing profile resolution for any authenticated session (not just
  /// the interactive Google flow): return the existing profile, or create it
  /// from the Firebase user if the doc is missing. Prevents the
  /// signed-in-but-no-profile dead state on cold start / restored sessions.
  Future<AppUser> ensureUser(User user) async {
    final existing = await fetchUser(user.uid);
    if (existing != null) return existing;
    return _upsertUser(user);
  }

  /// Live stream of the user's own profile so role/name/photo update without a
  /// re-login.
  Stream<AppUser?> userStream(String uid) => _db
      .collection(FirestoreCollections.users)
      .doc(uid)
      .snapshots()
      .map((d) => d.exists ? AppUser.fromDoc(d) : null);

  Future<void> signOut() async {
    // Drop any cached Graph token so the next user can't inherit it.
    GraphTokenStore.instance.clear();
    // Guard each step so a Google sign-out failure can't block the Firebase
    // sign-out (which is what actually ends the session). The google_sign_in
    // plugin isn't part of the web flow, so skip it there.
    if (!kIsWeb) {
      try {
        await _googleSignIn!.signOut();
      } catch (_) {/* ignore — proceed to Firebase sign-out */}
    }
    await _auth.signOut();
  }
}
