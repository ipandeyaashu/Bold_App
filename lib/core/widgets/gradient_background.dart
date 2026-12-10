import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
class GradientBackground extends StatelessWidget {
  final bool themed;

  const GradientBackground({super.key, this.themed = false});

  static Widget _blob({
    required Alignment center,
    required double radius,
    required Color color,
    required List<double> stops,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: center,
          radius: radius,
          colors: [color, color, color.withAlpha(0)],
          stops: stops,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.gradientBase),
        // teal – top
        _blob(
          center: const Alignment(0.35, -1.05),
          radius: 1.0,
          color: AppColors.gradientTeal,
          stops: const [0.0, 0.3, 1.0],
        ),
        // soft light spot – top-left corner
        _blob(
          center: const Alignment(-1.05, -1.05),
          radius: 0.3,
          color: AppColors.gradientGlowTopLeft,
          stops: const [0.0, 0.1, 1.0],
        ),
        // purple – right side
        _blob(
          center: const Alignment(1.2, -0.25),
          radius: 0.8,
          color: AppColors.gradientPurple,
          stops: const [0.0, 0.3, 1.0],
        ),
        // orange – bottom
        _blob(
          center: const Alignment(0.6, 1.0),
          radius: 1.2,
          color: AppColors.gradientOrange,
          stops: const [0.0, 0.55, 1.0],
        ),
        // white glow – bottom-left
        _blob(
          center: const Alignment(-1.0, 0.95),
          radius: 0.85,
          color: AppColors.gradientGlowBottomLeft,
          stops: const [0.0, 0.2, 1.0],
        ),
        if (themed && Theme.of(context).brightness == Brightness.dark)
          const ColoredBox(color: AppColors.darkVeil),
      ],
    );
  }
}

/// Frosted white bottom-sheet look (white veil fading out towards the bottom).
const BoxDecoration frostedSheetDecoration = BoxDecoration(
  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
  gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      AppColors.sheetVeilTop,
      AppColors.sheetVeilMid,
      AppColors.sheetVeilBottom,
    ],
    stops: [0.0, 0.36, 0.72],
  ),
);

/// Same palette as [GradientBackground], arranged for a short header:
/// teal on top, blue on the left, purple in the bottom-right corner.
class GradientHeaderBackground extends StatelessWidget {
  const GradientHeaderBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.gradientBase),
        GradientBackground._blob(
          center: const Alignment(0.4, -1.2),
          radius: 1.0,
          color: AppColors.gradientTeal,
          stops: const [0.0, 0.2, 0.8],
        ),
        GradientBackground._blob(
          center: const Alignment(-1.05, -1.0),
          radius: 0.3,
          color: AppColors.gradientGlowTopLeft,
          stops: const [0.0, 0.1, 1.0],
        ),
        GradientBackground._blob(
          center: const Alignment(1.2, 0.95),
          radius: 0.75,
          color: AppColors.gradientPurple,
          stops: const [0.0, 0.15, 1.0],
        ),
      ],
    );
  }
}