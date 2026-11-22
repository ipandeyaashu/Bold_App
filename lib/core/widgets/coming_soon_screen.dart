import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_colors.dart';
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
      // White body matching Research screen & Workspace Setup
      backgroundColor: AppColors.white,
      appBar: AppBar(
        flexibleSpace: const GradientHeaderBackground(),
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: false,
        title: Text(label),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon badge — primaryBullish at 8% opacity with subscribeRing outline
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primaryBullish.withValues(alpha: 0.08),
                  border: Border.all(
                    color: AppColors.subscribeRing,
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
                style: GoogleFonts.sora(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: AppColors.lightText,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                '$label is under construction.\nIt will be available in an upcoming release.',
                style: GoogleFonts.sora(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w400,
                  color: AppColors.lightTextSoft,
                  height: 1.6,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 36),
              // Match Research screen pill styling: cyan ring + dark fill + white text
              Container(
                padding: const EdgeInsets.all(2.5),
                decoration: const BoxDecoration(
                  color: AppColors.subscribeRing,
                  borderRadius: BorderRadius.all(Radius.circular(40)),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
                  decoration: const BoxDecoration(
                    color: AppColors.cardDark,
                    borderRadius: BorderRadius.all(Radius.circular(40)),
                  ),
                  child: Text(
                    'Stay tuned 🚀',
                    style: GoogleFonts.sora(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.white,
                      letterSpacing: 0.3,
                    ),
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

