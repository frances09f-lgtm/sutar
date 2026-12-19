import 'dart:io';

import 'package:flutter/material.dart';

import 'data/sync_service.dart';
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

  @override
  void initState() {
    super.initState();
    if (widget.settings == null) _settings.load();
    _settings.addListener(_pushSettings);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkUpdates());
  }

  @override
  void dispose() {
    _settings.removeListener(_pushSettings);
    super.dispose();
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
