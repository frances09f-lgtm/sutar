import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sutar/app.dart';
import 'package:sutar/screens/add_transaction_screen.dart';
import 'package:sutar/screens/customer_form_screen.dart';
import 'package:sutar/data/sutar_db.dart';
import 'package:sutar/data/sync_service.dart';
import 'package:sutar/state/ledger_store.dart';
import 'package:sutar/state/settings_store.dart';
import 'package:sutar/models/customer.dart';
import 'package:sutar/models/ledger_transaction.dart';
import 'package:sutar/l10n/l10n.dart';

import 'test_fonts.dart';

void main() {
  setUpAll(loadAppFonts);
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    L10n.set('en');
    // A fixed clock, so the entry time in the screenshots never moves.
    AddTransactionScreen.debugNow = DateTime(2026, 1, 15, 9, 5);
    CustomerFormScreen.debugNow = DateTime(2026, 1, 15, 9, 5);
  });

  tearDown(() {
    AddTransactionScreen.debugNow = null;
    CustomerFormScreen.debugNow = null;
  });

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SutarApp());
    await tester.pumpAndSettle();
  }

  Future<void> shot(WidgetTester tester, String name) async {
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  // Tapping a customer who owes money now opens the payment sheet first, so
  // the details screens are reached through Open full account.
  Future<void> openRahul(WidgetTester tester) async {
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -280));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rahul'));
    await tester.pumpAndSettle();
    final Finder sheetButton = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(TextButton),
    );
    if (sheetButton.evaluate().isNotEmpty) {
      await tester.tap(sheetButton.last);
      await tester.pumpAndSettle();
    }
  }

  testWidgets('customers home with sync', (WidgetTester tester) async {
    late SutarDb db;
    late LedgerStore store;
    late SyncService sync;
    await tester.runAsync(() async {
      db = await SutarDb.open(filePath: inMemoryDatabasePath);
      await db.markAllClean();
      store = await LedgerStore.load(db);
      sync = SyncService(db: db);
      store.attachSync(sync);
      await sync.refreshPending();
    });
    final SettingsStore settings = SettingsStore();
    await tester.pumpWidget(SutarApp(store: store, settings: settings, sync: sync));
    await tester.pumpAndSettle();
    await shot(tester, '24_home_sync');
    await tester.runAsync(() async {
      await db.close();
    });
  });

  testWidgets('empty home', (WidgetTester tester) async {
    final LedgerStore empty = LedgerStore(
      customers: <Customer>[],
      transactions: <LedgerTransaction>[],
    );
    await tester.pumpWidget(SutarApp(store: empty, settings: SettingsStore()));
    await tester.pumpAndSettle();
    await shot(tester, '25_empty_home');
  });

  testWidgets('new customer state', (WidgetTester tester) async {
    final LedgerStore store = LedgerStore();
    await store.addCustomer(name: 'Kiran', phone: '90000 11111');
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(SutarApp(store: store, settings: SettingsStore()));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -520));
    await tester.pumpAndSettle();
    await shot(tester, '27_new_customer');
  });

  testWidgets('customers home', (WidgetTester tester) async {
    await pumpApp(tester);
    await shot(tester, '01_customers');
  });

  testWidgets('customers list', (WidgetTester tester) async {
    await pumpApp(tester);
    await tester.drag(find.text('ADD NEW CUSTOMER'), const Offset(0, -280));
    await tester.pumpAndSettle();
    await shot(tester, '02_customers_list');
  });

  testWidgets('customer details', (WidgetTester tester) async {
    await pumpApp(tester);
    await openRahul(tester);
    await shot(tester, '03_customer_details');
  });

  testWidgets('customer history', (WidgetTester tester) async {
    await pumpApp(tester);
    await openRahul(tester);
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    await shot(tester, '04_customer_history');
  });

  testWidgets('add transaction pending', (WidgetTester tester) async {
    await pumpApp(tester);
    await openRahul(tester);
    await tester.tap(find.text('ADD TRANSACTION'));
    await tester.pumpAndSettle();
    await shot(tester, '05_add_transaction_pending');
  });

  testWidgets('add transaction filled', (WidgetTester tester) async {
    await pumpApp(tester);
    await openRahul(tester);
    await tester.tap(find.text('ADD TRANSACTION'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '5');
    await tester.enterText(find.byType(TextFormField).at(1), '6000');
    await tester.enterText(find.byType(TextFormField).at(2), '1000');
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -320));
    await tester.pumpAndSettle();
    await shot(tester, '06_add_transaction_filled');
  });

  testWidgets('add transaction paid', (WidgetTester tester) async {
    await pumpApp(tester);
    await openRahul(tester);
    await tester.tap(find.text('ADD TRANSACTION'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PAID'));
    await tester.pumpAndSettle();
    await shot(tester, '07_add_transaction_paid');
  });

  testWidgets('pending tab', (WidgetTester tester) async {
    await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.receipt_long_outlined));
    await tester.pumpAndSettle();
    await shot(tester, '08_pending');
  });

  testWidgets('summary tab', (WidgetTester tester) async {
    await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.pie_chart_outline_rounded));
    await tester.pumpAndSettle();
    await shot(tester, '09_summary');
  });

  Future<void> goDark(WidgetTester tester) async {
    final Finder moon = find.byIcon(Icons.dark_mode_rounded);
    if (moon.evaluate().isNotEmpty) {
      await tester.tap(moon);
      await tester.pumpAndSettle();
    }
  }

  testWidgets('dark home', (WidgetTester tester) async {
    await pumpApp(tester);
    await goDark(tester);
    await shot(tester, '11_dark_customers');
  });

  testWidgets('dark details', (WidgetTester tester) async {
    await pumpApp(tester);
    await goDark(tester);
    await openRahul(tester);
    await shot(tester, '12_dark_details');
  });

  testWidgets('dark add transaction', (WidgetTester tester) async {
    await pumpApp(tester);
    await goDark(tester);
    await openRahul(tester);
    await tester.tap(find.text('ADD TRANSACTION'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '6');
    await tester.enterText(find.byType(TextFormField).at(1), '9000');
    await tester.enterText(find.byType(TextFormField).at(2), '2000');
    await tester.pumpAndSettle();
    await shot(tester, '13_dark_add_transaction');
  });

  testWidgets('marathi home', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{'lang': 'mr'});
    await pumpApp(tester);
    await tester.pumpAndSettle();
    await shot(tester, '14_marathi_customers');
  });

  testWidgets('marathi details', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{'lang': 'mr'});
    await pumpApp(tester);
    await tester.pumpAndSettle();
    await openRahul(tester);
    await shot(tester, '15_marathi_details');
  });

  testWidgets('quick payment sheet', (WidgetTester tester) async {
    await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.receipt_long_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rahul'));
    await tester.pumpAndSettle();
    await shot(tester, '16_quick_payment');
  });

  testWidgets('payment confirmation', (WidgetTester tester) async {
    await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.receipt_long_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rahul'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PAID'));
    await tester.pumpAndSettle();
    await shot(tester, '19_payment_confirmation');
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });

  testWidgets('settings', (WidgetTester tester) async {
    late SutarDb db;
    late LedgerStore store;
    late SyncService sync;
    await tester.runAsync(() async {
      db = await SutarDb.open(filePath: inMemoryDatabasePath);
      await db.markAllClean();
      store = await LedgerStore.load(db);
      sync = SyncService(db: db);
      store.attachSync(sync);
      await sync.refreshPending();
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(SutarApp(store: store, settings: SettingsStore(), sync: sync));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await shot(tester, '20_settings');
    await tester.runAsync(() async {
      await db.close();
    });
  });

  testWidgets('totals from sheet', (WidgetTester tester) async {
    await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Totals from'));
    await tester.pumpAndSettle();
    await shot(tester, '22_totals_from');
  });

  testWidgets('home this month', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{'period': 'month'});
    await pumpApp(tester);
    await shot(tester, '23_home_thismonth');
  });

  testWidgets('settings marathi', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{'lang': 'mr'});
    await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await shot(tester, '21_settings_marathi');
  });

  testWidgets('monthly report', (WidgetTester tester) async {
    await pumpApp(tester);
    // The month report moved to the Summary tab; home has no card for it.
    await tester.tap(find.byIcon(Icons.pie_chart_outline_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View report'));
    await tester.pumpAndSettle();
    await shot(tester, '18_monthly_report');
  });

  testWidgets('new customer form pending', (WidgetTester tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('ADD NEW CUSTOMER'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Kiran');
    await tester.enterText(find.byType(TextField).at(1), '90000 11111');
    await tester.enterText(find.byType(TextField).at(2), '4');
    await tester.enterText(find.byType(TextField).at(3), '6000');
    await tester.pumpAndSettle();
    await shot(tester, '28_new_customer_pending');
  });

  testWidgets('new customer form paid', (WidgetTester tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('ADD NEW CUSTOMER'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Kiran');
    await tester.enterText(find.byType(TextField).at(1), '90000 11111');
    await tester.tap(find.text('PAID'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(2), '4');
    await tester.enterText(find.byType(TextField).at(3), '6000');
    await tester.pumpAndSettle();
    await shot(tester, '29_new_customer_paid');
  });

  testWidgets('new customer form', (WidgetTester tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('ADD NEW CUSTOMER'));
    await tester.pumpAndSettle();
    await shot(tester, '10_new_customer');
  });

  testWidgets('settled customer row', (WidgetTester tester) async {
    await pumpApp(tester);
    // Suresh owes nothing, so he sits past the four rows the home list keeps.
    // The customers header opens the full list, which is where he shows.
    await tester.scrollUntilVisible(find.text('All customers'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All customers'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Suresh'), 200,
        scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    await shot(tester, '30_settled_row');
  });
}
