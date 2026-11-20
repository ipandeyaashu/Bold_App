import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/bold_button.dart';

/// S01 — Splash and Onboarding
///
/// Per brief:
///  • BOLD logo and tagline; intro slides for market discovery,
///    strategy building and paper trading.
///  • Actions: Get started; I already have an account.
///  • Concise paper-trading and market-risk disclosure.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _IntroSlide {
  final IconData icon;
  final String title;
  final String description;
  const _IntroSlide(this.icon, this.title, this.description);
}

class _SplashScreenState extends State<SplashScreen> {
  static const List<_IntroSlide> _slides = [
    _IntroSlide(
      Icons.explore_outlined,
      'Market Discovery',
      'Track Indian equities and derivatives with live-style data and scanners.',
    ),
    _IntroSlide(
      Icons.account_tree_outlined,
      'Strategy Building',
      'Build, test and refine rule-based strategies before you act on them.',
    ),
    _IntroSlide(
      Icons.science_outlined,
      'Paper Trading',
      'Practice execution in a simulated environment with no real orders.',
    ),
  ];

  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.appBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              _buildBrandHeader(),
              Expanded(child: _buildIntroSlides()),
              _buildPageDots(),
              const SizedBox(height: 24),
              _buildDisclosure(),
              BoldButton(
                text: 'Get Started',
                onPressed: () => Navigator.pushNamed(context, '/login'),
              ),
              const SizedBox(height: 12),
              BoldButton(
                text: 'I already have an account',
                variant: BoldButtonVariant.secondary,
                onPressed: () => Navigator.pushNamed(context, '/login'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// BOLD logo + tagline
  Widget _buildBrandHeader() {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.primaryBullish.withValues(alpha: 0.4),
              width: 1.5,
            ),
          ),
          child: const Center(
            child: Text(
              'B',
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w900,
                color: AppColors.primaryBullish,
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text('BOLD', style: AppTypography.displayLarge),
        const SizedBox(height: 8),
        Text(
          'INSTITUTIONAL EQUITIES & DERIVATIVES',
          textAlign: TextAlign.center,
          style: AppTypography.labelSmall.copyWith(
            letterSpacing: 1.5,
            color: AppColors.primaryBullish,
          ),
        ),
      ],
    );
  }

  /// Swipeable intro slides: market discovery, strategy building, paper trading
  Widget _buildIntroSlides() {
    return PageView.builder(
      controller: _pageController,
      itemCount: _slides.length,
      onPageChanged: (index) => setState(() => _currentPage = index),
      itemBuilder: (context, index) {
        final slide = _slides[index];
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.elevatedSurface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(slide.icon, size: 28, color: AppColors.primaryBullish),
            ),
            const SizedBox(height: 16),
            Text(slide.title, style: AppTypography.titleLarge),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                slide.description,
                textAlign: TextAlign.center,
                style: AppTypography.bodyMedium
                    .copyWith(color: AppColors.secondaryText),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPageDots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_slides.length, (index) {
        final isActive = index == _currentPage;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 20 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: isActive ? AppColors.primaryBullish : AppColors.border,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }

  /// Concise paper-trading + market-risk disclosure
  Widget _buildDisclosure() {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.shield_outlined, size: 20, color: AppColors.warning),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Paper trading only. Markets involve risk; simulated results do not guarantee real performance.',
              style: AppTypography.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}