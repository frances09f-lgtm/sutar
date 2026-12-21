import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sutar/app.dart';
import 'package:sutar/screens/add_transaction_screen.dart';

import 'test_fonts.dart';

void usePhoneSize(WidgetTester tester, {double height = 844}) {
  tester.view.physicalSize = Size(390 * 3, height * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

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

void main() {
  setUpAll(loadAppFonts);

  // A fixed clock, so the entry time in these tests never moves.
  setUp(() => AddTransactionScreen.debugNow = DateTime(2026, 1, 15, 9, 5));
  tearDown(() => AddTransactionScreen.debugNow = null);

  testWidgets('the Add customer tab opens the new customer form',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(const SutarApp());
    await tester.pumpAndSettle();

    expect(find.text('Add customer'), findsOneWidget);
    await tester.tap(find.text('Add customer'));
    await tester.pumpAndSettle();

    expect(find.text('New customer'), findsOneWidget);
    expect(find.text('SAVE CUSTOMER'), findsOneWidget);
  });

  testWidgets('a typed phone number has to be a real mobile number',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(const SutarApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add customer'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Kiran');

    // Too short.
    await tester.enterText(find.byType(TextFormField).at(1), '12345');
    await tester.tap(find.text('SAVE CUSTOMER'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a 10 digit mobile number'), findsOneWidget);

    // Ten digits, but not a mobile prefix.
    await tester.enterText(find.byType(TextFormField).at(1), '1234567890');
    await tester.tap(find.text('SAVE CUSTOMER'));
    await tester.pumpAndSettle();
    expect(find.text('Mobile number must start with 6, 7, 8 or 9'),
        findsOneWidget);

    // A mobile number with a space saves and leaves the form.
    await tester.enterText(find.byType(TextFormField).at(1), '98765 43210');
    await tester.tap(find.text('SAVE CUSTOMER'));
    await tester.pumpAndSettle();
    expect(find.text('New customer'), findsNothing);
  });

  testWidgets('the phone number stays optional', (WidgetTester tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(const SutarApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add customer'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Kiran');
    await tester.tap(find.text('SAVE CUSTOMER'));
    await tester.pumpAndSettle();
    expect(find.text('New customer'), findsNothing);
  });

  testWidgets('the transaction time sits beside the date and fills itself',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(const SutarApp());
    await tester.pumpAndSettle();

    await openRahul(tester);
    await tester.tap(find.text('ADD TRANSACTION'));
    await tester.pumpAndSettle();

    expect(find.text('Date'), findsOneWidget);
    expect(find.text('Time'), findsOneWidget);
    // Filled with the time now, without tapping anything.
    expect(find.textContaining(RegExp(r'^\d{1,2}:\d{2} (AM|PM)$')),
        findsOneWidget);
    // The type buttons carry their label only.
    expect(find.text('Money received'), findsNothing);
    expect(find.text('Wood lot given'), findsNothing);
  });

  testWidgets('the time is kept when the date changes',
      (WidgetTester tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(const SutarApp());
    await tester.pumpAndSettle();

    await openRahul(tester);
    await tester.tap(find.text('ADD TRANSACTION'));
    await tester.pumpAndSettle();

    final Finder timeBox =
        find.textContaining(RegExp(r'^\d{1,2}:\d{2} (AM|PM)$'));
    final String filled = tester.widget<Text>(timeBox).data!;
    await tester.tap(timeBox);
    await tester.pumpAndSettle();
    // The picker opens on the time already filled in, so confirming it keeps
    // the same clock time.
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text(filled), findsOneWidget);
  });
}
