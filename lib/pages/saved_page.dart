import 'package:flutter/material.dart';

import '../data/fitness_repository.dart';
import '../models/fitness.dart';
import '../theme/app_theme.dart';
import '../widgets/detail_widgets.dart';
import '../widgets/glass.dart';
import 'exercise_page.dart';
import 'timer_page.dart';

/// One saved exercise and the workout it belongs to.
class _Saved {
  _Saved(this.key, this.workout, this.index);
  final String key;
  final Workout workout;
  final int index;
  Exercise get exercise => workout.exercises[index];
}

/// The user's own library of bookmarked exercises (users/{uid}.favorites).
class SavedPage extends StatefulWidget {
  SavedPage({super.key, this.onOpenWorkouts});
  final VoidCallback? onOpenWorkouts;

  @override
  State<SavedPage> createState() => _SavedPageState();
}

class _SavedPageState extends State<SavedPage> {
  final repo = FitnessRepository.instance;
  String _cat = 'Бүгд';

  static const _icons = {
    'Сунгалт': Icons.accessibility_new_rounded,
    'Хүч': Icons.fitness_center_rounded,
    'Кардио': Icons.monitor_heart_outlined,
    'Иога': Icons.self_improvement_rounded,
  };
  static Map<String, Color> get _tints => {
    'Сунгалт': AppTheme.yellowLight,
    'Хүч': AppTheme.yellow,
    'Кардио': AppTheme.pinkLight,
    'Иога': AppTheme.grayDark,
  };

  List<_Saved> _resolve() {
    final out = <_Saved>[];
    for (final key in repo.favorites) {
      final slash = key.indexOf('/');
      if (slash < 0) continue;
      final w = repo.findWorkout(key.substring(0, slash));
      if (w == null) continue;
      final i = w.exercises.indexWhere((e) => e.name == key.substring(slash + 1));
      if (i >= 0) out.add(_Saved(key, w, i));
    }
    return out;
  }

  void _openWorkouts() {
    Navigator.pop(context);
    widget.onOpenWorkouts?.call();
  }

  Future<void> _remove(_Saved s) async {
    await repo.toggleFavorite(s.key, false);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('"${s.exercise.name}" хаслаа'),
        action: SnackBarAction(label: 'Буцаах', textColor: AppTheme.yellow, onPressed: () => repo.toggleFavorite(s.key, true)),
      ));
  }

  /// All shown exercises as one workout, for the timer.
  Workout _playlist(List<_Saved> list) {
    final counts = <String, int>{};
    for (final s in list) {
      counts[s.workout.category] = (counts[s.workout.category] ?? 0) + 1;
    }
    final category = counts.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
    final minutes = list.fold<int>(0, (a, s) => a + s.exercise.seconds) ~/ 60;
    final kcalPerMin = list.fold<double>(0, (a, s) => a + s.workout.kcal / s.workout.minutes) / list.length;
    return Workout(
      id: 'saved',
      title: 'Хадгалсан дасгалууд',
      category: category,
      level: 'Миний сан',
      minutes: minutes < 1 ? 1 : minutes,
      kcal: ((minutes < 1 ? 1 : minutes) * kcalPerMin).round(),
      imageUrl: list.first.exercise.imageUrl,
      exercises: [for (final s in list) s.exercise],
    );
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      body: AppBackground(
        child: ListenableBuilder(
          listenable: Listenable.merge([repo.profileVN, repo.workoutsVN]),
          builder: (context, _) {
            final all = _resolve();
            final shown = all.where((s) => _cat == 'Бүгд' || s.workout.category == _cat).toList();
            final totalSec = shown.fold<int>(0, (a, s) => a + s.exercise.seconds + 15) * 3;
            return ListView(
              padding: EdgeInsets.fromLTRB(24, top + 12, 24, 40),
              children: [
                DetailHeader(
                  title: 'Хадгалсан',
                  action: GlassIconButton(icon: Icons.add_rounded, label: 'Дасгал нэмэх', onTap: _openWorkouts),
                ),
                SizedBox(height: 22),
                _summary(shown, totalSec),
                SizedBox(height: 18),
                SizedBox(
                  height: 42,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    itemCount: workoutCategories.length + 1,
                    separatorBuilder: (_, _) => SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final c = i == 0 ? 'Бүгд' : workoutCategories[i - 1];
                      final n = c == 'Бүгд' ? all.length : all.where((s) => s.workout.category == c).length;
                      return ChoicePill(label: '$c $n', selected: c == _cat, onTap: () => setState(() => _cat = c));
                    },
                  ),
                ),
                SizedBox(height: 18),
                if (shown.isEmpty)
                  Glass(
                    radius: 26,
                    padding: EdgeInsets.fromLTRB(22, 28, 22, 22),
                    child: Column(children: [
                      Icon(Icons.bookmark_border_rounded, size: 40),
                      SizedBox(height: 10),
                      Text('Энд дасгал алга', style: Txt.item),
                      SizedBox(height: 6),
                      Text(
                        'Дасгалын заавар дээрх хадгалах тэмдгийг дарж санд нэмээрэй.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, height: 1.45, color: AppTheme.muted),
                      ),
                      SizedBox(height: 16),
                      PillButton(label: 'Дасгал үзэх', height: 50, onTap: _openWorkouts),
                    ]),
                  )
                else
                  for (final s in shown) Padding(padding: EdgeInsets.only(bottom: 12), child: _row(s)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _summary(List<_Saved> shown, int totalSec) {
    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppTheme.contrastBg, borderRadius: BorderRadius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(
          right: -80,
          top: -80,
          child: Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppTheme.yellow.withValues(alpha: .18), width: 30)),
          ),
        ),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Миний дасгалын сан', style: TextStyle(fontSize: 13, color: AppTheme.yellow, fontWeight: FontWeight.w600)),
              SizedBox(height: 2),
              Text('${shown.length} дасгал', style: Txt.num.copyWith(fontSize: 26, color: AppTheme.contrastFg)),
              SizedBox(height: 2),
              Text(
                shown.isEmpty ? 'Хадгалсан дасгал алга' : 'Дараалуулж хийвэл ≈ ${(totalSec / 60).round()} мин',
                style: TextStyle(fontSize: 13, color: AppTheme.muted),
              ),
            ]),
          ),
          AccentCircleButton(
            icon: Icons.play_arrow_rounded,
            label: 'Хадгалсан дасгалуудыг эхлүүлэх',
            size: 60,
            onTap: shown.isEmpty ? null : () => push(context, TimerPage(workout: _playlist(shown))),
          ),
        ]),
      ]),
    );
  }

  Widget _row(_Saved s) {
    final e = s.exercise;
    final cat = s.workout.category;
    return Glass(
      radius: 22,
      padding: EdgeInsets.all(12),
      onTap: () => push(context, ExercisePage(workout: s.workout, index: s.index)),
      child: Row(children: [
        e.imageUrl.isNotEmpty
            ? MediaBox(url: e.imageUrl, width: 64, height: 64, radius: 16, label: '')
            : Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(color: _tints[cat] ?? AppTheme.yellowLight, borderRadius: BorderRadius.circular(16)),
                child: Icon(_icons[cat] ?? Icons.fitness_center_rounded),
              ),
        SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(e.name, style: Txt.item),
            Text('${s.workout.title} · ${e.detail}', style: Txt.sub, maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        ),
        Semantics(
          button: true,
          label: 'Хадгалснаас хасах',
          child: Material(
            color: AppTheme.yellowLight,
            shape: CircleBorder(),
            child: InkWell(
              customBorder: CircleBorder(),
              onTap: () => _remove(s),
              child: SizedBox(width: 44, height: 44, child: Icon(Icons.bookmark_rounded, size: 20)),
            ),
          ),
        ),
      ]),
    );
  }
}
