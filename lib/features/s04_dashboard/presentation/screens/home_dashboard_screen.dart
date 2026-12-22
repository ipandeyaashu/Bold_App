import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_system_ui.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/app_drawer.dart';
import '../../../../core/widgets/curved_header.dart';
import '../../../../model/home/home_data.dart';
import '../../../../navigation/main_tab_provider.dart';
import '../../../s09_research/providers/research_provider.dart';
import '../../providers/home_provider.dart';
import '../widgets/home_call_cards.dart';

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
            // Same header as the other tabs.
            const CurvedHeader(
              title: 'Home',
              subtitle: 'Live and closed research calls',
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _reload,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    if (data != null)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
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
          ],
        ),
      ),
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
      _SegmentSwitcher(
        data: data,
        selected: segment,
        onSelected: (s) => setState(() => _picked = s),
      ),
      if (displayedCallCount < info.total) ...[
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Showing $displayedCallCount of ${info.total} calls',
            style: AppTypography.bodySmall
                .copyWith(color: palette.textSecondary),
          ),
        ),
      ],
      const SizedBox(height: 24),
      const _SectionTitle('Live calls'),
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
      if (data.watchlists.isNotEmpty) ...[
        const SizedBox(height: 28),
        const _SectionTitle('Your watchlists'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final name in data.watchlists)
              ActionChip(
                avatar: Icon(Icons.visibility_outlined,
                    size: 16, color: palette.textSecondary),
                label: Text(name),
                backgroundColor: palette.surface,
                side: BorderSide(color: palette.border),
                shape: const StadiumBorder(),
                onPressed: () => _push('/watchlist'),
              ),
          ],
        ),
      ],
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

/// Equity / F&O / Commodity, each showing its call count and plan state.
class _SegmentSwitcher extends StatelessWidget {
  final HomeData data;
  final HomeSegment selected;
  final ValueChanged<HomeSegment> onSelected;

  const _SegmentSwitcher({
    required this.data,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final s in HomeSegment.values) ...[
            if (s != HomeSegment.values.first) const SizedBox(width: 8),
            Expanded(child: _tile(context, s)),
          ],
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, HomeSegment s) {
    final palette = context.palette;
    final info = data.segment(s);
    final active = s == selected;
    final tone =
    info.subscribed ? palette.bullishText : palette.textSecondary;

    return Semantics(
      selected: active,
      button: true,
      child: Material(
        color: active ? palette.elevatedSurface : palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: active ? palette.textPrimary : palette.border,
            width: active ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => onSelected(s),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySmall
                        .copyWith(color: palette.textSecondary)),
                const SizedBox(height: 4),
                Text('${info.total}',
                    style: AppTypography.displayLarge.copyWith(
                        fontSize: 24, color: palette.textPrimary)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      info.subscribed
                          ? Icons.check_circle_rounded
                          : Icons.lock_outline_rounded,
                      size: 13,
                      color: tone,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        info.subscribed ? 'Active' : 'Locked',
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelSmall.copyWith(color: tone),
                      ),
                    ),
                  ],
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