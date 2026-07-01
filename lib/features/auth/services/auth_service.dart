import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/constants/firestore_collections.dart';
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
