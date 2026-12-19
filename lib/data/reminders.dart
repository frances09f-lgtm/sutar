import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/customer.dart';
import '../state/ledger_store.dart';
import '../state/settings_store.dart';
import '../utils/formatters.dart';

/// Daily payment reminders.
///
/// Each customer who still owes money gets one notification a day, at the
/// shop's chosen time, starting the chosen number of days after the oldest
/// unpaid lot. Recording the payment stops it, because the next sync cancels
/// everything and only re-adds the customers who still owe.
class ReminderService {
  ReminderService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _ready = false;

  /// Called with the customer id when the shop taps a reminder.
  static void Function(String customerId)? onOpenCustomer;

  static const String _channelId = 'pending_payments';

  static const AndroidNotificationDetails _android =
      AndroidNotificationDetails(
    _channelId,
    'Pending payments',
    channelDescription: 'One reminder a day while a customer still owes money',
    importance: Importance.high,
    priority: Priority.high,
  );

  /// Opens the notification channel and reads the phone's time zone, so a
  /// reminder set for 10 AM fires at 10 AM where the shop is.
  static Future<void> init() async {
    if (_ready) return;
    try {
      tzdata.initializeTimeZones();
      try {
        final dynamic info = await FlutterTimezone.getLocalTimezone();
        final String name = info is String ? info : '${info.identifier}';
        tz.setLocalLocation(tz.getLocation(name));
      } catch (error) {
        debugPrint('reminder time zone skipped: $error');
      }
      await _plugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
        onDidReceiveNotificationResponse: _onTap,
      );
      _ready = true;
    } catch (error) {
      debugPrint('reminders unavailable: $error');
    }
  }

  static void _onTap(NotificationResponse response) {
    final String? id = response.payload;
    if (id == null || id.isEmpty) return;
    onOpenCustomer?.call(id);
  }

  /// Asks once, on the first run that turns reminders on.
  static Future<bool> requestPermission() async {
    await init();
    if (!_ready) return false;
    try {
      final AndroidFlutterLocalNotificationsPlugin? android =
          _plugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      final bool? granted = await android?.requestNotificationsPermission();
      return granted ?? true;
    } catch (error) {
      debugPrint('notification permission skipped: $error');
      return false;
    }
  }

  static int _idFor(String customerId) =>
      customerId.hashCode & 0x7fffffff;

  /// Rewrites every reminder from the current ledger. Safe to call often.
  static Future<void> sync({
    required LedgerStore store,
    required SettingsStore settings,
  }) async {
    await init();
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
      if (!settings.remindersOn) return;

      final DateTime now = DateTime.now();
      for (final Customer customer in store.customers) {
        final double pending = store.balanceOf(customer.id);
        if (pending <= 0.5) continue;
        final DateTime? since = store.oldestPendingDateFor(customer.id);
        if (since == null) continue;

        final DateTime dueDay = DateTime(since.year, since.month, since.day)
            .add(Duration(days: settings.reminderDays));
        DateTime first = DateTime(dueDay.year, dueDay.month, dueDay.day,
            settings.reminderHour, settings.reminderMinute);
        if (!first.isAfter(now)) {
          // Already due: today at the reminder time, or tomorrow if that has
          // gone by.
          final DateTime todayAt = DateTime(now.year, now.month, now.day,
              settings.reminderHour, settings.reminderMinute);
          first = todayAt.isAfter(now)
              ? todayAt
              : todayAt.add(const Duration(days: 1));
        }

        await _plugin.zonedSchedule(
          _idFor(customer.id),
          contextLabel,
          reminderText(customer.name, pending),
          tz.TZDateTime.from(first, tz.local),
          const NotificationDetails(android: _android),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
          payload: customer.id,
        );
      }
    } catch (error) {
      debugPrint('reminder scheduling failed: $error');
    }
  }

  static const String contextLabel = 'Payment pending';

  static String reminderText(String name, double pending) =>
      '$name still owes ${inr(pending)}. Tap to record the payment.';

  /// Tests only: forget the platform plugin between test runs.
  @visibleForTesting
  static void debugReset() => _ready = false;
}
