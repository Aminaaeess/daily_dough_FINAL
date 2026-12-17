import 'package:flutter/material.dart';

import '../data/fitness_repository.dart';
import '../data/stats.dart';
import '../models/fitness.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/charts.dart';
import '../widgets/glass.dart';
import '../widgets/week_strip.dart';
import 'challenges_page.dart';
import 'exercise_page.dart';
import 'library_page.dart';
import 'overview_page.dart';
import 'streak_page.dart';
import 'plan_page.dart';
import '../widgets/manual_log.dart';

class HomePage extends StatefulWidget {
  HomePage({super.key, required this.onOpenTab});
  final ValueChanged<int> onOpenTab;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final repo = FitnessRepository.instance;
  DateTime _selected = dayOnly(DateTime.now());

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: ListenableBuilder(
        listenable: repo.all,
        builder: (context, _) {
          final stats = Stats(repo.sessionsVN.value);
          final now = DateTime.now();
          final top = MediaQuery.paddingOf(context).top;
          return ListView(
            padding: EdgeInsets.fromLTRB(24, top + 16, 24, 130),
            children: [
              _header(),
              SizedBox(height: 26),
              WeekStrip(selected: _selected, onSelect: (d) => setState(() => _selected = d), marked: stats.hasOn),
              SizedBox(height: 26),
              _summary(stats),
              SizedBox(height: 14),
              TodayPlanCard(),
              SizedBox(height: 30),
              SectionHeader('Танд санал болгох', action: 'Бүгд', onAction: () => widget.onOpenTab(1)),
              SizedBox(height: 14),
              _featured(),
              SizedBox(height: 26),
              Text('Ангилал', style: Txt.h2),
              SizedBox(height: 14),
              _categories(),
              SizedBox(height: 30),
              SectionHeader('Зорилго', action: 'Бүгдийг харах', onAction: () => push(context, ChallengesPage())),
              SizedBox(height: 14),
              _goal(stats, now),
              SizedBox(height: 30),
              SectionHeader('Сүүлийнх', action: 'Дэлгэрэнгүй', onAction: () => push(context, OverviewPage())),
              SizedBox(height: 14),
              ..._recent(stats),
              Glass(
                radius: 22,
                padding: EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                onTap: () => showManualLog(context),
                child: Row(children: [
                  Icon(Icons.add_circle_outline_rounded, color: AppTheme.ink),
                  SizedBox(width: 12),
                  Expanded(child: Text('Дасгал гараар нэмэх', style: Txt.item)),
                  Text('алхалт, гүйлт…', style: Txt.sub),
                ]),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _header() {
    return Row(children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(greeting(DateTime.now()), style: Txt.sub.copyWith(fontSize: 14)),
          SizedBox(height: 2),
          Text('Өнөөдөр хөдөлцгөөе!', style: Txt.h1.copyWith(fontSize: 25)),
        ]),
      ),
      _streakChip(),
    ]);
  }

  Widget _summary(Stats stats) {
    final cur = stats.minutesOn(_selected);
    final prev = stats.minutesOn(_selected.subtract(Duration(days: 1)));
    final String title;
    if (prev == 0) {
      title = cur > 0 ? 'Сайн эхлэл!' : 'Өнөөдөр эхэлцгээе';
    } else {
      final pct = ((cur - prev) / prev * 100).round();
      title = pct >= 0 ? 'Идэвх $pct% өслөө' : 'Идэвх ${pct.abs()}% буурлаа';
    }
    Widget stat(String v, String unit, String label) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text.rich(TextSpan(children: [
              TextSpan(text: v, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              TextSpan(text: ' $unit', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            ])),
            SizedBox(height: 2),
            Text(label, style: Txt.sub),
          ]),
        );
    return Glass(
      radius: 28,
      padding: EdgeInsets.all(22),
      onTap: () => widget.onOpenTab(3),
      child: Column(children: [
        Row(children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(color: AppTheme.yellow, borderRadius: BorderRadius.circular(17)),
            child: Center(
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(color: AppTheme.onAccent, shape: BoxShape.circle),
                child: Icon(Icons.check_rounded, color: AppTheme.yellow, size: 18),
              ),
            ),
          ),
          SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              SizedBox(height: 2),
              Text('Өмнөх өдөр: $prev мин дасгал', style: Txt.sub),
            ]),
          ),
        ]),
        SizedBox(height: 18),
        Row(children: [
          stat('$cur', 'МИН', 'Дасгал'),
          stat('${stats.kcalOn(_selected)}', 'ККАЛ', 'Илчлэг'),
          stat('${stats.streak()}', 'ӨДӨР', 'Дараалал'),
        ]),
      ]),
    );
  }

  Widget _goal(Stats stats, DateTime now) {
    final goal = repo.monthlyGoal;
    final done = stats.countInMonth(now);
    return Glass(
      radius: 28,
      padding: EdgeInsets.zero,
      height: 186,
      gradient: LinearGradient(colors: [AppTheme.yellowLight.withValues(alpha: .95), AppTheme.surface.withValues(alpha: .55)]),
      onTap: () => widget.onOpenTab(3),
      child: Stack(children: [
        Positioned(
          right: 16,
          top: 18,
          child: ProgressRing(
            value: goal == 0 ? 0 : done / goal,
            size: 150,
            stroke: 16,
            dashedOuter: false,
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: AppTheme.surface.withValues(alpha: .7), shape: BoxShape.circle),
              child: Icon(Icons.check_rounded, size: 38),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(22, 22, 180, 22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Tag('${daysLeftInMonth(now)} хоног үлдсэн'),
            SizedBox(height: 12),
            Text('Энэ сарын\n$goal дасгал', style: Txt.num.copyWith(fontSize: 26, height: 1.15)),
            SizedBox(height: 8),
            Text('$done хийсэн · үргэлжлүүлээрэй', style: Txt.sub.copyWith(color: AppTheme.soft)),
          ]),
        ),
      ]),
    );
  }

  List<Widget> _recent(Stats stats) {
    final list = stats.sessions.take(3).toList();
    if (list.isEmpty) {
      return [
        Glass(
          radius: 22,
          padding: EdgeInsets.all(20),
          child: Row(children: [
            Expanded(child: Text('Одоогоор дасгал хийгээгүй байна', style: Txt.item)),
            PillButton(label: 'Эхлэх', dark: true, height: 44, expand: false, onTap: () => widget.onOpenTab(1)),
          ]),
        ),
      ];
    }
    return [
      for (final s in list)
        Padding(
          padding: EdgeInsets.only(bottom: 14),
          child: Glass(
            radius: 22,
            onTap: () {
              final w = repo.findWorkout(s.workoutId);
              if (w == null) {
                widget.onOpenTab(1);
              } else {
                push(context, ExercisePage(workout: w, index: 0));
              }
            },
            padding: EdgeInsets.all(10),
            child: Row(children: [
              _thumb(s),
              SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.title, style: Txt.item),
                  Text('${s.category} · ${timeAgo(s.date)}', style: Txt.sub),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${s.minutes} мин', style: Txt.item),
                Text('${s.kcal} ккал', style: Txt.sub),
              ]),
              SizedBox(width: 8),
            ]),
          ),
        ),
    ];
  }

  Widget _streakChip() {
    final n = Stats(repo.sessionsVN.value).streak();
    return Semantics(
      button: true,
      label: '$n өдөр дараалан',
      child: Glass(
        radius: 26,
        height: 52,
        padding: EdgeInsets.symmetric(horizontal: 16),
        onTap: () => push(context, StreakPage(onOpenWorkouts: () => widget.onOpenTab(1))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.local_fire_department_rounded, color: n > 0 ? AppTheme.red : AppTheme.muted),
          SizedBox(width: 4),
          Text('$n', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.ink)),
        ]),
      ),
    );
  }

  Widget _thumb(Session s) {
    final w = repo.findWorkout(s.workoutId);
    if (w != null && w.imageUrl.isNotEmpty) return MediaBox(url: w.imageUrl, width: 56, height: 56, radius: 14, label: '');
    final icon = manualActivities.where((a) => a.$1 == s.title).firstOrNull?.$3 ?? Icons.fitness_center_rounded;
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(color: AppTheme.yellowLight, borderRadius: BorderRadius.circular(14)),
      child: Icon(icon, color: AppTheme.ink),
    );
  }

  /// Big picture cards, one per workout.
  Widget _featured() {
    final list = [...repo.myWorkoutsVN.value.map(repo.asWorkout), ...repo.workoutsVN.value];
    return SizedBox(
      height: 200,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: list.length,
        separatorBuilder: (_, _) => SizedBox(width: 12),
        itemBuilder: (_, i) {
          final w = list[i];
          return GestureDetector(
            onTap: w.exercises.isEmpty ? null : () => push(context, ExercisePage(workout: w, index: 0)),
            child: Container(
              width: 240,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                boxShadow: [BoxShadow(color: AppTheme.shadow, blurRadius: 20, offset: Offset(0, 8))],
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(fit: StackFit.expand, children: [
                MediaBox(url: w.imageUrl, label: ''),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Colors.black.withValues(alpha: .72)],
                      stops: [.35, 1],
                    ),
                  ),
                ),
                Positioned(top: 12, left: 12, child: Tag(w.category)),
                Positioned(
                  left: 14,
                  right: 64,
                  bottom: 14,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(w.title, maxLines: 2, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white, height: 1.15)),
                    SizedBox(height: 2),
                    Text('${w.minutes} мин · ${w.kcal} ккал', style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: .85))),
                  ]),
                ),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: AccentCircleButton(
                    icon: Icons.play_arrow_rounded,
                    label: '${w.title} эхлүүлэх',
                    size: 44,
                    onTap: w.exercises.isEmpty ? null : () => push(context, ExercisePage(workout: w, index: 0)),
                  ),
                ),
              ]),
            ),
          );
        },
      ),
    );
  }

  /// 2×2 picture tiles: Сунгалт / Хүч / Кардио / Иога.
  Widget _categories() {
    const pictures = {'Сунгалт': 'nx04FVBBaSs', 'Хүч': 'uXC_3Gs9Yr0', 'Кардио': '46EUt1kKQfw', 'Иога': 'ESy8ujdrZrk'};
    String imageFor(String c) => pictures[c] == null ? '' : 'https://img.youtube.com/vi/${pictures[c]}/hqdefault.jpg';
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.45,
      padding: EdgeInsets.zero,
      children: [
        for (final c in workoutCategories)
          GestureDetector(
            onTap: () => push(context, LibraryPage(initialCategory: c)),
            child: Container(
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(22)),
              clipBehavior: Clip.antiAlias,
              child: Stack(fit: StackFit.expand, children: [
                MediaBox(url: imageFor(c), label: ''),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Colors.black.withValues(alpha: .65)],
                    ),
                  ),
                ),
                Positioned(
                  left: 12,
                  bottom: 10,
                  child: Text(c, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white)),
                ),
              ]),
            ),
          ),
      ],
    );
  }
}
