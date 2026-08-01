import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/responsive.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/entrance.dart';
import '../../../core/widgets/eyebrow.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../auth/models/app_user.dart';
import '../../auth/providers/auth_provider.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: user == null
          ? const Center(child: CircularProgressIndicator(color: AppColors.teal))
          : LayoutBuilder(
              builder: (context, box) => ListView(
              padding: frameInsets(box.maxWidth,
                  maxWidth: 560,
                  top: MediaQuery.of(context).padding.top + 24),
              children: [
                EntranceFade(child: _Header(user: user)),
                const SizedBox(height: 22),
                const EntranceFade(
                  delay: Duration(milliseconds: 70),
                  child: Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 12),
                    child: Eyebrow('Appearance'),
                  ),
                ),
                EntranceFade(
                    delay: const Duration(milliseconds: 90),
                    child: _AppearanceCard()),
                const SizedBox(height: 22),
                const EntranceFade(
                  delay: Duration(milliseconds: 130),
                  child: Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 12),
                    child: Eyebrow('Account'),
                  ),
                ),
                EntranceFade(
                    delay: const Duration(milliseconds: 150),
                    child: _DetailsCard(user: user)),
                const SizedBox(height: 26),
                EntranceFade(
                  delay: const Duration(milliseconds: 200),
                  child: OutlinedButton.icon(
                    onPressed: auth.isBusy
                        ? null
                        : () => context.read<AuthProvider>().signOut(),
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Sign out'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      foregroundColor: Theme.of(context).colorScheme.error,
                      side: BorderSide(
                          color: Theme.of(context)
                              .colorScheme
                              .error
                              .withValues(alpha: 0.5)),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                      textStyle: const TextStyle(
                          fontFamily: AppText.label,
                          fontWeight: FontWeight.w700,
                          fontSize: 15),
                    ),
                  ),
                ),
              ],
            ),
            ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final isAdmin = user.isAdmin;
    final badge = isAdmin ? AppColors.gold : AppColors.teal;
    final badgeFg = AppColors.onLight(context, badge);
    return AppCard(
      blur: true,
      glowColor: AppColors.teal,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border:
                  Border.all(color: AppColors.teal.withValues(alpha: 0.6), width: 2),
            ),
            child:
                UserAvatar(name: user.name, photoUrl: user.photoUrl, radius: 42),
          ),
          const SizedBox(height: 16),
          Text(user.name, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(user.email,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: badge.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: badge.withValues(alpha: 0.45)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(isAdmin ? Icons.shield_rounded : Icons.person_rounded,
                    size: 15, color: badgeFg),
                const SizedBox(width: 6),
                Text(isAdmin ? 'ADMIN' : 'MEMBER',
                    style: TextStyle(
                        fontFamily: AppText.label,
                        fontSize: 12,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w700,
                        color: badgeFg)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AppearanceCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final modes = [
      (ThemeMode.system, 'System', Icons.brightness_auto_rounded),
      (ThemeMode.light, 'Light', Icons.light_mode_rounded),
      (ThemeMode.dark, 'Dark', Icons.dark_mode_rounded),
    ];
    return AppCard(
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          for (final m in modes)
            Expanded(
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                onTap: () => context.read<ThemeProvider>().setMode(m.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.all(2),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: themeProvider.mode == m.$1
                        ? AppColors.teal.withValues(alpha: 0.16)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: themeProvider.mode == m.$1
                            ? AppColors.teal.withValues(alpha: 0.6)
                            : Colors.transparent),
                  ),
                  child: Column(
                    children: [
                      Icon(m.$3,
                          size: 20,
                          color: themeProvider.mode == m.$1
                              ? AppColors.teal
                              : Theme.of(context).colorScheme.onSurfaceVariant),
                      const SizedBox(height: 6),
                      Text(m.$2,
                          style: TextStyle(
                              fontFamily: AppText.label,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: themeProvider.mode == m.$1
                                  ? AppColors.teal
                                  : Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant)),
                    ],
                  ),
                ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: Column(
        children: [
          _Row(
              icon: Icons.badge_outlined,
              label: 'Role',
              value: user.isAdmin ? 'Admin' : 'Member'),
          if (user.createdAt != null) ...[
            Divider(
                color: Theme.of(context).colorScheme.outlineVariant,
                indent: 16,
                endIndent: 16,
                height: 1),
            _Row(
                icon: Icons.event_outlined,
                label: 'Member since',
                value: DateFormat('d MMM yyyy').format(user.createdAt!)),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: Icon(icon, size: 22, color: scheme.onSurfaceVariant),
      title: Text(label,
          style: Theme.of(context)
              .textTheme
              .bodyLarge
              ?.copyWith(fontWeight: FontWeight.w600)),
      trailing: Text(value,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: scheme.onSurfaceVariant)),
    );
  }
}
