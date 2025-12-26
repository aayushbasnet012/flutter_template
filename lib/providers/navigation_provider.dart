import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Notifier for navigating to a specific tab
class NavigationIndexNotifier extends Notifier<int> {
  @override
  int build() {
    return 0;
  }

  void setIndex(int index) {
    state = index;
  }
}

/// Provider for navigating to a specific tab
final navigationIndexProvider = NotifierProvider<NavigationIndexNotifier, int>(
  () {
    return NavigationIndexNotifier();
  },
);
