import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:claros_team/features/auth/models/app_user.dart';
import 'package:claros_team/features/auth/providers/auth_provider.dart';
import 'package:claros_team/features/auth/screens/auth_gate.dart';
import 'package:claros_team/features/auth/services/auth_service.dart';
import 'package:claros_team/core/theme/app_theme.dart';

/// Stand-in for [AuthService] that never touches Firebase. Implementing the
/// interface (rather than extending) skips the real constructor, which would
/// otherwise call `FirebaseAuth.instance` and crash in a plain unit test.
class _FakeAuthService implements AuthService {
  _FakeAuthService(this._stream);
  final Stream<User?> _stream;

  @override
  Stream<User?> authStateChanges() => _stream;

  @override
  User? get currentUser => null;

  @override
  Future<AppUser?> signInWithGoogle() async => null;

  @override
  Future<AppUser?> signInWithMicrosoft() async => null;

  @override
  Future<bool> connectOutlook() async => false;

  @override
  Future<String?> ensureGraphToken() async => null;

  @override
  Future<String?> refreshGraphToken() async => null;

  @override
  Future<AppUser?> fetchUser(String uid) async => null;

  @override
  Future<AppUser> ensureUser(User user) async => throw UnimplementedError();

  @override
  Stream<AppUser?> userStream(String uid) => const Stream<AppUser?>.empty();

  @override
  Future<void> signOut() async {}
}

void main() {
  testWidgets('AuthGate shows loading indicator on unknown auth state',
      (WidgetTester tester) async {
    // An empty stream never emits, so the provider stays in AuthStatus.unknown.
    final provider =
        AuthProvider(service: _FakeAuthService(const Stream<User?>.empty()));

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const AuthGate(),
        ),
      ),
    );

    // Initial state is AuthStatus.unknown — should show a spinner.
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
