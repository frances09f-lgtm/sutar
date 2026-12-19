import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'sutar_db.dart';

/// Where the shop's cloud copy lives. The publishable key is safe in the app
/// because row level security only lets rows through when the shop key header
/// matches, and the secret key never leaves the dashboard.
///
/// The shop key is the gate itself, so it is NOT in this repository: it comes
/// in at build time with
///   --dart-define=SUTAR_SHOP_KEY=shop_...
/// (see tool/build.sh). Without it the app still runs; cloud sync stays off.
class SupabaseConfig {
  static const String url = 'https://miycaoawbmmhvkbqstgb.supabase.co';
  static const String publishableKey =
      'sb_publishable_uZbqbgARM9t4OxdZqzCs7w_bEkO36HC';
  static const String shopKey =
      String.fromEnvironment('SUTAR_SHOP_KEY', defaultValue: '');
  static const String shopId = 'sutar-shop';
}

enum SyncState { idle, syncing, offline }

/// Pushes local changes up to Supabase and pulls the cloud copy down. The
/// local database stays the thing the screens read, so a dead connection only
/// means the sync badge says pending.
class SyncService extends ChangeNotifier {
  SyncService({required this.db});

  final SutarDb db;

  SyncState _state = SyncState.idle;
  int _pending = 0;
  DateTime? _lastSynced;
  String? _lastError;
  bool _busy = false;
  Timer? _debounce;
  Future<void> Function()? onRemoteChanged;

  SyncState get state => _state;
  int get pending => _pending;
  DateTime? get lastSyncedAt => _lastSynced;
  String? get lastError => _lastError;
  bool get isSyncing => _state == SyncState.syncing;

  Map<String, String> get _headers => <String, String>{
        'apikey': SupabaseConfig.publishableKey,
        'Authorization': 'Bearer ${SupabaseConfig.publishableKey}',
        'x-shop-key': SupabaseConfig.shopKey,
        'Content-Type': 'application/json',
      };

  /// One line for the badge: what the shop sees.
  String get statusLabel {
    if (_state == SyncState.syncing) return 'Syncing';
    if (_state == SyncState.offline) {
      return _pending > 0 ? 'Offline · $_pending pending' : 'Offline';
    }
    if (_pending > 0) return '$_pending pending';
    return 'Synced';
  }

  Future<void> refreshPending() async {
    final int customers = (await db.dirtyCustomers()).length;
    final int transactions = (await db.dirtyTransactions()).length;
    final int next = customers + transactions;
    if (next != _pending) {
      _pending = next;
      notifyListeners();
    }
  }

  /// Called after every local write: the push follows a moment later so a
  /// burst of edits goes up as one batch.
  void scheduleSync() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 900), () {
      unawaited(syncNow());
    });
    unawaited(refreshPending());
  }

  Future<void> syncNow() async {
    if (_busy) return;
    _busy = true;
    _state = SyncState.syncing;
    notifyListeners();
    try {
      await push();
      await pull();
      _state = SyncState.idle;
      _lastError = null;
      _lastSynced = DateTime.now();
    } catch (error) {
      _state = SyncState.offline;
      _lastError = '$error';
    } finally {
      _busy = false;
      await refreshPending();
      notifyListeners();
    }
  }

  Future<void> push() async {
    await _pushTable('customers', await db.dirtyCustomers());
    await _pushTable('transactions', await db.dirtyTransactions());
  }

  Future<void> _pushTable(String table, List<Map<String, Object?>> rows) async {
    if (rows.isEmpty) return;
    final List<String> ids = <String>[];
    final List<Map<String, Object?>> payload = <Map<String, Object?>>[];
    for (final Map<String, Object?> row in rows) {
      ids.add('${row['id']}');
      payload.add(_remotePayload(table, row));
    }
    final http.Response response = await http
        .post(
          Uri.parse('${SupabaseConfig.url}/rest/v1/$table'),
          headers: <String, String>{
            ..._headers,
            'Prefer': 'resolution=merge-duplicates,return=minimal',
          },
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
          'push $table failed: ${response.statusCode} ${response.body}');
    }
    await db.markClean(table, ids);
  }

  Future<void> pull() async {
    bool changed = false;
    for (final String table in <String>['customers', 'transactions']) {
      final http.Response response = await http
          .get(
            Uri.parse(
                '${SupabaseConfig.url}/rest/v1/$table?select=*&limit=2000'),
            headers: _headers,
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) {
        throw Exception('pull $table failed: ${response.statusCode}');
      }
      final Object? decoded = jsonDecode(response.body);
      if (decoded is! List) continue;
      for (final Object? row in decoded) {
        if (row is! Map<String, Object?>) continue;
        await db.applyRemote(table, row);
        changed = true;
      }
    }
    if (changed) await onRemoteChanged?.call();
  }

  // ---------------------------------------------------------------- settings

  Future<void> pushSettings(Map<String, String> values) async {
    final String stamp = DateTime.now().toUtc().toIso8601String();
    final List<Map<String, Object?>> rows = values.entries
        .map((MapEntry<String, String> e) => <String, Object?>{
              'shop_id': SupabaseConfig.shopId,
              'key': e.key,
              'value': e.value,
              'updated_at': stamp,
            })
        .toList();
    if (rows.isEmpty) return;
    final http.Response response = await http
        .post(
          Uri.parse('${SupabaseConfig.url}/rest/v1/shop_settings'),
          headers: <String, String>{
            ..._headers,
            'Prefer': 'resolution=merge-duplicates,return=minimal',
          },
          body: jsonEncode(rows),
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('settings push failed: ${response.statusCode}');
    }
  }

  Future<Map<String, String>> pullSettings() async {
    final http.Response response = await http
        .get(
          Uri.parse(
              '${SupabaseConfig.url}/rest/v1/shop_settings?select=key,value&shop_id=eq.${SupabaseConfig.shopId}'),
          headers: _headers,
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) return <String, String>{};
    final Object? decoded = jsonDecode(response.body);
    if (decoded is! List) return <String, String>{};
    return <String, String>{
      for (final Object? row in decoded)
        if (row is Map<String, Object?>)
          '${row['key']}': '${row['value'] ?? ''}',
    };
  }

  static Map<String, Object?> _remotePayload(
      String table, Map<String, Object?> row) {
    if (table == 'customers') {
      return <String, Object?>{
        'id': row['id'],
        'name': row['name'],
        'phone': row['phone'],
        'created_at': row['created_at'],
        'updated_at': row['updated_at'],
        'deleted': (row['deleted'] as int? ?? 0) == 1,
      };
    }
    return <String, Object?>{
      'id': row['id'],
      'customer_id': row['customer_id'],
      'date': row['date'],
      'type': row['type'],
      'amount': row['amount'],
      'man': row['man'],
      'paid_now': row['paid_now'],
      'note': row['note'],
      'created_at': row['created_at'],
      'updated_at': row['updated_at'],
      'deleted': (row['deleted'] as int? ?? 0) == 1,
    };
  }
}
