import 'user_subscription.dart';

/// Response of POST /api/v1/subscriptions/checkout  (body: {"plan_id": }).
///
///  • the subscription may be the body itself or sit under "subscription";
///  • a payment link / order id is read from the usual key names, if present.
/// Adjust once the backend's real checkout response is known.
class CheckoutResponse {
  final UserSubscription? subscription;

  /// Order id for the payment gateway (production), if the backend sends one.
  final String? orderId;

  /// Payment page link (production), if the backend sends one.
  final String? paymentUrl;

  final Map<String, dynamic> raw;

  const CheckoutResponse({
    required this.raw,
    this.subscription,
    this.orderId,
    this.paymentUrl,
  });

  /// True when the backend already activated the plan (development mode).
  bool get isActivated => subscription?.isActiveNow ?? false;

  factory CheckoutResponse.fromJson(Map<String, dynamic> json) {
    final nested = json['subscription'];
    final subJson = nested is Map<String, dynamic>
        ? nested
        : (json['status'] is String ? json : null);

    return CheckoutResponse(
      raw: json,
      subscription: subJson == null ? null : UserSubscription.fromJson(subJson),
      orderId: (json['order_id'] ?? json['payment_reference'])?.toString(),
      paymentUrl: (json['payment_url'] ?? json['checkout_url'])?.toString(),
    );
  }
}