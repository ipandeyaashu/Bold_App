import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import '../theme/app_system_ui.dart';
import '../theme/app_text.dart';
import '../theme/theme_palette.dart';
import 'app_drawer.dart';
import 'curved_header.dart';


class ComingSoonScreen extends StatelessWidget {
  final String label;
  final bool showBackButton;

  const ComingSoonScreen({
    super.key,
    required this.label,
    this.showBackButton = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.styleFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        drawer: const AppDrawer(),
        body: Column(
          children: [
            CurvedHeader(
              title: label,
              subtitle: 'Coming soon',
              onBack: showBackButton ? () => Navigator.of(context).pop() : null,
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: _buildContent(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    return Column(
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
        context.reusableText(
          text: 'Coming Soon',
          role: AppTextRole.heading,
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: context.palette.textPrimary,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        context.reusableText(
          text:
          '$label is under construction.\nIt will be available in an upcoming release.',
          role: AppTextRole.heading,
          fontSize: 14.5,
          fontWeight: FontWeight.w400,
          color: context.palette.textSecondary,
          height: 1.6,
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
            child: context.reusableText(
              text: 'Stay tuned 🚀',
              role: AppTextRole.heading,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: context.palette.onGradient,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ],
    );
  }
}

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