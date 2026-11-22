import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Dark card with a soft multicolour gradient border (blue → purple → orange).
///
///  • [child]  – content shown inside the dark card.
///  • [footer] – optional light band under the dark card (inside the gradient),
///    e.g. the "Date of recommendation / Duration / Exit date" rows.
///  • [soft]   – paler gradient, used when the card is expanded.
class GradientBorderCard extends StatelessWidget {
  final Widget child;
  final Widget? footer;
  final double borderWidth;
  final double outerRadius;
  final bool soft;

  const GradientBorderCard({
    super.key,
    required this.child,
    this.footer,
    this.borderWidth = 6,
    this.outerRadius = 26,
    this.soft = false,
  });

  @override
  Widget build(BuildContext context) {
    final outer = BorderRadius.circular(outerRadius);
    final inner = BorderRadius.circular(
      (outerRadius - borderWidth).clamp(0.0, 100.0).toDouble(),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: outer,
        gradient: const SweepGradient(
          colors: AppColors.cardSweepColors,
          stops: AppColors.cardSweepStops,
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: outer,
          gradient: soft
              ? const RadialGradient(
            center: Alignment.bottomLeft,
            radius: 1.1,
            colors: [AppColors.cardSoftGlow, AppColors.cardSoftVeil],
          )
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                borderWidth,
                borderWidth,
                borderWidth,
                footer == null ? borderWidth : 0,
              ),
              child: ClipRRect(
                borderRadius: inner,
                child: ColoredBox(color: AppColors.cardDark, child: child),
              ),
            ),
            if (footer != null) footer!,
          ],
        ),
      ),
    );
  }
}