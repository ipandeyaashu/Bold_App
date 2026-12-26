import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/shared_prefs_provider.dart';
import '../../s04_dashboard/providers/home_provider.dart';
import '../logic/paper_engine.dart';

/// The practice account, saved on this phone, one per signed-in user.
class PaperNotifier extends Notifier<PaperAccount> {
  String? _key;

  @override
  PaperAccount build() {
    final userId =
        ref.watch(homeProvider.select((h) => h.value?.user.id ?? ''));
    _key = userId.isEmpty ? null : 'paper_account_$userId';
    final saved = _key == null
        ? null
        : ref.read(sharedPreferencesProvider).getString(_key!);
    if (saved == null) return const PaperAccount();
    try {
      return PaperAccount.fromJson(jsonDecode(saved) as Map<String, dynamic>);
    } catch (_) {
      return const PaperAccount(); // unreadable data: start again
    }
  }

  void _save(PaperAccount next) {
    if (_key == null) return;
    state = next;
    ref
        .read(sharedPreferencesProvider)
        .setString(_key!, jsonEncode(next.toJson()));
  }

  /// Returns why the order was refused, or null when it was placed.
  String? place({
    required String instrumentId,
    required String symbol,
    required bool isBuy,
    required int quantity,
    required double marketPrice,
    double? limitPrice,
  }) {
    if (_key == null) return 'Please wait, your account is still loading.';
    final problem = state.check(
      instrumentId: instrumentId,
      isBuy: isBuy,
      quantity: quantity,
      marketPrice: marketPrice,
      limitPrice: limitPrice,
    );
    if (problem != null) return problem;
    final now = DateTime.now();
    _save(state.place(
      PaperOrder(
        id: '${now.microsecondsSinceEpoch}',
        instrumentId: instrumentId,
        symbol: symbol,
        isBuy: isBuy,
        quantity: quantity,
        limitPrice: limitPrice,
        placedAt: now,
      ),
      marketPrice,
    ));
    return null;
  }

  void updatePrice(String instrumentId, double price) {
    final waiting = state.orders.any((o) =>
        o.instrumentId == instrumentId && o.status == OrderStatus.pending);
    if (!waiting && state.prices[instrumentId] == price) return;
    _save(state.onPrice(instrumentId, price));
  }

  void cancel(String orderId) => _save(state.cancel(orderId));

  void reset() => _save(const PaperAccount());
}

final paperProvider =
    NotifierProvider<PaperNotifier, PaperAccount>(PaperNotifier.new);
