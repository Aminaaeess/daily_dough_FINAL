import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/fitness_repository.dart';
import '../data/stats.dart';
import '../models/fitness.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../utils/settings.dart';
import '../widgets/detail_widgets.dart';
import '../widgets/glass.dart';
import 'exercise_page.dart';

class KcalPage extends StatefulWidget {
  KcalPage({super.key, this.day, this.onOpenWorkouts});
  final DateTime? day;
  final VoidCallback? onOpenWorkouts;

  @override
  State<KcalPage> createState() => _KcalPageState();
}

class _KcalPageState extends State<KcalPage> {
  final repo = FitnessRepository.instance;
  late final DateTime _day = dayOnly(widget.day ?? DateTime.now());
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      body: AppBackground(
        child: ListenableBuilder(
          listenable: Listenable.merge([repo.sessionsVN, Settings.kcalGoal]),
          builder: (context, _) {
            final stats = Stats(repo.sessionsVN.value);
            final goal = Settings.kcalGoal.value;
            final today = stats.on(_day)..sort((a, b) => a.date.compareTo(b.date));
            final burned = stats.kcalOn(_day);
            final minutes = stats.minutesOn(_day);
            return Column(children: [
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(24, top + 12, 24, 20),
                  children: [
                    DetailHeader(
                      title: 'Илчлэг',
                      action: GlassIconButton(
                        icon: Icons.fitness_center_rounded,
                        label: 'Дасгал эхлүүлэх',
                        onTap: () {
                          Navigator.pop(context);
                          widget.onOpenWorkouts?.call();
                        },
                      ),
                    ),
                    SizedBox(height: 20),
                    SegmentTabs(index: _tab, onChanged: (i) => setState(() => _tab = i)),
                    SizedBox(height: 24),
                    if (_tab == 0) ...[
                      Center(
                        child: Semantics(
                          label: 'Өнөөдөр $burned ккал шатаасан, зорилго $goal',
                          child: SizedBox(
                            width: 300,
                            height: 180,
                            child: Stack(children: [
                              TweenAnimationBuilder<double>(
                                tween: Tween(end: goal == 0 ? 0 : math.min(burned / goal, 1).toDouble()),
                                duration: Duration(milliseconds: 800),
                                curve: Curves.easeOutCubic,
                                builder: (_, f, _) => CustomPaint(size: Size(300, 180), painter: _GaugePainter(f)),
                              ),
                              Positioned(
                                left: 0,
                                right: 0,
                                top: 58,
                                child: Column(children: [
                                  Icon(Icons.local_fire_department_rounded, color: AppTheme.red, size: 28),
                                  Text('$burned', style: TextStyle(fontSize: 56, fontWeight: FontWeight.w700, letterSpacing: -2, height: 1)),
                                  Text('/ $goal ккал шатаасан', style: TextStyle(fontSize: 15, color: AppTheme.soft)),
                                ]),
                              ),
                            ]),
                          ),
                        ),
                      ),
                      SizedBox(height: 20),
                      Row(children: [
                        Expanded(child: _mini('${today.length}', '', 'Дасгал')),
                        SizedBox(width: 10),
                        Expanded(child: _mini('$minutes', 'мин', 'Идэвхтэй')),
                        SizedBox(width: 10),
                        Expanded(child: _mini('${math.max(goal - burned, 0)}', '', 'Үлдсэн')),
                      ]),
                      SizedBox(height: 26),
                      Text('Өнөөдрийн дасгалууд', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -.2)),
                      SizedBox(height: 12),
                      if (today.isEmpty)
                        Glass(
                          radius: 20,
                          child: Row(children: [
                            Expanded(child: Text('Өнөөдөр дасгал хийгээгүй байна', style: Txt.item)),
                            PillButton(
                              label: 'Эхлэх',
                              height: 44,
                              expand: false,
                              onTap: () {
                                Navigator.pop(context);
                                widget.onOpenWorkouts?.call();
                              },
                            ),
                          ]),
                        )
                      else
                        for (final s in today) Padding(padding: EdgeInsets.only(bottom: 10), child: _row(s)),
                    ] else
                      _history(stats, goal),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(24, 0, 24, bottom + 12),
                child: CounterBar(
                  minusLabel: 'Зорилго багасгах',
                  plusLabel: 'Зорилго нэмэх',
                  onMinus: goal <= 100 ? null : () => Settings.setKcalGoal(goal - 50),
                  onPlus: goal >= 1500 ? null : () => Settings.setKcalGoal(goal + 50),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('Өдрийн зорилго', style: TextStyle(fontSize: 13, color: AppTheme.soft)),
                    Text('$goal ккал', style: Txt.num),
                  ]),
                ),
              ),
            ]);
          },
        ),
      ),
    );
  }

  Widget _mini(String v, String unit, String label) => Glass(
        radius: 20,
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text.rich(TextSpan(children: [
            TextSpan(text: v, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            if (unit.isNotEmpty) TextSpan(text: ' $unit', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ])),
          Text(label, style: Txt.sub),
        ]),
      );

  Widget _row(Session s) {
    final (bg, ink, icon) = switch (s.category) {
      'Хүч' => (AppTheme.yellow, AppTheme.onAccent, Icons.fitness_center_rounded),
      'Кардио' => (AppTheme.pinkLight, AppTheme.red, Icons.monitor_heart_outlined),
      'Иога' => (AppTheme.grayDark, AppTheme.ink, Icons.self_improvement_rounded),
      _ => (AppTheme.yellowLight, AppTheme.ink, Icons.accessibility_new_rounded),
    };
    final t = '${s.date.hour.toString().padLeft(2, '0')}:${s.date.minute.toString().padLeft(2, '0')}';
    return Glass(
      radius: 20,
      height: 66,
      padding: EdgeInsets.symmetric(horizontal: 11),
      onTap: () {
        final w = repo.findWorkout(s.workoutId);
        if (w != null && w.exercises.isNotEmpty) push(context, ExercisePage(workout: w, index: 0));
      },
      child: Row(children: [
        (repo.findWorkout(s.workoutId)?.imageUrl ?? '').isNotEmpty
            ? MediaBox(url: repo.findWorkout(s.workoutId)!.imageUrl, width: 44, height: 44, radius: 12, label: '')
            : Container(width: 44, height: 44, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)), child: Icon(icon, size: 20, color: ink)),
        SizedBox(width: 12),
        Expanded(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            Text('$t · ${s.minutes} мин', style: Txt.sub.copyWith(fontSize: 12)),
          ]),
        ),
        Text.rich(TextSpan(children: [
          TextSpan(text: '${s.kcal}', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          TextSpan(text: ' ккал', style: TextStyle(fontSize: 12)),
        ])),
      ]),
    );
  }

  Widget _history(Stats stats, int goal) {
    final n = _tab == 1 ? 7 : 30;
    return HistoryBars(
      values: stats.lastDaysKcal(n, _day),
      labels: historyLabels(n, _day),
      goal: goal,
      unit: 'ккал',
      overColor: AppTheme.red,
      underColor: AppTheme.yellow,
      height: 330,
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter(this.f);
  final double f;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height - 20);
    const r = 120.0;
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawArc(
      rect,
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = AppTheme.ink.withValues(alpha: .07)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 26
        ..strokeCap = StrokeCap.round,
    );
    if (f > 0) {
      canvas.drawArc(
        rect,
        math.pi,
        math.pi * f,
        false,
        Paint()
          ..shader = const LinearGradient(colors: [Color(0xFFFFE98F), AppTheme.yellow, AppTheme.red], stops: [0, .6, 1]).createShader(rect)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 26
          ..strokeCap = StrokeCap.round,
      );
    }
    final a = math.pi * (1 + f);
    final dot = Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
    canvas.drawCircle(dot, 11, Paint()..color = AppTheme.surface);
    canvas.drawCircle(
      dot,
      11,
      Paint()
        ..color = AppTheme.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    final dash = Paint()
      ..color = AppTheme.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    const segs = 40;
    for (var i = 0; i < segs; i++) {
      canvas.drawArc(Rect.fromCircle(center: c, radius: r + 14), math.pi + i * math.pi / segs, math.pi / segs / 2, false, dash);
    }
  }

  @override
  bool shouldRepaint(_GaugePainter old) => old.f != f;
}
