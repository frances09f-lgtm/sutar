import 'package:flutter/foundation.dart';

import '../data/sample_data.dart';
import '../data/sutar_db.dart';
import '../data/sync_service.dart';
import '../models/customer.dart';
import '../models/ledger_transaction.dart';
import '../utils/period.dart';

class LedgerStore extends ChangeNotifier {
  LedgerStore({
    List<Customer>? customers,
    List<LedgerTransaction>? transactions,
    this.db,
  })  : _customers = List<Customer>.of(customers ?? SampleData.customers()),
        _transactions = List<LedgerTransaction>.of(
            transactions ?? SampleData.transactions());

  /// Where the shop's records live. Null in tests, which run on sample data.
  final SutarDb? db;

  /// Cloud copy. Null in tests.
  SyncService? sync;

  void attachSync(SyncService value) {
    sync = value;
    value.onRemoteChanged = reload;
  }

  /// Re-reads the local database after the cloud copy brought something new.
  Future<void> reload() async {
    final SutarDb? database = db;
    if (database == null) return;
    final List<Customer> people = await database.customers();
    final List<LedgerTransaction> entries = await database.transactions();
    _customers
      ..clear()
      ..addAll(people);
    _transactions
      ..clear()
      ..addAll(entries);
    notifyListeners();
  }

  /// Reads the saved shop back from the database.
  static Future<LedgerStore> load(SutarDb db) async {
    return LedgerStore(
      customers: await db.customers(),
      transactions: await db.transactions(),
      db: db,
    );
  }

  int _seq = 0;

  final List<Customer> _customers;
  final List<LedgerTransaction> _transactions;

  List<Customer> get customers => List<Customer>.unmodifiable(_customers);

  List<LedgerTransaction> get allTransactions =>
      List<LedgerTransaction>.unmodifiable(_transactions);

  int get customerCount => _customers.length;

  Customer? customerById(String id) {
    for (final Customer c in _customers) {
      if (c.id == id) return c;
    }
    return null;
  }

  // ---------------------------------------------------------------- balances

  /// What the customer still owes. A payment bigger than the dues simply
  /// settles the account, so the balance never goes below zero.
  double balanceOf(String customerId) {
    double balance = 0;
    for (final LedgerTransaction t in _transactions) {
      if (t.customerId == customerId) balance += t.balanceDelta;
    }
    return balance > 0 ? balance : 0;
  }

  double get totalPending {
    double total = 0;
    for (final Customer c in _customers) {
      final double b = balanceOf(c.id);
      if (b > 0) total += b;
    }
    return total;
  }

  /// Customers who have cleared what they owed. A brand new customer with no
  /// entries is not counted here.
  int get settledCount {
    int count = 0;
    for (final Customer c in _customers) {
      if (transactionsFor(c.id).isEmpty) continue;
      if (balanceOf(c.id) <= 0.5) count += 1;
    }
    return count;
  }

  /// Customers added but with nothing on their account yet.
  int get emptyAccountCount {
    int count = 0;
    for (final Customer c in _customers) {
      if (transactionsFor(c.id).isEmpty) count += 1;
    }
    return count;
  }

  double get totalWoodValue {
    double total = 0;
    for (final LedgerTransaction t in _transactions) {
      if (t.isPending) total += t.amount;
    }
    return total;
  }

  double get totalReceived {
    double total = 0;
    for (final LedgerTransaction t in _transactions) {
      total += t.received;
    }
    return total;
  }

  // ------------------------------------------------------------ transactions

  /// Newest first.
  List<LedgerTransaction> transactionsFor(String customerId) {
    final List<LedgerTransaction> list = _transactions
        .where((LedgerTransaction t) => t.customerId == customerId)
        .toList();
    list.sort(_newestFirst);
    return list;
  }

  /// Oldest first - used for running balances.
  List<LedgerTransaction> transactionsChronological(String customerId) {
    final List<LedgerTransaction> list = _transactions
        .where((LedgerTransaction t) => t.customerId == customerId)
        .toList();
    list.sort(_oldestFirst);
    return list;
  }

  LedgerTransaction? lastTransactionFor(String customerId) {
    final List<LedgerTransaction> list = transactionsFor(customerId);
    return list.isEmpty ? null : list.first;
  }

  /// Total value of the wood lots given to this customer.
  double woodValueFor(String customerId) {
    double total = 0;
    for (final LedgerTransaction t in transactionsFor(customerId)) {
      if (t.isPending) total += t.amount;
    }
    return total;
  }

  /// Date of the oldest lot this customer still owes on - what the payment
  /// reminders count their days from.
  DateTime? oldestPendingDateFor(String customerId) {
    DateTime? oldest;
    for (final LedgerTransaction t in transactionsFor(customerId)) {
      if (!t.isPending) continue;
      if (oldest == null || t.date.isBefore(oldest)) oldest = t.date;
    }
    return oldest;
  }

  /// Total wood quantity in मन given to this customer, over all lots.
  double manSoldFor(String customerId) {
    double total = 0;
    for (final LedgerTransaction t in transactionsFor(customerId)) {
      if (t.isPending) total += t.man ?? 0;
    }
    return total;
  }

  /// Total money received from this customer, part payments included.
  double receivedFor(String customerId) {
    double total = 0;
    for (final LedgerTransaction t in transactionsFor(customerId)) {
      total += t.received;
    }
    return total;
  }

  /// Lot quantity in मन of the most recent wood lot, if any.
  double? lastLotManFor(String customerId) {
    for (final LedgerTransaction t in transactionsFor(customerId)) {
      if (t.isPending && t.man != null) return t.man;
    }
    return null;
  }

  /// Date of the wood lot the customer still owes on - the newest PENDING
  /// entry, not the newest payment.
  DateTime? pendingLotDateFor(String customerId) {
    for (final LedgerTransaction t in transactionsFor(customerId)) {
      if (t.isPending) return t.date;
    }
    return null;
  }

  /// Balance right after each transaction, keyed by transaction id.
  Map<String, double> runningBalances(String customerId) {
    final Map<String, double> result = <String, double>{};
    double balance = 0;
    for (final LedgerTransaction t in transactionsChronological(customerId)) {
      balance += t.balanceDelta;
      result[t.id] = balance;
    }
    return result;
  }

  static int _newestFirst(LedgerTransaction a, LedgerTransaction b) {
    final int byDate = b.date.compareTo(a.date);
    if (byDate != 0) return byDate;
    return b.createdAt.compareTo(a.createdAt);
  }

  static int _oldestFirst(LedgerTransaction a, LedgerTransaction b) {
    final int byDate = a.date.compareTo(b.date);
    if (byDate != 0) return byDate;
    return a.createdAt.compareTo(b.createdAt);
  }

  // ---------------------------------------------------------------- searches

  List<Customer> searchCustomers(String query, {bool onlyPending = false}) {
    final String q = query.trim().toLowerCase();
    List<Customer> list = _customers.where((Customer c) {
      if (onlyPending && balanceOf(c.id) <= 0.5) return false;
      if (q.isEmpty) return true;
      final bool nameHit = c.name.toLowerCase().contains(q);
      final bool phoneHit =
          (c.phone ?? '').replaceAll(' ', '').contains(q.replaceAll(' ', ''));
      return nameHit || phoneHit;
    }).toList();

    if (onlyPending) {
      list.sort((Customer a, Customer b) =>
          balanceOf(b.id).compareTo(balanceOf(a.id)));
    } else {
      list.sort((Customer a, Customer b) =>
          a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    }
    return list;
  }

  /// Pending customers first, then the rest by name.
  List<Customer> customersPendingFirst(String query) {
    final List<Customer> list = searchCustomers(query);
    list.sort((Customer a, Customer b) {
      final double ba = balanceOf(a.id);
      final double bb = balanceOf(b.id);
      if ((ba > 0.5) != (bb > 0.5)) return ba > 0.5 ? -1 : 1;
      if (ba > 0.5 && bb > 0.5) return bb.compareTo(ba);
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return list;
  }

  // --------------------------------------------------------- period totals

  /// What is still owed on business done inside [range]: lots dated in the
  /// window, less the payments received in it, never below zero per customer.
  double pendingInRange(PeriodRange range) {
    double total = 0;
    for (final Customer c in _customers) {
      double balance = 0;
      for (final LedgerTransaction t in _transactions) {
        if (t.customerId != c.id || !range.contains(t.date)) continue;
        balance += t.balanceDelta;
      }
      if (balance > 0) total += balance;
    }
    return total;
  }

  int pendingCustomersInRange(PeriodRange range) {
    int count = 0;
    for (final Customer c in _customers) {
      double balance = 0;
      for (final LedgerTransaction t in _transactions) {
        if (t.customerId != c.id || !range.contains(t.date)) continue;
        balance += t.balanceDelta;
      }
      if (balance > 0) count += 1;
    }
    return count;
  }

  /// Money received inside the window, part payments included.
  double receivedInRange(PeriodRange range) {
    double total = 0;
    for (final LedgerTransaction t in _transactions) {
      if (range.contains(t.date)) total += t.received;
    }
    return total;
  }

  /// Customers with any entry in the window.
  int customersInRange(PeriodRange range) {
    final Set<String> ids = <String>{};
    for (final LedgerTransaction t in _transactions) {
      if (range.contains(t.date)) ids.add(t.customerId);
    }
    return ids.length;
  }

  // ------------------------------------------------------------ month stats

  bool _inMonth(DateTime d, DateTime month) =>
      d.year == month.year && d.month == month.month;

  double receivedInMonth(DateTime month) {
    double total = 0;
    for (final LedgerTransaction t in _transactions) {
      if (_inMonth(t.date, month)) total += t.received;
    }
    return total;
  }

  double woodValueInMonth(DateTime month) {
    double total = 0;
    for (final LedgerTransaction t in _transactions) {
      if (t.isPending && _inMonth(t.date, month)) total += t.amount;
    }
    return total;
  }

  double woodSoldManInMonth(DateTime month) {
    double total = 0;
    for (final LedgerTransaction t in _transactions) {
      if (t.isPending && _inMonth(t.date, month)) total += t.man ?? 0;
    }
    return total;
  }

  int newCustomersInMonth(DateTime month) {
    int count = 0;
    for (final Customer c in _customers) {
      final DateTime? created = c.createdAt;
      if (created != null && _inMonth(created, month)) count += 1;
    }
    return count;
  }

  List<LedgerTransaction> transactionsInMonth(DateTime month) {
    final List<LedgerTransaction> list = _transactions
        .where((LedgerTransaction t) => _inMonth(t.date, month))
        .toList();
    list.sort(_newestFirst);
    return list;
  }

  /// Customers who owe money, highest pending first.
  List<Customer> pendingCustomers() {
    final List<Customer> list =
        _customers.where((Customer c) => balanceOf(c.id) > 0.5).toList();
    list.sort(
        (Customer a, Customer b) => balanceOf(b.id).compareTo(balanceOf(a.id)));
    return list;
  }

  // ------------------------------------------------------------------ writes

  /// Restores a backup: memory and database together.
  Future<void> replaceAll({
    required List<Customer> customers,
    required List<LedgerTransaction> transactions,
  }) async {
    _customers
      ..clear()
      ..addAll(customers);
    _transactions
      ..clear()
      ..addAll(transactions);
    notifyListeners();
    await db?.replaceAll(customers: customers, transactions: transactions);
  }

  String _newId(String prefix) {
    _seq += 1;
    return '$prefix-${DateTime.now().microsecondsSinceEpoch}-$_seq';
  }

  Future<Customer> addCustomer({required String name, String? phone}) async {
    final Customer customer = Customer(
      id: _newId('c'),
      name: name.trim(),
      phone: (phone == null || phone.trim().isEmpty) ? null : phone.trim(),
      createdAt: DateTime.now(),
    );
    _customers.add(customer);
    notifyListeners();
    await db?.upsertCustomer(customer);
    sync?.scheduleSync();
    return customer;
  }

  Future<void> updateCustomer(String id,
      {required String name, String? phone}) async {
    final int index = _customers.indexWhere((Customer c) => c.id == id);
    if (index == -1) return;
    final Customer updated = Customer(
      id: _customers[index].id,
      name: name.trim(),
      phone: (phone == null || phone.trim().isEmpty) ? null : phone.trim(),
      createdAt: _customers[index].createdAt,
    );
    _customers[index] = updated;
    notifyListeners();
    await db?.upsertCustomer(updated);
    sync?.scheduleSync();
  }

  /// Removes the customer and every entry on their account.
  Future<void> deleteCustomer(String id) async {
    _customers.removeWhere((Customer c) => c.id == id);
    _transactions.removeWhere((LedgerTransaction t) => t.customerId == id);
    notifyListeners();
    await db?.deleteCustomer(id);
    sync?.scheduleSync();
  }

  Future<LedgerTransaction> addTransaction({
    required String customerId,
    required TxType type,
    required DateTime date,
    required double amount,
    double? man,
    double paidNow = 0,
    String? note,
  }) async {
    final LedgerTransaction tx = LedgerTransaction(
      id: _newId('t'),
      customerId: customerId,
      date: date,
      type: type,
      amount: amount,
      man: type == TxType.pending ? man : null,
      paidNow: type == TxType.pending ? paidNow : 0,
      note: (note == null || note.trim().isEmpty) ? null : note.trim(),
      createdAt: DateTime.now(),
    );
    _transactions.add(tx);
    notifyListeners();
    await db?.insertTransaction(tx);
    sync?.scheduleSync();
    return tx;
  }
}
