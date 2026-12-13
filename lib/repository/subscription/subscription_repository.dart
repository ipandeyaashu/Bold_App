import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../model/subscription/subscription_plan.dart';

/// TEMPORARY: while true, "Subscribe Now" succeeds without any payment so the
/// whole flow (plans → live calls) can be tested.
/// Set to false (and implement [SubscriptionRepository.purchase]) before release.
const bool kSimulatePayment = true;

class SubscriptionRepository {
  /// TODO: load from the plans API.
  Future<List<SubscriptionPlan>> fetchPlans() async =>
      SubscriptionPlan.defaults;

  /// Pays for [plan]. Completes normally only when the payment succeeded.
  ///
  /// TODO: create the order, open the payment gateway, then verify the payment
  /// with the backend. Throw [ApiException] with a user-safe message on failure.
  Future<void> purchase(SubscriptionPlan plan) async {
    if (!kSimulatePayment) {
      throw const ApiException('Payments are not available yet.');
    }
    await Future<void>.delayed(const Duration(milliseconds: 900));
  }
}

final subscriptionRepositoryProvider =
Provider<SubscriptionRepository>((ref) => SubscriptionRepository());