const _weekdays = ['Да', 'Мя', 'Лх', 'Пү', 'Ба', 'Бя', 'Ня'];

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

DateTime startOfWeek(DateTime d) => dayOnly(d).subtract(Duration(days: d.weekday - 1));

String weekdayShort(DateTime d) => _weekdays[d.weekday - 1];

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String monthDay(DateTime d) => '${d.month}/${d.day}';

int daysLeftInMonth(DateTime d) => DateTime(d.year, d.month + 1, 0).day - d.day;

String mmss(int seconds) =>
    '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';

String durationLabel(int seconds) {
  final m = seconds ~/ 60, s = seconds % 60;
  if (m == 0) return '$s сек';
  if (s == 0) return '$m мин';
  return '$m мин $s сек';
}

String timeAgo(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'Дөнгөж сая';
  if (d.inMinutes < 60) return '${d.inMinutes} минутын өмнө';
  if (d.inHours < 24) return '${d.inHours} цагийн өмнө';
  if (d.inDays < 7) return '${d.inDays} өдрийн өмнө';
  return '${t.year}.${t.month}.${t.day}';
}

String greeting(DateTime now) {
  final h = now.hour;
  if (h < 12) return 'Өглөөний мэнд!';
  if (h < 18) return 'Өдрийн мэнд!';
  return 'Оройн мэнд!';
}
