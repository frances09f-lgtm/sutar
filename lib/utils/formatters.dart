import '../l10n/l10n.dart';

const List<String> _mrMonths = <String>[
  'जाने',
  'फेब्रु',
  'मार्च',
  'एप्रि',
  'मे',
  'जून',
  'जुलै',
  'ऑग',
  'सप्टें',
  'ऑक्टो',
  'नोव्हें',
  'डिसें',
];

List<String> get _monthNames => L10n.isMarathi ? _mrMonths : _months;

/// Display choices the shop sets on the Settings screen.
class Formats {
  Formats._();

  /// 'dmy' shows 02/12/2026, 'dMy' shows 02 Dec 2026.
  static String dateStyle = 'dmy';

  /// 'man' shows मन, 'kg' shows kilograms (1 मन = 40 kg).
  static String weightUnit = 'man';
}

const List<String> _months = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Indian digit grouping: 1,23,456.
String _groupIndian(String digits) {
  if (digits.length <= 3) return digits;
  final String last3 = digits.substring(digits.length - 3);
  String rest = digits.substring(0, digits.length - 3);
  final List<String> groups = <String>[];
  while (rest.length > 2) {
    groups.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) groups.insert(0, rest);
  return '${groups.join(',')},$last3';
}

String inr(num value, {bool symbol = true}) {
  final bool negative = value < 0;
  final double abs = value.abs().toDouble();
  final bool whole = (abs - abs.roundToDouble()).abs() < 0.005;
  final String raw = whole ? abs.round().toString() : abs.toStringAsFixed(2);
  final List<String> parts = raw.split('.');
  final String grouped = _groupIndian(parts[0]);
  final String body = parts.length > 1 ? '$grouped.${parts[1]}' : grouped;
  return '${negative ? '\u2212' : ''}${symbol ? '₹' : ''}$body';
}

String formatDate(DateTime date) {
  final DateTime d = date.toLocal();
  final String day = d.day.toString().padLeft(2, '0');
  if (Formats.dateStyle == 'dMy') {
    return '$day ${_monthNames[d.month - 1]} ${d.year}';
  }
  return '$day/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

String formatShortDate(DateTime date) {
  final DateTime d = date.toLocal();
  final String day = d.day.toString().padLeft(2, '0');
  if (Formats.dateStyle == 'dMy') return '$day ${_monthNames[d.month - 1]}';
  return '$day/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

/// Shop time on a 12-hour clock: 09:05 -> "9:05 AM".
String formatTime(DateTime date) {
  final DateTime d = date.toLocal();
  final int hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final String minute = d.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${d.hour < 12 ? 'AM' : 'PM'}';
}

String formatMonthYear(DateTime date) {
  return '${_monthNames[date.month - 1]} ${date.year}';
}

/// 10 -> "10", 7.5 -> "7.5"
String trimNumber(num value) {
  final double v = value.toDouble();
  if ((v - v.roundToDouble()).abs() < 0.005) return v.round().toString();
  return v
      .toStringAsFixed(2)
      .replaceAll(RegExp(r'0+$'), '')
      .replaceAll(RegExp(r'\.$'), '');
}

String manLabel(num value) {
  if (Formats.weightUnit == 'kg') return kgLabel(value * 40);
  return '${trimNumber(value)} मन';
}

String kgLabel(num value) => '${trimNumber(value)} ${L10n.t('kg')}';

String relativeDay(DateTime date) {
  final DateTime now = DateTime.now();
  final DateTime today = DateTime(now.year, now.month, now.day);
  final DateTime day = DateTime(date.year, date.month, date.day);
  final int diff = today.difference(day).inDays;
  if (diff == 0) return L10n.t('Today');
  if (diff == 1) return L10n.t('Yesterday');
  return formatDate(date);
}

double parseAmount(String raw) {
  if (raw.trim().isEmpty) return 0;
  return double.tryParse(raw.trim().replaceAll(',', '')) ?? 0;
}

/// A number typed back into a field: no symbol, no grouping, no trailing
/// zeros. 3800.0 becomes 3800, 3800.5 stays 3800.5.
String plainAmount(num value) {
  final double v = value.toDouble();
  if (v == v.roundToDouble()) return v.round().toString();
  return v.toStringAsFixed(2);
}
