import 'package:flutter_test/flutter_test.dart';
import 'package:sutar/utils/period.dart';

void main() {
  // Saturday 19 December 2026.
  final DateTime now = DateTime(2026, 12, 19, 15, 30);

  test('today is midnight to midnight of the same day', () {
    final PeriodRange r = rangeFor(TotalsPeriod.today, now: now);
    expect(r.start, DateTime(2026, 12, 19));
    expect(r.end, DateTime(2026, 12, 19));
    expect(r.contains(DateTime(2026, 12, 19, 23, 59)), isTrue);
    expect(r.contains(DateTime(2026, 12, 18, 23, 59)), isFalse);
  });

  test('this week starts on Monday and ends on Sunday', () {
    final PeriodRange r = rangeFor(TotalsPeriod.week, now: now);
    expect(r.start, DateTime(2026, 12, 14)); // Monday
    expect(r.end, DateTime(2026, 12, 20)); // Sunday
  });

  test('this month is the 1st to the last day of the month', () {
    final PeriodRange r = rangeFor(TotalsPeriod.month, now: now);
    expect(r.start, DateTime(2026, 12, 1));
    expect(r.end, DateTime(2026, 12, 31));
    final PeriodRange feb = rangeFor(TotalsPeriod.month, now: DateTime(2028, 2, 10));
    expect(feb.end, DateTime(2028, 2, 29)); // leap year
  });

  test('this year is 1 January to 31 December', () {
    final PeriodRange r = rangeFor(TotalsPeriod.year, now: now);
    expect(r.start, DateTime(2026, 1, 1));
    expect(r.end, DateTime(2026, 12, 31));
  });

  test('all time has no bounds', () {
    final PeriodRange r = rangeFor(TotalsPeriod.all, now: now);
    expect(r.isAll, isTrue);
    expect(r.contains(DateTime(2001, 5, 4)), isTrue);
  });

  test('custom is exactly the two picked dates', () {
    final PeriodRange r = rangeFor(
      TotalsPeriod.custom,
      customStart: DateTime(2026, 11, 3),
      customEnd: DateTime(2026, 11, 27),
      now: now,
    );
    expect(r.contains(DateTime(2026, 11, 3, 1)), isTrue);
    expect(r.contains(DateTime(2026, 11, 27, 23)), isTrue);
    expect(r.contains(DateTime(2026, 11, 2)), isFalse);
    expect(r.contains(DateTime(2026, 11, 28)), isFalse);
  });
}
