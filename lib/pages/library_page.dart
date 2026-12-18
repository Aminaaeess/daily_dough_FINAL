import 'package:flutter/material.dart';

import '../data/fitness_repository.dart';
import '../models/fitness.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/detail_widgets.dart';
import '../widgets/glass.dart';
import 'builder_page.dart';
import 'exercise_page.dart';

/// Every exercise in one place: search, filter, save, open.
class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key, this.initialCategory = 'Бүгд'});
  final String initialCategory;

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  final repo = FitnessRepository.instance;
  final _search = TextEditingController();
  late String _cat = widget.initialCategory;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      body: AppBackground(
        child: ListenableBuilder(
          listenable: Listenable.merge([repo.workoutsVN, repo.profileVN, repo.myWorkoutsVN, _search]),
          builder: (context, _) {
            final q = _search.text.trim().toLowerCase();
            final items = <(Workout, int)>[
              for (final w in repo.workoutsVN.value)
                if (_cat == 'Бүгд' || w.category == _cat)
                  for (var i = 0; i < w.exercises.length; i++)
                    if (q.isEmpty || w.exercises[i].name.toLowerCase().contains(q) || w.exercises[i].focus.toLowerCase().contains(q)) (w, i),
            ];
            final mine = repo.myWorkoutsVN.value;
            return ListView(
              padding: EdgeInsets.fromLTRB(24, top + 12, 24, 40),
              children: [
                DetailHeader(
                  title: 'Дасгалын сан',
                  action: GlassIconButton(icon: Icons.add_rounded, label: 'Дасгал зохиох', onTap: () => push(context, BuilderPage())),
                ),
                SizedBox(height: 20),
                Glass(
                  radius: 22,
                  height: 52,
                  padding: EdgeInsets.symmetric(horizontal: 18),
                  child: TextField(
                    controller: _search,
                    style: TextStyle(color: AppTheme.ink),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Дасгал эсвэл булчин хайх…',
                      hintStyle: TextStyle(color: AppTheme.muted),
                      icon: Icon(Icons.search_rounded, color: AppTheme.ink),
                    ),
                  ),
                ),
                SizedBox(height: 14),
                SizedBox(
                  height: 42,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    itemCount: workoutCategories.length + 1,
                    separatorBuilder: (_, _) => SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final c = i == 0 ? 'Бүгд' : workoutCategories[i - 1];
                      return ChoicePill(label: c, selected: c == _cat, onTap: () => setState(() => _cat = c));
                    },
                  ),
                ),
                if (mine.isNotEmpty && q.isEmpty) ...[
                  SizedBox(height: 22),
                  Text('Миний зохиосон', style: Txt.h2),
                  SizedBox(height: 10),
                  for (final m in mine)
                    Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: Glass(
                        radius: 20,
                        padding: EdgeInsets.all(12),
                        onTap: () => push(context, BuilderPage(existing: m)),
                        child: Row(children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(color: AppTheme.yellow, borderRadius: BorderRadius.circular(14)),
                            child: Icon(Icons.auto_awesome_rounded, color: AppTheme.onAccent),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(m.title, style: Txt.item),
                              Text('${m.category} · ${m.refs.length} дасгал', style: Txt.sub),
                            ]),
                          ),
                          Icon(Icons.edit_outlined, color: AppTheme.ink),
                        ]),
                      ),
                    ),
                ],
                SizedBox(height: 22),
                Text('${items.length} дасгал', style: Txt.h2),
                SizedBox(height: 10),
                if (items.isEmpty) Glass(child: Text('Олдсонгүй', style: Txt.body)),
                for (final (w, i) in items) _row(w, i),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _row(Workout w, int i) {
    final e = w.exercises[i];
    final key = '${w.id}/${e.name}';
    final saved = repo.favorites.contains(key);
    return Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: Glass(
        radius: 22,
        padding: EdgeInsets.all(12),
        onTap: () => push(context, ExercisePage(workout: w, index: i)),
        child: Row(children: [
          MediaBox(url: e.imageUrl, width: 64, height: 64, radius: 16, label: ''),
          SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(e.name, style: Txt.item),
              Text('${w.category} · ${durationLabel(e.seconds)}${e.focus.isEmpty ? '' : ' · ${e.focus}'}', style: Txt.sub, maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
          IconButton(
            tooltip: saved ? 'Хадгалснаас хасах' : 'Хадгалах',
            onPressed: () => repo.toggleFavorite(key, !saved),
            icon: Icon(saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded, color: AppTheme.ink),
          ),
        ]),
      ),
    );
  }
}
