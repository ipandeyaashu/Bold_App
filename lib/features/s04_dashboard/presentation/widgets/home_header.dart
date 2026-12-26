import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/gradient_background.dart';
import '../../../../model/home/home_data.dart';

/// Header of the Home tab: menu and bell, then a greeting for the time of day
/// and the user's name, on the curved gradient.
class HomeHeader extends StatelessWidget {
  /// null while the home data is loading or if it failed.
  final HomeUser? user;
  final VoidCallback onProfile;
  final VoidCallback onBell;

  const HomeHeader({
    super.key,
    required this.user,
    required this.onProfile,
    required this.onBell,
  });

  static const double _stripHeight = 28;

  static String _greeting(int hour) {
    if (hour >= 5 && hour < 12) return 'Good morning';
    if (hour >= 12 && hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final name = user?.fullName ?? '';

    return Stack(
      children: [
        const Positioned.fill(child: GradientHeaderBackground()),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 12, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Builder(
                          builder: (ctx) => _HeaderButton(
                            icon: Icons.menu_rounded,
                            tooltip: 'Menu',
                            onTap: () => Scaffold.maybeOf(ctx)?.openDrawer(),
                          ),
                        ),
                        const Spacer(),
                        _HeaderButton(
                          icon: Icons.notifications_none_rounded,
                          tooltip: 'Alerts',
                          onTap: onBell,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Semantics(
                      button: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onProfile,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _greeting(DateTime.now().hour),
                              style: AppTypography.bodyMedium
                                  .copyWith(color: AppColors.white),
                            ),
                            Text(
                              name.isEmpty ? 'Welcome' : name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.displayLarge.copyWith(
                                  fontSize: 24, color: AppColors.white),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Your research calls, all in one place.',
                      style: AppTypography.bodyMedium
                          .copyWith(color: AppColors.white),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: _stripHeight),
          ],
        ),
        // Curved surface sheet
        Positioned(
          left: 0,
          right: 0,
          bottom: -2, // overlaps the clipped edge so no gradient line shows
          height: _stripHeight + 2,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: context.palette.background,
              borderRadius:
              const BorderRadius.vertical(top: Radius.circular(28)),
            ),
          ),
        ),
      ],
    );
  }
}

/// Round frosted button on the gradient.
class _HeaderButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _HeaderButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      icon: Icon(icon, size: 24, color: AppColors.white),
      style: IconButton.styleFrom(
        backgroundColor: AppColors.white.withAlpha(46),
        minimumSize: const Size(44, 44),
      ),
    );
  }
}