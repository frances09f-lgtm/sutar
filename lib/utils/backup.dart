import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/customer.dart';
import '../models/ledger_transaction.dart';
import '../state/ledger_store.dart';
import '../state/settings_store.dart';
import '../utils/formatters.dart';

/// Everything that leaves the phone: the backup file, the report files, and
/// reading a backup back in. No network anywhere in here.
class BackupService {
  BackupService._();

  static const int formatVersion = 1;

  static String _stamp([DateTime? now]) {
    final DateTime d = now ?? DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${d.year}${two(d.month)}${two(d.day)}-${two(d.hour)}${two(d.minute)}';
  }

  static Future<Directory> _outDir() async {
    final Directory dir = await getTemporaryDirectory();
    final Directory out = Directory(p.join(dir.path, 'sutar-exports'));
    if (!await out.exists()) await out.create(recursive: true);
    return out;
  }

  // ---------------------------------------------------------------- backup

  static Future<File> writeBackup({
    required LedgerStore store,
    required SettingsStore settings,
  }) async {
    final Directory dir = await _outDir();
    final File file = File(p.join(dir.path, 'sutar-backup-${_stamp()}.json'));
    final Map<String, Object?> data = <String, Object?>{
      'app': 'SUTAR',
      'format': formatVersion,
      'exported_at': DateTime.now().toIso8601String(),
      'settings': settings.toBackup(),
      'customers': store.customers
          .map((Customer c) => <String, Object?>{
                'id': c.id,
                'name': c.name,
                'phone': c.phone,
                'created_at': c.createdAt?.toIso8601String(),
              })
          .toList(),
      'transactions': store.allTransactions
          .map((LedgerTransaction t) => <String, Object?>{
                'id': t.id,
                'customer_id': t.customerId,
                'date': t.date.toIso8601String(),
                'type': t.type.name,
                'amount': t.amount,
                'man': t.man,
                'paid_now': t.paidNow,
                'note': t.note,
                'created_at': t.createdAt.toIso8601String(),
              })
          .toList(),
    };
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(data));
    return file;
  }

  // --------------------------------------------------------------- reports

  static Future<File> writeCustomersCsv(LedgerStore store) async {
    final Directory dir = await _outDir();
    final File file = File(p.join(dir.path, 'sutar-customers-${_stamp()}.csv'));
    final StringBuffer out = StringBuffer();
    out.writeln('Customer,Phone,Pending,Wood sold (मन),Received');
    for (final Customer c in store.customersPendingFirst('')) {
      out.writeln(<String>[
        _csv(c.name),
        _csv(c.phone ?? ''),
        store.balanceOf(c.id).toStringAsFixed(2),
        store.manSoldFor(c.id).toStringAsFixed(2),
        store.receivedFor(c.id).toStringAsFixed(2),
      ].join(','));
    }
    await file.writeAsString(out.toString());
    return file;
  }

  static Future<File> writeEntriesCsv(LedgerStore store) async {
    final Directory dir = await _outDir();
    final File file = File(p.join(dir.path, 'sutar-entries-${_stamp()}.csv'));
    final StringBuffer out = StringBuffer();
    out.writeln('Customer,Phone,Date,Type,Man,Amount,Paid now,Note');
    final List<LedgerTransaction> all =
        List<LedgerTransaction>.of(store.allTransactions)
          ..sort((LedgerTransaction a, LedgerTransaction b) =>
              a.date.compareTo(b.date));
    for (final LedgerTransaction t in all) {
      final Customer? c = store.customerById(t.customerId);
      out.writeln(<String>[
        _csv(c?.name ?? ''),
        _csv(c?.phone ?? ''),
        formatDate(t.date),
        t.isPending ? 'PENDING' : 'PAID',
        (t.man ?? 0).toStringAsFixed(2),
        t.amount.toStringAsFixed(2),
        t.paidNow.toStringAsFixed(2),
        _csv(t.note ?? ''),
      ].join(','));
    }
    await file.writeAsString(out.toString());
    return file;
  }

  static String _csv(String value) {
    if (value.contains(',') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  // ----------------------------------------------------------------- share

  static Future<void> shareFiles(
    List<File> files, {
    String? subject,
    String? text,
  }) async {
    await Share.shareXFiles(
      files.map((File f) => XFile(f.path)).toList(),
      subject: subject,
      text: text,
    );
  }

  // --------------------------------------------------------------- restore

  /// Lets the shop pick a backup file and reads it. Null when he cancels.
  static Future<BackupContents?> pickBackup() async {
    const XTypeGroup group =
        XTypeGroup(label: 'SUTAR backup', extensions: <String>['json']);
    final XFile? picked =
        await openFile(acceptedTypeGroups: <XTypeGroup>[group]);
    if (picked == null) return null;
    final String raw = await File(picked.path).readAsString();
    return parseBackup(raw);
  }

  static BackupContents parseBackup(String raw) {
    final Object? decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('This file is not a SUTAR backup.');
    }
    final Object? customers = decoded['customers'];
    final Object? transactions = decoded['transactions'];
    if (customers is! List || transactions is! List) {
      throw const FormatException('This file is not a SUTAR backup.');
    }
    final List<Customer> people = <Customer>[];
    for (final Object? row in customers) {
      if (row is! Map) continue;
      people.add(Customer(
        id: '${row['id']}',
        name: '${row['name']}',
        phone: row['phone'] == null ? null : '${row['phone']}',
        createdAt: DateTime.tryParse('${row['created_at']}'),
      ));
    }
    final List<LedgerTransaction> entries = <LedgerTransaction>[];
    for (final Object? row in transactions) {
      if (row is! Map) continue;
      entries.add(LedgerTransaction(
        id: '${row['id']}',
        customerId: '${row['customer_id']}',
        date: DateTime.tryParse('${row['date']}') ?? DateTime.now(),
        type: '${row['type']}' == 'paid' ? TxType.paid : TxType.pending,
        amount: (row['amount'] as num?)?.toDouble() ?? 0,
        man: (row['man'] as num?)?.toDouble(),
        paidNow: (row['paid_now'] as num?)?.toDouble() ?? 0,
        note: row['note'] == null ? null : '${row['note']}',
        createdAt: DateTime.tryParse('${row['created_at']}') ?? DateTime.now(),
      ));
    }
    final Map<String, String> settings = <String, String>{};
    final Object? rawSettings = decoded['settings'];
    if (rawSettings is Map) {
      rawSettings.forEach((Object? key, Object? value) {
        if (key != null && value != null) settings['$key'] = '$value';
      });
    }
    return BackupContents(
        customers: people, transactions: entries, settings: settings);
  }
}

class BackupContents {
  const BackupContents({
    required this.customers,
    required this.transactions,
    required this.settings,
  });

  final List<Customer> customers;
  final List<LedgerTransaction> transactions;
  final Map<String, String> settings;
}
