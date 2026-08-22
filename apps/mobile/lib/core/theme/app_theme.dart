import 'package:flutter/material.dart';

class AppColors {
  // Brand accents sampled and tuned from the authoritative Impax24 artwork.
  static const brandPrimary = Color(0xFF2FC4C2);
  static const brandTealDeep = Color(0xFF229999);
  static const brandTealBright = Color(0xFF33CCCC);
  static const brandMagenta = Color(0xFFC84FA5);
  static const brandMagentaBright = Color(0xFFE578C5);

  // Dark-first surface ladder. Cards use tint/elevation rather than outlines alone.
  static const background = Color(0xFF070B12);
  static const backgroundRaised = Color(0xFF0A1019);
  static const surface = Color(0xFF0E1621);
  static const surfaceElevated = Color(0xFF14202E);
  static const surfaceInteractive = Color(0xFF192838);
  static const border = Color(0xFF243548);
  static const borderStrong = Color(0xFF365069);
  static const textPrimary = Color(0xFFF3F8FA);
  static const textSecondary = Color(0xFFB2C0CF);
  static const textMuted = Color(0xFF7E8DA1);

  // Semantic colors never reuse either brand accent.
  static const positive = Color(0xFF42D99C);
  static const negative = Color(0xFFFF6875);
  static const caution = Color(0xFFF4BE55);
  static const info = Color(0xFF75AFFF);
  static const currentPrice = Color(0xFFF2F6FA);
}

class AppGradients {
  static const brand = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.brandMagenta, AppColors.brandPrimary],
  );

  static const surfaceGlow = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF172434), Color(0xFF0D1722)],
  );
}

class AppTheme {
  static ThemeData dark() {
    const colorScheme = ColorScheme.dark(
      primary: AppColors.brandPrimary,
      onPrimary: AppColors.background,
      secondary: AppColors.brandMagenta,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      error: AppColors.negative,
      onError: AppColors.background,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'BebasNeue',
          fontSize: 30,
          letterSpacing: 1.2,
          color: AppColors.textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border),
        ),
        margin: EdgeInsets.zero,
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceElevated,
        selectedColor: AppColors.brandPrimary.withValues(alpha: 0.18),
        labelStyle: const TextStyle(color: AppColors.textPrimary),
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.brandPrimary.withValues(alpha: 0.2),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? AppColors.textPrimary : AppColors.textMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? AppColors.brandPrimary : AppColors.textMuted,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceElevated,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.brandPrimary),
        ),
        hintStyle: const TextStyle(color: AppColors.textMuted),
      ),
      textTheme: const TextTheme(
        displaySmall: TextStyle(
          fontFamily: 'BebasNeue',
          fontSize: 38,
          height: 0.98,
          letterSpacing: 1.1,
          color: AppColors.textPrimary,
        ),
        headlineSmall: TextStyle(
          fontFamily: 'BebasNeue',
          fontSize: 28,
          letterSpacing: 0.9,
          color: AppColors.textPrimary,
        ),
        titleLarge: TextStyle(
          fontSize: 21,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          color: AppColors.textPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        bodyLarge: TextStyle(fontSize: 16, height: 1.4, color: AppColors.textPrimary),
        bodyMedium: TextStyle(fontSize: 14, height: 1.35, color: AppColors.textSecondary),
        bodySmall: TextStyle(fontSize: 12, height: 1.35, color: AppColors.textMuted),
        labelLarge: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.brandPrimary,
          foregroundColor: AppColors.background,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.brandTealBright),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.background
              : AppColors.textSecondary,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.brandPrimary
              : AppColors.surfaceInteractive,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(AppColors.borderStrong),
      ),
    );
  }
}

class AppLayout {
  static const maxContentWidth = 720.0;
  static const minTapTarget = 48.0;
  static const screenPadding = 18.0;
}
