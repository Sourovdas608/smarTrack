import 'package:intl/intl.dart';

import '../models/expense.dart';

class AppFormatters {
  AppFormatters._();

  static final DateFormat _monthDay = DateFormat('MMM d');
  static final DateFormat _weekdayMonthDay = DateFormat('EEE, MMM d');
  static final DateFormat _weekdayMonthDayYear = DateFormat('EEE, MMM d, yyyy');
  static final DateFormat _headerDate = DateFormat('EEEE, MMM d');
  static final DateFormat _shortDate = DateFormat('MMM d, yyyy');
  static final DateFormat _shortDateTime = DateFormat('MMM d, yyyy · h:mm a');
  static final DateFormat _timeOnly = DateFormat('h:mm a');
  static final DateFormat _monthYear = DateFormat('MMMM yyyy');
  static final DateFormat _shortMonthYear = DateFormat('MMM yyyy');
  static final DateFormat _shortMonth = DateFormat('MMM');
  static final DateFormat _weekdayShort = DateFormat('E');

  static String currency(double amount, CurrencyOption option) {
    final formatter = NumberFormat.currency(
      symbol: option.symbol,
      decimalDigits: option.decimals,
    );
    return formatter.format(amount);
  }

  static String compactCurrency(double amount, CurrencyOption option) {
    final isNegative = amount < 0;
    final abs = amount.abs();
    final sign = isNegative ? '-' : '';
    final symbol = option.symbol;

    if (abs >= 1000000) {
      final scaled = (abs / 1000000).toStringAsFixed(1);
      final cleaned =
          scaled.endsWith('.0') ? scaled.substring(0, scaled.length - 2) : scaled;
      return '$sign$symbol${cleaned}M';
    }
    if (abs >= 10000) {
      return '$sign$symbol${(abs / 1000).round()}k';
    }
    if (abs >= 1000) {
      final scaled = (abs / 1000).toStringAsFixed(1);
      final cleaned =
          scaled.endsWith('.0') ? scaled.substring(0, scaled.length - 2) : scaled;
      return '$sign$symbol${cleaned}k';
    }
    if (option.decimals == 0 || abs % 1 == 0) {
      return '$sign$symbol${abs.toStringAsFixed(0)}';
    }
    return '$sign$symbol${abs.toStringAsFixed(1)}';
  }

  static String dayHeading(DateTime date, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final today = dateOnly(reference);
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final target = dateOnly(date);

    if (target == today) {
      return 'Today, ${_monthDay.format(date)}';
    }
    if (target == yesterday) {
      return 'Yesterday, ${_monthDay.format(date)}';
    }
    if (date.year == reference.year) {
      return _weekdayMonthDay.format(date);
    }
    return _weekdayMonthDayYear.format(date);
  }

  static String headerDate(DateTime date) => _headerDate.format(date);

  static String shortDate(DateTime date) => _shortDate.format(date);

  static String shortDateTime(DateTime date) => _shortDateTime.format(date);

  static String timeOnly(DateTime date) => _timeOnly.format(date);

  static String monthYear(DateTime date) => _monthYear.format(date);

  static String shortMonthYear(DateTime date) => _shortMonthYear.format(date);

  static String shortMonth(DateTime date) => _shortMonth.format(date);

  static String weekdayShort(DateTime date) => _weekdayShort.format(date);

  static String fileSize(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    }
    const mb = 1024 * 1024;
    if (bytes < mb) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / mb).toStringAsFixed(2)} MB';
  }

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static bool isSameMonth(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
}
