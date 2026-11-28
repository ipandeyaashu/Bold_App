import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/gradient_background.dart';
import '../../providers/onboarding_provider.dart';

/// S01 — Splash and Onboarding
///
/// Same visual language as the login screen: teal/blue/purple/orange gradient
/// with a frosted white bottom sheet.
///
/// Per brief:
///  • BOLD logo and tagline; intro slides for market discovery,
///    strategy building and paper trading.
///  • Actions: Get started; I already have an account.
///  • Concise paper-trading and market-risk disclosure.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _IntroSlide {
  final IconData icon;
  final String title;
  final String description;
  const _IntroSlide(this.icon, this.title, this.description);
}

class _SplashScreenState extends ConsumerState<SplashScreen> {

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

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.gradientBase,
        body: Stack(
          children: [
            const Positioned.fill(child: GradientBackground()),
            Column(
              children: [
                // Brand area on the gradient
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(top: mq.padding.top),
                    child: Center(child: _buildBrandHeader()),
                  ),
                ),
                _buildSheet(mq),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// BOLD logo + name + tagline
  Widget _buildBrandHeader() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            width: 72,
            height: 72,
            // The asset has padding around the rounded tile; scale to crop it.
            child: Transform.scale(
              scale: 1.68,
              child: Image.asset(
                'assets/icon/app_logo.png',
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'BOLD',
          style: GoogleFonts.sora(
            fontSize: 34,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
            color: AppColors.lightText,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'INSTITUTIONAL EQUITIES & DERIVATIVES',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.5,
            color: AppColors.lightTextSoft,
          ),
        ),
      ],
    );
  }

  /// Frosted bottom sheet (same look as the login sheet)
  Widget _buildSheet(MediaQueryData mq) {
    return Container(
      width: double.infinity,
      decoration: frostedSheetDecoration,
      padding: EdgeInsets.fromLTRB(34, 30, 34, 28 + mq.padding.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: 176, child: _buildIntroSlides()),
          const SizedBox(height: 14),
          _buildPageDots(),
          const SizedBox(height: 22),
          _buildDisclosure(),
          const SizedBox(height: 20),
          _PillButton(
            text: 'Get Started',
            filled: true,
            onTap: () => Navigator.pushNamed(context, '/signup'),
          ),
          const SizedBox(height: 12),
          _PillButton(
            text: 'I already have an account',
            filled: false,
            onTap: () => Navigator.pushNamed(context, '/login'),
          ),
        ],
      ),
    );
  }

  /// Swipeable intro slides: market discovery, strategy building, paper trading
  Widget _buildIntroSlides() {
    return PageView.builder(
      controller: _pageController,
      itemCount: _slides.length,
      onPageChanged: (index) =>
          ref.read(onboardingPageProvider.notifier).setPage(index),
      itemBuilder: (context, index) {
        final slide = _slides[index];
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Icon(slide.icon, size: 26, color: AppColors.lightText),
            ),
            const SizedBox(height: 14),
            Text(
              slide.title,
              textAlign: TextAlign.center,
              style: GoogleFonts.sora(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
                color: AppColors.lightText,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              slide.description,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 15,
                height: 1.4,
                letterSpacing: 0.2,
                color: AppColors.lightTextSoft,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPageDots() {
    final currentPage = ref.watch(onboardingPageProvider);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_slides.length, (index) {
        final isActive = index == currentPage;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 20 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: isActive ? AppColors.lightText : AppColors.dotInactive,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }

  /// Concise paper-trading + market-risk disclosure
  Widget _buildDisclosure() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.disclosureFill,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.shield_outlined, size: 20, color: AppColors.lightWarning),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Paper trading only. Markets involve risk; simulated results do not guarantee real performance.',
              style: GoogleFonts.inter(
                fontSize: 12.5,
                height: 1.35,
                color: AppColors.lightTextSoft,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Pill button — dark when [filled], white when not
// -----------------------------------------------------------------------------

class _PillButton extends StatelessWidget {
  final String text;
  final bool filled;
  final VoidCallback onTap;

  const _PillButton({
    required this.text,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: Material(
        color: filled ? AppColors.buttonEnabled : AppColors.white,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: Text(
              text,
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: filled ? AppColors.white : AppColors.lightText,
              ),
            ),
          ),
        ),
      ),
    );
  }
}