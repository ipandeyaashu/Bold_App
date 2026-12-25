import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/providers/shared_prefs_provider.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/top_snackbar.dart';
import '../../../../model/research/research_call.dart';
import '../../../../model/watchlist/watchlist_models.dart';
import '../../../../repository/research/research_repository.dart';
import '../../../../repository/watchlist/watchlist_repository.dart';
import '../../providers/watchlist_provider.dart';
import '../widgets/watchlist_widgets.dart';

const _recentKey = 'wl_recent_search';

/// Stocks from the equity research calls. There is no user search API yet,
/// so only stocks that have a call can be found here.
final _stocksProvider = FutureProvider.autoDispose<List<WatchInstrument>>((
    ref,
    ) async {
  final repo = ref.watch(researchRepositoryProvider);
  final stocks = <String, WatchInstrument>{};
  for (final status in CallStatus.values) {
    final calls = await repo.fetchCalls(
      endpoint: ApiEndpoints.instrumentsEquity,
      status: status,
    );
    for (final call in calls) {
      for (final leg in call.legs) {
        if (leg.instrumentId.isEmpty || call.symbol.isEmpty) continue;
        stocks.putIfAbsent(
          leg.instrumentId,
              () => WatchInstrument(
            instrumentId: leg.instrumentId,
            symbol: call.symbol,
            name: call.symbol,
          ),
        );
      }
    }
  }
  return stocks.values.toList();
}, retry: (_, __) => null);

/// Search instruments and bookmark them. Without [watchlistId] the user is
/// asked which watchlist to add to.
class WatchlistSearchScreen extends ConsumerStatefulWidget {
  const WatchlistSearchScreen({super.key, this.watchlistId});

  final String? watchlistId;

  @override
  ConsumerState<WatchlistSearchScreen> createState() => _SearchState();
}

class _SearchState extends ConsumerState<WatchlistSearchScreen> {
  List<WatchInstrument> _recent = [];
  String _query = '';
  final _pending = <String>{};

  @override
  void initState() {
    super.initState();
    final saved =
        ref.read(sharedPreferencesProvider).getStringList(_recentKey) ?? [];
    _recent = [
      for (final s in saved)
        WatchInstrument.fromJson(jsonDecode(s) as Map<String, dynamic>),
    ];
  }

  void _onChanged(String text) =>
      setState(() => _query = text.trim().toLowerCase());

  void _remember(WatchInstrument item) {
    _recent = [
      item,
      ..._recent.where((r) => r.instrumentId != item.instrumentId),
    ].take(4).toList();
    ref.read(sharedPreferencesProvider).setStringList(_recentKey, [
      for (final r in _recent) jsonEncode(r.toJson()),
    ]);
  }

  Future<String?> _pickWatchlist() async {
    List<Watchlist> lists = [];
    final ok = await runWatchlistAction(context, () async {
      lists = await ref.read(watchlistRepositoryProvider).fetchAll();
    });
    if (!ok || !mounted) return null;
    if (lists.isEmpty) {
      TopSnackBar.show(context, 'Create a watchlist first.', isError: true);
      return null;
    }
    return showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.palette.surface,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        children: [
          for (final w in lists)
            ListTile(
              title: Text(w.name),
              onTap: () => Navigator.pop(ctx, w.id),
            ),
        ],
      ),
    );
  }

  Future<void> _toggle(WatchInstrument item, bool saved) async {
    final id = widget.watchlistId ?? await _pickWatchlist();
    if (id == null || !mounted) return;
    setState(() => _pending.add(item.instrumentId));
    final repo = ref.read(watchlistRepositoryProvider);
    final ok = await runWatchlistAction(
      context,
          () => saved
          ? repo.removeItem(id, item.instrumentId)
          : repo.addItem(id, item.instrumentId),
    );
    if (!mounted) return;
    if (ok) {
      _remember(item);
      ref.invalidate(watchlistDetailProvider(id));
      ref.invalidate(watchlistsProvider);
      if (widget.watchlistId == null) {
        TopSnackBar.show(context, '${item.symbol} added.');
      }
    }
    setState(() => _pending.remove(item.instrumentId));
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final id = widget.watchlistId;
    final current = id == null
        ? null
        : ref.watch(watchlistDetailProvider(id)).value;
    final stocks = ref.watch(_stocksProvider);
    final all = stocks.value ?? const <WatchInstrument>[];
    final recentIds = {for (final r in _recent) r.instrumentId};
    final shown = _query.isEmpty
        ? [..._recent, ...all.where((s) => !recentIds.contains(s.instrumentId))]
        : all.where((s) => s.symbol.toLowerCase().contains(_query)).toList();

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        title: TextField(
          autofocus: true,
          onChanged: _onChanged,
          decoration: const InputDecoration(
            hintText: 'Search stocks',
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
          ),
        ),
      ),
      body: stocks.isLoading && shown.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : stocks.hasError && shown.isEmpty
          ? WatchlistError(
        error: stocks.error!,
        onRetry: () => ref.invalidate(_stocksProvider),
      )
          : shown.isEmpty
          ? Center(
        child: Text(
          'No stocks found',
          style: TextStyle(color: palette.textSecondary),
        ),
      )
          : ListView.builder(
        itemCount: shown.length,
        itemBuilder: (_, i) {
          final item = shown[i];
          final saved = current?.contains(item.instrumentId) ?? false;
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: palette.elevatedSurface,
              child: Icon(
                recentIds.contains(item.instrumentId)
                    ? Icons.history
                    : Icons.trending_up,
                color: palette.textSecondary,
              ),
            ),
            title: Text(item.name),
            subtitle: Text(item.symbol),
            trailing: IconButton(
              tooltip: saved ? 'Remove' : 'Add',
              color: palette.bullishText,
              icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
              onPressed:
              _pending.contains(item.instrumentId) ||
                  (id != null && current == null)
                  ? null
                  : () => _toggle(item, saved),
            ),
          );
        },
      ),
    );
  }
}