/// One purchasable subscription plan (S19).
///
/// Prices are whole rupees. [listPrice] is the struck-through price,
/// [price] is what the user pays.
class SubscriptionPlan {
  final String id;

  /// "Monthly", "Quarterly", "Yearly" …
  final String name;

  /// Length of the plan in months (used for the "₹/month" line).
  final int months;
  final int listPrice;
  final int price;

  /// Coupon code shown on the card, e.g. DISCOUNT50.
  final String code;

  /// Chip in the bottom bar, e.g. "FnO".
  final String segment;
  final bool bestSelling;

  /// Combo plans are listed under "Combo Yearly plans".
  final bool isCombo;

  const SubscriptionPlan({
    required this.id,
    required this.name,
    required this.months,
    required this.listPrice,
    required this.price,
    required this.code,
    required this.segment,
    this.bestSelling = false,
    this.isCombo = false,
  });

  int get savings => (listPrice - price).clamp(0, listPrice);

  int get discountPercent =>
      listPrice <= 0 ? 0 : (savings * 100 / listPrice).round();

  int get perMonth => months <= 0 ? price : (price / months).round();

  /// Plans shown until the backend provides them.
  /// TODO: replace with the plans API response.
  static const List<SubscriptionPlan> defaults = [
    SubscriptionPlan(
      id: 'basic_monthly',
      name: 'Monthly',
      months: 1,
      listPrice: 3500,
      price: 1750,
      code: 'DISCOUNT50',
      segment: 'FnO',
    ),
    SubscriptionPlan(
      id: 'basic_quarterly',
      name: 'Quarterly',
      months: 3,
      listPrice: 5000,
      price: 2500,
      code: 'DISCOUNT50',
      segment: 'FnO',
    ),
    SubscriptionPlan(
      id: 'basic_yearly',
      name: 'Yearly',
      months: 12,
      listPrice: 20000,
      price: 6000,
      code: 'DISCOUNT70',
      segment: 'FnO',
      bestSelling: true,
    ),
  ];
}