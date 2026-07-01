import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Uppercase, wide-tracked label used above sections and cards (Space Grotesk).
class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.color, this.icon});

  final String text;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final style = AppText.eyebrow(context, color: color);
    if (icon == null) return Text(text.toUpperCase(), style: style);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: style.color),
        const SizedBox(width: 6),
        Text(text.toUpperCase(), style: style),
      ],
    );
  }
}
