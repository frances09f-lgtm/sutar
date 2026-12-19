import 'dart:async';

import 'package:flutter/material.dart';

import 'app.dart';
import 'data/sutar_db.dart';
import 'models/customer.dart';
import 'models/ledger_transaction.dart';
import 'data/sync_service.dart';
import 'state/ledger_store.dart';
import 'state/settings_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final SettingsStore settings = SettingsStore();
  await settings.load();

  LedgerStore store;
  SyncService? sync;
  try {
    final SutarDb db = await SutarDb.open();
    store = await LedgerStore.load(db);
    sync = SyncService(db: db);
    store.attachSync(sync);
    // First run: the cloud is empty and the local shop goes up. Later runs:
    // whatever is newer wins, row by row.
    unawaited(() async {
      try {
        final Map<String, String> remote = await sync!.pullSettings();
        if (remote.isEmpty) {
          await sync.pushSettings(settings.toBackup());
        } else if (!settings.hasLocalSettings) {
          await settings.restoreFromBackup(remote);
        }
        await sync.pull();
        await sync.syncNow();
      } catch (error) {
        debugPrint('first sync skipped: $error');
      }
    }());
  } catch (error) {
    // A shop must never be locked out of its own ledger: if the database
    // cannot be opened, the app still runs on the sample records.
    debugPrint('SUTAR database could not be opened: $error');
    store = LedgerStore(
        customers: <Customer>[], transactions: <LedgerTransaction>[]);
  }

  runApp(SutarApp(store: store, settings: settings, sync: sync));
}
