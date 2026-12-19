import 'package:flutter_test/flutter_test.dart';
import 'package:sutar/models/balance_status.dart';
import 'package:sutar/models/ledger_transaction.dart';
import 'package:sutar/state/ledger_store.dart';

void main() {
  group('balances', () {
    late LedgerStore store;

    setUp(() => store = LedgerStore());

    test('sample customers carry the expected balances', () {
      expect(store.balanceOf('c-rahul'), 12000);
      expect(store.balanceOf('c-amit'), 2000);
      expect(store.balanceOf('c-suresh'), 0);
      expect(store.balanceOf('c-mahesh'), 5000);
      for (final customer in store.customers) {
        expect(store.balanceOf(customer.id), greaterThanOrEqualTo(0));
      }
    });

    test('totals add up', () {
      expect(store.totalPending, 31000);
      expect(store.totalWoodValue, 56600);
      expect(store.totalReceived, 25600);
      expect(store.totalWoodValue - store.totalReceived, store.totalPending);
      expect(store.customerCount, 6);
      expect(store.settledCount, 1);
    });

    test('a part payment inside a pending lot reduces the amount owed', () {
      final double before = store.balanceOf('c-rahul');
      store.addTransaction(
        customerId: 'c-rahul',
        type: TxType.pending,
        date: DateTime(2026, 12, 19),
        amount: 4000,
        man: 5,
        paidNow: 1000,
      );
      expect(store.balanceOf('c-rahul'), before + 3000);
    });

    test('a payment can settle an account and never go below zero', () {
      store.addTransaction(
        customerId: 'c-rahul',
        type: TxType.paid,
        date: DateTime(2026, 12, 19),
        amount: 12000,
      );
      expect(store.balanceOf('c-rahul'), 0);

      store.addTransaction(
        customerId: 'c-rahul',
        type: TxType.paid,
        date: DateTime(2026, 12, 19),
        amount: 2000,
      );
      expect(store.balanceOf('c-rahul'), 0);
      expect(statusForBalance(store.balanceOf('c-rahul')).label, 'Paid');
    });

    test('running balance is recorded after every entry', () {
      final Map<String, double> running = store.runningBalances('c-rahul');
      expect(running['t-rahul-1'], 15000);
      expect(running['t-rahul-2'], 12000);
    });

    test('pending list only holds customers who owe money', () {
      final List<String> names =
          store.pendingCustomers().map((c) => c.name).toList();
      expect(names.first, 'Rahul');
      expect(names.contains('Suresh'), isFalse);
      expect(names, <String>['Rahul', 'Vikram', 'Mahesh', 'Ganesh', 'Amit']);
    });

    test('new customers start settled and can be edited', () async {
      final customer = await store.addCustomer(name: 'Kiran', phone: '90000 11111');
      expect(store.balanceOf(customer.id), 0);
      await store.updateCustomer(customer.id, name: 'Kiran Patil', phone: '');
      expect(store.customerById(customer.id)!.name, 'Kiran Patil');
      expect(store.customerById(customer.id)!.phone, isNull);
    });
  });
}
