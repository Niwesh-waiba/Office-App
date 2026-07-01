import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Frosted-glass surface — the one card used everywhere. A translucent fill,
/// hairline border, inset top highlight and faint diagonal gloss over the
/// aurora base read as glass on their own; a real [BackdropFilter] blur is
/// opt-in ([blur]) and reserved for a few hero surfaces, because stacking many
/// live blurs (long lists) hits Flutter's saveLayer perf cliff.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.radius = AppGlass.cardRadius,
    this.strong = false,
    this.blur = false,
    this.glowColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final double radius;
  final bool strong;
  final bool blur;

  /// Optional accent glow ring (e.g. teal for a selected/active surface).
  final Color? glowColor;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final br = BorderRadius.circular(radius);
    final fill = strong ? AppGlass.fillStrong(dark) : AppGlass.fill(dark);

    Widget surface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: br,
        color: fill,
        border: Border.all(
          color: glowColor?.withValues(alpha: 0.55) ?? AppGlass.border(dark),
          width: glowColor != null ? 1.4 : 1,
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppGlass.highlight(dark).withValues(alpha: dark ? 0.10 : 0.4),
            Colors.transparent,
            Colors.transparent,
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: br,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );

    if (blur) {
      surface = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: AppGlass.blur, sigmaY: AppGlass.blur),
        child: surface,
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: glowColor != null
            ? [
                BoxShadow(
                  color: glowColor!.withValues(alpha: 0.28),
                  blurRadius: 24,
                  spreadRadius: -4,
                  offset: const Offset(0, 8),
                )
              ]
            : AppGlass.shadow(dark),
      ),
      child: ClipRRect(borderRadius: br, child: surface),
    );
  }
}
