import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'gradient_background.dart';

/// Shown in place of a bottom-nav tab that is not yet released.
///
/// Usage — wrap the real screen with [TabGuard]:
/// ```dart
/// TabGuard(label: 'Scanner', isLive: false, child: ScannerScreen()),
/// ```
/// When [isLive] is true the [child] is rendered as-is.
/// When [isLive] is false this screen is shown instead.
class ComingSoonScreen extends StatelessWidget {
  /// Label that appears in the heading, e.g. "Scanner".
  final String label;

  const ComingSoonScreen({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Gradient AppBar consistent with the rest of the app
      appBar: AppBar(
        flexibleSpace: const GradientHeaderBackground(),
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: false,
        title: Text(label),
      ),
      backgroundColor: AppColors.appBackground,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon badge
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.surface,
                  border: Border.all(
                    color: AppColors.primaryBullish.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                ),
                child: const Icon(
                  Icons.rocket_launch_outlined,
                  size: 40,
                  color: AppColors.primaryBullish,
                ),
              ),
              const SizedBox(height: 28),
              Text(
                'Coming Soon',
                style: AppTypography.displayLarge.copyWith(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                '$label is under construction.\nIt will be available in an upcoming release.',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.secondaryText,
                  height: 1.6,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 36),
              // Decorative pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(
                    color: AppColors.primaryBullish.withValues(alpha: 0.4),
                  ),
                  color: AppColors.primaryBullish.withValues(alpha: 0.08),
                ),
                child: Text(
                  'Stay tuned 🚀',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.primaryBullish,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Wraps a bottom-nav [child] screen.
///
/// • [isLive] = true  → renders [child] normally.
/// • [isLive] = false → renders [ComingSoonScreen] with [label] as heading.
///
/// The original [child] widget is **never built** when [isLive] is false,
/// but its file is left completely untouched.
class TabGuard extends StatelessWidget {
  final String label;
  final bool isLive;
  final Widget child;

  const TabGuard({
    super.key,
    required this.label,
    required this.isLive,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return isLive ? child : ComingSoonScreen(label: label);
  }
}
