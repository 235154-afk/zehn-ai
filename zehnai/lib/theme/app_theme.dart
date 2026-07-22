import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ZehnAI light brand system — clean off-white surfaces with a warm
/// orange accent gradient. Kept as the same class/field names as before
/// so every screen that references AppColors.* keeps working unchanged.
class AppColors {
  // Core surfaces
  static const background = Color(0xFFF7F7F5); // soft off-white app bg
  static const surface = Color(0xFFFFFFFF); // cards, sheets
  static const surfaceAlt = Color(0xFFF3EEE7); // subtle warm panel
  static const border = Color(0xFFE9E4DC);

  // Text
  static const textPrimary = Color(0xFF1B1B1F);
  static const textMuted = Color(0xFF6B7280);

  // Brand accent (unchanged identity colors)
  static const accentStart = Color(0xFFFF8C42);
  static const accentEnd = Color(0xFFE0672A);

  static const accentGradient = LinearGradient(
    colors: [accentStart, accentEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Soft decorative gradient orbs used on hero/splash surfaces,
  // matching the light "aurora" reference look.
  static const heroOrbOne = Color(0xFFFFD9C2); // peach
  static const heroOrbTwo = Color(0xFFCDEBFF); // sky blue
  static const heroOrbThree = Color(0xFFFFE7A6); // soft gold

  // Status tints (light-mode safe)
  static const successStrong = Color(0xFF1F9D5A);
  static const successBg = Color(0xFFE7F8EF);
  static const successBorder = Color(0xFF8FDCB1);
  static const errorStrong = Color(0xFFE5484D);
  static const errorBg = Color(0xFFFDECEC);
  static const errorBorder = Color(0xFFF3ADAF);

  // Code / markdown surfaces
  static const codeBg = Color(0xFFF1EEE9);
  static const codeText = Color(0xFFB5541A);
  static const codeBlockBg = Color(0xFFFAF8F5);
}

class AppTheme {
  /// Kept the name `dark()` so main.dart doesn't need touching, but this
  /// now returns the light theme — the whole app runs on this ThemeData.
  static ThemeData dark() => light();

  static ThemeData light() {
    final base = ThemeData.light(useMaterial3: true);
    final textTheme = GoogleFonts.interTextTheme(base.textTheme).apply(
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
    );

    return base.copyWith(
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      colorScheme: base.colorScheme.copyWith(
        brightness: Brightness.light,
        primary: AppColors.accentStart,
        secondary: AppColors.accentEnd,
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
        error: AppColors.errorStrong,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        hintStyle: const TextStyle(color: AppColors.textMuted),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.accentStart, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accentStart,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.border,
          disabledForegroundColor: AppColors.textMuted,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          side: const BorderSide(color: AppColors.border),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? AppColors.accentStart
                : Colors.white),
        trackColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? AppColors.accentStart.withValues(alpha: 0.4)
                : AppColors.border),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border, space: 1),
      splashFactory: InkRipple.splashFactory,
    );
  }
}
