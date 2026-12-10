import 'package:flutter/material.dart';
import 'app_typography.dart';
import 'theme_palette.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme => _buildTheme(
        brightness: Brightness.light,
        palette: AppPalette.light,
      );

  static ThemeData get darkTheme => _buildTheme(
        brightness: Brightness.dark,
        palette: AppPalette.dark,
      );

  static TextTheme _textTheme(AppPalette palette) {
    return TextTheme(
      displayLarge: AppTypography.displayLarge.copyWith(color: palette.textPrimary),
      titleLarge: AppTypography.titleLarge.copyWith(color: palette.textPrimary),
      titleMedium: AppTypography.titleMedium.copyWith(color: palette.textPrimary),
      bodyMedium: AppTypography.bodyMedium.copyWith(color: palette.textPrimary),
      bodySmall: AppTypography.bodySmall.copyWith(color: palette.textSecondary),
      labelSmall: AppTypography.labelSmall.copyWith(color: palette.textSecondary),
    );
  }

  static ThemeData _buildTheme({
    required Brightness brightness,
    required AppPalette palette,
  }) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = isDark
        ? ColorScheme.dark(
            surface: palette.surface,
            surfaceContainerHighest: palette.elevatedSurface,
            primary: palette.bullish,
            error: palette.bearish,
            onSurface: palette.textPrimary,
          )
        : ColorScheme.light(
            surface: palette.surface,
            surfaceContainerHighest: palette.elevatedSurface,
            primary: palette.bullish,
            error: palette.bearishText,
            onSurface: palette.textPrimary,
          );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: palette.background,
      colorScheme: colorScheme,
      extensions: [palette],
      cardTheme: CardThemeData(
        color: palette.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          side: BorderSide(color: palette.border, width: 1),
        ),
      ),
      textTheme: _textTheme(palette),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: AppTypography.titleLarge.copyWith(color: palette.textPrimary),
        iconTheme: IconThemeData(color: palette.textPrimary),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: palette.surface,
        selectedItemColor: palette.bullishText,
        unselectedItemColor: palette.textSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      dividerTheme: DividerThemeData(
        color: palette.divider,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
