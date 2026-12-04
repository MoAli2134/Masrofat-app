// Shared refresh signal for the five bottom tabs.
// The tabs live in an IndexedStack, so their State objects stay alive
// when the user switches tabs — without this, a tab would keep showing
// the data it loaded once in initState even after another tab changed
// it (e.g. editing an expense on the Expenses tab left Home and Budget
// showing the old totals). MainNavigation bumps the tick whenever the
// active tab changes; every tab listens and reloads from the database.
// Tab state (scroll position, filters, typed text) is preserved:
// only _loadData runs again, no widget is rebuilt from scratch.
import 'package:flutter/foundation.dart';

class RefreshService {
  RefreshService._();
  static final RefreshService instance = RefreshService._();

  final ValueNotifier<int> tick = ValueNotifier<int>(0);

  void requestRefresh() => tick.value++;
}
