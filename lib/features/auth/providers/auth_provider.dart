import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart' show User;

import '../models/app_user.dart';
import '../services/auth_service.dart';

/// UI-facing auth state. Wrap the app in this via ChangeNotifierProvider.
enum AuthStatus { unknown, signedOut, signedIn }

class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? service})
      : _service = service ?? AuthService() {
    _init();
  }

  final AuthService _service;
  StreamSubscription<AppUser?>? _profileSub;

  /// Exposed so session-scoped features (e.g. the Outlook calendar) can reach
  /// the Microsoft/Graph token helpers without a second AuthService instance.
  AuthService get service => _service;

  AuthStatus _status = AuthStatus.unknown;
  AppUser? _user;
  bool _busy = false;
  String? _error;

  AuthStatus get status => _status;
  AppUser? get user => _user;
  bool get isBusy => _busy;
  String? get error => _error;
  bool get isAdmin => _user?.isAdmin ?? false;

  /// Listen to Firebase auth changes and resolve (get-or-create) the profile.
  /// Never reports signedIn with a null profile, and recovers from transient
  /// failures instead of getting stuck on the splash.
  void _init() {
    _service.authStateChanges().listen(
      _onAuthChanged,
      onError: (e) {
        if (kDebugMode) debugPrint('authStateChanges error: $e');
      },
    );
  }

  Future<void> _onAuthChanged(User? firebaseUser) async {
    if (firebaseUser == null) {
      _profileSub?.cancel();
      _profileSub = null;
      _user = null;
      _status = AuthStatus.signedOut;
      notifyListeners();
      return;
    }
    try {
      _user = await _service.ensureUser(firebaseUser);
      _status = AuthStatus.signedIn;
      _error = null;
      notifyListeners();
      // Keep role/name/photo live for the rest of the session.
      _profileSub?.cancel();
      _profileSub = _service.userStream(firebaseUser.uid).listen((u) {
        if (u != null) {
          _user = u;
          notifyListeners();
        }
      }, onError: (_) {});
    } catch (e) {
      if (kDebugMode) debugPrint('profile resolve error: $e');
      // Couldn't load/create the profile — surface it rather than dropping the
      // user into a broken shell with an empty uid.
      _error = 'Could not load your profile. Check your connection.';
      _status = AuthStatus.signedOut;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _profileSub?.cancel();
    super.dispose();
  }

  Future<void> signInWithGoogle() async {
    _setBusy(true);
    _error = null;
    try {
      final result = await _service.signInWithGoogle();
      if (result != null) {
        _user = result;
        _status = AuthStatus.signedIn;
      }
      // If null, user cancelled — leave state unchanged.
    } catch (e) {
      _error = 'Sign-in failed. Please try again.';
      if (kDebugMode) debugPrint('signInWithGoogle error: $e');
    } finally {
      _setBusy(false);
    }
  }

  Future<void> signInWithMicrosoft() async {
    _setBusy(true);
    _error = null;
    try {
      final result = await _service.signInWithMicrosoft();
      if (result != null) {
        _user = result;
        _status = AuthStatus.signedIn;
      }
      // If null, user cancelled — leave state unchanged.
    } catch (e) {
      _error = 'Microsoft sign-in failed. Please try again.';
      if (kDebugMode) debugPrint('signInWithMicrosoft error: $e');
    } finally {
      _setBusy(false);
    }
  }

  Future<void> signOut() async {
    _setBusy(true);
    try {
      await _service.signOut();
    } catch (e) {
      if (kDebugMode) debugPrint('signOut error: $e');
    } finally {
      // Always drop local session state, even if a sign-out step failed.
      await _profileSub?.cancel();
      _profileSub = null;
      _user = null;
      _status = AuthStatus.signedOut;
      _setBusy(false);
    }
  }

  void _setBusy(bool value) {
    _busy = value;
    notifyListeners();
  }
}
