import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/shared_prefs_provider.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_palette.dart';
import '../../../../core/widgets/bold_button.dart';
import '../../../../core/widgets/gradient_background.dart';
import '../../../../model/market/market_models.dart';
import '../../../../model/watchlist/watchlist_models.dart';
import '../../../../repository/market/market_repository.dart';
import '../../../s06_watchlist/presentation/screens/watchlist_search_screen.dart';
import '../../../s06_watchlist/presentation/widgets/watchlist_widgets.dart';
import '../../../s06_watchlist/providers/watchlist_provider.dart';
import '../../../s14_paper_terminal/presentation/order_sheet.dart';
import '../../../s14_paper_terminal/providers/paper_provider.dart';
import '../../logic/indicators.dart';
import '../../providers/market_provider.dart';
import '../widgets/overview_sections.dart';
import '../widgets/price_chart.dart';

const _indicatorsKey = 'chart_indicators';
const _candlesKey = 'chart_candlesticks';

/// S07 — Stock page: price, chart with indicators, details and paper Buy /
/// Sell. The [WatchInstrument] comes as the route argument.
class AdvancedChartScreen extends ConsumerStatefulWidget {
  const AdvancedChartScreen({super.key});

  @override
  ConsumerState<AdvancedChartScreen> createState() => _StockState();
}

class _StockState extends ConsumerState<AdvancedChartScreen> {
  ChartRange _range = ChartRange.d1;
  int _tab = 0;
  late bool _candlesticks;
  late Set<Indicator> _indicators;
  Timer? _timer;
  WatchInstrument? _argument;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(sharedPreferencesProvider);
    _candlesticks = prefs.getBool(_candlesKey) ?? false;
    final saved = prefs.getStringList(_indicatorsKey) ?? ['volume'];
    _indicators = {
      for (final i in Indicator.values)
        if (saved.contains(i.name)) i,
    };
    // New prices every 15 seconds while this page is on top.
    _timer = Timer.periodic(const Duration(seconds: 15), (_) {
      final id = _argument?.instrumentId;
      if (id == null || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
      ref.invalidate(watchlistsProvider);
      if (!ref.read(overviewProvider(id)).hasError) {
        ref.invalidate(overviewProvider(id));
      }
      final query = (id: id, range: _range);
      if (!ref.read(candlesProvider(query)).hasError) {
        ref.invalidate(candlesProvider(query));
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _setCandlesticks(bool value) {
    setState(() => _candlesticks = value);
    ref.read(sharedPreferencesProvider).setBool(_candlesKey, value);
  }

  void _chooseIndicators() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: context.palette.surface,
      builder: (_) => StatefulBuilder(
        builder: (context, setSheet) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final i in Indicator.values)
                CheckboxListTile(
                  title: Text(i.label),
                  subtitle: i == Indicator.vwap
                      ? const Text('1D and 1W only')
                      : null,
                  secondary: Icon(Icons.show_chart, color: i.color),
                  value: _indicators.contains(i),
                  onChanged: (on) {
                    setState(() => on == true
                        ? _indicators.add(i)
                        : _indicators.remove(i));
                    setSheet(() {});
                    ref.read(sharedPreferencesProvider).setStringList(
                        _indicatorsKey,
                        [for (final e in _indicators) e.name]);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is! WatchInstrument) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chart')),
        body: const Center(child: Text('Open a stock from your watchlist.')),
      );
    }
    _argument = args;
    final id = args.instrumentId;
    final watched = ref.watch(watchedInstrumentProvider(id));
    final item = watched ?? args;
    final overview = ref.watch(overviewProvider(id)).value;
    final candles =
        ref.watch(candlesProvider((id: id, range: _range)));
    final history = candles.value ?? const <Candle>[];
    final price = overview?.ltp ?? item.price;

    if (price != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(paperProvider.notifier).updatePrice(id, price);
      });
    }

    // Change over the chosen range.
    double? from;
    if (_range == ChartRange.d1) {
      from = overview?.prevClose ??
          (item.price != null && item.change != null
              ? item.price! - item.change!
              : null);
    } else if (history.isNotEmpty) {
      from = history.first.open;
    }
    final change = price == null || from == null ? null : price - from;
    final tone =
        (change ?? 0) < 0 ? palette.bearishText : palette.bullishText;

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        flexibleSpace: const GradientHeaderBackground(),
        backgroundColor: Colors.transparent,
        foregroundColor: palette.onGradient,
        title: Text(
          [item.symbol, overview?.exchange ?? '']
              .where((e) => e.isNotEmpty)
              .join(' · '),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Search',
            icon: const Icon(Icons.search),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const WatchlistSearchScreen()),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(watchlistsProvider);
          ref.invalidate(overviewProvider(id));
          ref.invalidate(candlesProvider((id: id, range: _range)));
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            if (demoMarket)
              Container(
                color: palette.warning.withAlpha(60),
                padding: const EdgeInsets.all(8),
                child: Text('SAMPLE DATA: chart and company numbers are made up',
                    textAlign: TextAlign.center,
                    style: AppTypography.labelSmall
                        .copyWith(color: palette.textPrimary)),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.name,
                      style: AppTypography.bodyMedium
                          .copyWith(color: palette.textSecondary)),
                  Text(price == null ? '—' : paperMoney.format(price),
                      style: AppTypography.displayLarge
                          .copyWith(color: palette.textPrimary)),
                  if (change != null && from != 0)
                    Text(
                      '${change > 0 ? '+' : ''}${change.toStringAsFixed(2)} '
                      '(${(change / from! * 100).abs().toStringAsFixed(2)}%)  '
                      '${_range.apiValue}',
                      style: AppTypography.tabularFigures.copyWith(color: tone),
                    ),
                ],
              ),
            ),
            SizedBox(
              height: 360,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: _chart(candles, item, overview?.prevClose ?? from),
              ),
            ),
            _toolbar(history),
            _tabs(),
            if (_tab == 0)
              if (overview != null)
                OverviewSections(data: overview, ltp: price)
              else
                _note(ref.watch(overviewProvider(id)).hasError
                    ? 'Company details are not available yet.'
                    : 'Loading details…'),
            if (_tab == 1) _technicals(history),
            if (_tab == 2) _position(item),
            const SizedBox(height: 16),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        color: palette.surface,
        padding: EdgeInsets.fromLTRB(
            16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
        child: Row(
          children: [
            Expanded(
              child: BoldButton(
                text: 'Sell',
                variant: BoldButtonVariant.danger,
                onPressed: price == null
                    ? null
                    : () => showOrderSheet(context, item, isBuy: false),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: BoldButton(
                text: 'Buy',
                onPressed: price == null
                    ? null
                    : () => showOrderSheet(context, item, isBuy: true),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _note(String text) => Padding(
        padding: const EdgeInsets.all(24),
        child: Text(text,
            textAlign: TextAlign.center,
            style: AppTypography.bodyMedium
                .copyWith(color: context.palette.textSecondary)),
      );

  Widget _chart(AsyncValue<List<Candle>> candles, WatchInstrument item,
      double? prevClose) {
    final history = candles.value;
    if (history != null && history.isNotEmpty) {
      return PriceChart(
        key: ValueKey(_range),
        candles: history,
        candlesticks: _candlesticks,
        indicators: _indicators,
        intraday: _range.index <= ChartRange.w1.index,
        prevClose: _range == ChartRange.d1 ? prevClose : null,
      );
    }
    if (candles.isLoading && !candles.hasError) {
      return const Center(child: CircularProgressIndicator());
    }
    // Without price history, today's line from the watchlist is all we have.
    if (_range == ChartRange.d1 && item.sparkline.length > 1) {
      return Column(
        children: [
          Expanded(
            child: CustomPaint(
              size: Size.infinite,
              painter: Sparkline(
                item.sparkline,
                (item.change ?? 0) < 0
                    ? context.palette.bearishText
                    : context.palette.bullishText,
              ),
            ),
          ),
          _note('Basic graph. Candles and indicators need price history.'),
        ],
      );
    }
    return Center(
      child: _note(candles.hasError
          ? 'Price history is not available yet.'
          : 'No price history for this range.'),
    );
  }

  Widget _toolbar(List<Candle> history) {
    final palette = context.palette;
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              for (final r in ChartRange.values)
                Padding(
                  padding: const EdgeInsets.all(3),
                  child: ChoiceChip(
                    label: Text(r.apiValue),
                    showCheckmark: false,
                    selected: r == _range,
                    onSelected: (_) => setState(() => _range = r),
                  ),
                ),
            ],
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton.icon(
              style: TextButton.styleFrom(
                  foregroundColor: palette.textPrimary),
              onPressed: () => _setCandlesticks(!_candlesticks),
              icon: Icon(
                  _candlesticks ? Icons.show_chart : Icons.candlestick_chart),
              label: Text(_candlesticks ? 'Line' : 'Candles'),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(
                  foregroundColor: palette.textPrimary),
              onPressed: _chooseIndicators,
              icon: const Icon(Icons.tune),
              label: Text('Indicators (${_indicators.length})'),
            ),
            IconButton(
              tooltip: 'Full screen',
              color: palette.textPrimary,
              icon: const Icon(Icons.fullscreen),
              onPressed: history.isEmpty
                  ? null
                  : () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => _FullChart(
                            candles: history,
                            candlesticks: _candlesticks,
                            indicators: _indicators,
                            intraday: _range.index <= ChartRange.w1.index,
                          ),
                        ),
                      ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _tabs() {
    final palette = context.palette;
    return Row(
      children: [
        for (final (i, label)
            in ['Overview', 'Technicals', 'Position'].indexed)
          Expanded(
            child: InkWell(
              onTap: () => setState(() => _tab = i),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      width: _tab == i ? 3 : 1,
                      color: _tab == i ? palette.bullishText : palette.border,
                    ),
                  ),
                ),
                child: Text(label,
                    textAlign: TextAlign.center,
                    style: AppTypography.titleMedium.copyWith(
                        fontSize: 14,
                        color: _tab == i
                            ? palette.textPrimary
                            : palette.textSecondary)),
              ),
            ),
          ),
      ],
    );
  }

  /// Indicator values on the last candle of the chosen range.
  Widget _technicals(List<Candle> history) {
    if (history.isEmpty) {
      return _note('Technicals need price history.');
    }
    final palette = context.palette;
    final closes = [for (final c in history) c.close];
    final close = closes.last;
    final style =
        AppTypography.tabularFigures.copyWith(color: palette.textPrimary);

    Widget row(String name, double? value, String note) => ListTile(
          dense: true,
          title: Text(name),
          subtitle: Text(value == null ? 'Not enough history' : note),
          trailing: Text(value?.toStringAsFixed(2) ?? '—', style: style),
        );
    String side(double? v) => v == null
        ? ''
        : (close >= v ? 'Price is above' : 'Price is below');

    final r = rsi(closes).last;
    final m = macd(closes);
    final sma20 = sma(closes, 20).last;
    final sma50 = sma(closes, 50).last;
    final ema20 = ema(closes, 20).last;
    final st = supertrend(history);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
              'From the ${_range.apiValue} candles. Information only, '
              'not advice.',
              style: AppTypography.bodySmall
                  .copyWith(color: palette.textSecondary)),
        ),
        row(
            'RSI (14)',
            r,
            r == null
                ? ''
                : r >= 70
                    ? 'Above 70'
                    : r <= 30
                        ? 'Below 30'
                        : 'Between 30 and 70'),
        row('MACD', m.macd.last,
            'Signal ${m.signal.last?.toStringAsFixed(2) ?? '—'}'),
        row('SMA 20', sma20, side(sma20)),
        row('SMA 50', sma50, side(sma50)),
        row('EMA 20', ema20, side(ema20)),
        row('Supertrend (10, 3)', st.line.last,
            st.up.last ? 'Uptrend' : 'Downtrend'),
      ],
    );
  }

  Widget _position(WatchInstrument item) {
    final palette = context.palette;
    final holding =
        ref.watch(paperProvider).holdingOf(item.instrumentId);
    return Column(
      children: [
        if (holding == null)
          _note('You hold no paper shares of ${item.symbol}.')
        else
          ListTile(
            title: Text('${holding.quantity} shares'),
            subtitle: Text(
                'Average ${paperMoney.format(holding.averagePrice)}'),
            trailing: Text(
              paperMoney.format(holding.pnl),
              style: AppTypography.tabularFigures.copyWith(
                  color: holding.pnl < 0
                      ? palette.bearishText
                      : palette.bullishText),
            ),
          ),
        OutlinedButton(
          onPressed: () => Navigator.pushNamed(context, '/paper_terminal'),
          child: const Text('View paper portfolio and orders'),
        ),
      ],
    );
  }
}

/// The chart alone, sideways.
class _FullChart extends StatefulWidget {
  const _FullChart({
    required this.candles,
    required this.candlesticks,
    required this.indicators,
    required this.intraday,
  });

  final List<Candle> candles;
  final bool candlesticks, intraday;
  final Set<Indicator> indicators;

  @override
  State<_FullChart> createState() => _FullChartState();
}

class _FullChartState extends State<_FullChart> {
  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(
        [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations(const []);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.palette.background,
        body: SafeArea(
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(48, 8, 12, 8),
                child: PriceChart(
                  candles: widget.candles,
                  candlesticks: widget.candlesticks,
                  indicators: widget.indicators,
                  intraday: widget.intraday,
                ),
              ),
              const BackButton(),
            ],
          ),
        ),
      );
}
