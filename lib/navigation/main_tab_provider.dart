import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Selected bottom-navigation tab, so a screen can switch tabs.
class MainTabNotifier extends Notifier<int> {
  static const home = 0;
  static const research = 4;

  @override
  int build() => home;

  void select(int index) => state = index;
}

final mainTabProvider = NotifierProvider.autoDispose<MainTabNotifier, int>(
  MainTabNotifier.new,
);

/// True while the side drawer is on screen; the bottom bar is hidden then.
class DrawerOpenNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool open) => state = open;
}

final drawerOpenProvider = NotifierProvider<DrawerOpenNotifier, bool>(
  DrawerOpenNotifier.new,
);