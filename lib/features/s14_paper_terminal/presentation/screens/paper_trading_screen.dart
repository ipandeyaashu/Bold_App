import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/gradient_background.dart';
import '../../../../model/watchlist/watchlist_models.dart';
import '../../../s06_watchlist/providers/watchlist_provider.dart';
import '../../../s07_charts/providers/market_provider.dart';
import '../../logic/paper_engine.dart';
import '../../providers/paper_provider.dart';
import '../order_sheet.dart';

/// S14 — Paper portfolio: virtual cash, holdings and orders.
class PaperTradingScreen extends ConsumerWidget {
  const PaperTradingScreen({super.key});

  /// Fetches a price for every holding and waiting order.
  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(watchlistsProvider);
    final account = ref.read(paperProvider);
    final ids = {
      for (final h in account.holdings) h.instrumentId,
      for (final o in account.orders)
        if (o.status == OrderStatus.pending) o.instrumentId,
    };
    final repo = ref.read(marketRepositoryProvider);
    final notifier = ref.read(paperProvider.notifier);
    for (final id in ids) {
      try {
        final ltp = (await repo.overview(id)).ltp;
        if (ltp != null) notifier.updatePrice(id, ltp);
      } catch (_) {
        // No price for this one: the last known price stays.
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final account = ref.watch(paperProvider);
    final holdings = account.holdings;
    final lists = ref.watch(watchlistsProvider).value ?? const <Watchlist>[];

    // Watchlist prices are fresh: use them for holdings and waiting orders.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      final used = {for (final o in account.orders) o.instrumentId};
      for (final list in lists) {
        for (final i in list.items) {
          if (i.price != null && used.contains(i.instrumentId)) {
            ref
                .read(paperProvider.notifier)
                .updatePrice(i.instrumentId, i.price!);
          }
        }
      }
    });

    final invested = holdings.fold(0.0, (s, h) => s + h.invested);
    final value = holdings.fold(0.0, (s, h) => s + h.value);
    final pnl = value - invested;
    Color tone(double v) =>
        v < 0 ? palette.bearishText : palette.bullishText;
    final secondary =
        AppTypography.bodySmall.copyWith(color: palette.textSecondary);
    final primary =
        AppTypography.tabularFigures.copyWith(color: palette.textPrimary);

    Widget stat(String label, String text, [Color? color]) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: secondary),
              FittedBox(
                  fit: BoxFit.scaleDown,
                  child:
                      Text(text, style: primary.copyWith(color: color))),
            ],
          ),
        );

    Widget empty(String text) => Padding(
          padding: const EdgeInsets.all(32),
          child: Text(text, textAlign: TextAlign.center, style: secondary),
        );

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: palette.background,
        appBar: AppBar(
          flexibleSpace: const GradientHeaderBackground(),
          backgroundColor: Colors.transparent,
          foregroundColor: palette.onGradient,
          title: const Text('Paper portfolio'),
          actions: [
            IconButton(
              tooltip: 'Start again',
              icon: const Icon(Icons.restart_alt),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('Start again?'),
                    content: const Text(
                        'This removes all paper orders and holdings.'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(c, false),
                          child: const Text('Cancel')),
                      TextButton(
                          onPressed: () => Navigator.pop(c, true),
                          child: const Text('Reset')),
                    ],
                  ),
                );
                if (ok == true) ref.read(paperProvider.notifier).reset();
              },
            ),
          ],
        ),
        body: Column(
          children: [
            Container(
              color: palette.surface,
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(children: [
                    stat('Current value', paperMoney.format(value)),
                    stat('Invested', paperMoney.format(invested)),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    stat('Unrealised P&L', paperMoney.format(pnl), tone(pnl)),
                    stat('Virtual cash', paperMoney.format(account.cash)),
                  ]),
                ],
              ),
            ),
            TabBar(
              labelColor: palette.textPrimary,
              unselectedLabelColor: palette.textSecondary,
              indicatorColor: palette.bullishText,
              dividerColor: palette.border,
              tabs: const [Tab(text: 'Holdings'), Tab(text: 'Orders')],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  RefreshIndicator(
                    onRefresh: () => _refresh(ref),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        if (holdings.isEmpty)
                          empty('No holdings yet. Open a stock from your '
                              'watchlist and tap Buy.'),
                        for (final h in holdings)
                          ListTile(
                            title: Text(h.symbol),
                            subtitle: Text(
                                '${h.quantity} shares · avg '
                                '${paperMoney.format(h.averagePrice)}',
                                style: secondary),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(paperMoney.format(h.value),
                                    style: primary),
                                Text(paperMoney.format(h.pnl),
                                    style: primary.copyWith(
                                        fontSize: 12, color: tone(h.pnl))),
                              ],
                            ),
                            onTap: () => Navigator.pushNamed(
                              context,
                              '/chart',
                              arguments: WatchInstrument(
                                instrumentId: h.instrumentId,
                                symbol: h.symbol,
                                name: h.symbol,
                                price: h.lastPrice,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  RefreshIndicator(
                    onRefresh: () => _refresh(ref),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        if (account.orders.isEmpty) empty('No orders yet.'),
                        if (account.orders
                            .any((o) => o.status == OrderStatus.pending))
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                            child: Text(
                                'Limit orders are checked only while the app '
                                'is open and receives a new price.',
                                style: secondary),
                          ),
                        for (final o in account.orders.reversed)
                          ListTile(
                            title: Text(
                                '${o.isBuy ? 'BUY' : 'SELL'} ${o.symbol} '
                                '× ${o.quantity}'),
                            subtitle: Text(
                                '${DateFormat('d MMM, h:mm a').format(o.placedAt)}'
                                ' · ${o.status.name}'
                                '${o.executedPrice != null ? ' at ${paperMoney.format(o.executedPrice)}' : o.limitPrice != null ? ' · limit ${paperMoney.format(o.limitPrice)}' : ''}',
                                style: secondary),
                            trailing: o.status == OrderStatus.pending
                                ? TextButton(
                                    onPressed: () => ref
                                        .read(paperProvider.notifier)
                                        .cancel(o.id),
                                    child: const Text('Cancel'),
                                  )
                                : null,
                          ),
                      ],
                    ),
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
