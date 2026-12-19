import '../l10n/l10n.dart';
import 'formatters.dart';

/// Which stretch of time the home totals count.
enum TotalsPeriod { today, week, month, year, all, custom }

/// A date window, inclusive on both ends. A null bound means "open".
class PeriodRange {
  const PeriodRange(this.start, this.end);

  final DateTime? start;
  final DateTime? end;

  bool get isAll => start == null && end == null;

  bool contains(DateTime date) {
    final DateTime day = DateTime(date.year, date.month, date.day);
    if (start != null && day.isBefore(start!)) return false;
    if (end != null && day.isAfter(end!)) return false;
    return true;
  }
}

PeriodRange rangeFor(
  TotalsPeriod period, {
  DateTime? customStart,
  DateTime? customEnd,
  DateTime? now,
}) {
  final DateTime today = now ?? DateTime.now();
  final DateTime day = DateTime(today.year, today.month, today.day);
  // Calendar periods, not rolling windows: a week is Monday to Sunday, a month
  // is the 1st to the last day, a year is 1 January to 31 December.
  switch (period) {
    case TotalsPeriod.today:
      return PeriodRange(day, day);
    case TotalsPeriod.week:
      final DateTime monday = day.subtract(Duration(days: day.weekday - 1));
      return PeriodRange(monday, monday.add(const Duration(days: 6)));
    case TotalsPeriod.month:
      return PeriodRange(
        DateTime(day.year, day.month, 1),
        DateTime(day.year, day.month + 1, 0),
      );
    case TotalsPeriod.year:
      return PeriodRange(DateTime(day.year, 1, 1), DateTime(day.year, 12, 31));
    case TotalsPeriod.all:
      return const PeriodRange(null, null);
    case TotalsPeriod.custom:
      return PeriodRange(customStart, customEnd);
  }
}

/// English source string for the period, so it goes through the Marathi table.
String periodTitle(TotalsPeriod period) {
  switch (period) {
    case TotalsPeriod.today:
      return 'Today';
    case TotalsPeriod.week:
      return 'This week';
    case TotalsPeriod.month:
      return 'This month';
    case TotalsPeriod.year:
      return 'This year';
    case TotalsPeriod.all:
      return 'All time';
    case TotalsPeriod.custom:
      return 'Custom';
  }
}

/// What the home block shows next to the totals, such as "All time" or
/// "01 Dec 2026 to 19 Dec 2026".
String periodLabel(TotalsPeriod period,
    {DateTime? customStart, DateTime? customEnd}) {
  if (period == TotalsPeriod.custom &&
      customStart != null &&
      customEnd != null) {
    return '${formatDate(customStart)} to ${formatDate(customEnd)}';
  }
  return L10n.t(periodTitle(period));
}
