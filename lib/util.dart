String ymd(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String ym(DateTime d) => ymd(d).substring(0, 7);

const _mon = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
String monthLabel(DateTime d) => '${_mon[d.month - 1]} ${d.year}';

String dayLabel(String s) {
  final t = DateTime.now();
  if (s == ymd(t)) return 'Today';
  if (s == ymd(t.subtract(const Duration(days: 1)))) return 'Yesterday';
  final d = DateTime.parse(s);
  return '${d.day} ${_mon[d.month - 1]}';
}

/// Rupees with Indian digit grouping, e.g. 1234567 -> ₹12,34,567
String inr(num n) {
  final neg = n < 0;
  final s = n.abs().toStringAsFixed(n == n.roundToDouble() ? 0 : 2);
  final parts = s.split('.');
  var i = parts[0];
  if (i.length > 3) {
    final last3 = i.substring(i.length - 3);
    final rest = i
        .substring(0, i.length - 3)
        .replaceAllMapped(RegExp(r'(\d)(?=(\d\d)+$)'), (m) => '${m[1]},');
    i = '$rest,$last3';
  }
  return '${neg ? '-' : ''}₹$i${parts.length > 1 ? '.${parts[1]}' : ''}';
}

/// Compact rupees: ₹1.2K, ₹3.5L, ₹1.2Cr
String short(num n) {
  final a = n.abs();
  String f(double v) => v.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '');
  if (a >= 10000000) return '₹${f(n / 10000000)}Cr';
  if (a >= 100000) return '₹${f(n / 100000)}L';
  if (a >= 1000) return '₹${f(n / 1000)}K';
  return '₹${n.round()}';
}
