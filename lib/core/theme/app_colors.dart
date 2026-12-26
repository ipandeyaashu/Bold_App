import 'package:flutter/material.dart';

/// Design tokens strictly adhered from BOLD UI/UX Design Brief (Section 2)
class AppColors {
  AppColors._();

  // Background & Surfaces
  static const Color appBackground = Color(0xFF0B0F14); // Main Background
  static const Color surface = Color(0xFF121923);       // Cards & Panels
  static const Color elevatedSurface = Color(0xFF1C2734); // Selected or Raised Cards
  static const Color border = Color(0xFF243242);
  static const Color divider = Color(0xFF1F2B39);

  // Financial Semantics
  static const Color primaryBullish = Color(0xFF38D996); // Positive Movement / Primary Action
  static const Color bearishLoss = Color(0xFFFF657A);    // Negative Movement / Loss
  static const Color warning = Color(0xFFF3C969);        // Caution & Risk Notices
  static const Color accentBlue = Color(0xFF3B82F6);      // Informational / Technical

  // Typography & Text
  static const Color primaryText = Color(0xFFEAF0F6);    // Main Text
  static const Color secondaryText = Color(0xFF92A0B2);  // Labels & Helper Text
  static const Color disabledText = Color(0xFF5A697A);   // Inactive / Disabled


  // ── Light gradient UI (splash + login) ────────────────────────────────────
  // Text / ink
  static const Color lightText = Color(0xFF1C1C1C);      // Titles, strong text
  static const Color lightTextSoft = Color(0xFF474747);  // Subtitles, body
  static const Color lightHint = Color(0xFF8C8C8C);      // Placeholders, icons
  static const Color white = Color(0xFFFFFFFF);

  // Inputs
  static const Color inputDivider = Color(0xFFCFCFCF);
  static const Color otpBorder = Color(0xFFCDD0D4);

  // Buttons
  static const Color buttonEnabled = lightText;
  static const Color buttonDisabled = Color(0xFFD6D6D6);

  // Feedback
  static const Color lightError = Color(0xFFD93025);
  static const Color lightWarning = Color(0xFF9A5B00);

  // Translucent whites
  static const Color dotInactive = Color(0xAAFFFFFF);
  static const Color disclosureFill = Color(0x96FFFFFF);

  // Background gradient
  static const Color gradientBase = Color(0xFF45A4EF);   // Blue
  static const Color gradientTeal = Color(0xFF4DDBC6);
  static const Color gradientPurple = Color(0xFFB24FEE);
  static const Color gradientOrange = Color(0xFFEFBB7D);
  static const Color gradientGlowTopLeft = Color(0x66FFFFFF);
  static const Color gradientGlowBottomLeft = Color(0xE6FFFFFF);

  // Frosted bottom sheet (white veil, fades out downwards)
  static const Color sheetVeilTop = Color(0x6BFFFFFF);    // ~42%
  static const Color sheetVeilMid = Color(0x4DFFFFFF);    // ~30%
  static const Color sheetVeilBottom = Color(0x00FFFFFF); // 0%


  // ── Research / calls UI (options & futures) ───────────────────────────────
  static const Color cardDark = Color(0xFF1C1C1E);        // Dark call card
  static const Color cardDivider = Color(0xFF6C6C6D);     // Lines inside dark card
  static const Color cardMuted = Color(0xFFAAAAAA);       // Muted labels (Entry, Exit, Profit)
  static const Color profitGreen = Color(0xFF51D87D);
  static const Color lossRed = Color(0xFFFF4B33);
  static const Color stripTeal = Color(0xFF0D6E60);       // Card header strip – single trade
  static const Color stripBlue = Color(0xFF094675);       // Card header strip – multi-leg trade
  static const Color subscribeRing = Color(0xFF77F2E4);   // "Subscribe to unlock" ring
  static const Color bandLabel = Color(0xFF3E3E3E);       // Light info band (label)
  static const Color bandValue = Color(0xFF1D1B20);       // Light info band (value)
  static const Color bandSeparator = Color(0xFFFFFFFF);
  static const Color cardSoftVeil = Color(0x66FFFFFF);    // Expanded card: white veil
  static const Color cardSoftGlow = Color(0xB3FFFFFF);    // Expanded card: bottom-left glow
  static const Color tabBarBackground = Color(0xFF1F1F1F);
  static const Color tabBarDivider = Color(0xFF696969);
  static const Color tabInactive = Color(0xFF898989);

  // Gradient border of call cards (sweep, clockwise from 3 o'clock)
  static const List<Color> cardSweepColors = [
    Color(0xFFC989EE), // right – purple
    Color(0xFFE5AEA7), // bottom-right – pink
    Color(0xFFECBC93), // bottom – orange
    Color(0xFFDED0BB),
    Color(0xFFCFE3F3),
    Color(0xFFD1E8FA), // bottom-left – pale blue
    Color(0xFF77BBF1), // left – blue
    Color(0xFF6BB4F1), // top-left
    Color(0xFF88C1F4), // top
    Color(0xFFCDBAF6), // top – lavender
    Color(0xFFC589F0), // top-right – purple
    Color(0xFFC989EE), // back to start
  ];
  static const List<double> cardSweepStops = [
    0.00, 0.15, 0.22, 0.27, 0.36, 0.40, 0.50, 0.625, 0.75, 0.81, 0.89, 1.00,
  ];

  // ── Subscription plans (S19) ──────────────────────────────────────────────
  // Accents of the plan cards; tints are blended over the theme surface.
  static const Color planTeal = Color(0xFF0F766E);        // Monthly
  static const Color planBlue = Color(0xFF1D5FA8);        // Quarterly
  static const Color planBrown = Color(0xFF8A4B0F);       // Yearly
  static const Color planBestSelling = Color(0xFF9B2C2C); // "Best Selling" tab
  static const Color planSegment = Color(0xFF7C5CD6);     // "FnO" chip

  // ── System chrome ─────────────────────────────────────────────────────────
  static const Color systemNavigationBar = surface; // was Color(0xFF121923) in main.dart

  // ── Light form fields (personalization chips / inputs) ────────────────────
  static const Color lightFieldFill = Color(0xFFF2F4F7);
  static const Color lightFieldBorder = Color(0xFFD0D7E2);

  // ── Light Theme Semantic Palette Tokens ────────────────────────────────────
  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightSurface = white;               // Reuse Color(0xFFFFFFFF)
  static const Color lightElevatedSurface = Color(0xFFF1F5F9);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightPrimaryText = Color(0xFF0F172A);
  static const Color lightSecondaryText = Color(0xFF64748B);
  static const Color lightDisabledText = Color(0xFF94A3B8);

  // ── Financial Text Light Contrast Tokens ──────────────────────────────────
  static const Color bullishTextLight = Color(0xFF0B7A50); // 5.37:1 on white
  static const Color bearishTextLight = lightError;       // Reuse Color(0xFFD93025) (4.77:1 on white)
  static const Color warningTextLight = Color(0xFFB45309); // 5.02:1 on white

  // ── Basics ────────────────────────────────────────────────────────────────
  static const Color transparent = Color(0x00000000);
  static const Color black = Color(0xFF000000);
  static const Color white24 = Color(0x3DFFFFFF);
  static const Color white70 = Color(0xB3FFFFFF);

  // ── Startup splash (TICAR brand) ──────────────────────────────────────────
  static const Color brandLime = Color(0xFFD4FB16);

  // ── Utilities & Overlays ──────────────────────────────────────────────────
  static const Color darkVeil = Color(0x4D000000);
  static const Color shadow = Color(0x33000000);
  static const Color onBullish = Color(0xFF000000); // Black text on bullish button
  static const Color onBearish = white;              // White text on bearish button
}