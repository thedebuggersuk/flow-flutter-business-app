import 'package:intl/intl.dart';

/// Money is stored as integer pence throughout FLOW to avoid floating point
/// drift; these helpers convert to display strings.
abstract final class Money {
  static final _gbp = NumberFormat.currency(locale: 'en_GB', symbol: '£');
  static final _gbpWhole = NumberFormat.currency(
    locale: 'en_GB',
    symbol: '£',
    decimalDigits: 0,
  );
  static final _compact = NumberFormat.compactCurrency(
    locale: 'en_GB',
    symbol: '£',
    decimalDigits: 1,
  );

  static String format(int pence) => _gbp.format(pence / 100);

  static String whole(int pence) => _gbpWhole.format((pence / 100).round());

  static String compact(int pence) =>
      pence < 1000000 ? whole(pence) : _compact.format(pence / 100);

  /// Formats a fractional pence value, used by animated counters.
  static String fromDouble(double pence) => _gbp.format(pence / 100);
}

abstract final class Dates {
  static final _time = DateFormat('HH:mm');
  static final _dayLong = DateFormat('EEEE d MMMM');
  static final _dayShort = DateFormat('EEE d MMM');
  static final _weekday = DateFormat('EEE');
  static final _month = DateFormat('MMMM yyyy');
  static final _monthShort = DateFormat('MMM');
  static final _dayMonth = DateFormat('d MMM');
  static final _full = DateFormat('d MMM yyyy, HH:mm');

  static String time(DateTime d) => _time.format(d);
  static String dayLong(DateTime d) => _dayLong.format(d);
  static String dayShort(DateTime d) => _dayShort.format(d);
  static String weekday(DateTime d) => _weekday.format(d);
  static String month(DateTime d) => _month.format(d);
  static String monthShort(DateTime d) => _monthShort.format(d);
  static String dayMonth(DateTime d) => _dayMonth.format(d);
  static String full(DateTime d) => _full.format(d);

  static String range(DateTime start, int minutes) =>
      '${time(start)} – ${time(start.add(Duration(minutes: minutes)))}';

  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// "Just now", "12 min ago", "2 h ago", "Yesterday", "3 days ago".
  static String relative(DateTime at, DateTime now) {
    final diff = now.difference(at);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24 && sameDay(at, now)) return '${diff.inHours} h ago';
    final days = dateOnly(now).difference(dateOnly(at)).inDays;
    if (days == 1) return 'Yesterday';
    if (days < 30) return '$days days ago';
    final months = (days / 30).floor();
    return months == 1 ? '1 month ago' : '$months months ago';
  }

  static String duration(int minutes) {
    if (minutes < 60) return '$minutes min';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '$h h' : '$h h $m min';
  }
}

abstract final class Numbers {
  static final _grouped = NumberFormat.decimalPattern('en_GB');
  static String grouped(num n) => _grouped.format(n);
  static String percent(double ratio, {int digits = 0}) =>
      '${(ratio * 100).toStringAsFixed(digits)}%';
  static String signedPercent(double ratio) {
    final v = (ratio * 100).toStringAsFixed(1);
    return ratio >= 0 ? '+$v%' : '$v%';
  }
}
