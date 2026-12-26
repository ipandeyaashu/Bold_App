/// Rules of the practice account. Plain Dart: no Flutter, no storage.
///
/// Delivery only: you can sell only shares you hold. No charges are applied.
library;

const double paperStartingCash = 1000000;

enum OrderStatus { pending, executed, cancelled }

class PaperOrder {
  final String id, instrumentId, symbol;
  final bool isBuy;
  final int quantity;

  /// null for a market order.
  final double? limitPrice;
  final double? executedPrice;
  final OrderStatus status;
  final DateTime placedAt;

  const PaperOrder({
    required this.id,
    required this.instrumentId,
    required this.symbol,
    required this.isBuy,
    required this.quantity,
    required this.placedAt,
    this.limitPrice,
    this.executedPrice,
    this.status = OrderStatus.pending,
  });

  PaperOrder copyWith({OrderStatus? status, double? executedPrice}) =>
      PaperOrder(
        id: id,
        instrumentId: instrumentId,
        symbol: symbol,
        isBuy: isBuy,
        quantity: quantity,
        placedAt: placedAt,
        limitPrice: limitPrice,
        executedPrice: executedPrice ?? this.executedPrice,
        status: status ?? this.status,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'instrument_id': instrumentId,
        'symbol': symbol,
        'is_buy': isBuy,
        'quantity': quantity,
        'limit_price': limitPrice,
        'executed_price': executedPrice,
        'status': status.name,
        'placed_at': placedAt.toIso8601String(),
      };

  factory PaperOrder.fromJson(Map<String, dynamic> j) => PaperOrder(
        id: j['id'] as String,
        instrumentId: j['instrument_id'] as String,
        symbol: j['symbol'] as String,
        isBuy: j['is_buy'] as bool,
        quantity: (j['quantity'] as num).toInt(),
        limitPrice: (j['limit_price'] as num?)?.toDouble(),
        executedPrice: (j['executed_price'] as num?)?.toDouble(),
        status: OrderStatus.values.byName(j['status'] as String),
        placedAt: DateTime.parse(j['placed_at'] as String),
      );
}

class Holding {
  final String instrumentId, symbol;
  final int quantity;
  final double averagePrice, lastPrice;

  const Holding({
    required this.instrumentId,
    required this.symbol,
    required this.quantity,
    required this.averagePrice,
    required this.lastPrice,
  });

  double get invested => averagePrice * quantity;
  double get value => lastPrice * quantity;
  double get pnl => value - invested;
}

/// Cash and holdings are worked out from the orders, so they cannot disagree.
class PaperAccount {
  final List<PaperOrder> orders;

  /// Latest price seen for each instrument.
  final Map<String, double> prices;

  const PaperAccount({this.orders = const [], this.prices = const {}});

  double get cash {
    var c = paperStartingCash;
    for (final o in orders) {
      if (o.status != OrderStatus.executed) continue;
      final amount = o.executedPrice! * o.quantity;
      c += o.isBuy ? -amount : amount;
    }
    return c;
  }

  /// Cash not already promised to waiting buy orders.
  double get availableCash =>
      cash -
      orders
          .where((o) => o.status == OrderStatus.pending && o.isBuy)
          .fold(0.0, (sum, o) => sum + o.limitPrice! * o.quantity);

  List<Holding> get holdings {
    final qty = <String, int>{};
    final cost = <String, double>{};
    final names = <String, String>{};
    // Orders are stored oldest first; a limit order counts when it fills,
    // which can only be after the shares it sells were bought.
    for (final o in orders) {
      if (o.status != OrderStatus.executed) continue;
      final id = o.instrumentId;
      names[id] = o.symbol;
      qty.putIfAbsent(id, () => 0);
      cost.putIfAbsent(id, () => 0);
      if (o.isBuy) {
        qty[id] = qty[id]! + o.quantity;
        cost[id] = cost[id]! + o.executedPrice! * o.quantity;
      } else if (qty[id]! > 0) {
        final average = cost[id]! / qty[id]!;
        qty[id] = qty[id]! - o.quantity;
        cost[id] = average * qty[id]!;
      }
    }
    return [
      for (final id in qty.keys)
        if (qty[id]! > 0)
          Holding(
            instrumentId: id,
            symbol: names[id]!,
            quantity: qty[id]!,
            averagePrice: cost[id]! / qty[id]!,
            lastPrice: prices[id] ?? cost[id]! / qty[id]!,
          ),
    ];
  }

  Holding? holdingOf(String instrumentId) {
    for (final h in holdings) {
      if (h.instrumentId == instrumentId) return h;
    }
    return null;
  }

  /// Shares that can still be sold (held minus waiting sell orders).
  int sellable(String instrumentId) =>
      (holdingOf(instrumentId)?.quantity ?? 0) -
      orders
          .where((o) =>
              o.status == OrderStatus.pending &&
              !o.isBuy &&
              o.instrumentId == instrumentId)
          .fold(0, (sum, o) => sum + o.quantity);

  /// Why the order cannot be placed, or null when it can.
  String? check({
    required String instrumentId,
    required bool isBuy,
    required int quantity,
    required double marketPrice,
    double? limitPrice,
  }) {
    if (quantity <= 0) return 'Enter a quantity.';
    if (marketPrice <= 0) return 'Price is not available.';
    if (limitPrice != null && limitPrice <= 0) return 'Enter a limit price.';
    if (isBuy && quantity * (limitPrice ?? marketPrice) > availableCash) {
      return 'Not enough virtual cash.';
    }
    if (!isBuy && quantity > sellable(instrumentId)) {
      return 'You can sell up to ${sellable(instrumentId)} shares.';
    }
    return null;
  }

  /// Adds the order and fills it if the price allows. Call [check] first.
  PaperAccount place(PaperOrder order, double marketPrice) {
    final next = PaperAccount(
      orders: [...orders, order],
      prices: prices,
    ).onPrice(order.instrumentId, marketPrice);
    return next;
  }

  /// A new price: remembers it and fills the waiting orders it reaches.
  /// A buy fills at or below its limit, a sell at or above, both at [price].
  PaperAccount onPrice(String instrumentId, double price) {
    if (price <= 0) return this;
    final waiting = <PaperOrder>[];
    final done = <PaperOrder>[];
    for (final o in orders) {
      final fills = o.status == OrderStatus.pending &&
          o.instrumentId == instrumentId &&
          (o.limitPrice == null ||
              (o.isBuy ? price <= o.limitPrice! : price >= o.limitPrice!));
      if (fills) {
        waiting.add(o.copyWith(
            status: OrderStatus.executed, executedPrice: price));
      } else {
        done.add(o);
      }
    }
    // Newly filled orders go last: they happened after everything else.
    return PaperAccount(
      orders: [...done, ...waiting],
      prices: {...prices, instrumentId: price},
    );
  }

  PaperAccount cancel(String orderId) => PaperAccount(
        orders: [
          for (final o in orders)
            o.id == orderId && o.status == OrderStatus.pending
                ? o.copyWith(status: OrderStatus.cancelled)
                : o,
        ],
        prices: prices,
      );

  Map<String, dynamic> toJson() => {
        'orders': [for (final o in orders) o.toJson()],
        'prices': prices,
      };

  factory PaperAccount.fromJson(Map<String, dynamic> j) => PaperAccount(
        orders: [
          for (final o in j['orders'] as List)
            PaperOrder.fromJson(o as Map<String, dynamic>),
        ],
        prices: {
          for (final e in (j['prices'] as Map).entries)
            e.key as String: (e.value as num).toDouble(),
        },
      );
}
