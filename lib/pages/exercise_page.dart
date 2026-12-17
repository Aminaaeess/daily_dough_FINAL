import 'package:flutter/material.dart';

import '../data/fitness_repository.dart';
import '../models/fitness.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../utils/settings.dart';
import '../widgets/glass.dart';
import '../widgets/video_box.dart';
import 'timer_page.dart';

/// How to do one exercise: video, steps, warning, start.
class ExercisePage extends StatefulWidget {
  ExercisePage({super.key, required this.workout, required this.index});
  final Workout workout;
  final int index;

  @override
  State<ExercisePage> createState() => _ExercisePageState();
}

class _ExercisePageState extends State<ExercisePage> {
  final repo = FitnessRepository.instance;
  late int _i = widget.index;

  Exercise get e => widget.workout.exercises[_i];
  String get _favKey => '${widget.workout.id}/${e.name}';

  @override
  Widget build(BuildContext context) {
    final w = widget.workout;
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      body: Stack(children: [
        ListView(
          padding: EdgeInsets.only(bottom: 120 + bottom),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(34)),
              child: VideoBox(
                key: ValueKey(_i),
                height: 300 + top,
                imageUrl: e.imageUrl.isNotEmpty ? e.imageUrl : w.imageUrl,
                youtubeId: e.youtubeId,
                videoUrl: e.videoUrl,
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${w.title} · ${_i + 1}/${w.exercises.length}', style: Txt.sub.copyWith(fontSize: 14, fontWeight: FontWeight.w600)),
                SizedBox(height: 2),
                Text(e.name, style: Txt.h1Detail),
                SizedBox(height: 14),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  _chip(durationLabel(e.seconds)),
                  _chip(e.detail),
                  if (e.focus.isNotEmpty) _chip(e.focus),
                ]),
                SizedBox(height: 26),
                Text('Хэрхэн хийх вэ', style: Txt.h2),
                SizedBox(height: 14),
                Glass(
                  radius: 22,
                  padding: EdgeInsets.all(18),
                  child: Column(children: [
                    for (var s = 0; s < e.steps.length; s++)
                      Padding(
                        padding: EdgeInsets.only(bottom: s == e.steps.length - 1 ? 0 : 14),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(color: AppTheme.yellow, shape: BoxShape.circle),
                            alignment: Alignment.center,
                            child: Text('${s + 1}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.onAccent)),
                          ),
                          SizedBox(width: 12),
                          Expanded(child: Padding(padding: EdgeInsets.only(top: 3), child: Text(e.steps[s], style: TextStyle(fontSize: 14, height: 1.45)))),
                        ]),
                      ),
                    if (e.steps.isEmpty) Text('Заавар нэмэгдээгүй байна', style: Txt.sub),
                  ]),
                ),
                if (e.warning.isNotEmpty) ...[
                  SizedBox(height: 14),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(color: AppTheme.red.withValues(alpha: .1), borderRadius: BorderRadius.circular(16)),
                    child: Row(children: [
                      Icon(Icons.error_outline_rounded, color: AppTheme.red, size: 20),
                      SizedBox(width: 10),
                      Expanded(child: Text(e.warning, style: TextStyle(fontSize: 13, height: 1.4))),
                    ]),
                  ),
                ],
                if (w.exercises.length > 1) ...[
                  SizedBox(height: 20),
                  Row(children: [
                    if (_i > 0)
                      TextButton.icon(
                        onPressed: () => setState(() => _i--),
                        icon: Icon(Icons.chevron_left_rounded),
                        label: Text('Өмнөх'),
                        style: TextButton.styleFrom(foregroundColor: AppTheme.ink),
                      ),
                    Spacer(),
                    if (_i < w.exercises.length - 1)
                      TextButton.icon(
                        onPressed: () => setState(() => _i++),
                        icon: Icon(Icons.chevron_right_rounded),
                        label: Text('Дараагийн'),
                        iconAlignment: IconAlignment.end,
                        style: TextButton.styleFrom(foregroundColor: AppTheme.ink),
                      ),
                  ]),
                ],
              ]),
            ),
          ],
        ),
        Positioned(
          top: top + 12,
          left: 20,
          child: GlassIconButton(icon: Icons.arrow_back_rounded, label: 'Буцах', size: 50, onTap: () => Navigator.pop(context)),
        ),
        Positioned(
          top: top + 12,
          right: 20,
          child: ValueListenableBuilder(
            valueListenable: repo.profileVN,
            builder: (context, _, __) {
              final saved = repo.favorites.contains(_favKey);
              return GlassIconButton(
                icon: saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                label: saved ? 'Хадгалснаас хасах' : 'Хадгалах',
                size: 50,
                onTap: () async {
                  await repo.toggleFavorite(_favKey, !saved);
                  if (context.mounted) toast(context, saved ? 'Хадгалснаас хаслаа' : 'Хадгаллаа');
                },
              );
            },
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          bottom: bottom + 20,
          child: Row(children: [
            Expanded(
              child: PillButton(
                label: 'Эхлэх · ${mmss(e.seconds)}',
                dark: false,
                onTap: () => push(context, TimerPage(workout: w, exerciseIndex: _i)),
              ),
            ),
            SizedBox(width: 12),
            ValueListenableBuilder(
              valueListenable: Settings.sound,
              builder: (context, on, _) => GlassIconButton(
                icon: on ? Icons.music_note_rounded : Icons.music_off_rounded,
                label: on ? 'Дуу унтраах' : 'Дуу асаах',
                size: 62,
                onTap: () {
                  Settings.setSound(!on);
                  toast(context, on ? 'Дуу унтарлаа' : 'Дуу асаалаа');
                },
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _chip(String t) => Glass(
        radius: 14,
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shadow: false,
        child: Text(t, style: Txt.label),
      );
}
