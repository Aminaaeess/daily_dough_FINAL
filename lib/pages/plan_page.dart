import 'package:flutter/material.dart';

import '../data/fitness_repository.dart';
import '../models/fitness.dart';
import '../theme/app_theme.dart';
import '../widgets/detail_widgets.dart';
import '../widgets/glass.dart';
import 'builder_page.dart';
import 'timer_page.dart';

const _dayNames = ['Даваа', 'Мягмар', 'Лхагва', 'Пүрэв', 'Баасан', 'Бямба', 'Ням'];

/// Weekly plan: which workout on which weekday (users/{uid}.plan).
class PlanPage extends StatelessWidget {
  const PlanPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = FitnessRepository.instance;
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final today = DateTime.now().weekday;
    return Scaffold(
      body: AppBackground(
        child: ListenableBuilder(
          listenable: Listenable.merge([repo.profileVN, repo.workoutsVN, repo.myWorkoutsVN]),
          builder: (context, _) {
            final plan = repo.plan;
            final todayWorkout = plan[today] == null ? null : repo.findWorkout(plan[today]!);
            final planned = plan.values.where((id) => repo.findWorkout(id) != null).length;
            final minutes = plan.values.fold<int>(0, (a, id) => a + (repo.findWorkout(id)?.minutes ?? 0));
            return Column(children: [
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(24, top + 12, 24, 20),
                  children: [
                    DetailHeader(
                      title: '7 хоногийн төлөвлөгөө',
                      action: GlassIconButton(icon: Icons.add_rounded, label: 'Дасгал зохиох', onTap: () => push(context, BuilderPage())),
                    ),
                    SizedBox(height: 22),
                    Row(children: [
                      Expanded(child: _summary('$planned', 'дасгалын өдөр')),
                      SizedBox(width: 10),
                      Expanded(child: _summary('${7 - planned}', 'амралтын өдөр')),
                      SizedBox(width: 10),
                      Expanded(child: _summary('$minutes', 'мин / 7 хоног')),
                    ]),
                    SizedBox(height: 22),
                    for (var d = 1; d <= 7; d++) _dayRow(context, repo, d, plan[d], d == today),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(24, 0, 24, bottom + 12),
                child: PillButton(
                  label: todayWorkout == null ? 'Өнөөдөр амралтын өдөр' : 'Өнөөдрийн дасгал эхлүүлэх',
                  subtitle: todayWorkout == null ? 'Өдөр дээр дарж дасгал сонгоорой' : '${todayWorkout.title} · ${todayWorkout.minutes} мин',
                  dark: todayWorkout == null,
                  onTap: todayWorkout == null || todayWorkout.exercises.isEmpty ? null : () => push(context, TimerPage(workout: todayWorkout)),
                ),
              ),
            ]);
          },
        ),
      ),
    );
  }

  Widget _summary(String v, String label) => Glass(
        radius: 20,
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(v, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppTheme.ink)),
          Text(label, style: Txt.sub.copyWith(fontSize: 12)),
        ]),
      );

  Widget _dayRow(BuildContext context, FitnessRepository repo, int day, String? id, bool isToday) {
    final w = id == null ? null : repo.findWorkout(id);
    final rest = w == null;
    return Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: Glass(
        radius: 22,
        padding: EdgeInsets.all(10),
        tint: isToday ? AppTheme.yellow.withValues(alpha: AppTheme.dark ? .22 : .35) : null,
        onTap: () => _pick(context, repo, day),
        child: Row(children: [
          SizedBox(
            width: 64,
            height: 64,
            child: Stack(children: [
              if (!rest && w.imageUrl.isNotEmpty)
                MediaBox(url: w.imageUrl, width: 64, height: 64, radius: 16, label: '')
              else
                Container(
                  decoration: BoxDecoration(color: isToday ? AppTheme.yellow : AppTheme.grayLight, borderRadius: BorderRadius.circular(16)),
                  child: Center(child: Icon(rest ? Icons.bedtime_outlined : Icons.fitness_center_rounded, color: isToday ? AppTheme.onAccent : AppTheme.muted)),
                ),
              Positioned(
                left: 4,
                top: 4,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: isToday ? AppTheme.yellow : AppTheme.contrastBg, borderRadius: BorderRadius.circular(8)),
                  child: Text(_dayNames[day - 1].substring(0, 2), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: isToday ? AppTheme.onAccent : AppTheme.contrastFg)),
                ),
              ),
            ]),
          ),
          SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(isToday ? '${_dayNames[day - 1]} · Өнөөдөр' : _dayNames[day - 1], style: Txt.sub),
              Text(rest ? 'Амралт' : w.title, style: Txt.item.copyWith(color: rest ? AppTheme.muted : AppTheme.ink)),
              if (!rest) Text('${w.category} · ${w.minutes} мин', style: Txt.sub.copyWith(fontSize: 12)),
            ]),
          ),
          Icon(rest ? Icons.add_circle_outline_rounded : Icons.edit_outlined, color: AppTheme.ink),
          SizedBox(width: 8),
        ]),
      ),
    );
  }

  Future<void> _pick(BuildContext context, FitnessRepository repo, int day) async {
    final options = [
      ...repo.myWorkoutsVN.value.map(repo.asWorkout),
      ...repo.workoutsVN.value,
    ];
    final current = repo.plan[day];
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => SizedBox(
        height: MediaQuery.sizeOf(sheet).height * .65,
        child: Column(children: [
          Text(_dayNames[day - 1], style: Txt.h2),
          SizedBox(height: 8),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                ListTile(
                  leading: Icon(Icons.bedtime_outlined, color: AppTheme.ink),
                  title: Text('Амралтын өдөр'),
                  trailing: current == null ? Icon(Icons.check_rounded, color: AppTheme.ink) : null,
                  onTap: () => Navigator.pop(sheet, ''),
                ),
                for (final w in options)
                  ListTile(
                    leading: MediaBox(url: w.imageUrl, width: 44, height: 44, radius: 12, label: ''),
                    title: Text(w.title),
                    subtitle: Text('${w.level} · ${w.minutes} мин'),
                    trailing: current == w.id ? Icon(Icons.check_rounded, color: AppTheme.ink) : null,
                    onTap: () => Navigator.pop(sheet, w.id),
                  ),
              ],
            ),
          ),
        ]),
      ),
    );
    if (picked == null) return;
    try {
      await repo.setPlanDay(day, picked.isEmpty ? null : picked);
    } catch (_) {
      if (context.mounted) toast(context, 'Хадгалж чадсангүй');
    }
  }
}

/// Small card for the Home screen: today's planned workout.
class TodayPlanCard extends StatelessWidget {
  const TodayPlanCard({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = FitnessRepository.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([repo.profileVN, repo.myWorkoutsVN, repo.workoutsVN]),
      builder: (context, _) {
        final id = repo.plan[DateTime.now().weekday];
        final Workout? w = id == null ? null : repo.findWorkout(id);
        return Glass(
          radius: 24,
          padding: EdgeInsets.fromLTRB(18, 14, 12, 14),
          onTap: () => push(context, PlanPage()),
          child: Row(children: [
            Icon(Icons.event_note_rounded, color: AppTheme.ink),
            SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Өнөөдрийн төлөвлөгөө', style: Txt.sub),
                Text(w == null ? (repo.plan.isEmpty ? '7 хоногоо төлөвлөөрэй' : 'Амралтын өдөр') : w.title, style: Txt.item),
              ]),
            ),
            if (w != null && w.exercises.isNotEmpty)
              AccentCircleButton(icon: Icons.play_arrow_rounded, label: '${w.title} эхлүүлэх', size: 46, onTap: () => push(context, TimerPage(workout: w)))
            else
              Icon(Icons.chevron_right_rounded, color: AppTheme.ink),
          ]),
        );
      },
    );
  }
}
