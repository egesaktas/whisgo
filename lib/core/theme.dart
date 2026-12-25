import 'package:material_ui/material_ui.dart';

class WhisgoColors {
  static const Color background = Color(0xFF111318);
  static const Color surface = Color(0xFF1B1F27);
  static const Color primary = Color(0xFF8E2430);
  static const Color accent = Color(0xFFD6A85A);
  static const Color text = Color(0xFFF3EFE6);
  static const Color muted = Color(0xFFA3AAB8);
}

class WhisgoTheme {
  static ThemeData get darkTheme {
    final colorScheme = ColorScheme.dark(
      primary: WhisgoColors.primary,
      onPrimary: WhisgoColors.text,
      secondary: WhisgoColors.accent,
      onSecondary: WhisgoColors.background,
      surface: WhisgoColors.surface,
      onSurface: WhisgoColors.text,
      outline: WhisgoColors.muted,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: WhisgoColors.background,
      fontFamily: 'Plus Jakarta Sans',
      cardColor: WhisgoColors.surface,
      appBarTheme: const AppBarTheme(
        backgroundColor: WhisgoColors.background,
        foregroundColor: WhisgoColors.text,
        elevation: 0,
        centerTitle: true,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: WhisgoColors.primary,
          foregroundColor: WhisgoColors.text,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          color: WhisgoColors.text,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        titleMedium: TextStyle(
          color: WhisgoColors.text,
          fontWeight: FontWeight.w600,
        ),
        bodyMedium: TextStyle(
          color: WhisgoColors.text,
          height: 1.4,
        ),
        bodySmall: TextStyle(
          color: WhisgoColors.muted,
        ),
      ),
    );
  }
}

class AppTheme {
  static ThemeData get lightTheme => WhisgoTheme.darkTheme;
}