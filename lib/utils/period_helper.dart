import 'package:intl/intl.dart';

class PeriodHelper {
  static int _safePayDay(int payDay) => payDay.clamp(1, 31);

  static DateTime getPeriodStart(int payDay, {DateTime? now}) {
    final safePayDay = _safePayDay(payDay);
    now ??= DateTime.now();
    final todayOnly = DateTime(now.year, now.month, now.day);
    final thisMonthPayDay = _clampDay(now.year, now.month, safePayDay);
    if (!todayOnly.isBefore(thisMonthPayDay)) {
      return thisMonthPayDay;
    }
    return _clampDay(now.year, now.month - 1, safePayDay);
  }

  static DateTime getPeriodEnd(int payDay, {DateTime? now}) {
    final safePayDay = _safePayDay(payDay);
    final start = getPeriodStart(safePayDay, now: now);
    final nextPayDay = _clampDay(start.year, start.month + 1, safePayDay);
    return DateTime(nextPayDay.year, nextPayDay.month, nextPayDay.day, 23, 59, 59)
        .subtract(const Duration(days: 1));
  }

  static String formatPeriodRange(int payDay, {DateTime? now}) {
    final safePayDay = _safePayDay(payDay);
    now ??= DateTime.now();
    final start = getPeriodStart(safePayDay, now: now);
    final end = getPeriodEnd(safePayDay, now: now);
    final fmt = DateFormat('d MMM');
    return '${fmt.format(start)} - ${fmt.format(end)}';
  }

  /// Mengembalikan kunci unik periode (format yyyy-MM-dd dari tanggal mulai)
  /// untuk keperluan anti-spam notifikasi lintas periode.
  static String getPeriodKey(int payDay, {DateTime? now}) {
    final start = getPeriodStart(payDay, now: now);
    final m = start.month.toString().padLeft(2, '0');
    final d = start.day.toString().padLeft(2, '0');
    return '${start.year}-$m-$d';
  }

  static bool isInPeriod(DateTime date, int payDay, {DateTime? now}) {
    final safePayDay = _safePayDay(payDay);
    now ??= DateTime.now();
    final start = getPeriodStart(safePayDay, now: now);
    final end = getPeriodEnd(safePayDay, now: now);
    final dateOnly = DateTime(date.year, date.month, date.day);
    final startOnly = DateTime(start.year, start.month, start.day);
    final endOnly = DateTime(end.year, end.month, end.day);
    return !dateOnly.isBefore(startOnly) && !dateOnly.isAfter(endOnly);
  }

  static DateTime _clampDay(int year, int month, int day) {
    final safeDay = _safePayDay(day);
    final lastDay = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, safeDay > lastDay ? lastDay : safeDay);
  }
}
