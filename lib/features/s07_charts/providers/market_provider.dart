import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../model/market/market_models.dart';
import '../../../model/watchlist/watchlist_models.dart';
import '../../../repository/auth/auth_repository.dart';
import '../../../repository/market/market_repository.dart';
import '../../s06_watchlist/providers/watchlist_provider.dart';

/// The newest copy of [instrumentId] found in any watchlist.
final watchedInstrumentProvider = Provider.autoDispose
    .family<WatchInstrument?, String>((ref, instrumentId) {
  for (final list in ref.watch(watchlistsProvider).value ?? const []) {
    for (final item in list.items) {
      if (item.instrumentId == instrumentId) return item;
    }
  }
  return null;
});

final marketRepositoryProvider = Provider<MarketRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  final auth = ref.watch(authRepositoryProvider);
  if (!demoMarket) return MarketRepository(client, auth);
  return DemoMarketRepository(
    client,
    auth,
    (id) => ref.read(watchedInstrumentProvider(id))?.price ?? 100,
  );
});

typedef CandleQuery = ({String id, ChartRange range});

final candlesProvider = FutureProvider.autoDispose
    .family<List<Candle>, CandleQuery>(
  (ref, q) => ref.watch(marketRepositoryProvider).candles(q.id, q.range),
  retry: (_, __) => null,
);

final overviewProvider =
    FutureProvider.autoDispose.family<InstrumentOverview, String>(
  (ref, id) => ref.watch(marketRepositoryProvider).overview(id),
  retry: (_, __) => null,
);
