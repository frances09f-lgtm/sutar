enum TxType { paid, pending }

class LedgerTransaction {
  const LedgerTransaction({
    required this.id,
    required this.customerId,
    required this.date,
    required this.type,
    required this.amount,
    this.man,
    this.paidNow = 0,
    this.note,
    required this.createdAt,
  });

  /// Amount received against earlier dues (PAID transaction).
  /// For a PENDING transaction [amount] is the value of the wood lot.
  final String id;
  final String customerId;
  final DateTime date;
  final TxType type;

  /// PAID: money received. PENDING: total value of the wood lot.
  final double amount;

  /// Lot quantity in मन (PENDING only).
  final double? man;

  /// Part payment taken at the time of a PENDING transaction.
  final double paidNow;

  final String? note;
  final DateTime createdAt;

  bool get isPaid => type == TxType.paid;
  bool get isPending => type == TxType.pending;

  double get kg => (man ?? 0) * 40;

  /// Amount that remains owed from this transaction.
  double get pendingRemainder => isPending ? (amount - paidNow) : 0;

  /// Total money received through this transaction.
  double get received => isPending ? paidNow : amount;

  /// Effect on the customer balance.
  double get balanceDelta => isPending ? pendingRemainder : -amount;

  /// Display amount: what the customer sees as the headline of the entry.
  double get headlineAmount => isPending ? amount : amount;
}
