import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/exited_call_card.dart';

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

/// Exited calls for the selected segment.
/// TODO: replace the sample lists with an API / repository call.
final exitedCallsProvider = Provider<List<ExitedCall>>((ref) {
  final segment = ref.watch(selectedSegmentProvider);
  return segment == ResearchSegment.options ? _optionCalls : _futureCalls;
});

/// Ids of the exited-call cards that are currently expanded.
class ExpandedCallsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => {'opt-1', 'fut-1'}; // first card of each tab open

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

// ── Sample data ─────────────────────────────────────────────────────────────

const List<ExitedCall> _optionCalls = [
  ExitedCall(
    id: 'opt-1',
    strategy: 'Single strike option trade',
    stripColor: AppColors.stripTeal,
    symbol: 'NIFTY',
    sentiment: CallSentiment.bearish,
    legs: [
      CallLeg(
        label: 'BUY 17TH NOV 25450 PE',
        isBuy: true,
        entry: '₹25.00',
        exit: '₹41.00',
      ),
    ],
    isProfit: true,
    resultValue: '₹1040',
    returnPct: '64.0%',
    recommendedOn: '17 Nov 2026',
    duration: '1',
    exitedOn: '17 Nov 2026',
  ),
  ExitedCall(
    id: 'opt-2',
    strategy: 'Trade both, one after another',
    stripColor: AppColors.stripBlue,
    symbol: 'NIFTY',
    sentiment: CallSentiment.bearish,
    legs: [
      CallLeg(
        label: 'BUY 17TH NOV 25500 CE',
        isBuy: true,
        entry: '₹25.00',
        exit: '₹27.00',
      ),
      CallLeg(
        label: 'SELL 17TH NOV 25350 CE',
        isBuy: false,
        entry: '₹112.00',
        exit: '₹120.00',
      ),
    ],
    isProfit: false,
    resultValue: '-₹475',
    returnPct: '-19.0%',
    recommendedOn: '17 Nov 2026',
    duration: '1',
    exitedOn: '17 Nov 2026',
  ),
];

const List<ExitedCall> _futureCalls = [
  ExitedCall(
    id: 'fut-1',
    strategy: 'Futures long trade',
    stripColor: AppColors.stripTeal,
    symbol: 'NIFTY',
    sentiment: CallSentiment.bullish,
    legs: [
      CallLeg(
        label: 'BUY NIFTY NOV FUT',
        isBuy: true,
        entry: '₹25410',
        exit: '₹25476',
      ),
    ],
    isProfit: true,
    resultValue: '₹4290',
    returnPct: '0.3%',
    recommendedOn: '17 Nov 2026',
    duration: '1',
    exitedOn: '17 Nov 2026',
  ),
  ExitedCall(
    id: 'fut-2',
    strategy: 'Futures short trade',
    stripColor: AppColors.stripBlue,
    symbol: 'BANKNIFTY',
    sentiment: CallSentiment.bearish,
    legs: [
      CallLeg(
        label: 'SELL BANKNIFTY NOV FUT',
        isBuy: false,
        entry: '₹57120',
        exit: '₹57285',
      ),
    ],
    isProfit: false,
    resultValue: '-₹4125',
    returnPct: '-0.3%',
    recommendedOn: '17 Nov 2026',
    duration: '1',
    exitedOn: '17 Nov 2026',
  ),
];