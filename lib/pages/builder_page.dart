import 'package:flutter/material.dart';

import '../data/fitness_repository.dart';
import '../models/fitness.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/detail_widgets.dart';
import '../widgets/glass.dart';

/// Create or edit a user-made workout from the exercise library.
class BuilderPage extends StatefulWidget {
  const BuilderPage({super.key, this.existing});
  final MyWorkout? existing;

  @override
  State<BuilderPage> createState() => _BuilderPageState();
}

class _BuilderPageState extends State<BuilderPage> {
  final repo = FitnessRepository.instance;
  late final _title = TextEditingController(text: widget.existing?.title ?? '');
  late String _category = widget.existing?.category ?? 'Сунгалт';
  late final List<String> _refs = List.of(widget.existing?.refs ?? const []);
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      toast(context, 'Нэр өгөөрэй');
      return;
    }
    if (_refs.isEmpty) {
      toast(context, 'Дор хаяж 1 дасгал нэмээрэй');
      return;
    }
    setState(() => _saving = true);
    try {
      await repo.saveMyWorkout(id: widget.existing?.id, title: title, category: _category, refs: _refs);
      if (mounted) {
        toast(context, '"$title" хадгалагдлаа');
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) toast(context, 'Хадгалж чадсангүй. firestore.rules-ээ deploy хийсэн эсэхээ шалгана уу.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dctx) => AlertDialog(
        title: Text('Устгах уу?'),
        content: Text('"${widget.existing!.title}" устна. Хийсэн түүх тань үлдэнэ.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dctx, false), child: Text('Болих')),
          FilledButton(onPressed: () => Navigator.pop(dctx, true), child: Text('Устгах')),
        ],
      ),
    );
    if (ok != true) return;
    await repo.deleteMyWorkout(widget.existing!.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final seconds = _refs.fold<int>(0, (a, r) => a + (repo.findExercise(r)?.$2.seconds ?? 0));
    return Scaffold(
      body: AppBackground(
        child: Column(children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(24, top + 12, 24, 20),
              children: [
                DetailHeader(
                  title: widget.existing == null ? 'Дасгал зохиох' : 'Дасгал засах',
                  action: widget.existing == null
                      ? null
                      : GlassIconButton(icon: Icons.delete_outline_rounded, label: 'Устгах', onTap: _delete),
                ),
                SizedBox(height: 22),
                Glass(
                  radius: 22,
                  padding: EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                  child: TextField(
                    controller: _title,
                    maxLength: 40,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.ink),
                    decoration: InputDecoration(border: InputBorder.none, counterText: '', hintText: 'Нэр (жнь: Өглөөний 10 минут)', hintStyle: TextStyle(color: AppTheme.muted)),
                  ),
                ),
                SizedBox(height: 14),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final c in workoutCategories) ChoicePill(label: c, selected: c == _category, onTap: () => setState(() => _category = c)),
                ]),
                SizedBox(height: 24),
                Row(children: [
                  Expanded(child: Text('Миний дасгалууд', style: Txt.h2)),
                  Text('${_refs.length} дасгал · ≈${(seconds * 3 / 60).ceil()} мин', style: Txt.sub),
                ]),
                SizedBox(height: 10),
                if (_refs.isEmpty)
                  Glass(child: Text('Доорх сангаас + товчоор дасгал нэмээрэй', style: Txt.body))
                else
                  for (var i = 0; i < _refs.length; i++) _selectedRow(i),
                SizedBox(height: 24),
                Text('Дасгалын сан', style: Txt.h2),
                SizedBox(height: 10),
                for (final w in repo.workoutsVN.value) ...[
                  Padding(
                    padding: EdgeInsets.only(top: 6, bottom: 8, left: 4),
                    child: Text('${w.title} · ${w.category}', style: Txt.sub.copyWith(fontWeight: FontWeight.w700)),
                  ),
                  for (final e in w.exercises) _libraryRow(w, e),
                ],
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, bottom + 12),
            child: _saving
                ? Center(child: CircularProgressIndicator(color: AppTheme.ink))
                : PillButton(label: 'Хадгалах', subtitle: '${_refs.length} дасгал', dark: false, onTap: _save),
          ),
        ]),
      ),
    );
  }

  Widget _selectedRow(int i) {
    final found = repo.findExercise(_refs[i]);
    final e = found?.$2;
    return Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: Glass(
        radius: 20,
        padding: EdgeInsets.fromLTRB(10, 8, 4, 8),
        child: Row(children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: AppTheme.yellow, shape: BoxShape.circle),
            child: Text('${i + 1}', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppTheme.onAccent)),
          ),
          SizedBox(width: 10),
          MediaBox(url: e?.imageUrl ?? '', width: 48, height: 48, radius: 12, label: ''),
          SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(e?.name ?? 'Олдсонгүй', style: Txt.item),
              Text(e == null ? '' : durationLabel(e.seconds), style: Txt.sub),
            ]),
          ),
          IconButton(
            tooltip: 'Дээш',
            onPressed: i == 0 ? null : () => setState(() => _refs.insert(i - 1, _refs.removeAt(i))),
            icon: Icon(Icons.keyboard_arrow_up_rounded, color: AppTheme.ink),
          ),
          IconButton(
            tooltip: 'Доош',
            onPressed: i == _refs.length - 1 ? null : () => setState(() => _refs.insert(i + 1, _refs.removeAt(i))),
            icon: Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.ink),
          ),
          IconButton(
            tooltip: 'Хасах',
            onPressed: () => setState(() => _refs.removeAt(i)),
            icon: Icon(Icons.close_rounded, color: AppTheme.ink),
          ),
        ]),
      ),
    );
  }

  Widget _libraryRow(Workout w, Exercise e) {
    final ref = '${w.id}/${e.name}';
    final count = _refs.where((r) => r == ref).length;
    return Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: Glass(
        radius: 20,
        padding: EdgeInsets.all(10),
        onTap: () => setState(() => _refs.add(ref)),
        child: Row(children: [
          MediaBox(url: e.imageUrl, width: 52, height: 52, radius: 14, label: ''),
          SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(e.name, style: Txt.item),
              Text('${e.detail} · ${e.focus}', style: Txt.sub, maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
          if (count > 0) Padding(padding: EdgeInsets.only(right: 6), child: Tag('×$count')),
          AccentCircleButton(icon: Icons.add_rounded, label: '${e.name} нэмэх', size: 40, onTap: () => setState(() => _refs.add(ref))),
        ]),
      ),
    );
  }
}
