import 'package:flutter/widgets.dart';

import '../l10n/l10n.dart';
import 'settings_store.dart';

class SettingsScope extends InheritedNotifier<SettingsStore> {
  const SettingsScope({
    super.key,
    required SettingsStore store,
    required super.child,
  }) : super(notifier: store);

  static SettingsStore of(BuildContext context) {
    final SettingsScope? scope =
        context.dependOnInheritedWidgetOfExactType<SettingsScope>();
    assert(scope != null, 'SettingsScope missing');
    return scope!.notifier!;
  }
}

/// Translate a string and subscribe the caller to language changes.
extension Translate on BuildContext {
  String tr(String en, [Map<String, String>? args]) {
    SettingsScope.of(this);
    return L10n.t(en, args);
  }
}
