import 'package:flutter/material.dart';

import '../data/fitness_repository.dart';
import '../data/stats.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../utils/settings.dart';
import '../widgets/charts.dart';
import '../widgets/glass.dart';
import '../widgets/manual_log.dart';
import 'kcal_page.dart';
import 'my_challenges_page.dart';
import 'overview_page.dart';
import 'streak_page.dart';
import 'water_page.dart';

class ProgressPage extends StatefulWidget {
  ProgressPage({super.key, required this.onOpenTab});
  final ValueChanged<int> onOpenTab;

  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  final repo = FitnessRepository.instance;
  DateTime _day = dayOnly(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return AppBackground(
      child: ListenableBuilder(
        listenable: Listenable.merge([repo.all, Settings.dailyGoalMinutes]),
        builder: (context, _) {
          final stats = Stats(repo.sessionsVN.value);
          final now = DateTime.now();
          final goal = Settings.dailyGoalMinutes.value;
          final minutes = stats.minutesOn(_day);
          final pct = goal == 0 ? 0.0 : (minutes / goal).clamp(0, 1).toDouble();
          final lastMonth = DateTime(now.year, now.month - 1);
          return ListView(
            padding: EdgeInsets.fromLTRB(24, top + 16, 24, 130),
            children: [
              Row(children: [
                GlassIconButton(icon: Icons.arrow_back_rounded, label: 'Нүүр', tint: AppTheme.grayDark.withValues(alpha: .6), onTap: () => widget.onOpenTab(0)),
                Expanded(child: Text('Ахиц', textAlign: TextAlign.center, style: Txt.navTitle)),
                GlassIconButton(icon: Icons.more_horiz_rounded, label: 'Тохиргоо', tint: AppTheme.grayDark.withValues(alpha: .6), onTap: _settings),
              ]),
              SizedBox(height: 24),
              _dates(now),
              SizedBox(height: 26),
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Өдрийн дасгал', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                    SizedBox(height: 4),
                    Text('$minutes мин', style: Txt.big),
                    SizedBox(height: 10),
                    _line(Icons.flag_outlined, AppTheme.ink, minutes >= goal ? 'Зорилго биелсэн!' : 'Зорилго · ${goal - minutes} мин'),
                    SizedBox(height: 6),
                    _line(Icons.local_fire_department_outlined, AppTheme.red, '${stats.streak()} өдөр дараалан'),
                  ]),
                ),
                ProgressRing(
                  value: pct,
                  size: 170,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('${(pct * 100).round()}%', style: Txt.num.copyWith(fontSize: 34)),
                    Text('Гүйцэтгэл', style: Txt.sub.copyWith(color: AppTheme.soft, fontSize: 15)),
                  ]),
                ),
              ]),
              SizedBox(height: 26),
              Row(children: [
                Expanded(flex: 3, child: _chip('${stats.countInMonth(lastMonth)}', 'Өнгөрсөн сар')),
                SizedBox(width: 8),
                Expanded(flex: 5, child: _chip('${stats.countInMonth(now)} дасгал', 'Энэ сард', icon: true)),
                SizedBox(width: 8),
                Expanded(flex: 3, child: _chip('${repo.monthlyGoal}', 'Зорилт', onTap: _editMonthlyGoal)),
              ]),
              SizedBox(height: 30),
              SectionHeader('Статистик', action: 'Бүгд', onAction: () => push(context, OverviewPage())),
              SizedBox(height: 14),
              _grid(stats),
            ],
          );
        },
      ),
    );
  }

  Widget _line(IconData icon, Color color, String text) => Row(children: [
        Icon(icon, color: color, size: 20),
        SizedBox(width: 8),
        Flexible(child: Text(text, style: TextStyle(fontSize: 14))),
      ]);

  Widget _dates(DateTime now) {
    final today = dayOnly(now);
    final days = [for (var i = -2; i <= 2; i++) _day.add(Duration(days: i))];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final d in days)
          if (sameDay(d, _day))
            Container(
              height: 50,
              padding: EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppTheme.yellow,
                borderRadius: BorderRadius.circular(25),
                boxShadow: [BoxShadow(color: AppTheme.yellow.withValues(alpha: .55), blurRadius: 16, offset: Offset(0, 6))],
              ),
              child: Text(sameDay(d, today) ? 'Өнөөдөр, ${monthDay(d)}' : '${weekdayShort(d)}, ${monthDay(d)}',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.onAccent)),
            )
          else
            Glass(
              radius: 23,
              width: 46,
              height: 46,
              padding: EdgeInsets.zero,
              shadow: false,
              onTap: d.isAfter(today) ? null : () => setState(() => _day = d),
              child: Center(
                child: Text('${d.day}', style: TextStyle(fontSize: 15, color: d.isAfter(today) ? AppTheme.muted : AppTheme.ink)),
              ),
            ),
      ],
    );
  }

  Widget _chip(String value, String label, {bool icon = false, VoidCallback? onTap}) {
    return Glass(
      radius: 18,
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      onTap: onTap,
      child: Row(children: [
        if (icon) ...[
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: AppTheme.yellowLight, shape: BoxShape.circle),
            child: Icon(Icons.check_rounded, size: 18),
          ),
          SizedBox(width: 10),
        ],
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            Text(label, style: Txt.sub.copyWith(fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        ),
      ]),
    );
  }

  Widget _grid(Stats stats) {
    Widget tile(String name, String value, String unit, IconData icon, Color bg, Color ink, {VoidCallback? onTap, VoidCallback? onLong}) => Glass(
          radius: 24,
          height: 120,
          padding: EdgeInsets.all(18),
          onTap: onTap,
          onLongPress: onLong,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Row(children: [
              Expanded(child: Text(name, style: TextStyle(fontSize: 13, color: AppTheme.soft))),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                child: Icon(icon, size: 16, color: ink),
              ),
            ]),
            Text.rich(TextSpan(children: [
              TextSpan(text: value, style: Txt.num),
              TextSpan(text: ' $unit', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
            ])),
          ]),
        );
    final weekStart = startOfWeek(_day);
    void openWorkouts() => widget.onOpenTab(1);
    return StreamBuilder<int>(
      stream: repo.waterMl(_day),
      builder: (context, snap) {
        final ml = snap.data ?? 0;
        final liters = (ml / 1000).toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '');
        final tiles = [
          tile('Илчлэг', '${stats.kcalOn(_day)}', 'ккал', Icons.local_fire_department_rounded, AppTheme.pinkLight, AppTheme.red,
              onTap: () => push(context, KcalPage(day: _day, onOpenWorkouts: openWorkouts))),
          tile('Ус', liters.isEmpty ? '0' : liters, 'литр', Icons.water_drop_outlined, AppTheme.yellowLight, AppTheme.ink,
              onTap: () => push(context, WaterPage(day: _day))),
          tile('Дараалал', '${stats.streak()}', 'өдөр', Icons.bolt_rounded, AppTheme.yellow, AppTheme.ink,
              onTap: () => push(context, StreakPage(onOpenWorkouts: openWorkouts))),
          tile('Сорилт', '${repo.joinedVN.value.length}', 'идэвхтэй', Icons.emoji_events_outlined, AppTheme.yellowLight, AppTheme.ink,
              onTap: () => push(context, MyChallengesPage())),
          tile('Дасгал', '${stats.countOn(_day)}', 'удаа', Icons.fitness_center_rounded, AppTheme.grayDark, AppTheme.ink,
              onTap: () => push(context, OverviewPage())),
          tile('7 хоногт', '${stats.minutesSince(weekStart)}', 'мин', Icons.timer_outlined, AppTheme.grayDark, AppTheme.ink,
              onTap: () => push(context, OverviewPage())),
        ];
        return GridView(
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            mainAxisExtent: 120,
          ),
          children: tiles,
        );
      },
    );
  }

  void _settings() {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: Icon(Icons.flag_outlined),
            title: Text('Өдрийн зорилго (минут)'),
            trailing: Text('${Settings.dailyGoalMinutes.value} мин'),
            onTap: () {
              Navigator.pop(sheet);
              _editDailyGoal();
            },
          ),
          ListTile(
            leading: Icon(Icons.calendar_month_outlined),
            title: Text('Сарын зорилго (дасгал)'),
            trailing: Text('${repo.monthlyGoal}'),
            onTap: () {
              Navigator.pop(sheet);
              _editMonthlyGoal();
            },
          ),
          ListTile(
            leading: Icon(Icons.add_circle_outline_rounded),
            title: Text('Дасгал гараар нэмэх'),
            onTap: () {
              Navigator.pop(sheet);
              showManualLog(context);
            },
          ),
          ListTile(
            leading: Icon(Icons.today_outlined),
            title: Text('Өнөөдөр рүү буцах'),
            onTap: () {
              Navigator.pop(sheet);
              setState(() => _day = dayOnly(DateTime.now()));
            },
          ),
        ]),
      ),
    );
  }

  Future<void> _editDailyGoal() async {
    final v = await _pickNumber('Өдрийн зорилго', Settings.dailyGoalMinutes.value, 10, 120, 5, 'мин');
    if (v != null) await Settings.setDailyGoal(v);
  }

  Future<void> _editMonthlyGoal() async {
    final v = await _pickNumber('Сарын зорилго', repo.monthlyGoal, 4, 60, 1, 'дасгал');
    if (v != null) await repo.updateProfile({'monthlyGoal': v});
  }

  Future<int?> _pickNumber(String title, int initial, int min, int max, int step, String unit) {
    var value = initial.clamp(min, max).toInt();
    return showDialog<int>(
      context: context,
      builder: (dctx) => StatefulBuilder(
        builder: (dctx, setLocal) => AlertDialog(
          title: Text(title),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('$value $unit', style: Txt.num),
            Slider(
              value: value.toDouble(),
              min: min.toDouble(),
              max: max.toDouble(),
              divisions: (max - min) ~/ step,
              activeColor: AppTheme.ink,
              onChanged: (v) => setLocal(() => value = v.round()),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dctx), child: Text('Болих')),
            FilledButton(onPressed: () => Navigator.pop(dctx, value), child: Text('Хадгалах')),
          ],
        ),
      ),
    );
  }
}
