/// Formatting and date helpers. Pure Dart so they are easy to unit test.
library;

const monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December',
];
const monthShort = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const weekdayNames = [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday',
];
const weekdayShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String groupDigits(int n) {
  final s = n.abs().toString();
  final b = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

/// Formats an amount in cents, e.g. 165000 -> "$1,650.00".
/// Negative amounts use a true minus sign, as in the designs.
String money(int cents, String symbol, {bool showCents = true}) {
  final neg = cents < 0;
  final abs = cents.abs();
  final body = showCents
      ? '${groupDigits(abs ~/ 100)}.${(abs % 100).toString().padLeft(2, '0')}'
      : groupDigits((abs / 100).round());
  return '${neg ? '−' : ''}$symbol$body';
}

/// Turns cents into an editable string: 85000 -> "850", 850 -> "8.50".
String centsToInput(int cents) {
  final whole = cents ~/ 100;
  final frac = cents % 100;
  return frac == 0 ? '$whole' : '$whole.${frac.toString().padLeft(2, '0')}';
}

/// Parses user input like "1,250.5" into cents. Returns null if invalid.
int? parseCents(String input) {
  var s = input.replaceAll(',', '').replaceAll(RegExp(r'[^0-9.]'), '').trim();
  if (s.endsWith('.')) s = s.substring(0, s.length - 1);
  if (s.isEmpty) return null;
  final v = double.tryParse(s);
  if (v == null) return null;
  return (v * 100).round();
}

/// Same rules as the keypad in the design prototype.
String applyKeypadKey(String a, String k) {
  if (k == 'back') return a.length > 1 ? a.substring(0, a.length - 1) : '0';
  if (k == '.') return a.contains('.') ? a : '$a.';
  final parts = a.split('.');
  if (parts.length > 1 && parts[1].length >= 2) return a;
  if (a.replaceAll('.', '').length >= 7) return a;
  return a == '0' ? k : a + k;
}

/// Pretty-prints keypad input with thousands separators: "1250.5" -> "1,250.5".
String prettyKeypadAmount(String a) {
  final parts = a.split('.');
  final whole = groupDigits(int.tryParse(parts[0]) ?? 0);
  return parts.length > 1 ? '$whole.${parts[1]}' : whole;
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime monthStart(DateTime d) => DateTime(d.year, d.month);
bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
bool isSameMonth(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month;
int daysInMonth(DateTime d) => DateTime(d.year, d.month + 1, 0).day;

/// Adds [n] months, clamping the day (31 Jan + 1 month = 28/29 Feb).
DateTime addMonths(DateTime d, int n) {
  final total = d.year * 12 + (d.month - 1) + n;
  final y = total ~/ 12;
  final m = total % 12 + 1;
  final last = DateTime(y, m + 1, 0).day;
  return DateTime(y, m, d.day > last ? last : d.day, d.hour, d.minute);
}

String monthYear(DateTime d) => '${monthNames[d.month - 1]} ${d.year}';

String timeLabel(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '$h:$m ${d.hour < 12 ? 'AM' : 'PM'}';
}

/// "8 Dec"
String shortDate(DateTime d) => '${d.day} ${monthShort[d.month - 1]}';

/// "Thursday, 10 December"
String longDate(DateTime d) =>
    '${weekdayNames[d.weekday - 1]}, ${d.day} ${monthNames[d.month - 1]}';

/// Section header for a day: Today / Yesterday / "Tue, 8 December".
String dayGroupLabel(DateTime d, DateTime now) {
  if (isSameDay(d, now)) return 'Today';
  if (isSameDay(d, now.subtract(const Duration(days: 1)))) return 'Yesterday';
  return '${weekdayShort[d.weekday - 1]}, ${d.day} ${monthNames[d.month - 1]}';
}

/// Compact relative label: time today, "Yesterday", or "8 Dec".
String relativeLabel(DateTime d, DateTime now) {
  if (isSameDay(d, now)) return timeLabel(d);
  if (isSameDay(d, now.subtract(const Duration(days: 1)))) return 'Yesterday';
  return shortDate(d);
}

/// Label for a date picker chip: Today / Yesterday / "8 Dec 2026".
String pickerDateLabel(DateTime d, DateTime now) {
  if (isSameDay(d, now)) return 'Today';
  if (isSameDay(d, now.subtract(const Duration(days: 1)))) return 'Yesterday';
  return '${shortDate(d)} ${d.year}';
}

String isoDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
