import '../models/customer.dart';
import '../models/ledger_transaction.dart';

class SampleData {
  SampleData._();

  static List<Customer> customers() => <Customer>[
        Customer(
            id: 'c-rahul',
            name: 'Rahul',
            phone: '98220 11223',
            createdAt: DateTime(2026, 11, 2)),
        Customer(
            id: 'c-amit',
            name: 'Amit',
            phone: '98501 44889',
            createdAt: DateTime(2026, 11, 20)),
        Customer(
            id: 'c-suresh', name: 'Suresh', createdAt: DateTime(2026, 11, 10)),
        Customer(
            id: 'c-mahesh',
            name: 'Mahesh',
            phone: '97650 33221',
            createdAt: DateTime(2026, 12, 1)),
        Customer(
            id: 'c-vikram',
            name: 'Vikram',
            phone: '99231 88765',
            createdAt: DateTime(2026, 11, 22)),
        Customer(
            id: 'c-ganesh',
            name: 'Ganesh',
            phone: '90280 55443',
            createdAt: DateTime(2026, 12, 5)),
      ];

  static List<LedgerTransaction> transactions() {
    return <LedgerTransaction>[
      // Rahul - 12,000 pending
      LedgerTransaction(
        id: 't-rahul-1',
        customerId: 'c-rahul',
        date: DateTime(2026, 11, 14),
        type: TxType.pending,
        amount: 15000,
        man: 10,
        note: 'Teak lot, 10 मन',
        createdAt: DateTime(2026, 11, 14, 10, 30),
      ),
      LedgerTransaction(
        id: 't-rahul-2',
        customerId: 'c-rahul',
        date: DateTime(2026, 12, 2),
        type: TxType.paid,
        amount: 3000,
        note: 'Cash received',
        createdAt: DateTime(2026, 12, 2, 18, 5),
      ),

      // Amit - 2,000 pending
      LedgerTransaction(
        id: 't-amit-1',
        customerId: 'c-amit',
        date: DateTime(2026, 11, 20),
        type: TxType.pending,
        amount: 5000,
        man: 5,
        note: 'Sagwan lot',
        createdAt: DateTime(2026, 11, 20, 9, 15),
      ),
      LedgerTransaction(
        id: 't-amit-2',
        customerId: 'c-amit',
        date: DateTime(2026, 12, 5),
        type: TxType.paid,
        amount: 3000,
        note: 'UPI transfer',
        createdAt: DateTime(2026, 12, 5, 12, 40),
      ),

      // Suresh - settled
      LedgerTransaction(
        id: 't-suresh-1',
        customerId: 'c-suresh',
        date: DateTime(2026, 11, 10),
        type: TxType.pending,
        amount: 15000,
        man: 15,
        note: 'Door frames order',
        createdAt: DateTime(2026, 11, 10, 11, 0),
      ),
      LedgerTransaction(
        id: 't-suresh-2',
        customerId: 'c-suresh',
        date: DateTime(2026, 11, 28),
        type: TxType.paid,
        amount: 15000,
        note: 'Full settlement',
        createdAt: DateTime(2026, 11, 28, 17, 20),
      ),

      // Mahesh - 5,000 pending (part payment taken with the lot)
      LedgerTransaction(
        id: 't-mahesh-1',
        customerId: 'c-mahesh',
        date: DateTime(2026, 12, 8),
        type: TxType.pending,
        amount: 6000,
        man: 5,
        paidNow: 1000,
        note: 'Part payment given at delivery',
        createdAt: DateTime(2026, 12, 8, 15, 45),
      ),

      // Vikram - 8,000 pending
      LedgerTransaction(
        id: 't-vikram-1',
        customerId: 'c-vikram',
        date: DateTime(2026, 11, 22),
        type: TxType.pending,
        amount: 9600,
        man: 8,
        paidNow: 1600,
        note: '8 मन teak',
        createdAt: DateTime(2026, 11, 22, 10, 10),
      ),

      // Ganesh - 4,000 pending
      LedgerTransaction(
        id: 't-ganesh-1',
        customerId: 'c-ganesh',
        date: DateTime(2026, 12, 12),
        type: TxType.pending,
        amount: 6000,
        man: 5,
        paidNow: 2000,
        note: 'Part payment on delivery',
        createdAt: DateTime(2026, 12, 12, 13, 25),
      ),
    ];
  }
}
