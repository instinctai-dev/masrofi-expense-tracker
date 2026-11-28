import 'package:intl/intl.dart';

/// Amounts are stored as integer minor units (1/100 of the currency unit).
final NumberFormat _whole = NumberFormat('#,##0', 'en');
final NumberFormat _frac = NumberFormat('#,##0.00', 'en');

String fmtNum(int minor) {
  final v = minor / 100;
  return minor % 100 == 0 ? _whole.format(v) : _frac.format(v);
}

String fmtMoney(int minor, String symbol) => '${fmtNum(minor)} $symbol';

String fmtPercent(double p) => '${p.round()}%';

/// Parses user input like "85", "85.5", "٨٥٫٥", "1,200" into minor units.
/// Returns null when invalid or not strictly positive.
int? parseAmount(String input, {bool allowZero = false}) {
  var s = input.trim();
  if (s.isEmpty) return null;
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  final b = StringBuffer();
  for (final ch in s.split('')) {
    final a = arabic.indexOf(ch);
    final p = persian.indexOf(ch);
    if (a >= 0) {
      b.write(a);
    } else if (p >= 0) {
      b.write(p);
    } else if (ch == '٫' || ch == '،') {
      b.write('.');
    } else if (ch == '٬' || ch == ',' || ch == ' ') {
      // thousands separator
    } else {
      b.write(ch);
    }
  }
  s = b.toString();
  if (!RegExp(r'^\d{1,9}(\.\d{1,2})?$').hasMatch(s)) return null;
  final parts = s.split('.');
  final whole = int.parse(parts[0]);
  var frac = 0;
  if (parts.length == 2) {
    frac = int.parse(parts[1].padRight(2, '0'));
  }
  final v = whole * 100 + frac;
  if (v == 0 && !allowZero) return null;
  return v;
}

String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseIso(String s) {
  final p = s.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

String monthKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}';

DateTime today() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

String fmtDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';

const arMonths = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

const arMonthsShort = [
  'ينا', 'فبر', 'مار', 'أبر', 'مايو', 'يون', 'يول', 'أغس', 'سبت', 'أكت', 'نوف', 'ديس',
];

/// DateTime.weekday: Mon=1 .. Sun=7
const arWeekdays = {
  1: 'الاثنين',
  2: 'الثلاثاء',
  3: 'الأربعاء',
  4: 'الخميس',
  5: 'الجمعة',
  6: 'السبت',
  7: 'الأحد',
};

String relativeDate(DateTime d) {
  final t = today();
  final diff = t.difference(d).inDays;
  if (diff == 0) return 'اليوم';
  if (diff == 1) return 'أمس';
  return fmtDate(d);
}

/// Start of an Egyptian week (Saturday).
DateTime weekStart(DateTime d) {
  final delta = (d.weekday - DateTime.saturday) % 7;
  return DateTime(d.year, d.month, d.day - delta);
}
