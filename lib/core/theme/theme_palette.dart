import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Semantic theme palette registered as a [ThemeExtension] on [ThemeData].
///
/// All colors reference [AppColors] tokens exclusively.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  final Color background;
  final Color surface;
  final Color elevatedSurface;
  final Color border;
  final Color divider;
  final Color textPrimary;
  final Color textSecondary;
  final Color textDisabled;
  final Color onGradient;
  final Color bullish;
  final Color bearish;
  final Color warning;
  final Color bullishText;
  final Color bearishText;
  final Color warningText;

  const AppPalette({
    required this.background,
    required this.surface,
    required this.elevatedSurface,
    required this.border,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.textDisabled,
    required this.onGradient,
    required this.bullish,
    required this.bearish,
    required this.warning,
    required this.bullishText,
    required this.bearishText,
    required this.warningText,
  });

  static const light = AppPalette(
    background: AppColors.lightBackground,
    surface: AppColors.lightSurface,
    elevatedSurface: AppColors.lightElevatedSurface,
    border: AppColors.lightBorder,
    divider: AppColors.lightBorder,
    textPrimary: AppColors.lightPrimaryText,
    textSecondary: AppColors.lightSecondaryText,
    textDisabled: AppColors.lightDisabledText,
    onGradient: AppColors.white,
    bullish: AppColors.primaryBullish,
    bearish: AppColors.bearishLoss,
    warning: AppColors.warning,
    bullishText: AppColors.bullishTextLight,
    bearishText: AppColors.bearishTextLight,
    warningText: AppColors.warningTextLight,
  );

  static const dark = AppPalette(
    background: AppColors.appBackground,
    surface: AppColors.surface,
    elevatedSurface: AppColors.elevatedSurface,
    border: AppColors.border,
    divider: AppColors.divider,
    textPrimary: AppColors.primaryText,
    textSecondary: AppColors.secondaryText,
    textDisabled: AppColors.disabledText,
    onGradient: AppColors.white,
    bullish: AppColors.primaryBullish,
    bearish: AppColors.bearishLoss,
    warning: AppColors.warning,
    bullishText: AppColors.primaryBullish,
    bearishText: AppColors.bearishLoss,
    warningText: AppColors.warning,
  );

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? elevatedSurface,
    Color? border,
    Color? divider,
    Color? textPrimary,
    Color? textSecondary,
    Color? textDisabled,
    Color? onGradient,
    Color? bullish,
    Color? bearish,
    Color? warning,
    Color? bullishText,
    Color? bearishText,
    Color? warningText,
  }) {
    return AppPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      elevatedSurface: elevatedSurface ?? this.elevatedSurface,
      border: border ?? this.border,
      divider: divider ?? this.divider,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textDisabled: textDisabled ?? this.textDisabled,
      onGradient: onGradient ?? this.onGradient,
      bullish: bullish ?? this.bullish,
      bearish: bearish ?? this.bearish,
      warning: warning ?? this.warning,
      bullishText: bullishText ?? this.bullishText,
      bearishText: bearishText ?? this.bearishText,
      warningText: warningText ?? this.warningText,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      elevatedSurface: Color.lerp(elevatedSurface, other.elevatedSurface, t)!,
      border: Color.lerp(border, other.border, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textDisabled: Color.lerp(textDisabled, other.textDisabled, t)!,
      onGradient: Color.lerp(onGradient, other.onGradient, t)!,
      bullish: Color.lerp(bullish, other.bullish, t)!,
      bearish: Color.lerp(bearish, other.bearish, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      bullishText: Color.lerp(bullishText, other.bullishText, t)!,
      bearishText: Color.lerp(bearishText, other.bearishText, t)!,
      warningText: Color.lerp(warningText, other.warningText, t)!,
    );
  }
}

/// Shorthand accessor for [AppPalette] from [BuildContext].
extension PaletteX on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}
