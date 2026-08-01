import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/aurora_background.dart';
import '../../../core/widgets/claros_logo.dart';
import '../../../core/widgets/entrance.dart';
import '../providers/auth_provider.dart';

/// Branded, animated Google Sign-In on the aurora field.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AuroraBackground(
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  EntranceFade(
                    offsetY: 0.04,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(34),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(
                            sigmaX: AppGlass.blur, sigmaY: AppGlass.blur),
                        child: Container(
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(
                            color: AppGlass.fill(
                                theme.brightness == Brightness.dark),
                            shape: BoxShape.circle,
                            border:
                                Border.all(color: AppColors.teal.withValues(alpha: 0.4)),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.teal.withValues(alpha: 0.3),
                                blurRadius: 30,
                                spreadRadius: -6,
                              )
                            ],
                          ),
                          child: const ClarosLogo(size: 64),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                  EntranceFade(
                    delay: const Duration(milliseconds: 120),
                    child: Text('Claros',
                        style: theme.textTheme.displayMedium),
                  ),
                  EntranceFade(
                    delay: const Duration(milliseconds: 160),
                    child: Text('TEAM',
                        style: AppText.eyebrow(context, color: AppColors.gold)
                            .copyWith(letterSpacing: 7, fontSize: 13)),
                  ),
                  const SizedBox(height: 14),
                  EntranceFade(
                    delay: const Duration(milliseconds: 220),
                    child: Text(
                      'Stay in sync with your team — status,\nplans, and the things you do together.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.5),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 44),
                  EntranceFade(
                    delay: const Duration(milliseconds: 300),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: auth.isBusy
                          ? const Padding(
                              key: ValueKey('busy'),
                              padding: EdgeInsets.all(8),
                              child:
                                  CircularProgressIndicator(color: AppColors.teal),
                            )
                          : Column(
                              key: const ValueKey('btns'),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                FilledButton.icon(
                                  onPressed: () => context
                                      .read<AuthProvider>()
                                      .signInWithGoogle(),
                                  icon: const Icon(Icons.login_rounded),
                                  label: const Text('Continue with Google'),
                                  style: FilledButton.styleFrom(
                                      minimumSize: const Size(280, 54)),
                                ),
                                const SizedBox(height: 12),
                                OutlinedButton.icon(
                                  onPressed: () => context
                                      .read<AuthProvider>()
                                      .signInWithMicrosoft(),
                                  icon: const _MicrosoftGlyph(),
                                  label: const Text('Continue with Microsoft'),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(280, 54),
                                    foregroundColor:
                                        theme.colorScheme.onSurface,
                                    side: BorderSide(
                                        color:
                                            AppColors.teal.withValues(alpha: 0.5)),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 250),
                    child: auth.error != null
                        ? Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: Text(auth.error!,
                                style: TextStyle(color: theme.colorScheme.error),
                                textAlign: TextAlign.center),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The four-square Microsoft mark, drawn inline so it scales with the button
/// and needs no bundled asset.
class _MicrosoftGlyph extends StatelessWidget {
  const _MicrosoftGlyph();

  @override
  Widget build(BuildContext context) {
    const gap = 2.0;
    const cell = 8.0;
    Widget sq(Color c) =>
        Container(width: cell, height: cell, color: c);
    return SizedBox(
      width: cell * 2 + gap,
      height: cell * 2 + gap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            sq(const Color(0xFFF25022)),
            const SizedBox(width: gap),
            sq(const Color(0xFF7FBA00)),
          ]),
          const SizedBox(height: gap),
          Row(mainAxisSize: MainAxisSize.min, children: [
            sq(const Color(0xFF00A4EF)),
            const SizedBox(width: gap),
            sq(const Color(0xFFFFB900)),
          ]),
        ],
      ),
    );
  }
}
