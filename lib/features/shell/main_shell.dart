import 'dart:ui';

import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/aurora_background.dart';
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

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: AuroraBackground(child: SizedBox())),
        Scaffold(
          backgroundColor: Colors.transparent,
          extendBody: true,
          body: PageTransitionSwitcher(
            duration: const Duration(milliseconds: 340),
            transitionBuilder: (child, primary, secondary) =>
                FadeThroughTransition(
              animation: primary,
              secondaryAnimation: secondary,
              fillColor: Colors.transparent,
              child: child,
            ),
            child: KeyedSubtree(
              key: ValueKey<int>(_index),
              child: _tabs[_index],
            ),
          ),
          bottomNavigationBar: _GlassNavBar(
            index: _index,
            items: _items,
            onTap: (i) {
              if (i == _index) return;
              HapticFeedback.selectionClick();
              setState(() => _index = i);
            },
          ),
        ),
      ],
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
