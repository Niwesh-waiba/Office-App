import 'package:flutter/material.dart';

import 'theme/app_theme.dart';

/// App-wide SnackBar feedback that providers can trigger without a BuildContext.
/// Wire [key] into MaterialApp.scaffoldMessengerKey.
class AppMessenger {
  static final GlobalKey<ScaffoldMessengerState> key =
      GlobalKey<ScaffoldMessengerState>();

  static void _show(String message, IconData icon, Color accent) {
    final messenger = key.currentState;
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surfaceSheet,
        elevation: 8,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: accent.withValues(alpha: 0.5)),
        ),
        duration: const Duration(seconds: 3),
        content: Row(
          children: [
            Icon(icon, color: accent, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(message,
                  style: const TextStyle(
                      color: AppColors.text,
                      fontFamily: AppText.body,
                      fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }

  static void success(String message) =>
      _show(message, Icons.check_circle_rounded, AppColors.teal);

  static void error(String message) =>
      _show(message, Icons.error_outline_rounded, const Color(0xFFFF6B6B));

  static void info(String message) =>
      _show(message, Icons.info_outline_rounded, AppColors.cyanLight);
}
