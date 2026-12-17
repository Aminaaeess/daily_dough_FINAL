import '../models/fitness.dart';
import '../utils/dates.dart';

/// Numbers the screens show, all computed from the user's sessions.
class Stats {
  Stats(this.sessions);
  final List<Session> sessions;

  List<Session> on(DateTime d) => sessions.where((s) => sameDay(s.date, d)).toList();

  bool hasOn(DateTime d) => sessions.any((s) => sameDay(s.date, d));

  int minutesOn(DateTime d) => on(d).fold(0, (a, s) => a + s.minutes);

  int kcalOn(DateTime d) => on(d).fold(0, (a, s) => a + s.kcal);

  int countOn(DateTime d) => on(d).length;

  /// Consecutive days with a workout, ending today (or yesterday if today is still empty).
  int streak([DateTime? now]) {
    var day = dayOnly(now ?? DateTime.now());
    if (!hasOn(day)) day = day.subtract(const Duration(days: 1));
    var n = 0;
    while (hasOn(day)) {
      n++;
      day = day.subtract(const Duration(days: 1));
    }
    return n;
  }

  /// Longest run of consecutive workout days ever.
  int bestStreak() {
    final days = sessions.map((s) => dayOnly(s.date)).toSet().toList()..sort();
    var best = 0, run = 0;
    DateTime? prev;
    for (final d in days) {
      run = (prev != null && d.difference(prev).inDays == 1) ? run + 1 : 1;
      if (run > best) best = run;
      prev = d;
    }
    return best;
  }

  List<int> lastDaysKcal(int n, DateTime end) =>
      [for (var i = n - 1; i >= 0; i--) kcalOn(dayOnly(end).subtract(Duration(days: i)))];

  /// Minutes per day for the [n] days ending on [end].
  List<int> lastDays(int n, DateTime end) =>
      [for (var i = n - 1; i >= 0; i--) minutesOn(dayOnly(end).subtract(Duration(days: i)))];

  /// Minutes per day, Monday..Sunday of the week containing [d].
  List<int> week(DateTime d) {
    final monday = startOfWeek(d);
    return [for (var i = 0; i < 7; i++) minutesOn(monday.add(Duration(days: i)))];
  }

  int countInMonth(DateTime month) =>
      sessions.where((s) => s.date.year == month.year && s.date.month == month.month).length;

  int minutesSince(DateTime from) => sessions.where((s) => !s.date.isBefore(from)).fold(0, (a, s) => a + s.minutes);

  Map<String, int> countByCategory(DateTime from) {
    final m = {for (final c in workoutCategories) c: 0};
    for (final s in sessions) {
      if (s.date.isBefore(from)) continue;
      m[s.category] = (m[s.category] ?? 0) + 1;
    }
    return m;
  }

  /// Days of a challenge (1-based) that have at least one workout.
  Set<int> challengeDaysDone(DateTime joinedAt, int days) {
    final start = dayOnly(joinedAt);
    final done = <int>{};
    for (final s in sessions) {
      final i = dayOnly(s.date).difference(start).inDays;
      if (i >= 0 && i < days) done.add(i + 1);
    }
    return done;
  }
}
