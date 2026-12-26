import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_system_ui.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/app_drawer.dart';
import '../../../../model/home/home_data.dart';
import '../../../../navigation/main_tab_provider.dart';
import '../../../s06_watchlist/presentation/screens/watchlist_screen.dart';
import '../../../s06_watchlist/providers/watchlist_provider.dart';
import '../../../s09_research/providers/research_provider.dart';
import '../../providers/home_provider.dart';
import '../widgets/home_call_cards.dart';
import '../widgets/home_header.dart';
import '../../../../core/theme/app_colors.dart';

/// S04 — Home tab, driven by GET /api/v1/home.
class HomeDashboardScreen extends ConsumerStatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  ConsumerState<HomeDashboardScreen> createState() =>
      _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends ConsumerState<HomeDashboardScreen> {
  /// null until the user picks one; see [_current].
  HomeSegment? _picked;

  /// True while the Watchlist tab is open.
  bool _showWatchlist = false;

  /// The picked segment, else the first one the user subscribes to.
  HomeSegment _current(HomeData data) =>
      _picked ??
          HomeSegment.values.firstWhere(
                (s) => data.segment(s).subscribed,
            orElse: () => HomeSegment.equity,
          );

  Future<void> _reload() async {
    try {
      final refreshedHome = ref.refresh(homeProvider.future);
      await refreshedHome;
    } catch (_) {
      // The error is already in the provider state and shown on screen.
    }
  }

  Future<void> _push(String route, {Object? arguments}) async {
    await Navigator.pushNamed(context, route, arguments: arguments);
    if (mounted && (route == '/profile' || route == '/subscription')) {
      ref.invalidate(homeProvider);
    }
  }

  void _openResearch(HomeSegment segment) {
    final category = switch (segment) {
      HomeSegment.equity => ResearchCategory.equity,
      HomeSegment.fo => ResearchCategory.fno,
      HomeSegment.commodity => ResearchCategory.commodities,
    };
    ref.read(selectedCategoryProvider.notifier).open(category);
    ref.read(mainTabProvider.notifier).select(MainTabNotifier.research);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final home = ref.watch(homeProvider);
    // Kept while reloading, and if a reload fails.
    final data = home.value;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.styleFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        drawer: const AppDrawer(),
        body: Column(
          children: [
            HomeHeader(
              user: data?.user,
              onProfile: () => _push('/profile'),
              onBell: () => _push('/alerts'),
            ),
            Expanded(
              // The header already covers the status bar.
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: _showWatchlist && data != null
                    ? _watchlistTab(data)
                    : RefreshIndicator(
                  onRefresh: _reload,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      if (data != null)
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                          sliver: SliverList.list(
                            children: _content(data, failed: home.hasError),
                          ),
                        )
                      else
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: home.isLoading
                              ? const Center(child: CircularProgressIndicator())
                              : _LoadError(
                            message: '${home.error}',
                            onRetry: () => ref.invalidate(homeProvider),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _switcher(HomeData data) => _SegmentSwitcher(
    data: data,
    selected: _showWatchlist ? null : _current(data),
    watchlistCount: ref.watch(watchlistsProvider).value?.length,
    onSelected: (s) => setState(() {
      _picked = s;
      _showWatchlist = false;
    }),
    onWatchlist: () => setState(() => _showWatchlist = true),
  );

  /// The segment bar, then the same content as the Watchlists screen.
  Widget _watchlistTab(HomeData data) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _switcher(data),
        ),
        const SizedBox(height: 8),
        const Expanded(child: WatchlistBody()),
      ],
    );
  }

  List<Widget> _content(HomeData data, {required bool failed}) {
    final palette = context.palette;
    final segment = _current(data);
    final info = data.segment(segment);
    final live = info.liveCalls;
    final exited = info.exitedCalls;
    final displayedCallCount = live.length + exited.length;

    return [
      if (failed) ...[
        Text(
          'Could not refresh. Showing the last loaded data.',
          style: AppTypography.bodySmall.copyWith(color: palette.warningText),
        ),
        const SizedBox(height: 12),
      ],
      _switcher(data),
      const SizedBox(height: 24),
      Row(
        children: [
          const Expanded(child: _SectionTitle('Live calls')),
          if (displayedCallCount < info.total)
            Text(
              'Showing $displayedCallCount of ${info.total}',
              style: AppTypography.bodySmall
                  .copyWith(color: palette.textSecondary),
            ),
        ],
      ),
      const SizedBox(height: 12),
      if (!info.subscribed)
        _LockedPanel(
          segment: segment,
          onTap: () => _push('/subscription', arguments: segment.planCode),
        )
      else if (live.isEmpty)
        const _EmptyPanel('No live calls right now. Pull down to refresh.')
      else
        for (final call in live)
          Padding(
            key: ValueKey(call.id),
            padding: const EdgeInsets.only(bottom: 12),
            child: LiveCallTile(call: call),
          ),
      const SizedBox(height: 20),
      const _SectionTitle('Recently closed'),
      const SizedBox(height: 12),
      if (exited.isEmpty)
        const _EmptyPanel('No closed calls to show yet.')
      else
        ClosedCallList(key: ValueKey(segment), calls: exited),
      const SizedBox(height: 12),
      OutlinedButton(
        onPressed: () => _openResearch(segment),
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.textPrimary,
          side: BorderSide(color: palette.border),
          minimumSize: const Size.fromHeight(48),
          shape: const StadiumBorder(),
        ),
        child: Text(info.total > 0
            ? 'See all ${info.total} ${segment.label} calls'
            : 'Open ${segment.label} research'),
      ),
      const SizedBox(height: 24),
      Text(
        'Markets involve risk. Prices shown may be delayed.',
        textAlign: TextAlign.center,
        style: AppTypography.bodySmall.copyWith(color: palette.textSecondary),
      ),
    ];
  }
}

// ── Segment switcher ────────────────────────────────────────────────────────

/// Equity / F&O / Commodity / Watchlist as one segmented bar with counts; a
/// lock marks the segments the user has no plan for.
class _SegmentSwitcher extends StatelessWidget {
  final HomeData data;
  /// null while the Watchlist tab is selected.
  final HomeSegment? selected;

  /// null until the watchlists are loaded.
  final int? watchlistCount;
  final ValueChanged<HomeSegment> onSelected;
  final VoidCallback onWatchlist;

  const _SegmentSwitcher({
    required this.data,
    required this.selected,
    required this.watchlistCount,
    required this.onSelected,
    required this.onWatchlist,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.elevatedSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final s in HomeSegment.values)
              Expanded(
                child: _tab(
                  context,
                  label: s.label,
                  count: data.segment(s).total,
                  locked: !data.segment(s).subscribed,
                  active: s == selected,
                  onTap: () => onSelected(s),
                ),
              ),
            Expanded(
              child: _tab(
                context,
                label: 'Watchlist',
                count: watchlistCount,
                active: selected == null,
                onTap: onWatchlist,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tab(
      BuildContext context, {
        required String label,
        required int? count,
        required bool active,
        required VoidCallback onTap,
        bool locked = false,
      }) {
    final palette = context.palette;
    final tone = active ? palette.background : palette.textSecondary;

    return Semantics(
      selected: active,
      button: true,
      hint: locked ? 'Locked' : null,
      child: Material(
        color: active ? palette.textPrimary : AppColors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
            child: Column(
              children: [
                Text('${count ?? '-'}',
                    style: AppTypography.displayLarge.copyWith(
                        fontSize: 20,
                        color: active
                            ? palette.background
                            : palette.textPrimary)),
                const SizedBox(height: 2),
                // Shrinks rather than cuts the name on narrow phones.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    children: [
                      if (locked) ...[
                        Icon(Icons.lock_outline_rounded,
                            size: 12, color: tone),
                        const SizedBox(width: 3),
                      ],
                      Text(label,
                          style:
                          AppTypography.bodySmall.copyWith(color: tone)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Small pieces ────────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppTypography.titleMedium.copyWith(
        fontSize: 18, color: context.palette.textPrimary),
  );
}

class _LockedPanel extends StatelessWidget {
  final HomeSegment segment;
  final VoidCallback onTap;
  const _LockedPanel({required this.segment, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        children: [
          Icon(Icons.lock_outline_rounded,
              size: 28, color: palette.textSecondary),
          const SizedBox(height: 10),
          Text(
            'Live ${segment.label} calls need a plan.',
            textAlign: TextAlign.center,
            style: AppTypography.bodyMedium
                .copyWith(color: palette.textPrimary),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: onTap,
            style: FilledButton.styleFrom(
              backgroundColor: palette.textPrimary,
              foregroundColor: palette.background,
              shape: const StadiumBorder(),
            ),
            child: const Text('View plans'),
          ),
        ],
      ),
    );
  }
}

class _EmptyPanel extends StatelessWidget {
  final String text;
  const _EmptyPanel(this.text);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: AppTypography.bodyMedium.copyWith(color: palette.textSecondary),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _LoadError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.cloud_off_rounded,
              size: 36, color: palette.textSecondary),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.bodyMedium
                .copyWith(color: palette.textPrimary),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: onRetry,
            style: OutlinedButton.styleFrom(
                foregroundColor: palette.textPrimary),
            child: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}