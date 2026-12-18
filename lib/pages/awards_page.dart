import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../data/fitness_repository.dart';
import '../data/stats.dart';
import '../models/fitness.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/detail_widgets.dart';
import '../widgets/glass.dart';

class _Badge {
  const _Badge(this.title, this.hint, this.icon, this.value, this.target);
  final String title;
  final String hint;
  final IconData icon;
  final int value;
  final int target;
  bool get done => value >= target;
}

/// Badges earned from the user's own history + weekly leaderboard.
class AwardsPage extends StatefulWidget {
  const AwardsPage({super.key});

  @override
  State<AwardsPage> createState() => _AwardsPageState();
}

class _AwardsPageState extends State<AwardsPage> {
  final repo = FitnessRepository.instance;
  int _tab = 0;
  Future<List<LeaderRow>>? _board;

  @override
  void initState() {
    super.initState();
    _loadBoard();
  }

  void _loadBoard() {
    final mine = Stats(repo.sessionsVN.value).minutesSince(startOfWeek(DateTime.now()));
    _board = () async {
      try {
        await repo.publishWeek(mine);
      } catch (_) {}
      final rows = await repo.leaderboard([repo.uid, ...repo.following.where((u) => !u.startsWith('demo_'))]);
      if (!rows.any((r) => r.uid == repo.uid)) rows.add(LeaderRow(uid: repo.uid, name: repo.displayName, minutes: mine));
      if (kDebugMode) {
        const demoMinutes = {'demo_bolor': 185, 'demo_saraa': 160, 'demo_anu': 120, 'demo_temuulen': 95, 'demo_erdene': 70, 'demo_nomin': 45};
        for (final e in demoMinutes.entries) {
          rows.add(LeaderRow(uid: e.key, name: DemoData.demoUsers[e.key]!, minutes: e.value));
        }
      }
      return rows..sort((a, b) => b.minutes.compareTo(a.minutes));
    }();
  }

  List<_Badge> _badges(Stats s) {
    final totalKcal = s.sessions.fold<int>(0, (a, x) => a + x.kcal);
    final totalMin = s.sessions.fold<int>(0, (a, x) => a + x.minutes);
    final early = s.sessions.where((x) => x.date.hour < 8).length;
    final finished = repo.joinedVN.value.entries.where((e) {
      final c = repo.challengesVN.value.where((c) => c.id == e.key).firstOrNull;
      return c != null && s.challengeDaysDone(e.value, c.days).length >= c.days;
    }).length;
    final best = s.bestStreak();
    return [
      _Badge('Анхны алхам', 'Эхний дасгалаа хий', Icons.flag_rounded, s.sessions.length, 1),
      _Badge('3 өдөр', '3 өдөр дараалан', Icons.local_fire_department_outlined, best, 3),
      _Badge('7 өдөр', '7 өдөр дараалан', Icons.local_fire_department_rounded, best, 7),
      _Badge('30 өдөр', '30 өдөр дараалан', Icons.whatshot_rounded, best, 30),
      _Badge('10 дасгал', 'Нийт 10 дасгал', Icons.fitness_center_rounded, s.sessions.length, 10),
      _Badge('50 дасгал', 'Нийт 50 дасгал', Icons.military_tech_rounded, s.sessions.length, 50),
      _Badge('1000 ккал', 'Нийт 1000 ккал', Icons.bolt_rounded, totalKcal, 1000),
      _Badge('5000 ккал', 'Нийт 5000 ккал', Icons.electric_bolt_rounded, totalKcal, 5000),
      _Badge('10 цаг', 'Нийт 600 минут', Icons.timer_rounded, totalMin, 600),
      _Badge('Эрт босогч', '08:00-аас өмнө 5 удаа', Icons.wb_twilight_rounded, early, 5),
      _Badge('Цуглуулагч', '5 дасгал хадгал', Icons.bookmark_rounded, repo.favorites.length, 5),
      _Badge('Аварга', 'Сорилт дуусга', Icons.emoji_events_rounded, finished, 1),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      body: AppBackground(
        child: ListenableBuilder(
          listenable: Listenable.merge([repo.sessionsVN, repo.profileVN, repo.joinedVN]),
          builder: (context, _) {
            final badges = _badges(Stats(repo.sessionsVN.value));
            final got = badges.where((b) => b.done).length;
            return ListView(
              padding: EdgeInsets.fromLTRB(24, top + 12, 24, 40),
              children: [
                DetailHeader(title: 'Шагнал'),
                SizedBox(height: 20),
                SegmentTabs(index: _tab, labels: ['Медаль', 'Тэргүүлэгчид'], onChanged: (i) => setState(() => _tab = i)),
                SizedBox(height: 22),
                if (_tab == 0) ...[
                  Container(
                    padding: EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [Color(0xFFFFE98F), AppTheme.yellow]),
                      borderRadius: BorderRadius.circular(26),
                    ),
                    child: Row(children: [
                      Icon(Icons.emoji_events_rounded, size: 44, color: AppTheme.onAccent),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('$got / ${badges.length}', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: AppTheme.onAccent)),
                          Text('медаль цуглуулсан', style: TextStyle(fontSize: 14, color: AppTheme.onAccent)),
                        ]),
                      ),
                    ]),
                  ),
                  SizedBox(height: 18),
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: .78,
                    children: [for (final b in badges) _badge(b)],
                  ),
                ] else
                  FutureBuilder<List<LeaderRow>>(
                    future: _board,
                    builder: (context, snap) {
                      if (!snap.hasData) return Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator(color: AppTheme.ink)));
                      final rows = snap.data!;
                      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Энэ 7 хоногийн идэвхтэй минут', style: Txt.sub.copyWith(fontSize: 14)),
                        SizedBox(height: 12),
                        for (var i = 0; i < rows.length; i++) _leader(i, rows[i]),
                        SizedBox(height: 8),
                        Text('Таны дагасан хүмүүс энд харагдана. Хамт олон хэсгээс дагаарай.', style: Txt.sub),
                      ]);
                    },
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _badge(_Badge b) {
    return Glass(
      radius: 22,
      padding: EdgeInsets.fromLTRB(8, 14, 8, 10),
      onTap: () => toast(context, b.done ? '${b.title}: авсан!' : '${b.hint} · ${b.value.clamp(0, b.target)}/${b.target}'),
      child: Column(children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: b.done ? LinearGradient(colors: [Color(0xFFFFE98F), AppTheme.yellow], begin: Alignment.topLeft, end: Alignment.bottomRight) : null,
            color: b.done ? null : AppTheme.grayLight,
            boxShadow: b.done ? [BoxShadow(color: AppTheme.yellow.withValues(alpha: AppTheme.glow), blurRadius: 14)] : null,
          ),
          child: Icon(b.icon, color: b.done ? AppTheme.onAccent : AppTheme.muted, size: 28),
        ),
        SizedBox(height: 8),
        Text(b.title, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: b.done ? AppTheme.ink : AppTheme.muted)),
        Spacer(),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(value: (b.value / b.target).clamp(0, 1).toDouble(), minHeight: 5, backgroundColor: AppTheme.grayLight, color: AppTheme.yellow),
        ),
      ]),
    );
  }

  Widget _leader(int i, LeaderRow r) {
    final me = r.uid == repo.uid;
    final medal = i < 3 ? [Color(0xFFFFD84D), Color(0xFFC7C7CC), Color(0xFFE3A869)][i] : null;
    return Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: Glass(
        radius: 20,
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        tint: me ? AppTheme.yellow.withValues(alpha: AppTheme.dark ? .22 : .35) : null,
        child: Row(children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: medal ?? AppTheme.grayLight, shape: BoxShape.circle),
            child: Text('${i + 1}', style: TextStyle(fontWeight: FontWeight.w700, color: medal != null ? AppTheme.onAccent : AppTheme.ink)),
          ),
          SizedBox(width: 12),
          InitialAvatar(r.name, size: 40, color: me ? AppTheme.yellow : AppTheme.grayDark),
          SizedBox(width: 12),
          Expanded(child: Text(me ? '${r.name} (та)' : r.name, style: Txt.item)),
          Text('${r.minutes} мин', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.ink)),
        ]),
      ),
    );
  }
}
