import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../model/watchlist/watchlist_models.dart';
import '../../providers/watchlist_provider.dart';
import '../widgets/watchlist_widgets.dart';
import 'watchlist_edit_screen.dart';
import 'watchlist_search_screen.dart';

void _openSearch(BuildContext context, String id) => Navigator.push(
  context,
  MaterialPageRoute(builder: (_) => WatchlistSearchScreen(watchlistId: id)),
);

/// Returns true when the watchlist was deleted.
Future<bool> _openEdit(BuildContext context, Watchlist list) async =>
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => WatchlistEditScreen(list: list)),
    ) ??
        false;

class WatchlistDetailScreen extends ConsumerWidget {
  const WatchlistDetailScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(watchlistDetailProvider(id)).value;
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        title: Text(list?.name ?? ''),
        actions: [
          IconButton(
            tooltip: 'Add stocks',
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () => _openSearch(context, id),
          ),
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: list == null
                ? null
                : () async {
              final deleted = await _openEdit(context, list);
              if (deleted && context.mounted) Navigator.pop(context);
            },
          ),
        ],
      ),
      body: WatchlistItemsView(id: id),
    );
  }
}

enum _Sort { custom, name, price, change }

class WatchlistItemsView extends ConsumerStatefulWidget {
  const WatchlistItemsView({
    super.key,
    required this.id,
    this.showActions = false,
  });

  final String id;

  /// Adds the + and edit buttons when shown inside a tab.
  final bool showActions;

  @override
  ConsumerState<WatchlistItemsView> createState() => _ItemsState();
}

class _ItemsState extends ConsumerState<WatchlistItemsView> {
  _Sort _sort = _Sort.custom;
  final _money = NumberFormat.currency(locale: 'en_IN', symbol: '₹');

  List<WatchInstrument> _sorted(List<WatchInstrument> items) {
    final out = [...items];
    switch (_sort) {
      case _Sort.custom:
        break;
      case _Sort.name:
        out.sort((a, b) => a.name.compareTo(b.name));
      case _Sort.price:
        out.sort((a, b) => (b.price ?? 0).compareTo(a.price ?? 0));
      case _Sort.change:
        out.sort((a, b) => (b.changePct ?? 0).compareTo(a.changePct ?? 0));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final provider = watchlistDetailProvider(widget.id);
    final palette = context.palette;
    return ref
        .watch(provider)
        .when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => WatchlistError(
        error: e,
        onRetry: () => ref.invalidate(watchlistsProvider),
      ),
      data: (list) => RefreshIndicator(
        onRefresh: () => ref.refresh(watchlistsProvider.future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Text(
                  '${list.items.length} '
                      '${list.items.length == 1 ? 'stock' : 'stocks'}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const Spacer(),
                if (widget.showActions) ...[
                  IconButton(
                    tooltip: 'Add stocks',
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: () => _openSearch(context, widget.id),
                  ),
                  IconButton(
                    tooltip: 'Edit',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _openEdit(context, list),
                  ),
                ],
              ],
            ),
            Row(
              children: [
                PopupMenuButton<_Sort>(
                  onSelected: (s) => setState(() => _sort = s),
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: _Sort.custom,
                      child: Text('My order'),
                    ),
                    PopupMenuItem(value: _Sort.name, child: Text('Name')),
                    PopupMenuItem(value: _Sort.price, child: Text('Price')),
                    PopupMenuItem(
                      value: _Sort.change,
                      child: Text('1D change'),
                    ),
                  ],
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Text('Sort'),
                        SizedBox(width: 6),
                        Icon(Icons.sort, size: 18),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                const Text('Mkt price / 1D'),
              ],
            ),
            if (list.items.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 48),
                child: Center(
                  child: TextButton.icon(
                    onPressed: () => _openSearch(context, widget.id),
                    icon: const Icon(Icons.add),
                    label: const Text('Add stocks'),
                  ),
                ),
              ),
            for (final item in _sorted(list.items)) ...[
              _row(item, palette),
              Divider(color: palette.divider, height: 1),
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(WatchInstrument i, AppPalette palette) {
    final change = i.change ?? 0;
    final color = change < 0 ? palette.bearishText : palette.bullishText;
    final sign = change > 0 ? '+' : '';
    return InkWell(
      onTap: () =>
          Navigator.pushNamed(context, '/chart', arguments: i),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Row(
          children: [
            Expanded(flex: 4, child: Text(i.name)),
            Expanded(
              flex: 3,
              child: SizedBox(
                height: 30,
                child: CustomPaint(painter: Sparkline(i.sparkline, color)),
              ),
            ),
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(i.price == null ? '—' : _money.format(i.price)),
                  if (i.change != null && i.changePct != null)
                    Text(
                      '$sign${change.toStringAsFixed(2)} '
                          '(${i.changePct!.abs().toStringAsFixed(2)}%)',
                      style: TextStyle(color: color, fontSize: 12),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}