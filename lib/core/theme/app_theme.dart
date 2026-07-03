import 'package:animations/animations.dart';
import 'package:flutter/material.dart';

/// "Aurora" — a dark, luxury glassmorphism palette imported from the Neuu
/// design: a near-black emerald base lit by soft teal / green / cyan / gold
/// aurora glows, with frosted-glass surfaces and a gold premium accent.
class AppColors {
  // Brand accents
  static const Color teal = Color(0xFF2FE6C6); // primary mint/teal
  static const Color tealDark = Color(0xFF0FA98E);
  static const Color tealDeep = Color(0xFF0B7D69);
  static const Color cyanLight = Color(0xFF5BC8E0);
  static const Color green = Color(0xFF46D98A);
  static const Color gold = Color(0xFFE0B36A); // luxe accent
  static const Color goldSoft = Color(0xFFD9C18B);
  static const Color goldDeep = Color(0xFFB08E45);

  // Darker accent variants that stay legible as TEXT/ICON on light surfaces.
  static const Color tealOnLight = Color(0xFF0A7363);
  static const Color cyanOnLight = Color(0xFF1E6E86);
  static const Color goldOnLight = Color(0xFF8A6A2C);
  static const Color greenOnLight = Color(0xFF15803D);

  // Dark chrome surface (sheets, dialogs, popups, nav).
  static const Color surfaceSheet = Color(0xFF0C1F18);
  static const Color surfaceNav = Color(0xFF0A1B14);

  /// Returns an accent colour safe to use as foreground text/icon on the
  /// current surface — the bright value on dark, a deeper variant on light.
  static Color onLight(BuildContext context, Color base) {
    if (Theme.of(context).brightness == Brightness.dark) return base;
    if (base == teal || base == tealDark) return tealOnLight;
    if (base == cyanLight) return cyanOnLight;
    if (base == gold || base == goldSoft) return goldOnLight;
    if (base == green) return greenOnLight;
    return base;
  }

  // Dark (Aurora) surfaces
  static const Color bg = Color(0xFF06120D);
  static const Color bgDeep = Color(0xFF040D09);
  static const Color text = Color(0xFFEAF6F0);
  static const Color muted = Color(0xFF9FB6AD);

  // Light surfaces (secondary mode)
  static const Color lightBg = Color(0xFFF2F1EA);
  static const Color lightText = Color(0xFF0B2018);
  static const Color lightMuted = Color(0xFF5E6F68);

  // Status (harmonised with the aurora palette)
  static const Color office = teal;
  static const Color remote = cyanLight;
  static const Color out = gold;

  // Rank medals
  static const Color silver = Color(0xFF9AA7B2);
  static const Color bronze = Color(0xFFCD7F45);

}

/// Frosted-glass + shape tokens shared by every surface.
class AppGlass {
  static const double blur = 24;
  static const double cardRadius = 26;
  static const double tileRadius = 18;
  static const double pad = 16;

  static Color fill(bool dark) => dark
      ? const Color(0xFF12281F).withValues(alpha: 0.55)
      : Colors.white.withValues(alpha: 0.62);
  static Color fillStrong(bool dark) => dark
      ? const Color(0xFF12281F).withValues(alpha: 0.72)
      : Colors.white.withValues(alpha: 0.80);
  static Color border(bool dark) => dark
      ? Colors.white.withValues(alpha: 0.10)
      : Colors.black.withValues(alpha: 0.06);
  static Color highlight(bool dark) =>
      Colors.white.withValues(alpha: dark ? 0.08 : 0.5);

  static List<BoxShadow> shadow(bool dark) => [
        BoxShadow(
          color: dark
              ? Colors.black.withValues(alpha: 0.45)
              : AppColors.tealDeep.withValues(alpha: 0.10),
          blurRadius: 30,
          spreadRadius: -6,
          offset: const Offset(0, 18),
        ),
      ];
}

/// Type helpers for the design's three families:
/// Cormorant Garamond (display serif), Manrope (body), Space Grotesk (labels).
class AppText {
  static const String display = 'CormorantGaramond';
  static const String body = 'Manrope';
  static const String label = 'SpaceGrotesk';

  /// Uppercase, wide-tracked "eyebrow" label used above sections/cards.
  static TextStyle eyebrow(BuildContext context, {Color? color}) => TextStyle(
        fontFamily: label,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 2.0,
        color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
      );

  /// Big elegant serif number/title (stats, hero figures).
  static TextStyle serif(double size,
          {Color? color, FontWeight weight = FontWeight.w600}) =>
      TextStyle(
        fontFamily: display,
        fontSize: size,
        fontWeight: weight,
        height: 1.0,
        letterSpacing: 0.2,
        color: color,
      );
}

class AppTheme {
  static ThemeData get dark => _build(Brightness.dark);
  static ThemeData get light => _build(Brightness.light);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final onSurface = dark ? AppColors.text : AppColors.lightText;
    final onSurfaceVariant = dark ? AppColors.muted : AppColors.lightMuted;

    final scheme = ColorScheme(
      brightness: brightness,
      primary: AppColors.teal,
      onPrimary: AppColors.bgDeep,
      secondary: AppColors.gold,
      onSecondary: AppColors.bgDeep,
      tertiary: AppColors.cyanLight,
      onTertiary: AppColors.bgDeep,
      error: const Color(0xFFFF6B6B),
      onError: Colors.white,
      surface: dark ? AppColors.bg : AppColors.lightBg,
      onSurface: onSurface,
      onSurfaceVariant: onSurfaceVariant,
      outline: dark
          ? Colors.white.withValues(alpha: 0.16)
          : Colors.black.withValues(alpha: 0.16),
      outlineVariant: dark
          ? Colors.white.withValues(alpha: 0.10)
          : Colors.black.withValues(alpha: 0.08),
      surfaceContainerHighest: dark
          ? Colors.white.withValues(alpha: 0.06)
          : Colors.black.withValues(alpha: 0.05),
    );

    TextTheme t(Color c, Color cv) {
      TextStyle serif(double s, [FontWeight w = FontWeight.w600]) => TextStyle(
          fontFamily: AppText.display,
          fontSize: s,
          fontWeight: w,
          letterSpacing: -0.2,
          height: 1.05,
          color: c);
      TextStyle sans(double s, FontWeight w) => TextStyle(
          fontFamily: AppText.body, fontSize: s, fontWeight: w, color: c);
      return TextTheme(
        displayLarge: serif(52),
        displayMedium: serif(42),
        displaySmall: serif(34),
        headlineLarge: serif(30),
        headlineMedium: serif(27),
        headlineSmall: serif(23),
        titleLarge: serif(21),
        titleMedium: sans(16, FontWeight.w700),
        titleSmall: sans(14, FontWeight.w700),
        bodyLarge: sans(16, FontWeight.w500),
        bodyMedium: sans(14, FontWeight.w500).copyWith(color: c),
        bodySmall: sans(12.5, FontWeight.w500).copyWith(color: cv),
        labelLarge: TextStyle(
            fontFamily: AppText.label,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
            color: c),
        labelMedium: TextStyle(
            fontFamily: AppText.label,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
            color: cv),
        labelSmall: TextStyle(
            fontFamily: AppText.label,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.6,
            color: cv),
      );
    }

    const pageTransitions = PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeThroughPageTransitionsBuilder(),
      TargetPlatform.iOS: FadeThroughPageTransitionsBuilder(),
    });

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: AppText.body,
      colorScheme: scheme,
      textTheme: t(onSurface, onSurfaceVariant),
      scaffoldBackgroundColor: dark ? AppColors.bg : AppColors.lightBg,
      pageTransitionsTheme: pageTransitions,
      splashFactory: InkRipple.splashFactory,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: onSurface,
        titleTextStyle: TextStyle(
          fontFamily: AppText.display,
          fontSize: 26,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
          color: onSurface,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.teal,
          foregroundColor: AppColors.bgDeep,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(
              fontFamily: AppText.label,
              fontWeight: FontWeight.w700,
              fontSize: 15,
              letterSpacing: 0.3),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: dark ? AppColors.surfaceSheet : Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        showDragHandle: true,
        // Keep sheets phone-shaped on desktop/web instead of full-bleed.
        constraints: const BoxConstraints(maxWidth: 560),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: dark ? AppColors.surfaceSheet : Colors.white,
        surfaceTintColor: Colors.transparent,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: dark ? AppColors.surfaceSheet : Colors.white,
        surfaceTintColor: Colors.transparent,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.black.withValues(alpha: 0.035),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.teal, width: 1.6),
        ),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
      chipTheme: ChipThemeData(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
    );
  }
}
