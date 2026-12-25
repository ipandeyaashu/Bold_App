import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_system_ui.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/curved_header.dart';
import '../../../../model/watchlist/watchlist_models.dart';
import '../../../../repository/watchlist/watchlist_repository.dart';
import '../../providers/watchlist_provider.dart';
import '../widgets/watchlist_widgets.dart';
import 'watchlist_detail_screen.dart';
import 'watchlist_search_screen.dart';

/// S06 — tabs of pinned watchlists plus "All watchlists".
class WatchlistScreen extends ConsumerWidget {
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final lists = ref.watch(watchlistsProvider);
    final unpinned = ref.watch(unpinnedProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.styleFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        body: Column(
          children: [
            CurvedHeader(
              title: 'Watchlists',
              subtitle: 'Track your favourite instruments',
              showBell: false,
              onBack: () => Navigator.maybePop(context),
              actions: [
                CurvedHeaderAction(
                  icon: Icons.search,
                  tooltip: 'Search',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const WatchlistSearchScreen(),
                    ),
                  ),
                ),
              ],
            ),
            Expanded(
              child: lists.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => WatchlistError(
                  error: e,
                  onRetry: () => ref.invalidate(watchlistsProvider),
                ),
                data: (all) {
                  final pinned = all
                      .where((w) => !unpinned.contains(w.id))
                      .toList();
                  return DefaultTabController(
                    key: ValueKey(pinned.map((w) => w.id).join(',')),
                    length: pinned.length + 1,
                    initialIndex: pinned.length,
                    child: Column(
                      children: [
                        TabBar(
                          isScrollable: true,
                          tabAlignment: TabAlignment.start,
                          labelColor: palette.textPrimary,
                          unselectedLabelColor: palette.textSecondary,
                          indicatorColor: palette.bullishText,
                          tabs: [
                            for (final w in pinned) Tab(text: w.name),
                            const Tab(text: 'All watchlists'),
                          ],
                        ),
                        Expanded(
                          child: TabBarView(
                            children: [
                              for (final w in pinned)
                                WatchlistItemsView(id: w.id, showActions: true),
                              _AllWatchlists(all),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AllWatchlists extends ConsumerWidget {
  const _AllWatchlists(this.lists);

  final List<Watchlist> lists;

  void _create(BuildContext context, WidgetRef ref) {
    final repo = ref.read(watchlistRepositoryProvider);
    final container = ProviderScope.containerOf(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.palette.surface,
      builder: (_) => CreateWatchlistSheet(
        onCreate: (name) async {
          await repo.create(name);
          container.invalidate(watchlistsProvider);
        },
      ),
    );
  }

  void _pin(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.palette.surface,
      builder: (_) => Consumer(
        builder: (context, ref, _) {
          final unpinned = ref.watch(unpinnedProvider);
          return ListView(
            shrinkWrap: true,
            children: [
              for (final w in lists)
                CheckboxListTile(
                  title: Text(w.name),
                  value: !unpinned.contains(w.id),
                  onChanged: (_) =>
                      ref.read(unpinnedProvider.notifier).toggle(w.id),
                ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final unpinned = ref.watch(unpinnedProvider);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(watchlistsProvider.future),
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 12),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text(
                  '${lists.length} '
                      '${lists.length == 1 ? 'Watchlist' : 'Watchlists'}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                OutlinedButton.icon(
                  onPressed: lists.isEmpty ? null : () => _pin(context),
                  icon: const Icon(Icons.push_pin_outlined, size: 16),
                  label: const Text('Pin'),
                ),
              ],
            ),
          ),
          for (final w in lists)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: Badge(
                alignment: Alignment.bottomRight,
                isLabelVisible: !unpinned.contains(w.id),
                backgroundColor: Colors.transparent,
                label: Icon(
                  Icons.push_pin,
                  size: 14,
                  color: palette.bullishText,
                ),
                child: CircleAvatar(
                  radius: 26,
                  backgroundColor: palette.elevatedSurface,
                  child: Text(
                    w.initials,
                    style: TextStyle(color: palette.textPrimary),
                  ),
                ),
              ),
              title: Text(w.name),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => WatchlistDetailScreen(id: w.id),
                ),
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: palette.bullishText),
              onPressed: () => _create(context, ref),
              icon: const Icon(Icons.add),
              label: const Text('Add watchlist'),
            ),
          ),
        ],
      ),
    );
  }
}