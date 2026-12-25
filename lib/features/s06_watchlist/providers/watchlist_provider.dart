import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/providers/shared_prefs_provider.dart';
import '../../../model/watchlist/watchlist_models.dart';
import '../../../repository/watchlist/watchlist_repository.dart';

final watchlistsProvider = FutureProvider.autoDispose<List<Watchlist>>(
      (ref) => ref.watch(watchlistRepositoryProvider).fetchAll(),
  retry: (_, __) => null,
);

/// The API has no "get one watchlist" call, so this reads from the list and
/// applies the order saved on this device (the API cannot store it).
final watchlistDetailProvider = FutureProvider.autoDispose
    .family<Watchlist, String>((ref, id) async {
  final all = await ref.watch(watchlistsProvider.future);
  final list = all.firstWhere(
        (w) => w.id == id,
    orElse: () => throw const ApiException('Watchlist not found.'),
  );
  final order =
      ref
          .read(sharedPreferencesProvider)
          .getStringList(watchlistOrderKey(id)) ??
          [];
  int rank(WatchInstrument i) {
    final n = order.indexOf(i.instrumentId);
    return n < 0 ? order.length : n;
  }

  return Watchlist(
    id: list.id,
    name: list.name,
    items: [...list.items]..sort((a, b) => rank(a).compareTo(rank(b))),
  );
}, retry: (_, __) => null);

String watchlistOrderKey(String id) => 'wl_order_$id';

/// Ids hidden from the tab bar. New watchlists are pinned by default.
class UnpinnedNotifier extends Notifier<Set<String>> {
  static const _key = 'wl_unpinned';

  @override
  Set<String> build() =>
      (ref.read(sharedPreferencesProvider).getStringList(_key) ?? []).toSet();

  void toggle(String id) {
    state = state.contains(id) ? ({...state}..remove(id)) : {...state, id};
    ref.read(sharedPreferencesProvider).setStringList(_key, state.toList());
  }
}

final unpinnedProvider = NotifierProvider<UnpinnedNotifier, Set<String>>(
  UnpinnedNotifier.new,
);