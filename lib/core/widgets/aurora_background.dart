import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class _Glow {
  const _Glow(this.x, this.y, this.r, this.color);
  final double x; // fraction of width
  final double y; // fraction of height
  final double r; // fraction of max(w,h)
  final Color color;
}

/// The signature aurora field: a dark emerald base lit by soft, overlapping
/// radial glows. Place behind glass content (it fills its parent).
class AuroraBackground extends StatelessWidget {
  const AuroraBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = dark ? AppColors.bg : AppColors.lightBg;

    final glows = dark
        ? const [
            _Glow(0.12, 0.04, 0.85, Color(0x382FE6C6)), // teal
            _Glow(0.95, 0.10, 0.70, Color(0x2846D98A)), // green
            _Glow(0.82, 1.02, 0.95, Color(0x265BC8E0)), // cyan
            _Glow(-0.05, 1.04, 0.75, Color(0x1CD9C18B)), // gold
          ]
        : const [
            _Glow(0.10, 0.02, 0.80, Color(0x2632E6C6)),
            _Glow(0.96, 0.08, 0.65, Color(0x1C46D98A)),
            _Glow(0.85, 1.02, 0.85, Color(0x185BC8E0)),
            _Glow(-0.05, 1.05, 0.70, Color(0x18E0B36A)),
          ];

    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final h = c.maxHeight;
        final m = w > h ? w : h;
        return Stack(
          children: [
            // The static glow field never animates with foreground content,
            // so isolate its repaints (it's what every glass blur composites
            // against).
            Positioned.fill(
              child: RepaintBoundary(
                child: Stack(
                  children: [
                    Positioned.fill(child: ColoredBox(color: base)),
                    for (final g in glows)
                      Positioned(
                        left: g.x * w - g.r * m,
                        top: g.y * h - g.r * m,
                        width: g.r * m * 2,
                        height: g.r * m * 2,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [g.color, g.color.withValues(alpha: 0)],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Positioned.fill(child: child),
          ],
        );
      },
    );
  }
}
