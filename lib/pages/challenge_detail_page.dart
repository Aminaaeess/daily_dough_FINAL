import 'package:flutter/material.dart';

import '../data/fitness_repository.dart';
import '../data/stats.dart';
import '../models/fitness.dart';
import '../theme/app_theme.dart';
import '../widgets/glass.dart';
import 'exercise_page.dart';
import 'timer_page.dart';

class ChallengeDetailPage extends StatefulWidget {
  ChallengeDetailPage({super.key, required this.challenge});
  final Challenge challenge;

  @override
  State<ChallengeDetailPage> createState() => _ChallengeDetailPageState();
}

class _ChallengeDetailPageState extends State<ChallengeDetailPage> {
  final repo = FitnessRepository.instance;
  bool _busy = false;

  Challenge get c => widget.challenge;

  Future<void> _openItem(ChallengeItem item, {bool timer = false}) async {
    final w = repo.findWorkout(item.workoutId) ?? await repo.workoutById(item.workoutId);
    if (!mounted) return;
    if (w == null || w.exercises.isEmpty) {
      toast(context, 'Энэ дасгал олдсонгүй');
      return;
    }
    push(context, timer ? TimerPage(workout: w) : ExercisePage(workout: w, index: 0));
  }

  Future<void> _join(bool joined) async {
    if (joined) {
      if (c.items.isNotEmpty) await _openItem(c.items.first, timer: true);
      return;
    }
    setState(() => _busy = true);
    try {
      await repo.joinChallenge(c);
      if (mounted) toast(context, 'Сорилтод нэгдлээ! Өнөөдрөөс эхэлцгээе.');
    } catch (_) {
      if (mounted) toast(context, 'Нэгдэж чадсангүй');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _leave() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dctx) => AlertDialog(
        title: Text('Сорилтоос гарах уу?'),
        content: Text('Таны хийсэн дасгалууд устахгүй.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dctx, false), child: Text('Болих')),
          FilledButton(onPressed: () => Navigator.pop(dctx, true), child: Text('Гарах')),
        ],
      ),
    );
    if (ok == true) await repo.leaveChallenge(c);
  }

  void _calendar(DateTime? joinedAt) {
    final done = joinedAt == null ? <int>{} : Stats(repo.sessionsVN.value).challengeDaysDone(joinedAt, c.days);
    final today = joinedAt == null ? 0 : DateTime.now().difference(DateTime(joinedAt.year, joinedAt.month, joinedAt.day)).inDays + 1;
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Хуваарь · ${done.length}/${c.days} өдөр', style: Txt.h2),
            SizedBox(height: 6),
            Text(joinedAt == null ? 'Нэгдсэний дараа өдрүүд тань энд тэмдэглэгдэнэ.' : 'Дасгал хийсэн өдөр шараар тэмдэглэгдэнэ.', style: Txt.sub),
            SizedBox(height: 16),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (var d = 1; d <= c.days; d++)
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: done.contains(d) ? AppTheme.yellow : AppTheme.grayLight,
                    borderRadius: BorderRadius.circular(12),
                    border: d == today ? Border.all(color: AppTheme.ink, width: 1.5) : null,
                  ),
                  child: Text('$d', style: TextStyle(fontSize: 13, fontWeight: done.contains(d) ? FontWeight.w700 : FontWeight.w500)),
                ),
            ]),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      body: ValueListenableBuilder(
        valueListenable: repo.joinedVN,
        builder: (context, joinedMap, _) {
          final joinedAt = joinedMap[c.id];
          final joined = joinedAt != null;
          return Stack(children: [
            Positioned(left: 0, right: 0, top: 0, height: 340 + top, child: MediaBox(url: c.imageUrl, label: 'Сорилтын зураг', color: Color(c.color))),
            Positioned.fill(
              top: 300 + top,
              child: ClipRRect(
                borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
                child: ColoredBox(
                  color: AppTheme.cream,
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(24, 26, 24, 120 + bottom),
                    children: [
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(c.title, style: Txt.h1Detail),
                            SizedBox(height: 4),
                            Text('${c.days} хоног · өдөрт ${c.minutesPerDay} мин', style: TextStyle(fontSize: 15, color: AppTheme.soft)),
                          ]),
                        ),
                        GlassIconButton(icon: Icons.calendar_month_outlined, label: 'Хуваарь', onTap: () => _calendar(joinedAt)),
                      ]),
                      SizedBox(height: 16),
                      FutureBuilder<int>(
                        future: repo.memberCount(c),
                        builder: (_, s) => Row(children: [
                          Icon(Icons.groups_rounded, size: 24),
                          SizedBox(width: 10),
                          Text('${s.data ?? 0} хүн нэгдсэн', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                          Spacer(),
                          if (joined)
                            TextButton(
                              onPressed: _leave,
                              style: TextButton.styleFrom(foregroundColor: AppTheme.muted),
                              child: Text('Гарах'),
                            ),
                        ]),
                      ),
                      SizedBox(height: 22),
                      Text('Юу авах вэ', style: Txt.h2),
                      SizedBox(height: 14),
                      for (final item in c.items)
                        Padding(
                          padding: EdgeInsets.only(bottom: 14),
                          child: Glass(
                            radius: 24,
                            padding: EdgeInsets.all(12),
                            onTap: () => _openItem(item),
                            child: Row(children: [
                              MediaBox(url: item.imageUrl, width: 76, height: 76, radius: 18, label: ''),
                              SizedBox(width: 16),
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(item.title, style: Txt.item),
                                  SizedBox(height: 6),
                                  Row(children: [
                                    Icon(Icons.schedule_rounded, size: 15),
                                    SizedBox(width: 6),
                                    Text('${item.minutes} мин', style: TextStyle(fontSize: 13, color: AppTheme.soft)),
                                  ]),
                                ]),
                              ),
                              GlassIconButton(icon: Icons.play_circle_outline_rounded, label: '${item.title} үзэх', size: 48, tint: AppTheme.surface, onTap: () => _openItem(item)),
                            ]),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(top: top + 12, left: 20, child: GlassIconButton(icon: Icons.arrow_back_rounded, label: 'Буцах', onTap: () => Navigator.pop(context))),
            Positioned(
              left: 24,
              right: 24,
              bottom: bottom + 20,
              child: _busy
                  ? Center(child: CircularProgressIndicator(color: AppTheme.ink))
                  : PillButton(
                      label: joined ? 'Өнөөдрийн дасгал эхлүүлэх' : 'Сорилтод нэгдэх',
                      subtitle: joined ? 'Хуваарийг дээрх товчноос харна' : 'Өнөөдрөөс эхэлнэ',
                      height: 70,
                      onTap: () => _join(joined),
                    ),
            ),
          ]);
        },
      ),
    );
  }
}
