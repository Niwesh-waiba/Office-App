import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The Claros mark: a two-tone "»" chevron rendered as a crisp vector so it
/// stays sharp at any size and re-themes with the brand palette.
class ClarosLogo extends StatelessWidget {
  const ClarosLogo({
    super.key,
    this.size = 96,
    this.frontColor,
    this.backColor,
  });

  final double size;
  final Color? frontColor;
  final Color? backColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _ChevronPainter(
          front: frontColor ?? AppColors.teal,
          back: backColor ?? AppColors.gold,
        ),
      ),
    );
  }
}

class _ChevronPainter extends CustomPainter {
  _ChevronPainter({required this.front, required this.back});

  final Color front;
  final Color back;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;

    Paint stroke(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = 13 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    Path chevron(double x) => Path()
      ..moveTo(x * s, 26 * s)
      ..lineTo((x + 24) * s, 50 * s)
      ..lineTo(x * s, 74 * s);

    canvas.drawPath(chevron(28), stroke(back));
    canvas.drawPath(chevron(52), stroke(front));
  }

  @override
  bool shouldRepaint(_ChevronPainter old) =>
      old.front != front || old.back != back;
}
