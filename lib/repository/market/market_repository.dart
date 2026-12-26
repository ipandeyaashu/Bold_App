import 'dart:math' as math;


import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';
import '../../model/market/market_models.dart';
import '../auth/auth_repository.dart';

/// `--dart-define=DEMO_MARKET=true` shows made-up chart and company data, to
/// try the screen before the backend has the new endpoints.
const bool demoMarket = bool.fromEnvironment('DEMO_MARKET');

class MarketRepository {
  MarketRepository(this._client, this._auth);

  final ApiClient _client;
  final AuthRepository _auth;

  Future<List<Candle>> candles(String id, ChartRange range) async {
    final url = Uri.parse(ApiEndpoints.instrumentCandles(id))
        .replace(queryParameters: {'range': range.apiValue}).toString();
    final json = await _auth
        .authorized((h) => _client.getJson(url, headers: h));
    final list = json['candles'];
    if (list is! List) {
      throw const ApiException('Unexpected response from the server.');
    }
    return list
        .whereType<Map<String, dynamic>>()
        .map(Candle.fromJson)
        .whereType<Candle>()
        .toList()
      ..sort((a, b) => a.time.compareTo(b.time));
  }

  Future<InstrumentOverview> overview(String id) async {
    final json = await _auth.authorized((h) =>
        _client.getJson(ApiEndpoints.instrumentOverview(id), headers: h));
    return InstrumentOverview.fromJson(json);
  }
}

/// Sample data for [demoMarket] only. It ends at [price].
class DemoMarketRepository extends MarketRepository {
  DemoMarketRepository(super.client, super.auth, this.price);

  final double Function(String id) price;

  @override
  Future<List<Candle>> candles(String id, ChartRange range) async {
    final random = math.Random(id.hashCode + range.index);
    final intraday = range.index <= ChartRange.w1.index;
    final step = intraday
        ? Duration(minutes: range == ChartRange.d1 ? 2 : 15)
        : Duration(days: range.index >= ChartRange.y5.index ? 7 : 1);
    final count = range == ChartRange.d1 ? 188 : 160;
    final now = DateTime.now();
    var close = price(id);
    final out = <Candle>[];
    // Built backwards so the last candle closes at the current price.
    for (var i = 0; i < count; i++) {
      final open = close * (1 + (random.nextDouble() - 0.5) * 0.006);
      final high = math.max(open, close) * (1 + random.nextDouble() * 0.002);
      final low = math.min(open, close) * (1 - random.nextDouble() * 0.002);
      out.add(Candle(
        time: now.subtract(step * i),
        open: open,
        high: high,
        low: low,
        close: close,
        volume: 1000 + random.nextInt(9000).toDouble(),
      ));
      close = open;
    }
    return out.reversed.toList();
  }

  @override
  Future<InstrumentOverview> overview(String id) async {
    final p = price(id);
    return InstrumentOverview(
      symbol: '',
      name: '',
      exchange: 'NSE',
      ltp: p,
      prevClose: p * 1.004,
      open: p * 1.002,
      dayLow: p * 0.985,
      dayHigh: p * 1.012,
      yearLow: p * 0.82,
      yearHigh: p * 1.21,
      volume: 11872173,
      vwap: p * 0.999,
      lowerCircuit: p * 0.9,
      upperCircuit: p * 1.1,
      fundamentals: const {
        'Mkt Cap': '₹9,490Cr', 'ROE': '12.40%', 'P/E Ratio': '24.10',
        'EPS': '18.20', 'P/B Ratio': '3.10', 'Div Yield': '0.40%',
      },
      about: const {'MD/CEO': 'Sample', 'Founded in': '2000'},
      quarterly: const [
        FinancialPoint('Q1', 180, 12), FinancialPoint('Q2', 210, -8),
        FinancialPoint('Q3', 240, 22), FinancialPoint('Q4', 260, 30),
      ],
      yearly: const [
        FinancialPoint('2023', 649, -138), FinancialPoint('2024', 820, -190),
        FinancialPoint('2025', 1000, -110), FinancialPoint('2026', 1320, -140),
      ],
      shareholding: const [
        Shareholding('Sep', {
          'FIIs': 34.4, 'DIIs': 30, 'Promoters': 25.9, 'Public': 9.7,
        }),
      ],
    );
  }
}
