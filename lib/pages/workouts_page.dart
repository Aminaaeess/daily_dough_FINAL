import 'package:flutter/material.dart';

import '../data/fitness_repository.dart';
import '../data/stats.dart';
import '../models/fitness.dart';
import '../theme/app_theme.dart';
import '../widgets/glass.dart';
import 'exercise_page.dart';
import 'builder_page.dart';
import 'saved_page.dart';

class WorkoutsPage extends StatefulWidget {
  WorkoutsPage({super.key});

  @override
  State<WorkoutsPage> createState() => _WorkoutsPageState();
}

class _WorkoutsPageState extends State<WorkoutsPage> {
  final repo = FitnessRepository.instance;
  final _search = TextEditingController();
  String _category = 'Бүгд';
  String? _featuredId;
  bool _searching = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return AppBackground(
      child: ListenableBuilder(
        listenable: Listenable.merge([repo.workoutsVN, repo.myWorkoutsVN, repo.sessionsVN, _search]),
        builder: (context, _) {
          final q = _search.text.trim().toLowerCase();
          final list = [...repo.myWorkoutsVN.value.map(repo.asWorkout), ...repo.workoutsVN.value].where((w) {
            if (_category != 'Бүгд' && w.category != _category) return false;
            if (q.isEmpty) return true;
            return w.title.toLowerCase().contains(q) || w.exercises.any((e) => e.name.toLowerCase().contains(q));
          }).toList();
          final featured = list.isEmpty
              ? null
              : list.firstWhere((w) => w.id == _featuredId, orElse: () => list.first);
          final others = list.where((w) => w != featured).toList();
          final streak = Stats(repo.sessionsVN.value).streak();
          return ListView(
            padding: EdgeInsets.fromLTRB(24, top + 16, 24, 130),
            children: [
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(featured == null ? 'Дасгал олдсонгүй' : 'Өнөөдөр ${featured.exercises.length} дасгал', style: Txt.sub.copyWith(fontSize: 14)),
                    SizedBox(height: 2),
                    Text('Дасгал', style: Txt.h1),
                  ]),
                ),
                ValueListenableBuilder(
                  valueListenable: repo.profileVN,
                  builder: (context, _, _) => GlassIconButton(
                    icon: repo.favorites.isEmpty ? Icons.bookmark_border_rounded : Icons.bookmark_rounded,
                    label: 'Хадгалсан дасгал',
                    onTap: () => push(context, SavedPage()),
                  ),
                ),
                SizedBox(width: 10),
                GlassIconButton(
                  icon: _searching ? Icons.close_rounded : Icons.search_rounded,
                  label: _searching ? 'Хайлт хаах' : 'Хайх',
                  onTap: () => setState(() {
                    _searching = !_searching;
                    if (!_searching) _search.clear();
                  }),
                ),
              ]),
              if (_searching) ...[
                SizedBox(height: 16),
                Glass(
                  radius: 22,
                  padding: EdgeInsets.symmetric(horizontal: 18),
                  height: 52,
                  child: TextField(
                    controller: _search,
                    autofocus: true,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(border: InputBorder.none, hintText: 'Дасгал хайх…', icon: Icon(Icons.search_rounded)),
                  ),
                ),
              ],
              SizedBox(height: 22),
              SizedBox(
                height: 42,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  itemCount: workoutCategories.length + 1,
                  separatorBuilder: (_, __) => SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final c = i == 0 ? 'Бүгд' : workoutCategories[i - 1];
                    return ChoicePill(label: c, selected: c == _category, onTap: () => setState(() => _category = c));
                  },
                ),
              ),
              SizedBox(height: 26),
              if (featured == null)
                Glass(child: Text('Энэ ангилалд дасгал алга', style: Txt.item))
              else ...[
                _hero(featured, streak),
                SizedBox(height: 30),
                Row(children: [
                  Expanded(child: Text('${featured.title} · ${featured.minutes} мин', style: Txt.h2, maxLines: 1, overflow: TextOverflow.ellipsis)),
                  Text('${featured.exercises.length} дасгал', style: Txt.sub),
                ]),
                SizedBox(height: 14),
                for (var i = 0; i < featured.exercises.length; i++)
                  Padding(
                    padding: EdgeInsets.only(bottom: 14),
                    child: _exerciseRow(featured, i),
                  ),
                if (others.isNotEmpty) ...[
                  SizedBox(height: 16),
                  Text('Бусад дасгал', style: Txt.h2),
                  SizedBox(height: 14),
                  for (final w in others)
                    Padding(
                      padding: EdgeInsets.only(bottom: 14),
                      child: Glass(
                        radius: 22,
                        padding: EdgeInsets.all(12),
                        onTap: () => setState(() => _featuredId = w.id),
                        child: Row(children: [
                          MediaBox(url: w.imageUrl, width: 64, height: 64, radius: 16, label: ''),
                          SizedBox(width: 16),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(w.title, style: Txt.item),
                              Text('${w.category} · ${w.minutes} мин · ${w.level}', style: Txt.sub),
                            ]),
                          ),
                          Icon(Icons.swap_vert_rounded, size: 20),
                        ]),
                      ),
                    ),
                ],
              ],
              SizedBox(height: 10),
              Glass(
                radius: 22,
                padding: EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                onTap: () => push(context, BuilderPage()),
                child: Row(children: [
                  Icon(Icons.auto_awesome_rounded, color: AppTheme.ink),
                  SizedBox(width: 12),
                  Expanded(child: Text('Өөрийн дасгал зохиох', style: Txt.item)),
                  Icon(Icons.add_rounded, color: AppTheme.ink),
                ]),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _hero(Workout w, int streak) {
    return SizedBox(
      height: 214,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(fit: StackFit.expand, children: [
          MediaBox(url: w.imageUrl, label: 'Дасгалын зураг'),
          Positioned(top: 14, left: 14, child: Tag('Өдөр ${streak + 1}')),
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: Glass(
              radius: 20,
              padding: EdgeInsets.fromLTRB(16, 12, 12, 12),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(w.title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    SizedBox(height: 2),
                    Text('${w.minutes} мин   ${w.level}   ${w.exercises.length} дасгал', style: TextStyle(fontSize: 13, color: AppTheme.soft)),
                  ]),
                ),
                AccentCircleButton(
                  icon: Icons.play_arrow_rounded,
                  label: '${w.title} эхлүүлэх',
                  size: 50,
                  onTap: w.exercises.isEmpty ? null : () => push(context, ExercisePage(workout: w, index: 0)),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _exerciseRow(Workout w, int i) {
    final e = w.exercises[i];
    return Glass(
      radius: 22,
      padding: EdgeInsets.all(12),
      onTap: () => push(context, ExercisePage(workout: w, index: i)),
      child: Row(children: [
        MediaBox(url: e.imageUrl, width: 64, height: 64, radius: 16, label: ''),
        SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(e.name, style: Txt.item),
            Text(e.detail, style: Txt.sub),
          ]),
        ),
        Icon(Icons.chevron_right_rounded),
      ]),
    );
  }
}
