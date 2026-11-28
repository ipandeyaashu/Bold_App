import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_text.dart';

/// Named text styles. All of them are built by [appTs], so fonts come only
/// from AppFonts and colors only from AppColors.
class AppTypography {
  AppTypography._();

  // ── Dark app (dashboard etc.) ────────────────────────────────────────────
  static TextStyle get displayLarge => appTs(
      fontSize: 28, fontWeight: FontWeight.w700, role: AppTextRole.heading,
      color: AppColors.primaryText, letterSpacing: -0.5);

  static TextStyle get titleLarge => appTs(
      fontSize: 20, fontWeight: FontWeight.w600, role: AppTextRole.subheading,
      color: AppColors.primaryText, letterSpacing: -0.2);

  static TextStyle get titleMedium => appTs(
      fontSize: 16, fontWeight: FontWeight.w600, role: AppTextRole.subheading,
      color: AppColors.primaryText);

  static TextStyle get bodyMedium => appTs(
      fontSize: 14, fontWeight: FontWeight.w400, role: AppTextRole.body,
      color: AppColors.primaryText);

  static TextStyle get bodySmall => appTs(
      fontSize: 12, fontWeight: FontWeight.w400, role: AppTextRole.body,
      color: AppColors.secondaryText);

  static TextStyle get labelSmall => appTs(
      fontSize: 11, fontWeight: FontWeight.w500, role: AppTextRole.body,
      color: AppColors.secondaryText, letterSpacing: 0.3);

  /// Tabular figures for real-time tickers and P&L numbers.
  static TextStyle get tabularFigures => appTs(
      fontSize: 14, fontWeight: FontWeight.w600, role: AppTextRole.body,
      fontFeatures: const [FontFeature.tabularFigures()]);

  // ── Light gradient screens (splash / login / signup) ─────────────────────
  static TextStyle get screenTitle => appTs(
      fontSize: 21, fontWeight: FontWeight.w700, role: AppTextRole.heading,
      color: AppColors.white);

  static TextStyle get brandWordmark => appTs(
      fontSize: 34, fontWeight: FontWeight.w700, role: AppTextRole.heading,
      color: AppColors.lightText, letterSpacing: 1.0);

  static TextStyle get tagline => appTs(
      fontSize: 11.5, fontWeight: FontWeight.w600, role: AppTextRole.body,
      color: AppColors.lightTextSoft, letterSpacing: 1.5);

  static TextStyle get headerSubtitle => appTs(
      fontSize: 15, role: AppTextRole.body, color: AppColors.white,
      letterSpacing: 0.4);

  static TextStyle get infoBadge => appTs(
      fontSize: 14, role: AppTextRole.accent, height: 1.1,
      color: AppColors.gradientBase);
}