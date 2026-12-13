import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/theme_palette.dart';
import 'gradient_background.dart';
import '../theme/app_typography.dart';
import '../theme/app_text.dart';

/// One icon button for the right side of [CurvedHeader] (e.g. search, add).
class CurvedHeaderAction {
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  const CurvedHeaderAction({
    required this.icon,
    required this.onTap,
    this.tooltip,
  });
}

class CurvedHeader extends StatelessWidget {
  static const double height = 254;
  static const double _stripHeight = 28;

  final String title;
  final String? subtitle;
  final VoidCallback? onInfo; // shows the "i" badge when not null
  final VoidCallback? onBell;

  /// When set, a back arrow replaces the menu icon (for pushed screens that
  /// have no drawer, e.g. Notifications & Alerts).
  final VoidCallback? onBack;

  /// Set to false to hide the bell (e.g. on the alerts screen itself).
  final bool showBell;

  /// Icons for the right side, in the bell's place (e.g. search + add on
  /// Watchlists). When not empty they replace the bell.
  final List<CurvedHeaderAction> actions;

  const CurvedHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.onInfo,
    this.onBell,
    this.onBack,
    this.showBell = true,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          const Positioned.fill(child: GradientHeaderBackground()),

          // Back arrow (pushed screens) or menu (opens the drawer)
          Positioned(
            top: 52,
            left: 12,
            child: onBack != null
                ? GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onBack,
              child: const Padding(
                padding: EdgeInsets.all(10),
                child: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 20,
                  color: AppColors.white,
                ),
              ),
            )
                : Builder(
              builder: (ctx) => GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Scaffold.maybeOf(ctx)?.openDrawer(),
                child: const Padding(
                  padding: EdgeInsets.all(10),
                  child: _MenuIcon(),
                ),
              ),
            ),
          ),

          // Custom right-side icons (search, add …)
          if (actions.isNotEmpty)
            Positioned(
              top: 46,
              right: 10,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final a in actions)
                    Tooltip(
                      message: a.tooltip ?? '',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: a.onTap,
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(a.icon, size: 26, color: AppColors.white),
                        ),
                      ),
                    ),
                ],
              ),
            ),

          // Bell
          if (showBell && actions.isEmpty)
            Positioned(
              top: 51,
              right: 16,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onBell ?? () => Navigator.pushNamed(context, '/alerts'),
                child: const Icon(
                  Icons.notifications_none_rounded,
                  size: 28,
                  color: AppColors.white,
                ),
              ),
            ),

          // Title (+ info badge)
          Positioned(
            top: 116,
            left: 20.5,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                context.reusableText(
                  text: title,
                  role: AppTextRole.heading,
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  color: AppColors.white,
                ),
                if (onInfo != null) ...[
                  const SizedBox(width: 12),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onInfo,
                    child: Container(
                      width: 19,
                      height: 19,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AppColors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Text('i', style: AppTypography.infoBadge),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Tagline
          if (subtitle != null)
            Positioned(
              top: 159,
              left: 20.5,
              child: context.reusableText(
                text: subtitle!,
                role: AppTextRole.body,
                fontWeight: FontWeight.w400,
                fontSize: 15,
                letterSpacing: 0.4,
                color: AppColors.white,
              ),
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
                const BorderRadius.vertical(top: Radius.circular(24)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Three-line menu icon (two long lines, one short).
class _MenuIcon extends StatelessWidget {
  const _MenuIcon();

  @override
  Widget build(BuildContext context) {
    Widget bar(double w) => Container(
      width: w,
      height: 2,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(1),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        bar(17),
        const SizedBox(height: 6.5),
        bar(17),
        const SizedBox(height: 6.5),
        bar(11),
      ],
    );
  }
}