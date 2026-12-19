import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/customer.dart';
import '../models/ledger_transaction.dart';

/// The shop's own SQLite database. The screens read and write this, so the app
/// is instant and works with no internet; [SyncService] copies the same rows
/// to Supabase when there is a connection.
class SutarDb {
  SutarDb._(this._db, this.path);

  final Database _db;
  final String path;

  static const int schemaVersion = 3;
  static const String fileName = 'sutar.db';

  /// The ids of the demo customers the app used to open with.
  static const List<String> sampleCustomerIds = <String>[
    'c-rahul',
    'c-amit',
    'c-suresh',
    'c-mahesh',
    'c-vikram',
    'c-ganesh',
  ];

  static Future<SutarDb> open({String? filePath}) async {
    final String file = filePath ?? p.join(await getDatabasesPath(), fileName);
    final Database db = await openDatabase(
      file,
      version: schemaVersion,
      onConfigure: (Database db) => db.execute('PRAGMA foreign_keys = ON'),
      // A new phone opens an empty shop: no demo customers anywhere.
      onCreate: (Database db, int version) async {
        await _createSchema(db);
      },
      onUpgrade: (Database db, int from, int to) async {
        if (from < 3) {
          // Remove the demo shop from any phone that still has it.
          final String list =
              sampleCustomerIds.map((String id) => "'$id'").join(',');
          await db.rawDelete(
              'DELETE FROM transactions WHERE customer_id IN ($list)');
          await db.rawDelete('DELETE FROM customers WHERE id IN ($list)');
        }
        if (from < 2) {
          for (final String table in <String>['customers', 'transactions']) {
            await db.execute(
                "ALTER TABLE $table ADD COLUMN updated_at TEXT NOT NULL DEFAULT ''");
            await db.execute(
                "ALTER TABLE $table ADD COLUMN deleted INTEGER NOT NULL DEFAULT 0");
            await db.execute(
                "ALTER TABLE $table ADD COLUMN dirty INTEGER NOT NULL DEFAULT 0");
          }
        }
      },
    );
    return SutarDb._(db, file);
  }

  static Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE customers (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        phone TEXT,
        created_at TEXT,
        updated_at TEXT NOT NULL DEFAULT '',
        deleted INTEGER NOT NULL DEFAULT 0,
        dirty INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        customer_id TEXT NOT NULL,
        date TEXT NOT NULL,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        man REAL,
        paid_now REAL NOT NULL DEFAULT 0,
        note TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL DEFAULT '',
        deleted INTEGER NOT NULL DEFAULT 0,
        dirty INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute(
        'CREATE INDEX idx_transactions_customer ON transactions (customer_id)');
    await db
        .execute('CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT)');
  }

  // ------------------------------------------------------------------ reads

  /// Live customers, newest change first is not needed: the store sorts.
  Future<List<Customer>> customers() async {
    final List<Map<String, Object?>> rows = await _db.query('customers',
        where: 'deleted = 0', orderBy: 'name COLLATE NOCASE');
    return rows.map(_customerFromRow).toList();
  }

  Future<List<LedgerTransaction>> transactions() async {
    final List<Map<String, Object?>> rows =
        await _db.query('transactions', where: 'deleted = 0');
    return rows.map(_transactionFromRow).toList();
  }

  Future<Map<String, String>> settings() async {
    final List<Map<String, Object?>> rows = await _db.query('settings');
    return <String, String>{
      for (final Map<String, Object?> row in rows)
        row['key'] as String: (row['value'] as String?) ?? '',
    };
  }

  /// Rows waiting to go up to Supabase.
  Future<List<Map<String, Object?>>> dirtyCustomers() =>
      _db.query('customers', where: 'dirty = 1');

  Future<List<Map<String, Object?>>> dirtyTransactions() =>
      _db.query('transactions', where: 'dirty = 1');

  // ----------------------------------------------------------------- writes

  Future<void> upsertCustomer(Customer customer) async {
    await _db.insert('customers', _customerRow(customer, dirty: true),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteCustomer(String customerId) async {
    final String stamp = DateTime.now().toUtc().toIso8601String();
    await _db.transaction((Transaction txn) async {
      await txn.update(
        'transactions',
        <String, Object?>{'deleted': 1, 'dirty': 1, 'updated_at': stamp},
        where: 'customer_id = ?',
        whereArgs: <Object>[customerId],
      );
      await txn.update(
        'customers',
        <String, Object?>{'deleted': 1, 'dirty': 1, 'updated_at': stamp},
        where: 'id = ?',
        whereArgs: <Object>[customerId],
      );
    });
  }

  Future<void> insertTransaction(LedgerTransaction transaction) async {
    await _db.insert('transactions', _transactionRow(transaction, dirty: true),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> putSetting(String key, String value) async {
    await _db.insert(
      'settings',
      <String, Object?>{'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Used by tests and by the first push, where everything is already up.
  Future<void> markAllClean() async {
    await _db.update('customers', <String, Object?>{'dirty': 0});
    await _db.update('transactions', <String, Object?>{'dirty': 0});
  }

  /// Marks rows as safely in the cloud.
  Future<void> markClean(String table, List<String> ids) async {
    if (ids.isEmpty) return;
    final String list =
        ids.map((String id) => "'${id.replaceAll("'", "''")}'").join(',');
    await _db.rawUpdate('UPDATE $table SET dirty = 0 WHERE id IN ($list)');
  }

  /// Takes one row from the cloud when it is newer than what we hold.
  Future<void> applyRemote(String table, Map<String, Object?> row) async {
    final String id = '${row['id']}';
    final List<Map<String, Object?>> existing = await _db.query(table,
        where: 'id = ?', whereArgs: <Object>[id], limit: 1);
    final String remoteStamp = '${row['updated_at'] ?? ''}';
    if (existing.isNotEmpty) {
      final String localStamp = '${existing.first['updated_at'] ?? ''}';
      final bool localDirty = (existing.first['dirty'] as int? ?? 0) == 1;
      if (localDirty && localStamp.compareTo(remoteStamp) >= 0) return;
      if (localStamp.compareTo(remoteStamp) > 0) return;
    }
    await _db.insert(
      table,
      table == 'customers'
          ? _remoteCustomerRow(row)
          : _remoteTransactionRow(row),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> replaceAll({
    required List<Customer> customers,
    required List<LedgerTransaction> transactions,
  }) async {
    await _db.transaction((Transaction txn) async {
      await txn.delete('transactions');
      await txn.delete('customers');
      for (final Customer c in customers) {
        await txn.insert('customers', _customerRow(c, dirty: true));
      }
      for (final LedgerTransaction t in transactions) {
        await txn.insert('transactions', _transactionRow(t, dirty: true));
      }
    });
  }

  Future<void> close() => _db.close();

  // ------------------------------------------------------------------ rows

  static String _nowStamp() => DateTime.now().toUtc().toIso8601String();

  static Map<String, Object?> _customerRow(Customer c, {bool dirty = true}) =>
      <String, Object?>{
        'id': c.id,
        'name': c.name,
        'phone': c.phone,
        'created_at': c.createdAt?.toIso8601String(),
        'updated_at': _nowStamp(),
        'deleted': 0,
        'dirty': dirty ? 1 : 0,
      };

  static Customer _customerFromRow(Map<String, Object?> row) => Customer(
        id: row['id'] as String,
        name: row['name'] as String,
        phone: row['phone'] as String?,
        createdAt: _parseDate(row['created_at'] as String?),
      );

  static Map<String, Object?> _transactionRow(LedgerTransaction t,
          {bool dirty = true}) =>
      <String, Object?>{
        'id': t.id,
        'customer_id': t.customerId,
        'date': t.date.toIso8601String(),
        'type': t.type.name,
        'amount': t.amount,
        'man': t.man,
        'paid_now': t.paidNow,
        'note': t.note,
        'created_at': t.createdAt.toIso8601String(),
        'updated_at': _nowStamp(),
        'deleted': 0,
        'dirty': dirty ? 1 : 0,
      };

  static LedgerTransaction _transactionFromRow(Map<String, Object?> row) {
    final String type = (row['type'] as String?) ?? 'pending';
    return LedgerTransaction(
      id: row['id'] as String,
      customerId: row['customer_id'] as String,
      date: _parseDate(row['date'] as String?) ?? DateTime.now(),
      type: type == 'paid' ? TxType.paid : TxType.pending,
      amount: (row['amount'] as num?)?.toDouble() ?? 0,
      man: (row['man'] as num?)?.toDouble(),
      paidNow: (row['paid_now'] as num?)?.toDouble() ?? 0,
      note: row['note'] as String?,
      createdAt: _parseDate(row['created_at'] as String?) ?? DateTime.now(),
    );
  }

  static Map<String, Object?> _remoteCustomerRow(Map<String, Object?> row) =>
      <String, Object?>{
        'id': '${row['id']}',
        'name': '${row['name']}',
        'phone': row['phone'],
        'created_at': row['created_at'],
        'updated_at': '${row['updated_at'] ?? ''}',
        'deleted': row['deleted'] == true ? 1 : 0,
        'dirty': 0,
      };

  static Map<String, Object?> _remoteTransactionRow(Map<String, Object?> row) =>
      <String, Object?>{
        'id': '${row['id']}',
        'customer_id': '${row['customer_id']}',
        'date': '${row['date']}',
        'type': '${row['type']}',
        'amount': (row['amount'] as num?)?.toDouble() ?? 0,
        'man': (row['man'] as num?)?.toDouble(),
        'paid_now': (row['paid_now'] as num?)?.toDouble() ?? 0,
        'note': row['note'],
        'created_at': '${row['created_at']}',
        'updated_at': '${row['updated_at'] ?? ''}',
        'deleted': row['deleted'] == true ? 1 : 0,
        'dirty': 0,
      };

  static DateTime? _parseDate(String? value) =>
      value == null ? null : DateTime.tryParse(value);
}
