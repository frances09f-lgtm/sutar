import 'package:flutter/widgets.dart';

import '../data/sync_service.dart';

/// Makes the sync state reachable from any screen.
class SyncScope extends InheritedNotifier<SyncService> {
  const SyncScope({super.key, required SyncService sync, required super.child})
      : super(notifier: sync);

  static SyncService? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SyncScope>()?.notifier;

  static SyncService of(BuildContext context) {
    final SyncScope? scope =
        context.dependOnInheritedWidgetOfExactType<SyncScope>();
    assert(scope != null, 'SyncScope missing');
    return scope!.notifier!;
  }
}
