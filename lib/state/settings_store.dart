import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/l10n.dart';
import '../utils/formatters.dart';
import '../utils/period.dart';

/// Language and theme choice, kept across restarts.
class SettingsStore extends ChangeNotifier {
  ThemeMode _mode = ThemeMode.light;
  String _lang = 'en';
  String _shopName = 'SUTAR';
  String _dateStyle = 'dmy';
  String _weightUnit = 'man';
  TotalsPeriod _period = TotalsPeriod.all;
  DateTime? _periodStart;
  DateTime? _periodEnd;
  double _ratePerMan = 360;
  bool _remindersOn = true;
  int _reminderDays = 10;
  int _reminderHour = 10;
  int _reminderMinute = 0;

  ThemeMode get mode => _mode;
  String get lang => _lang;
  bool get isDark => _mode == ThemeMode.dark;

  /// False on a fresh install, where the cloud copy should win.
  bool hasLocalSettings = false;

  String get shopName => _shopName;

  /// 'dmy' for 02/12/2026, 'dMy' for 02 Dec 2026.
  String get dateStyle => _dateStyle;

  /// 'man' or 'kg'.
  String get weightUnit => _weightUnit;

  /// Payment reminders: on, how many days after a lot they start, and the
  /// time of day they fire.
  bool get remindersOn => _remindersOn;
  int get reminderDays => _reminderDays;
  int get reminderHour => _reminderHour;
  int get reminderMinute => _reminderMinute;

  /// '10:00 AM'
  String get reminderTimeLabel {
    final int h = _reminderHour % 12 == 0 ? 12 : _reminderHour % 12;
    final String mm = _reminderMinute.toString().padLeft(2, '0');
    return '$h:$mm ${_reminderHour < 12 ? 'AM' : 'PM'}';
  }

  /// The shop's default price for one मन. Typing a size fills the amount
  /// from it, and he can still type a different amount for that lot.
  double get ratePerMan => _ratePerMan;

  /// Which stretch of time the home totals count.
  TotalsPeriod get period => _period;
  DateTime? get periodStart => _periodStart;
  DateTime? get periodEnd => _periodEnd;
  PeriodRange get range =>
      rangeFor(_period, customStart: _periodStart, customEnd: _periodEnd);
  String get periodLabelText =>
      periodLabel(_period, customStart: _periodStart, customEnd: _periodEnd);

  static int? _intFrom(Object? value) {
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  Future<void> load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? theme = prefs.getString('theme');
    final String? language = prefs.getString('lang');
    if (theme == 'dark') _mode = ThemeMode.dark;
    if (theme == 'light') _mode = ThemeMode.light;
    if (language == 'mr' || language == 'en') _lang = language!;
    hasLocalSettings = prefs.containsKey('shop_name');
    final String? shop = prefs.getString('shop_name');
    if (shop != null && shop.trim().isNotEmpty) _shopName = shop.trim();
    final String? dateStyle = prefs.getString('date_style');
    if (dateStyle == 'dmy' || dateStyle == 'dMy') _dateStyle = dateStyle!;
    final String? weightUnit = prefs.getString('weight_unit');
    if (weightUnit == 'man' || weightUnit == 'kg') _weightUnit = weightUnit!;
    Formats.dateStyle = _dateStyle;
    Formats.weightUnit = _weightUnit;
    // Stored as a double by the app, but a restored backup writes strings.
    final Object? rate = prefs.get('rate_per_man');
    final double? rateValue = rate is num
        ? rate.toDouble()
        : (rate is String ? double.tryParse(rate.trim()) : null);
    if (rateValue != null && rateValue > 0) _ratePerMan = rateValue;
    // A restored backup writes strings, so read every shape.
    final Object? on = prefs.get('reminders_on');
    if (on is bool) {
      _remindersOn = on;
    } else if (on is String) {
      _remindersOn = on != '0' && on.toLowerCase() != 'false';
    }
    final int days = _intFrom(prefs.get('reminder_days')) ?? 10;
    if (days > 0) _reminderDays = days;
    final int hour = _intFrom(prefs.get('reminder_hour')) ?? 10;
    if (hour >= 0 && hour < 24) _reminderHour = hour;
    final int minute = _intFrom(prefs.get('reminder_minute')) ?? 0;
    if (minute >= 0 && minute < 60) _reminderMinute = minute;
    final String? period = prefs.getString('period');
    for (final TotalsPeriod value in TotalsPeriod.values) {
      if (value.name == period) _period = value;
    }
    final String? start = prefs.getString('period_start');
    final String? end = prefs.getString('period_end');
    _periodStart = start == null ? null : DateTime.tryParse(start);
    _periodEnd = end == null ? null : DateTime.tryParse(end);
    L10n.set(_lang);
    notifyListeners();
  }

  Future<void> setLang(String value) async {
    _lang = value == 'mr' ? 'mr' : 'en';
    L10n.set(_lang);
    notifyListeners();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('lang', _lang);
  }

  Future<void> setShopName(String value) async {
    final String clean = value.trim();
    if (clean.isEmpty) return;
    _shopName = clean;
    notifyListeners();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('shop_name', _shopName);
  }

  Future<void> setDateStyle(String value) async {
    _dateStyle = value == 'dMy' ? 'dMy' : 'dmy';
    Formats.dateStyle = _dateStyle;
    notifyListeners();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('date_style', _dateStyle);
  }

  Future<void> setRatePerMan(double value) async {
    if (value <= 0) return;
    _ratePerMan = value;
    notifyListeners();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('rate_per_man', _ratePerMan);
  }

  Future<void> setRemindersOn(bool value) async {
    _remindersOn = value;
    notifyListeners();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool('reminders_on', _remindersOn);
  }

  Future<void> setReminderDays(int value) async {
    if (value <= 0) return;
    _reminderDays = value;
    notifyListeners();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setInt('reminder_days', _reminderDays);
  }

  Future<void> setReminderTime(int hour, int minute) async {
    _reminderHour = hour.clamp(0, 23);
    _reminderMinute = minute.clamp(0, 59);
    notifyListeners();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setInt('reminder_hour', _reminderHour);
    await prefs.setInt('reminder_minute', _reminderMinute);
  }

  Future<void> setWeightUnit(String value) async {
    _weightUnit = value == 'kg' ? 'kg' : 'man';
    Formats.weightUnit = _weightUnit;
    notifyListeners();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('weight_unit', _weightUnit);
  }

  /// Everything the shop chose, for the backup file.
  Map<String, String> toBackup() => <String, String>{
        'shop_name': _shopName,
        'date_style': _dateStyle,
        'weight_unit': _weightUnit,
        'rate_per_man': plainAmount(_ratePerMan),
        'reminders_on': _remindersOn ? '1' : '0',
        'reminder_days': '$_reminderDays',
        'reminder_hour': '$_reminderHour',
        'reminder_minute': '$_reminderMinute',
        'period': _period.name,
        'lang': _lang,
        'theme': isDark ? 'dark' : 'light',
        if (_periodStart != null)
          'period_start': _periodStart!.toIso8601String(),
        if (_periodEnd != null) 'period_end': _periodEnd!.toIso8601String(),
      };

  /// Puts settings back from a backup file.
  Future<void> restoreFromBackup(Map<String, String> values) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    for (final MapEntry<String, String> entry in values.entries) {
      await prefs.setString(entry.key, entry.value);
    }
    await load();
  }

  Future<void> setPeriod(TotalsPeriod value,
      {DateTime? start, DateTime? end}) async {
    _period = value;
    _periodStart = start;
    _periodEnd = end;
    notifyListeners();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('period', value.name);
    if (start == null) {
      await prefs.remove('period_start');
    } else {
      await prefs.setString('period_start', start.toIso8601String());
    }
    if (end == null) {
      await prefs.remove('period_end');
    } else {
      await prefs.setString('period_end', end.toIso8601String());
    }
  }

  Future<void> setDark(bool dark) async {
    _mode = dark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme', dark ? 'dark' : 'light');
  }

  Future<void> toggleDark() => setDark(!isDark);
}
