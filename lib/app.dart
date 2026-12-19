import 'dart:io';

import 'package:flutter/material.dart';

import 'dart:async';

import 'data/reminders.dart';
import 'data/sync_service.dart';
import 'models/customer.dart';
import 'screens/customer_details_screen.dart';
import 'screens/quick_payment_sheet.dart';
import 'data/updater.dart';
import 'widgets/update_dialog.dart';
import 'screens/root_shell.dart';
import 'state/ledger_scope.dart';
import 'state/ledger_store.dart';
import 'state/settings_scope.dart';
import 'state/settings_store.dart';
import 'state/sync_scope.dart';
import 'theme/app_theme.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class SutarApp extends StatefulWidget {
  const SutarApp({super.key, this.store, this.settings, this.sync});

  /// Handed in from main() once the database is open. Tests leave them null.
  final LedgerStore? store;
  final SettingsStore? settings;
  final SyncService? sync;

  @override
  State<SutarApp> createState() => _SutarAppState();
}

class _SutarAppState extends State<SutarApp> {
  late final LedgerStore _store = widget.store ?? LedgerStore();
  late final SettingsStore _settings = widget.settings ?? SettingsStore();

  Timer? _reminderTimer;

  @override
  void initState() {
    super.initState();
    if (widget.settings == null) _settings.load();
    _settings.addListener(_pushSettings);
    ReminderService.onOpenCustomer = _openCustomer;
    _store.addListener(_scheduleReminders);
    _settings.addListener(_scheduleReminders);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkUpdates();
      _scheduleReminders();
      // Reminders are on out of the box, so ask for the notification
      // permission on the first run instead of waiting for a toggle.
      if (_settings.remindersOn) ReminderService.requestPermission();
    });
  }

  @override
  void dispose() {
    _store.removeListener(_scheduleReminders);
    _settings.removeListener(_scheduleReminders);
    _settings.removeListener(_pushSettings);
    _reminderTimer?.cancel();
    super.dispose();
  }

  /// Reminders follow the ledger: one alert a day per customer who still owes
  /// money, cancelled the moment the payment is recorded.
  void _scheduleReminders() {
    if (Platform.environment.containsKey('FLUTTER_TEST')) return;
    _reminderTimer?.cancel();
    _reminderTimer = Timer(const Duration(seconds: 2), () {
      ReminderService.sync(store: _store, settings: _settings);
    });
  }

  /// A reminder tap goes straight to that customer's payment sheet.
  Future<void> _openCustomer(String customerId) async {
    final Customer? customer = _store.customerById(customerId);
    final BuildContext? context = navigatorKey.currentContext;
    if (customer == null || context == null) return;
    final double pending = _store.balanceOf(customerId);
    if (pending > 0.5) {
      await QuickPaymentSheet.show(context, customer, pending);
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CustomerDetailsScreen(customerId: customerId),
      ),
    );
  }

  /// A newer build is offered on open, at most once every few hours.
  Future<void> _checkUpdates() async {
    // Widget tests must not reach the network.
    if (Platform.environment.containsKey('FLUTTER_TEST')) return;
    try {
      final UpdateInfo? info = await Updater.check();
      if (info == null || !mounted) return;
      final BuildContext? context = navigatorKey.currentContext;
      if (context == null) return;
      await showUpdateDialog(context, info);
    } catch (error) {
      debugPrint('update check skipped: $error');
    }
  }

  /// Settings go up to the shop's row in the cloud copy, so a new phone gets
  /// them back. Local stays the source for the screens.
  void _pushSettings() {
    final SyncService? sync = widget.sync;
    if (sync == null) return;
    sync.pushSettings(_settings.toBackup()).catchError((Object error) {
      debugPrint('settings push failed: $error');
    });
  }

  @override
  Widget build(BuildContext context) {
    final Widget body = LedgerScope(
      store: _store,
      child: SettingsScope(
        store: _settings,
        child: AnimatedBuilder(
          animation: _settings,
          builder: (BuildContext context, _) {
            return MaterialApp(
              navigatorKey: navigatorKey,
              title: 'SUTAR',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: _settings.mode,
              home: const RootShell(),
            );
          },
        ),
      ),
    );
    final SyncService? sync = widget.sync;
    if (sync == null) return body;
    return SyncScope(sync: sync, child: body);
  }
}
