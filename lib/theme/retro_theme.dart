import 'package:material_ui/material_ui.dart';

/// Strict retro handheld pixel-art theme for "Piksel Kim?".
/// Rules:
/// - ZERO borderRadius (sharp 90-degree corners everywhere)
/// - ZERO gradients, ZERO neon glow (blurRadius is always 0)
/// - Crisp 2px solid borders (#1F2421) + hard 2px/3px drop shadows
class RetroColors {
  RetroColors._();

  /// Sıcak Krem — primary background
  static const Color cream = Color(0xFFF2EAD3);

  /// Lighter parchment cream for cards/inputs (flat, no gradient)
  static const Color creamLight = Color(0xFFFAF5E6);

  /// Slightly darker warm cream for banners/headers/disabled surfaces
  static const Color creamDark = Color(0xFFE3D8BA);

  /// Kömür Siyahı — borders, text, hard pixel shadows
  static const Color charcoal = Color(0xFF1F2421);

  /// Muted charcoal for secondary text
  static const Color charcoalMuted = Color(0xFF525750);

  /// Terakota Kırmızısı — Accent 1
  static const Color terracotta = Color(0xFFD64933);

  /// Hardal Sarısı — Accent 2
  static const Color mustard = Color(0xFFE9B44C);

  /// Crisp off-white text on dark/terracotta surfaces
  static const Color onAccent = Color(0xFFFAF5E6);
}

class RetroTheme {
  RetroTheme._();

  static BoxDecoration pixelBox({
    Color color = RetroColors.creamLight,
    Color borderColor = RetroColors.charcoal,
    double borderWidth = 2,
    double shadowOffset = 2,
  }) {
    return BoxDecoration(
      color: color,
      border: Border.all(color: borderColor, width: borderWidth),
      boxShadow: shadowOffset > 0
          ? [
              BoxShadow(
                color: RetroColors.charcoal,
                offset: Offset(shadowOffset, shadowOffset),
                blurRadius: 0,
                spreadRadius: 0,
              ),
            ]
          : const [],
    );
  }

  static ThemeData build() {
    const baseText = TextStyle(
      fontFamily: 'Courier',
      fontFamilyFallback: ['Consolas', 'monospace'],
      color: RetroColors.charcoal,
      letterSpacing: 0.4,
    );

    return ThemeData(
      useMaterial3: false,
      scaffoldBackgroundColor: RetroColors.cream,
      canvasColor: RetroColors.cream,
      primaryColor: RetroColors.terracotta,
      colorScheme: const ColorScheme.light(
        primary: RetroColors.terracotta,
        secondary: RetroColors.mustard,
        surface: RetroColors.creamLight,
        onPrimary: RetroColors.onAccent,
        onSecondary: RetroColors.charcoal,
        onSurface: RetroColors.charcoal,
      ),
      textTheme: TextTheme(
        displayLarge: baseText.copyWith(fontSize: 32, fontWeight: FontWeight.w900),
        headlineMedium: baseText.copyWith(fontSize: 22, fontWeight: FontWeight.w900),
        titleLarge: baseText.copyWith(fontSize: 18, fontWeight: FontWeight.w800),
        titleMedium: baseText.copyWith(fontSize: 15, fontWeight: FontWeight.w800),
        bodyLarge: baseText.copyWith(fontSize: 14, fontWeight: FontWeight.w700),
        bodyMedium: baseText.copyWith(fontSize: 12, fontWeight: FontWeight.w600),
        labelLarge: baseText.copyWith(fontSize: 13, fontWeight: FontWeight.w900),
        labelSmall: baseText.copyWith(fontSize: 10, fontWeight: FontWeight.w800),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: RetroColors.creamLight,
        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: RetroColors.charcoal, width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: RetroColors.charcoal, width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: RetroColors.terracotta, width: 2),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: RetroColors.charcoal,
        thickness: 2,
        space: 2,
      ),
    );
  }
}
