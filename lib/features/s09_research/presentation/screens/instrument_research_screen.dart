import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_system_ui.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/app_drawer.dart';
import '../../../../core/widgets/exited_call_card.dart';
import '../../../../core/widgets/gradient_background.dart';
import '../../../../core/widgets/gradient_card.dart';
import '../../../../model/research/research_call.dart';
import '../../providers/research_provider.dart';
import '../widgets/research_category_list.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_text.dart';

/// S09 — Research: category cards first, then the selected category's calls.
///
/// State (Riverpod, see providers/research_provider.dart):
///  • selectedCategoryProvider – null (cards) / Equity / F&O / Commodities
///  • selectedSegmentProvider  – Options / Futures tab
///  • exitedCallsProvider      – exited calls (API) for the category + tab
///  • liveCallsProvider        – live calls (API); locked → Subscribe card
///  • expandedCallsProvider    – which exited-call cards are expanded
class InstrumentResearchScreen extends ConsumerWidget {
  const InstrumentResearchScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final category = ref.watch(selectedCategoryProvider);
    final segment = ref.watch(selectedSegmentProvider);
    final topInset = MediaQuery.of(context).padding.top;
    void close() => ref.read(selectedCategoryProvider.notifier).close();

    // F&O is titled by its active tab ("Options" / "Futures").
    final title = category == ResearchCategory.fno
        ? segment.label
        : category?.label ?? 'Research';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.styleFor(context),
      child: Scaffold(
        backgroundColor: context.palette.background,
        drawer: const AppDrawer(),
        body: category == null
            ? const ResearchCategoryList()
            : Builder(
          // Android back returns to the cards instead of leaving.
          builder: (ctx) => PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (didPop) return;
              final scaffold = Scaffold.of(ctx);
              if (scaffold.isDrawerOpen) {
                scaffold.closeDrawer();
              } else {
                close();
              }
            },
            child: CustomScrollView(
              key: ValueKey(category),
              slivers: [
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _HeaderDelegate(
                    topInset: topInset,
                    title: title,
                    tagline: category.tagline,
                    onBack: close,
                    onInfo: () => _showInfo(context, title),
                    onBell: () =>
                        Navigator.pushNamed(context, '/alerts'),
                  ),
                ),
                SliverToBoxAdapter(
                  child: _ResearchBody(title: title, category: category),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showInfo(BuildContext context, String title) {
    final palette = context.palette;
    showModalBottomSheet(
      context: context,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            context.reusableText(
              text: title,
              role: AppTextRole.heading,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
            ),
            const SizedBox(height: 10),
            context.reusableText(
              text: 'Recommendations in the $title segment are high risk and meant '
                  'for experienced traders. Past performance does not guarantee '
                  'future results.',
              role: AppTextRole.body,
              fontWeight: FontWeight.w400,
              fontSize: 14,
              height: 1.4,
              color: palette.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Scrollable content under the header
// -----------------------------------------------------------------------------

class _ResearchBody extends ConsumerWidget {
  final String title;
  final ResearchCategory category;
  const _ResearchBody({required this.title, required this.category});

  static const _tabsPadding = EdgeInsets.symmetric(horizontal: 17);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // While another tab / category is loading, the old answer is not shown.
    final liveAsync = ref.watch(liveCallsProvider);
    final live = liveAsync.isLoading ? null : liveAsync.value;
    final locked = live?.locked ?? false;
    // Non-null only for a subscribed user.
    final liveCalls = (live == null || live.locked) ? null : live.calls;
    final subscribed = liveCalls != null;
    final hasTabs = category.segments.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Not subscribed: lock card + subscribe button.
        if (locked) ...[
          // Both the card and the button open the plans screen. Once the user
          // subscribes, liveCallsProvider reloads and the live calls replace
          // this block.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _LockedRecommendationCard(
              segment: title,
              onTap: () => _openPlans(context, category),
            ),
          ),
          const SizedBox(height: 25),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _SubscribeButton(onTap: () => _openPlans(context, category)),
          ),
          const SizedBox(height: 46),
        ],

        // Subscribed: tabs first, then the live calls.
        if (subscribed) ...[
          if (hasTabs) ...[
            const SizedBox(height: 16),
            const Padding(padding: _tabsPadding, child: _OptionsFuturesTabs()),
          ],
          const SizedBox(height: 24),
          const _SectionTitle('Live Calls'),
          const SizedBox(height: 16),
          _CallList(
            calls: liveCalls,
            emptyText: 'No live calls right now.',
            emptyHint: 'New recommendations will show up here as soon as '
                'they are published.',
            emptyIcon: Icons.show_chart_rounded,
          ),
          const SizedBox(height: 32),
        ],

        const _SectionTitle('Exited Calls'),
        if (!subscribed && hasTabs) ...[
          const SizedBox(height: 16),
          const Padding(padding: _tabsPadding, child: _OptionsFuturesTabs()),
        ],
        const SizedBox(height: 20),
        ref.watch(exitedCallsProvider).when(
          data: (calls) => _CallList(
            calls: calls,
            emptyText: 'No exited calls yet.',
            emptyHint: 'Calls that have been closed will show up here.',
            emptyIcon: Icons.history_rounded,
          ),
          loading: () => const _Loading(),
          error: (e, _) => _ErrorView(
            message: e.toString(),
            onRetry: () => ref.invalidate(exitedCallsProvider),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.5),
      child: context.reusableText(
        text: text,
        role: AppTextRole.heading,
        fontSize: 19,
        fontWeight: FontWeight.w700,
        color: context.palette.textPrimary,
      ),
    );
  }
}

/// Expandable call cards (live or exited), or an empty-state card
/// ([emptyText] + [emptyHint]) when there are none.
class _CallList extends ConsumerWidget {
  final List<ResearchCall> calls;
  final String emptyText;
  final String? emptyHint;
  final IconData emptyIcon;
  const _CallList({
    required this.calls,
    required this.emptyText,
    this.emptyHint,
    this.emptyIcon = Icons.inbox_outlined,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (calls.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 17),
        child: _EmptyCard(icon: emptyIcon, title: emptyText, hint: emptyHint),
      );
    }
    final expanded = ref.watch(expandedCallsProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 17),
      child: Column(
        children: [
          for (int i = 0; i < calls.length; i++) ...[
            if (i > 0) const SizedBox(height: 17.5),
            ExitedCallCard(
              key: ValueKey(calls[i].id),
              call: calls[i],
              expanded: expanded.contains(calls[i].id),
              onToggle: () =>
                  ref.read(expandedCallsProvider.notifier).toggle(calls[i].id),
            ),
          ],
        ],
      ),
    );
  }
}

/// Empty state shown as a card (same look as the call cards) instead of
/// plain text.
class _EmptyCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? hint;
  const _EmptyCard({required this.icon, required this.title, this.hint});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border, width: 1.2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: palette.textPrimary.withValues(alpha: 0.08),
            ),
            child: Icon(icon, size: 22, color: palette.textSecondary),
          ),
          const SizedBox(height: 12),
          context.reusableText(
            text: title,
            role: AppTextRole.body,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: palette.textPrimary,
            textAlign: TextAlign.center,
          ),
          if (hint != null) ...[
            const SizedBox(height: 4),
            context.reusableText(
              text: hint!,
              role: AppTextRole.body,
              fontSize: 13,
              fontWeight: FontWeight.w400,
              height: 1.4,
              color: palette.textSecondary,
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 32),
    child: Center(child: CircularProgressIndicator()),
  );
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.5, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          context.reusableText(
            text: message,
            role: AppTextRole.body,
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: context.palette.textSecondary,
          ),
          const SizedBox(height: 8),
          TextButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Collapsing header: gradient + title, with a pinned rounded white sheet
// -----------------------------------------------------------------------------

class _HeaderDelegate extends SliverPersistentHeaderDelegate {
  static const double _stripHeight = 28;
  static const double _expandedHeight = 254;

  final double topInset;
  final String title;
  final String tagline;
  final VoidCallback onBack;
  final VoidCallback onInfo;
  final VoidCallback onBell;

  _HeaderDelegate({
    required this.tagline,
    required this.onBack,
    required this.topInset,
    required this.title,
    required this.onInfo,
    required this.onBell,
  });

  @override
  double get maxExtent => _expandedHeight;

  @override
  double get minExtent => topInset + _stripHeight;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    final range = maxExtent - minExtent;
    final t = range <= 0 ? 1.0 : (shrinkOffset / range).clamp(0.0, 1.0);
    final opacity = (1 - t * 1.8).clamp(0.0, 1.0);

    Widget moving({required double top, double? left, double? right, required Widget child}) {
      return Positioned(
        top: top - shrinkOffset,
        left: left,
        right: right,
        child: Opacity(opacity: opacity, child: child),
      );
    }

    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        const Positioned.fill(child: GradientHeaderBackground()),

        // Back to the category cards
        moving(
          top: 46,
          left: 8,
          child: IconButton(
            onPressed: onBack,
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 20,
              color: AppColors.white,
            ),
          ),
        ),

        // Bell
        moving(
          top: 51,
          right: 16,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onBell,
            child: const Icon(
              Icons.notifications_none_rounded,
              size: 28,
              color: AppColors.white,
            ),
          ),
        ),

        // Title + info
        moving(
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
          ),
        ),

        // Tagline
        moving(
          top: 159,
          left: 20.5,
          child: context.reusableText(
            text: tagline,
            role: AppTextRole.body,
            fontWeight: FontWeight.w400,
            fontSize: 15,
            letterSpacing: 0.4,
            color: AppColors.white,
          ),
        ),

        // Pinned surface sheet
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
    );
  }

  @override
  bool shouldRebuild(covariant _HeaderDelegate old) =>
      old.topInset != topInset ||
          old.title != title ||
          old.tagline != tagline ||
          old.onBack != onBack ||
          old.onInfo != onInfo ||
          old.onBell != onBell;
}

// -----------------------------------------------------------------------------
// Locked recommendation card + subscribe button
// -----------------------------------------------------------------------------

/// Opens the plans screen for [category] only (Equity / F&O / Commodities).
void _openPlans(BuildContext context, ResearchCategory category) =>
    Navigator.pushNamed(context, '/subscription',
        arguments: category.planSegment);

class _LockedRecommendationCard extends StatelessWidget {
  final String segment;
  final VoidCallback onTap;
  const _LockedRecommendationCard({required this.segment, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: _card(context),
    );
  }

  Widget _card(BuildContext context) {
    return GradientBorderCard(
      borderWidth: 8,
      outerRadius: 26,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(19, 26, 19, 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 25,
              height: 25,
              decoration: const BoxDecoration(
                color: AppColors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_outline_rounded,
                size: 14,
                color: AppColors.cardDark,
              ),
            ),
            const SizedBox(height: 9),
            context.reusableText(
              text: 'Recommendations in $segment Segment',
              role: AppTextRole.heading,
              fontSize: 15,
              fontWeight: FontWeight.w500,
              height: 1.2,
              color: AppColors.white,
            ),
            const SizedBox(height: 10),
            context.reusableText(
              text: 'High Risk, High Reward',
              role: AppTextRole.body,
              fontWeight: FontWeight.w400,
              fontSize: 12,
              letterSpacing: 0.3,
              color: AppColors.white,
            ),
          ],
        ),
      ),
    );
  }
}

class _SubscribeButton extends StatelessWidget {
  final VoidCallback onTap;
  const _SubscribeButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 37.5,
      padding: const EdgeInsets.all(4),
      decoration: const BoxDecoration(
        color: AppColors.subscribeRing,
        borderRadius: BorderRadius.all(Radius.circular(40)),
      ),
      child: Material(
        color: AppColors.cardDark,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: context.reusableText(
              text: 'Subscribe to unlock',
              role: AppTextRole.heading,
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: AppColors.white,
            ),
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Options / Futures tabs (inline, under the "Exited Calls" heading)
// -----------------------------------------------------------------------------

class _OptionsFuturesTabs extends ConsumerWidget {
  const _OptionsFuturesTabs();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final segment = ref.watch(selectedSegmentProvider);
    final notifier = ref.read(selectedSegmentProvider.notifier);
    final isOptions = segment == ResearchSegment.options;

    return Container(
      height: 48,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.tabBarBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: _tab(
              icon: Icons.tune_rounded,
              label: ResearchSegment.options.label,
              selected: isOptions,
              onTap: () => notifier.select(ResearchSegment.options),
            ),
          ),
          Container(width: 1, height: 30, color: AppColors.tabBarDivider),
          Expanded(
            child: _tab(
              icon: Icons.candlestick_chart_outlined,
              label: ResearchSegment.futures.label,
              selected: !isOptions,
              onTap: () => notifier.select(ResearchSegment.futures),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tab({
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final color = selected ? AppColors.white : AppColors.tabInactive;
    return InkWell(
      onTap: onTap,
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 10),
            Text(
              label,
              style: appTs(
                role: AppTextRole.heading,
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}