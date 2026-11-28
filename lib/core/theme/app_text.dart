import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/app_fonts.dart';

export '../constants/app_fonts.dart' show AppTextRole, AppFonts;

/// Central TextStyle factory. Every text style in the app should come from
/// here (directly, via [AppTypography], or via the BuildContext extension).
///
/// Prefer passing [role]; the size/weight auto-detection is only a fallback.
TextStyle appTs({
  double? fontSize,
  FontWeight? fontWeight,
  AppTextRole? role,
  FontStyle? fontStyle,
  Color? color,
  String? fontFamily,
  List<String>? fontFamilyFallback,
  double? letterSpacing,
  double? wordSpacing,
  double? height,
  TextDecoration? decoration,
  Color? decorationColor,
  TextDecorationStyle? decorationStyle,
  double? decorationThickness,
  List<Shadow>? shadows,
  List<FontFeature>? fontFeatures,
  TextBaseline? textBaseline,
  Paint? foreground,
  Paint? background,
}) {
  final size = fontSize ?? AppFonts.levelTwoMinFontSize;
  final weight = fontWeight ??
      (role == AppTextRole.heading
          ? AppFonts.headingWeight
          : role == AppTextRole.accent
          ? AppFonts.accentWeight
          : FontWeight.w400);

  final resolvedRole = role ??
      (size >= AppFonts.levelOneMinFontSize ||
          (size >= AppFonts.levelOneBoldMinFontSize &&
              weight.value >= AppFonts.levelOneMinFontWeight.value)
          ? AppTextRole.heading
          : size >= AppFonts.levelTwoMinFontSize &&
          size < AppFonts.levelTwoMaxFontSize &&
          weight.value >= AppFonts.levelTwoMinFontWeight.value
          ? AppTextRole.subheading
          : AppTextRole.body);

  final resolvedFamily = fontFamily ??
      switch (resolvedRole) {
        AppTextRole.heading => AppFonts.heading,
        AppTextRole.subheading => AppFonts.subheading,
        AppTextRole.body => AppFonts.body,
        AppTextRole.accent => AppFonts.serifAccent,
      };
  final resolvedStyle = fontStyle ??
      (resolvedRole == AppTextRole.accent
          ? AppFonts.accentStyle
          : FontStyle.normal);
  final resolvedWeight = fontWeight ??
      (resolvedRole == AppTextRole.heading
          ? AppFonts.headingWeight
          : resolvedRole == AppTextRole.accent
          ? AppFonts.accentWeight
          : weight);

  final base = TextStyle(
    fontSize: fontSize,
    fontWeight: resolvedWeight,
    fontStyle: resolvedStyle,
    color: color,
    fontFamilyFallback:
    fontFamilyFallback ?? AppFonts.fallbackFor(resolvedFamily),
    letterSpacing: letterSpacing,
    wordSpacing: wordSpacing,
    height: height,
    decoration: decoration,
    decorationColor: decorationColor,
    decorationStyle: decorationStyle,
    decorationThickness: decorationThickness,
    shadows: shadows,
    fontFeatures: fontFeatures,
    textBaseline: textBaseline,
    foreground: foreground,
    background: background,
  );

  // Google-hosted families must go through google_fonts so they actually load.
  // System families (e.g. 'serif') are applied directly.
  if (AppFonts.isGoogle(resolvedFamily)) {
    return GoogleFonts.getFont(resolvedFamily, textStyle: base);
  }
  return base.copyWith(fontFamily: resolvedFamily);
}

extension AppTextExtension on BuildContext {
  /// Base TextStyle for the entire app
  TextStyle appTextStyle({
    required double fontSize,
    required FontWeight fontWeight,
    AppTextRole? role,
    FontStyle? fontStyle,
    Color? color,
    String? fontFamily,
    double? letterSpacing,
    double? wordSpacing,
    double? height,
    TextDecoration? decoration,
    Color? decorationColor,
    TextDecorationStyle? decorationStyle,
    double? decorationThickness,
    List<Shadow>? shadows,
    List<FontFeature>? fontFeatures,
    TextBaseline? textBaseline,
    Paint? foreground,
    Paint? background,
  }) {
    final theme = Theme.of(this);

    return appTs(
      fontSize: fontSize,
      fontWeight: fontWeight,
      role: role,
      fontStyle: fontStyle,
      color: color ?? theme.colorScheme.onSurface,
      fontFamily: fontFamily,
      letterSpacing: letterSpacing,
      wordSpacing: wordSpacing,
      height: height,
      decoration: decoration,
      decorationColor: decorationColor,
      decorationStyle: decorationStyle,
      decorationThickness: decorationThickness,
      shadows: shadows,
      fontFeatures: fontFeatures,
      textBaseline: textBaseline,
      foreground: foreground,
      background: background,
    );
  }

  /// Reusable Text widget built on top of appTs
  Text reusableText({
    required String text,
    required double fontSize,
    required FontWeight fontWeight,
    AppTextRole? role,
    bool highlightLastWord = false,
    Color? lastWordColor,
    FontStyle? fontStyle,
    Color? color,
    String? fontFamily,
    double? letterSpacing,
    double? wordSpacing,
    double? height,
    TextDecoration? decoration,
    Color? decorationColor,
    TextDecorationStyle? decorationStyle,
    double? decorationThickness,
    List<Shadow>? shadows,
    List<FontFeature>? fontFeatures,
    bool isEllipsis = false,
    int? maxLines,
    TextAlign? textAlign,
    TextOverflow? overflow,
    TextDirection? textDirection,
    Locale? locale,
    StrutStyle? strutStyle,
    TextWidthBasis? textWidthBasis,
    TextHeightBehavior? textHeightBehavior,
    Paint? foreground,
    Paint? background,
  }) {
    final style = appTs(
      fontSize: fontSize,
      fontWeight: fontWeight,
      role: role,
      fontStyle: fontStyle,
      color: color ?? Theme.of(this).colorScheme.onSurface,
      fontFamily: fontFamily,
      letterSpacing: letterSpacing,
      wordSpacing: wordSpacing,
      height: height,
      decoration: decoration,
      decorationColor: decorationColor,
      decorationStyle: decorationStyle,
      decorationThickness: decorationThickness,
      shadows: shadows,
      fontFeatures: fontFeatures,
      foreground: foreground,
      background: background,
    );

    if (highlightLastWord) {
      final words = RegExp(r'\S+').allMatches(text);
      if (words.length > 1) {
        final lastWord = words.last;
        final accentColor =
            lastWordColor ?? Theme.of(this).colorScheme.secondary;
        // Accent word goes through appTs too, so it stays centralized.
        final accentStyle = appTs(
          fontSize: fontSize,
          role: AppTextRole.accent,
          color: accentColor,
          letterSpacing: letterSpacing,
          height: height,
        );
        return Text.rich(
          TextSpan(
            style: style,
            children: [
              TextSpan(text: text.substring(0, lastWord.start)),
              TextSpan(
                text: text.substring(lastWord.start, lastWord.end),
                style: accentStyle,
              ),
              if (lastWord.end < text.length)
                TextSpan(text: text.substring(lastWord.end)),
            ],
          ),
          textAlign: textAlign,
          overflow: overflow ?? (isEllipsis ? TextOverflow.ellipsis : null),
          maxLines: isEllipsis ? (maxLines ?? 1) : maxLines,
          textDirection: textDirection,
          locale: locale,
          strutStyle: strutStyle,
          textWidthBasis: textWidthBasis,
          textHeightBehavior: textHeightBehavior,
        );
      }
    }

    return Text(
      text,
      style: style,
      textAlign: textAlign,
      overflow: overflow ?? (isEllipsis ? TextOverflow.ellipsis : null),
      maxLines: isEllipsis ? (maxLines ?? 1) : maxLines,
      textDirection: textDirection,
      locale: locale,
      strutStyle: strutStyle,
      textWidthBasis: textWidthBasis,
      textHeightBehavior: textHeightBehavior,
    );
  }
}