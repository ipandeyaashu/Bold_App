import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme_palette.dart';
import 'app_colors.dart';

/// Computes [SystemUiOverlayStyle] dynamically from the active [ThemeData] and [AppPalette].
class AppSystemUi {
  AppSystemUi._();

  static SystemUiOverlayStyle styleFor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;
    return base.copyWith(
      statusBarColor: AppColors.transparent,
      systemNavigationBarColor: context.palette.surface,
      systemNavigationBarIconBrightness:
      isDark ? Brightness.light : Brightness.dark,
    );
  }
}