import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Index of the intro slide currently shown on the splash screen (S01).
class OnboardingPageNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void setPage(int index) => state = index;
}

final onboardingPageProvider =
NotifierProvider.autoDispose<OnboardingPageNotifier, int>(
  OnboardingPageNotifier.new,
);