import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../model/subscription/subscription_plan.dart';
import '../../../model/subscription/user_subscription.dart';
import '../../../repository/subscription/subscription_repository.dart';

/// Plans shown on the subscription screen (GET /subscriptions/plans).
///
/// The argument is the segment to list: 'EQUITY', 'FO' or 'COMMODITY'.
/// null lists every segment (e.g. when opened from the drawer).
final subscriptionPlansProvider = FutureProvider.autoDispose
    .family<List<SubscriptionPlan>, String?>(
      (ref, segment) =>
      ref.watch(subscriptionRepositoryProvider).fetchPlans(segment: segment),
);

/// Segments the user has an active plan for, e.g. {'EQUITY'}.
/// The plans screen uses it so "You are subscribed" shows only for a segment
/// the user really has, not for every segment.
final activeSegmentsProvider = FutureProvider.autoDispose<Set<String>>(
      (ref) => ref.watch(subscriptionRepositoryProvider).activeSegments(),
);

/// Every subscription of the user (GET /subscriptions/me), for the profile
/// page. Reloaded each time the profile opens.
final mySubscriptionsProvider =
FutureProvider.autoDispose<List<UserSubscription>>(
      (ref) => ref.watch(subscriptionRepositoryProvider).fetchMySubscriptions(),
);

/// Whether the signed-in user has an active subscription (any segment).
///
/// Always the server's answer: GET /subscriptions/me, true when any item is
/// `active` and not past `expires_at`.
///
/// Research watches this: when it turns true the live calls load by themselves.
class SubscriptionNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() =>
      ref.read(subscriptionRepositoryProvider).hasActiveSubscription();

  /// Starts checkout for [plan], then re-reads /subscriptions/me.
  /// The state turns true only when the server really shows it active.
  /// Throws [ApiException] on failure (state stays as it was).
  Future<void> subscribe(SubscriptionPlan plan) async {
    final repo = ref.read(subscriptionRepositoryProvider);
    await repo.checkout(plan.id);

    // The plan just bought must be active – another segment being active
    // does not count.
    final segments = await repo.activeSegments();
    if (!ref.mounted) return;
    if (!segments.contains(plan.segmentCode.toUpperCase())) {
      // Production: payment not confirmed yet (or the gateway step is pending).
      throw const ApiException(
        'Payment is pending. Your plan activates once the payment is confirmed.',
      );
    }
    state = const AsyncData(true);
    ref.invalidate(activeSegmentsProvider);
  }
}

final subscriptionProvider =
AsyncNotifierProvider.autoDispose<SubscriptionNotifier, bool>(
  SubscriptionNotifier.new,
);