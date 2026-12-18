import 'package:flutter/material.dart';

import '../data/fitness_repository.dart';
import '../data/stats.dart';
import '../models/fitness.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/charts.dart';
import '../widgets/detail_widgets.dart';
import '../widgets/glass.dart';
import 'challenge_detail_page.dart';
import 'challenges_page.dart';
import 'exercise_page.dart';

class _Joined {
  _Joined(this.c, this.joinedAt, Stats stats) {
    final start = dayOnly(joinedAt);
    day = (dayOnly(DateTime.now()).difference(start).inDays + 1).clamp(1, c.days);
    done = stats.challengeDaysDone(joinedAt, c.days);
    finished = done.length >= c.days;
  }
  final Challenge c;
  final DateTime joinedAt;
  late final int day;
  late final Set<int> done;
  late final bool finished;
  double get pct => done.length / c.days;
}

class MyChallengesPage extends StatelessWidget {
  MyChallengesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = FitnessRepository.instance;
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      body: AppBackground(
        child: ListenableBuilder(
          listenable: Listenable.merge([repo.joinedVN, repo.challengesVN, repo.sessionsVN]),
          builder: (context, _) {
            final stats = Stats(repo.sessionsVN.value);
            final joined = <_Joined>[
              for (final c in repo.challengesVN.value)
                if (repo.joinedVN.value[c.id] != null) _Joined(c, repo.joinedVN.value[c.id]!, stats),
            ];
            final active = joined.where((j) => !j.finished).toList();
            final main = active.isNotEmpty ? active.first : null;
            final others = joined.where((j) => j != main).toList();
            return Column(children: [
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(24, top + 12, 24, 20),
                  children: [
                    DetailHeader(
                      title: 'Миний сорилт',
                      action: GlassIconButton(icon: Icons.add_rounded, label: 'Шинэ сорилт олох', onTap: () => push(context, ChallengesPage())),
                    ),
                    SizedBox(height: 22),
                    if (main == null)
                      Glass(
                        radius: 28,
                        padding: EdgeInsets.all(24),
                        child: Column(children: [
                          Icon(Icons.emoji_events_outlined, size: 44),
                          SizedBox(height: 10),
                          Text(joined.isEmpty ? 'Та одоогоор сорилтод нэгдээгүй байна' : 'Бүх сорилтоо дуусгасан байна!', textAlign: TextAlign.center, style: Txt.item),
                          SizedBox(height: 16),
                          PillButton(label: 'Сорилт сонгох', height: 50, onTap: () => push(context, ChallengesPage())),
                        ]),
                      )
                    else
                      _MainCard(j: main),
                    if (others.isNotEmpty) ...[
                      SizedBox(height: 26),
                      Text('Бусад сорилт', style: Txt.h2),
                      SizedBox(height: 12),
                      for (final j in others)
                        Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child: Glass(
                            radius: 24,
                            padding: EdgeInsets.fromLTRB(18, 16, 18, 16),
                            onTap: () => push(context, ChallengeDetailPage(challenge: j.c)),
                            child: Column(children: [
                              Row(children: [
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text(j.c.title, style: Txt.item),
                                    Text(j.finished ? 'Дууссан · ${j.c.days} / ${j.c.days}' : 'Өдөр ${j.day} / ${j.c.days}', style: Txt.sub),
                                  ]),
                                ),
                                if (j.finished)
                                  Tag('Цом авсан', color: AppTheme.red.withValues(alpha: .12), textColor: Color(0xFFC92A2A), icon: Icons.emoji_events_outlined)
                                else
                                  Text('${(j.pct * 100).round()}%', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                              ]),
                              SizedBox(height: 10),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(5),
                                child: LinearProgressIndicator(
                                  value: j.pct,
                                  minHeight: 10,
                                  backgroundColor: AppTheme.grayLight,
                                  color: j.finished ? AppTheme.contrastBg : AppTheme.yellow,
                                ),
                              ),
                            ]),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(24, 0, 24, bottom + 12),
                child: SizedBox(
                  height: 60,
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => push(context, ChallengesPage()),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.ink,
                      side: BorderSide(color: AppTheme.ink, width: 2),
                      shape: StadiumBorder(),
                      textStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    child: Text('Шинэ сорилт олох'),
                  ),
                ),
              ),
            ]);
          },
        ),
      ),
    );
  }
}

class _MainCard extends StatelessWidget {
  _MainCard({required this.j});
  final _Joined j;

  Future<void> _openToday(BuildContext context) async {
    final repo = FitnessRepository.instance;
    if (j.c.items.isEmpty) return;
    final item = j.c.items[(j.day - 1) % j.c.items.length];
    final Workout? w = repo.findWorkout(item.workoutId) ?? await repo.workoutById(item.workoutId);
    if (!context.mounted) return;
    if (w == null || w.exercises.isEmpty) {
      toast(context, 'Энэ дасгал олдсонгүй');
      return;
    }
    push(context, ExercisePage(workout: w, index: 0));
  }

  @override
  Widget build(BuildContext context) {
    final item = j.c.items.isEmpty ? null : j.c.items[(j.day - 1) % j.c.items.length];
    final doneToday = j.done.contains(j.day);
    return Container(
      decoration: BoxDecoration(
        color: Color(j.c.color),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [BoxShadow(color: Color(j.c.color).withValues(alpha: .5), blurRadius: 30, offset: Offset(0, 14))],
      ),
      clipBehavior: Clip.antiAlias,
      padding: EdgeInsets.all(22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InkWell(
          onTap: () => push(context, ChallengeDetailPage(challenge: j.c)),
          child: Row(children: [
            ProgressRing(
              value: j.pct,
              size: 118,
              stroke: 10,
              dashedOuter: false,
              filledCore: false,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('${j.day}', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, height: 1, color: AppTheme.onAccent)),
                Text('/ ${j.c.days} өдөр', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.onAccent)),
              ]),
            ),
            SizedBox(width: 18),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Tag('Идэвхтэй', color: AppTheme.onAccent, textColor: AppTheme.yellow),
                SizedBox(height: 8),
                Text(j.c.title, style: Txt.num.copyWith(height: 1.15, color: AppTheme.onAccent)),
                SizedBox(height: 4),
                Text('${j.c.days - j.day} өдөр үлдсэн · ${(j.pct * 100).round()}%', style: TextStyle(fontSize: 13, color: AppTheme.onAccent.withValues(alpha: .75))),
              ]),
            ),
          ]),
        ),
        SizedBox(height: 18),
        Wrap(spacing: 4, runSpacing: 4, children: [
          for (var d = 1; d <= j.c.days; d++)
            Container(
              width: 16,
              height: 12,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: j.done.contains(d)
                    ? AppTheme.onAccent
                    : (d < j.day ? AppTheme.surface.withValues(alpha: .5) : AppTheme.surface.withValues(alpha: d == j.day ? 1 : .3)),
                border: d == j.day && !j.done.contains(d) ? Border.all(color: AppTheme.onAccent, width: 2) : null,
              ),
            ),
        ]),
        if (item != null) ...[
          SizedBox(height: 18),
          Material(
            color: AppTheme.onAccent,
            shape: StadiumBorder(),
            child: InkWell(
              customBorder: StadiumBorder(),
              onTap: () => _openToday(context),
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 8, 8, 8),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(doneToday ? 'Өнөөдрийн даалгавар хийгдсэн' : 'Өнөөдрийн даалгавар',
                          style: TextStyle(fontSize: 12, color: AppTheme.yellow, fontWeight: FontWeight.w600)),
                      Text('${item.title} · ${item.minutes} мин', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.contrastFg)),
                    ]),
                  ),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: AppTheme.yellow, shape: BoxShape.circle),
                    child: Icon(doneToday ? Icons.check_rounded : Icons.play_arrow_rounded, color: AppTheme.onAccent),
                  ),
                ]),
              ),
            ),
          ),
        ],
      ]),
    );
  }
}
