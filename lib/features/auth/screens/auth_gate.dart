import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/brand_splash.dart';
import '../../calendar/providers/calendar_provider.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../plans/providers/plans_provider.dart';
import '../../shell/main_shell.dart';
import '../../team/providers/team_provider.dart';
import '../providers/auth_provider.dart';
import 'login_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    final Widget screen = switch (auth.status) {
      AuthStatus.unknown => const BrandSplash(key: ValueKey('splash')),
      AuthStatus.signedOut => const LoginScreen(key: ValueKey('login')),
      AuthStatus.signedIn => _SignedInScope(uid: auth.user?.uid ?? 'me'),
    };

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: screen,
    );
  }
}

/// Session-scoped providers: keyed by uid so a sign-out → sign-in (even as a
/// different account) disposes and recreates them with fresh state. This
/// prevents one user's status/plans/team data leaking into another's session.
class _SignedInScope extends StatelessWidget {
  const _SignedInScope({required this.uid}) : super(key: const ValueKey('shell'));
  final String uid;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      key: ValueKey('session_$uid'),
      providers: [
        ChangeNotifierProvider(create: (_) => DashboardProvider()),
        ChangeNotifierProvider(create: (_) => TeamProvider()),
        ChangeNotifierProvider(create: (_) => PlansProvider()),
        ChangeNotifierProvider(
          create: (ctx) => CalendarProvider(
              auth: ctx.read<AuthProvider>().service),
        ),
      ],
      child: const MainShell(),
    );
  }
}
