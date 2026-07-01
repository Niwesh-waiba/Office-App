import 'package:flutter/material.dart';

import '../../features/dashboard/models/daily_status.dart';
import '../theme/app_theme.dart';

/// Single source of truth for how a [StatusType] looks — keeps the office /
/// remote / out treatment identical on every screen, in the aurora palette.
class StatusStyle {
  const StatusStyle({
    required this.type,
    required this.label,
    required this.icon,
    required this.color,
  });

  final StatusType type;
  final String label;
  final IconData icon;
  final Color color;

  Color get background => color.withValues(alpha: 0.16);

  static StatusStyle of(StatusType s) => switch (s) {
        StatusType.inOffice => const StatusStyle(
            type: StatusType.inOffice,
            label: 'Office',
            icon: Icons.meeting_room_rounded,
            color: AppColors.office,
          ),
        StatusType.remote => const StatusStyle(
            type: StatusType.remote,
            label: 'Remote',
            icon: Icons.cottage_rounded,
            color: AppColors.remote,
          ),
        StatusType.out => const StatusStyle(
            type: StatusType.out,
            label: 'Leave',
            icon: Icons.flight_takeoff_rounded,
            color: AppColors.out,
          ),
      };

  static List<StatusStyle> get all =>
      StatusType.values.map(StatusStyle.of).toList();
}

/// Compact pill showing a status (icon + label) in its semantic colour.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.style, this.dense = false});

  final StatusStyle style;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final fg = AppColors.onLight(context, style.color);
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: dense ? 10 : 12, vertical: dense ? 5 : 7),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: style.color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: dense ? 14 : 16, color: fg),
          const SizedBox(width: 6),
          Text(
            style.label,
            style: TextStyle(
              color: fg,
              fontWeight: FontWeight.w700,
              fontSize: dense ? 12 : 13,
            ),
          ),
        ],
      ),
    );
  }
}
