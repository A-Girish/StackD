/// Currency display settings (set by AppStore).
class Fmt {
  static String symbol = '₹';
  static bool indian = true; // 12,34,567 grouping; otherwise 1,234,567
}

String ymd(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String ym(DateTime d) => ymd(d).substring(0, 7);

const _mon = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
String monthLabel(DateTime d) => '${_mon[d.month - 1]} ${d.year}';
String monthShort(DateTime d) => _mon[d.month - 1];

String dayLabel(String s) {
  final t = DateTime.now();
  if (s == ymd(t)) return 'Today';
  if (s == ymd(t.subtract(const Duration(days: 1)))) return 'Yesterday';
  final d = DateTime.parse(s);
  return '${d.day} ${_mon[d.month - 1]}';
}

String money(num n) {
  final neg = n < 0;
  final s = n.abs().toStringAsFixed(n == n.roundToDouble() ? 0 : 2);
  final parts = s.split('.');
  var i = parts[0];
  if (Fmt.indian) {
    if (i.length > 3) {
      final last3 = i.substring(i.length - 3);
      final rest = i.substring(0, i.length - 3).replaceAllMapped(RegExp(r'(\d)(?=(\d\d)+$)'), (m) => '${m[1]},');
      i = '$rest,$last3';
    }
  } else {
    i = i.replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
  }
  return '${neg ? '-' : ''}${Fmt.symbol}$i${parts.length > 1 ? '.${parts[1]}' : ''}';
}

String short(num n) {
  final a = n.abs();
  String f(double v) => v.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '');
  final sy = Fmt.symbol;
  if (Fmt.indian) {
    if (a >= 10000000) return '$sy${f(n / 10000000)}Cr';
    if (a >= 100000) return '$sy${f(n / 100000)}L';
  } else {
    if (a >= 1000000000) return '$sy${f(n / 1000000000)}B';
    if (a >= 1000000) return '$sy${f(n / 1000000)}M';
  }
  if (a >= 1000) return '$sy${f(n / 1000)}K';
  return '$sy${n.round()}';
}

String pctChange(double now, double prev) {
  if (prev <= 0) return now > 0 ? 'new' : '–';
  final v = (now - prev) / prev * 100;
  return '${v >= 0 ? '+' : ''}${v.toStringAsFixed(0)}%';
}
