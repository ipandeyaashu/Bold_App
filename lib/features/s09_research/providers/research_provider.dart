import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../helper/logger/app_logger.dart';
import '../../../model/research/research_call.dart';
import '../../../repository/research/research_repository.dart';
import '../../s19_billing/providers/subscription_provider.dart';

/// The three cards shown first on the Research tab.
enum ResearchCategory {
  equity('Equity', 'Stock recommendations', 'For Smart Investors',
      ApiEndpoints.instrumentsEquity, []),
  fno('F&O', 'Futures & Options', 'For Brave Souls',
      ApiEndpoints.instrumentsFo,
      [ResearchSegment.options, ResearchSegment.futures]),
  commodities('Commodities', 'Gold, crude oil and more', 'For Market Movers',
      ApiEndpoints.instrumentsCommodities,
      [ResearchSegment.options, ResearchSegment.futures]);

  final String label;
  final String description;
  final String tagline;

  /// API that returns this category's calls.
  final String endpoint;

  /// Inner tabs of the list screen. Empty means no tab bar.
  final List<ResearchSegment> segments;
  const ResearchCategory(this.label, this.description, this.tagline,
      this.endpoint, this.segments);

  /// Value of the `segment` filter of GET /subscriptions/plans, so the plans
  /// screen only lists plans for this category.
  String get planSegment => switch (this) {
    ResearchCategory.equity => 'EQUITY',
    ResearchCategory.fno => 'FO',
    ResearchCategory.commodities => 'COMMODITY',
  };

  /// Value of the `instrument_type` filter for the Options / Futures tab.
  ///
  /// Only F&O uses the server-side filter (OPTIDX, OPTSTK, FUTIDX are the
  /// documented values). The backend docs do not list commodity instrument
  /// types, so Commodities sends no filter and splits Options / Futures on
  /// the client from each leg's instrument_type (see [matchesSegment]).
  String? instrumentTypes(ResearchSegment segment) {
    final options = segment == ResearchSegment.options;
    return switch (this) {
      ResearchCategory.equity => null,
      ResearchCategory.fno => options ? 'OPTIDX,OPTSTK' : 'FUTIDX,FUTSTK',
      ResearchCategory.commodities => null,
    };
  }

  /// True when the Options / Futures split happens on the client.
  bool get splitsOnClient => this == ResearchCategory.commodities;

  /// Whether [call] belongs on the given Options / Futures tab. Only applied
  /// when [splitsOnClient]; other categories are already filtered by the API.
  bool matchesSegment(ResearchCall call, ResearchSegment segment) {
    if (!splitsOnClient) return true;
    final wantOptions = segment == ResearchSegment.options;
    return call.legs.any((leg) {
      final type = leg.instrumentType.toUpperCase();
      final isOption = type.startsWith('OPT') ||
          (leg.optionType != null && leg.optionType!.isNotEmpty);
      final isFuture = type.startsWith('FUT');
      return wantOptions ? isOption : (isFuture && !isOption);
    });
  }
}

/// null → category cards, otherwise that category's list screen.
class SelectedCategoryNotifier extends Notifier<ResearchCategory?> {
  @override
  ResearchCategory? build() => null;

  void open(ResearchCategory category) {
    // Every category starts on its first tab.
    ref.read(selectedSegmentProvider.notifier).select(ResearchSegment.options);
    state = category;
  }

  void close() => state = null;
}

final selectedCategoryProvider =
NotifierProvider.autoDispose<SelectedCategoryNotifier, ResearchCategory?>(
  SelectedCategoryNotifier.new,
);

/// Options / Futures tab on the research screen (S09).
enum ResearchSegment {
  options('Options'),
  futures('Futures');

  final String label;
  const ResearchSegment(this.label);
}

class SelectedSegmentNotifier extends Notifier<ResearchSegment> {
  @override
  ResearchSegment build() => ResearchSegment.options;

  void select(ResearchSegment segment) => state = segment;
}

final selectedSegmentProvider =
NotifierProvider<SelectedSegmentNotifier, ResearchSegment>(
  SelectedSegmentNotifier.new,
);

/// Exited calls for the selected category and tab.
final exitedCallsProvider =
FutureProvider.autoDispose<List<ResearchCall>>((ref) {
  final category = ref.watch(selectedCategoryProvider);
  final segment = ref.watch(selectedSegmentProvider);
  if (category == null) return const <ResearchCall>[];
  return ref
      .watch(researchRepositoryProvider)
      .fetchCalls(
    endpoint: category.endpoint,
    status: CallStatus.exited,
    instrumentTypes: category.instrumentTypes(segment),
  )
      .then((calls) =>
  [for (final c in calls) if (category.matchesSegment(c, segment)) c]);
});

/// Live calls, or [locked] when the user has no subscription.
class LiveCalls {
  final List<ResearchCall> calls;
  final bool locked;
  const LiveCalls(this.calls) : locked = false;
  const LiveCalls.locked()
      : calls = const [],
        locked = true;
}

/// How often live prices are reloaded while the screen is open.
/// TODO: align with the backend's price update interval.
const _liveRefresh = Duration(seconds: 30);

/// Live calls for the selected category and tab.
///
///  • Locked: the user has no active plan for THIS category (Equity, F&O or
///    Commodities – see activeSegmentsProvider), or the API answers 402/403
///    → "Subscribe to unlock". Subscribing rebuilds this and the live calls
///    load. An Equity plan does not unlock F&O or Commodities.
///  • Prices reload every [_liveRefresh] without a loading flash; if one
///    reload fails the last prices stay on screen.
///  • Reloading pauses while the app is in the background and runs again as
///    soon as it comes back.
class LiveCallsNotifier extends AsyncNotifier<LiveCalls>
    with WidgetsBindingObserver {
  Timer? _timer;

  /// Bumped on every rebuild / dispose so late responses are ignored.
  int _generation = 0;

  @override
  Future<LiveCalls> build() async {
    final category = ref.watch(selectedCategoryProvider);
    final segment = ref.watch(selectedSegmentProvider);
    // Rebuilds (and so loads the live calls) when the user subscribes.
    final owned = ref.watch(activeSegmentsProvider);
    final generation = ++_generation;
    ref.onDispose(_stop);
    if (category == null) return const LiveCalls([]);

    // No active plan for this category → locked, and no live calls are
    // requested at all. If the status can't be read, the API decides
    // (402/403 → locked).
    Set<String>? segments;
    if (owned.isLoading && !owned.hasValue) {
      try {
        segments = await ref.read(activeSegmentsProvider.future);
      } catch (_) {
        segments = null;
      }
      if (generation != _generation) return const LiveCalls([]);
    } else {
      segments = owned.hasValue ? owned.value : null;
    }
    if (segments != null && !segments.contains(category.planSegment)) {
      return const LiveCalls.locked();
    }

    WidgetsBinding.instance.addObserver(this);
    final LiveCalls result;
    try {
      result = await _fetch(category, segment);
    } catch (_) {
      _startTimer(generation); // try again later
      rethrow;
    }
    if (!result.locked) _startTimer(generation);
    return result;
  }

  Future<LiveCalls> _fetch(
      ResearchCategory category,
      ResearchSegment segment,
      ) async {
    try {
      final calls = await ref.read(researchRepositoryProvider).fetchCalls(
        endpoint: category.endpoint,
        status: CallStatus.live,
        instrumentTypes: category.instrumentTypes(segment),
      );
      return LiveCalls([
        for (final c in calls)
          if (category.matchesSegment(c, segment)) c,
      ]);
    } on ApiException catch (e) {
      if (e.statusCode == 402 || e.statusCode == 403) {
        return const LiveCalls.locked();
      }
      rethrow;
    }
  }

  Future<void> _refresh(int generation) async {
    if (generation != _generation) return;
    final category = ref.read(selectedCategoryProvider);
    final segment = ref.read(selectedSegmentProvider);
    if (category == null) return;
    try {
      final result = await _fetch(category, segment);
      if (generation != _generation) return;
      state = AsyncData(result);
      if (result.locked) _timer?.cancel();
    } catch (e, st) {
      if (generation != _generation) return;
      AppLogger.w('Live calls refresh failed: $e');
      // Keep showing the last prices; only show an error if there are none.
      if (!state.hasValue) state = AsyncError(e, st);
    }
  }

  void _startTimer(int generation) {
    _timer?.cancel();
    _timer = Timer.periodic(_liveRefresh, (_) => _refresh(generation));
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    _generation++;
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // `state` is the lifecycle here (name fixed by WidgetsBindingObserver);
    // the notifier's own AsyncValue is this.state.
    if (state == AppLifecycleState.paused) {
      _timer?.cancel(); // background: stop reloading
    } else if (state == AppLifecycleState.resumed) {
      if (this.state.value?.locked ?? false) return;
      _refresh(_generation);
      _startTimer(_generation);
    }
  }
}

final liveCallsProvider =
AsyncNotifierProvider.autoDispose<LiveCallsNotifier, LiveCalls>(
  LiveCallsNotifier.new,
);

/// Ids of the exited-call cards that are currently expanded.
class ExpandedCallsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => {};

  void toggle(String id) {
    final next = {...state};
    if (!next.remove(id)) next.add(id);
    state = next;
  }
}

final expandedCallsProvider =
NotifierProvider<ExpandedCallsNotifier, Set<String>>(
  ExpandedCallsNotifier.new,
);