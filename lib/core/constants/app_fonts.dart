import 'package:flutter/material.dart';

/// Semantic text roles. Pick a role instead of a font family.
enum AppTextRole { heading, subheading, body, accent }

/// SINGLE source of truth for font families, weights and role thresholds.
/// Change a family here and the whole app follows.
class AppFonts {
  AppFonts._();

  // ── Families (Google Fonts names) ────────────────────────────────────────
  static const String heading = 'Sora';
  static const String subheading = 'Inter';
  static const String body = 'Inter';

  /// Italic serif used for the highlighted last word and the "i" badge.
  /// 'serif' is a system font, so it is NOT loaded from Google Fonts.
  static const String serifAccent = 'serif';
  static const List<String> serifAccentFallback = ['Georgia', 'Times New Roman'];

  /// Families that must be resolved through the google_fonts package.
  static bool isGoogle(String family) =>
      family == heading || family == subheading || family == body;

  // ── Weights / styles per role ────────────────────────────────────────────
  static const FontWeight headingWeight = FontWeight.w700;
  static const FontWeight accentWeight = FontWeight.w700;
  static const FontStyle accentStyle = FontStyle.italic;

  // ── Auto-role thresholds (used only when `role` is not passed) ───────────
  // Level 1 → heading
  static const double levelOneMinFontSize = 28;      // any weight
  static const double levelOneBoldMinFontSize = 20;  // …or this size + bold
  static const FontWeight levelOneMinFontWeight = FontWeight.w700;
  // Level 2 → subheading
  static const double levelTwoMinFontSize = 14;
  static const double levelTwoMaxFontSize = 20;
  static const FontWeight levelTwoMinFontWeight = FontWeight.w600;

  // ── Fallbacks ────────────────────────────────────────────────────────────
  static const List<String> sansFallback = ['Roboto', 'Arial', 'sans-serif'];

  static List<String> fallbackFor(String family) =>
      family == serifAccent ? serifAccentFallback : sansFallback;
}