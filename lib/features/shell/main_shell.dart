import 'dart:ui';

import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/responsive.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/aurora_background.dart';
import '../../core/widgets/claros_logo.dart';
import '../dashboard/screens/dashboard_screen.dart';
import '../plans/screens/plans_screen.dart';
import '../profile/screens/profile_screen.dart';
import '../team/screens/team_screen.dart';

/// Top-level signed-in shell: an aurora field behind glass screens and a
/// frosted-glass bottom navigation bar.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  static const _tabs = <Widget>[
    DashboardScreen(),
    TeamScreen(),
    PlansScreen(),
    ProfileScreen(),
  ];

  static const _items = <_NavItem>[
    _NavItem('Home', Icons.home_rounded, Icons.home_outlined),
    _NavItem('Team', Icons.groups_rounded, Icons.groups_outlined),
    _NavItem('Activity', Icons.bolt_rounded, Icons.bolt_outlined),
    _NavItem('Profile', Icons.person_rounded, Icons.person_outline),
  ];

  void _select(int i) {
    if (i == _index) return;
    HapticFeedback.selectionClick();
    setState(() => _index = i);
  }

  @override
  Widget build(BuildContext context) {
    final rail = Breakpoints.hasRail(context);
    final body = PageTransitionSwitcher(
      duration: const Duration(milliseconds: 340),
      transitionBuilder: (child, primary, secondary) => FadeThroughTransition(
        animation: primary,
        secondaryAnimation: secondary,
        fillColor: Colors.transparent,
        child: child,
      ),
      child: KeyedSubtree(
        key: ValueKey<int>(_index),
        child: _tabs[_index],
      ),
    );

    return Stack(
      children: [
        const Positioned.fill(child: AuroraBackground(child: SizedBox())),
        Scaffold(
          backgroundColor: Colors.transparent,
          extendBody: true,
          body: rail
              ? Row(
                  children: [
                    _GlassNavRail(
                      index: _index,
                      items: _items,
                      onTap: _select,
                    ),
                    Expanded(child: body),
                  ],
                )
              : body,
          bottomNavigationBar: rail
              ? null
              : _GlassNavBar(
                  index: _index,
                  items: _items,
                  onTap: _select,
                ),
        ),
      ],
    );
  }
}

/// Desktop navigation: a frosted-glass side rail with the brand mark on top.
class _GlassNavRail extends StatelessWidget {
  const _GlassNavRail(
      {required this.index, required this.items, required this.onTap});

  final int index;
  final List<_NavItem> items;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: AppGlass.blur, sigmaY: AppGlass.blur),
        child: Container(
          width: 232,
          decoration: BoxDecoration(
            color: dark
                ? AppColors.surfaceNav.withValues(alpha: 0.6)
                : Colors.white.withValues(alpha: 0.75),
            border: Border(
              right: BorderSide(color: AppGlass.border(dark)),
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 22, 14, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 10, bottom: 28),
                    child: Row(
                      children: [
                        const ClarosLogo(size: 30),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Claros',
                                style: AppText.serif(21,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface)),
                            Text('TEAM',
                                style: AppText.eyebrow(context,
                                        color: AppColors.onLight(
                                            context, AppColors.gold))
                                    .copyWith(letterSpacing: 3.5, fontSize: 9)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  for (int i = 0; i < items.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: _RailButton(
                        item: items[i],
                        selected: i == index,
                        onTap: () => onTap(i),
                      ),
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

class _RailButton extends StatelessWidget {
  const _RailButton(
      {required this.item, required this.selected, required this.onTap});

  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final fg = selected ? AppColors.onLight(context, AppColors.teal) : muted;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.teal.withValues(alpha: 0.14)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? AppColors.teal.withValues(alpha: 0.45)
                : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            Icon(selected ? item.icon : item.outline, size: 21, color: fg),
            const SizedBox(width: 12),
            Text(
              item.label,
              style: TextStyle(
                fontFamily: AppText.label,
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                letterSpacing: 0.4,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem {
  const _NavItem(this.label, this.icon, this.outline);
  final String label;
  final IconData icon;
  final IconData outline;
}

class _GlassNavBar extends StatelessWidget {
  const _GlassNavBar(
      {required this.index, required this.items, required this.onTap});

  final int index;
  final List<_NavItem> items;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: AppGlass.blur, sigmaY: AppGlass.blur),
        child: Container(
          decoration: BoxDecoration(
            color: dark
                ? AppColors.surfaceNav.withValues(alpha: 0.72)
                : Colors.white.withValues(alpha: 0.8),
            border: Border(
              top: BorderSide(color: AppGlass.border(dark)),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  for (int i = 0; i < items.length; i++)
                    Expanded(
                      child: _NavButton(
                        item: items[i],
                        selected: i == index,
                        onTap: () => onTap(i),
                      ),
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

class _NavButton extends StatelessWidget {
  const _NavButton(
      {required this.item, required this.selected, required this.onTap});

  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final color = selected ? AppColors.teal : muted;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.teal.withValues(alpha: 0.16)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Icon(selected ? item.icon : item.outline,
                  size: 22, color: color),
            ),
            const SizedBox(height: 4),
            Text(
              item.label,
              style: TextStyle(
                fontFamily: AppText.label,
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                letterSpacing: 0.4,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
