import 'package:flutter/widgets.dart';

import 'ledger_store.dart';

class LedgerScope extends InheritedNotifier<LedgerStore> {
  const LedgerScope({
    super.key,
    required LedgerStore store,
    required super.child,
  }) : super(notifier: store);

  static LedgerStore of(BuildContext context) {
    final LedgerScope? scope =
        context.dependOnInheritedWidgetOfExactType<LedgerScope>();
    assert(scope != null, 'LedgerScope not found in the widget tree');
    return scope!.notifier!;
  }

  /// Read without subscribing to changes.
  static LedgerStore read(BuildContext context) {
    final LedgerScope? scope =
        context.getInheritedWidgetOfExactType<LedgerScope>();
    assert(scope != null, 'LedgerScope not found in the widget tree');
    return scope!.notifier!;
  }
}
