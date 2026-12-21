import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sutar/app.dart';

import 'test_fonts.dart';

void usePhoneSize(WidgetTester tester, {double height = 844}) {
  tester.view.physicalSize = Size(390 * 3, height * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('home shows the ledger totals and customer list', (WidgetTester tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(const SutarApp());
    await tester.pumpAndSettle();

    expect(find.text('SUTAR'), findsOneWidget);
    expect(find.text('Total pending'), findsWidgets);
    expect(find.text('₹31,000'), findsWidgets);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -280));
    await tester.pumpAndSettle();
    expect(find.text('Rahul'), findsOneWidget);
  });

  testWidgets('a settled customer row shows what was received, not zero', (WidgetTester tester) async {
    usePhoneSize(tester, height: 1000);
    await tester.pumpWidget(const SutarApp());
    await tester.pumpAndSettle();

    // Suresh owes nothing, so he sits past the four rows the home list keeps.
    // The customers header opens the full list.
    await tester.scrollUntilVisible(find.text('All customers'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('All customers'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Suresh'), 200,
        scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    expect(find.text('Suresh'), findsOneWidget);
    // Suresh paid 15,000 and owes nothing: the row shows the money received.
    expect(find.text('₹15,000'), findsWidgets);
    expect(find.text('₹0'), findsNothing);
  });

  testWidgets('adding a pending lot updates the customer balance', (WidgetTester tester) async {
    usePhoneSize(tester, height: 1000);
    await tester.pumpWidget(const SutarApp());
    await tester.pumpAndSettle();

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
    await tester.pumpAndSettle();
    expect(find.text('Transaction history'), findsOneWidget);
    expect(find.text('₹12,000'), findsWidgets);

    await tester.tap(find.text('ADD TRANSACTION'));
    await tester.pumpAndSettle();

    final Finder fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '5');
    await tester.enterText(fields.at(1), '4000');
    await tester.enterText(fields.at(2), '1000');
    await tester.pumpAndSettle();

    expect(find.text('200 kg'), findsWidgets);
    expect(find.text('₹3,000'), findsWidgets);

    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SAVE TRANSACTION'));
    await tester.pumpAndSettle();

    expect(find.text('₹15,000'), findsWidgets);
  });

  testWidgets('paid transactions reduce the balance', (WidgetTester tester) async {
    usePhoneSize(tester, height: 1000);
    await tester.pumpWidget(const SutarApp());
    await tester.pumpAndSettle();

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
    await tester.pumpAndSettle();
    await tester.tap(find.text('ADD TRANSACTION'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('PAID'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), '7000');
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SAVE TRANSACTION'));
    await tester.pumpAndSettle();

    expect(find.text('₹5,000'), findsWidgets);
  });

  testWidgets('bottom navigation reaches Pending and Summary', (WidgetTester tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(const SutarApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.receipt_long_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Customers who still owe you money'), findsOneWidget);
    expect(find.text('Highest pending first'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.pie_chart_outline_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Customer balances'), findsOneWidget);
    expect(find.text('Wood value'), findsOneWidget);
  });

  testWidgets('new customer form opens the new customer page', (WidgetTester tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(const SutarApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('ADD NEW CUSTOMER'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Kiran');
    await tester.tap(find.text('SAVE CUSTOMER'));
    await tester.pumpAndSettle();

    // Saving lands back on the home list, not on the details screen.
    expect(find.text('Current balance'), findsNothing);
    // Kiran has no entries yet, so he sits past the four rows home keeps.
    await tester.scrollUntilVisible(find.text('All customers'), 200,
        scrollable: find.byType(Scrollable).first);
    // Clear of the bottom bar, which the header reaches on a short screen.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All customers'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Kiran'), 200,
        scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    expect(find.text('Kiran'), findsOneWidget);
  });

  testWidgets('home keeps four customers and the chevron opens the full list',
      (WidgetTester tester) async {
    usePhoneSize(tester, height: 1000);
    await tester.pumpWidget(const SutarApp());
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('All customers'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();

    // Six customers in the sample ledger, pending first: home keeps four.
    expect(find.text('Rahul'), findsOneWidget);
    expect(find.text('Vikram'), findsOneWidget);
    expect(find.text('Mahesh'), findsOneWidget);
    expect(find.text('Ganesh'), findsOneWidget);
    expect(find.text('Amit'), findsNothing);
    expect(find.text('Suresh'), findsNothing);

    await tester.tap(find.text('All customers'));
    await tester.pumpAndSettle();

    // The full list has all six, and a search box to find them faster.
    expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
    await tester.scrollUntilVisible(find.text('Suresh'), 200,
        scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    expect(find.text('Amit'), findsOneWidget);
    expect(find.text('Suresh'), findsOneWidget);
  });

  testWidgets('home carries no search box and no month card',
      (WidgetTester tester) async {
    usePhoneSize(tester, height: 1000);
    await tester.pumpWidget(const SutarApp());
    await tester.pumpAndSettle();

    expect(find.text('Search customer'), findsNothing);
    expect(find.text('New customers'), findsNothing);
    expect(find.text('Wood sold'), findsNothing);
    expect(find.text('View report'), findsNothing);
    expect(find.textContaining('entries yet today'), findsNothing);

    // What stays: the totals, the add button, the list and its chevron.
    expect(find.text('Total pending'), findsWidgets);
    expect(find.text('ADD NEW CUSTOMER'), findsOneWidget);
    expect(find.text('All customers'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
  });

  testWidgets('the month report opens from the Summary tab',
      (WidgetTester tester) async {
    usePhoneSize(tester, height: 1000);
    await tester.pumpWidget(const SutarApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.pie_chart_outline_rounded));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('View report'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('View report'));
    await tester.pumpAndSettle();

    expect(find.text('Monthly report'), findsOneWidget);
    expect(find.text('Money received'), findsWidgets);
  });

  testWidgets('typing the size fills the amount at the shop rate',
      (WidgetTester tester) async {
    usePhoneSize(tester, height: 1000);
    await tester.pumpWidget(const SutarApp());
    await tester.pumpAndSettle();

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
    await tester.tap(find.text('ADD TRANSACTION'));
    await tester.pumpAndSettle();

    // Default shop rate is 360 a मन, so 5 मन fills 1,800.
    await tester.enterText(find.byType(TextFormField).at(0), '5');
    await tester.pumpAndSettle();
    expect(find.text('₹1,800'), findsWidgets);

    // Typing a different price keeps it when the size changes again.
    await tester.enterText(find.byType(TextFormField).at(1), '2000');
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '6');
    await tester.pumpAndSettle();
    expect(find.text('₹2,000'), findsWidgets);

    // Clearing the amount hands it back to the shop rate.
    await tester.enterText(find.byType(TextFormField).at(1), '');
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '10');
    await tester.pumpAndSettle();
    expect(find.text('₹3,600'), findsWidgets);
  });
}
