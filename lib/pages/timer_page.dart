import 'package:flutter/material.dart';

import '../models/fitness.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/glass.dart';
import 'active_workout_page.dart';

/// Choose rounds, work time and rest time, then start.
class TimerPage extends StatefulWidget {
  TimerPage({super.key, required this.workout, this.exerciseIndex = 0});
  final Workout workout;
  final int exerciseIndex;

  @override
  State<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState extends State<TimerPage> {
  static const _roundOptions = [2, 4, 6, 8, 10, 12, 15, 20];
  late int _rounds = 6;
  late int _work = widget.workout.exercises.isEmpty ? 40 : widget.workout.exercises[widget.exerciseIndex].seconds;
  int _rest = 20;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _center(animate: false));
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _center({bool animate = true}) {
    if (!_scroll.hasClients) return;
    final i = _roundOptions.indexOf(_rounds);
    final target = (i * 76.0 - (_scroll.position.viewportDimension / 2 - 48)).clamp(0, _scroll.position.maxScrollExtent).toDouble();
    if (animate) {
      _scroll.animateTo(target, duration: Duration(milliseconds: 250), curve: Curves.easeOut);
    } else {
      _scroll.jumpTo(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.workout;
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final total = _rounds * _work + (_rounds - 1) * _rest;
    return Scaffold(
      body: AppBackground(
        child: Column(children: [
          SizedBox(height: top + 12),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Row(children: [
              GlassIconButton(icon: Icons.arrow_back_rounded, label: 'Буцах', size: 50, onTap: () => Navigator.pop(context)),
              Expanded(child: Text('Таймер', textAlign: TextAlign.center, style: Txt.navTitle)),
              SizedBox(width: 50),
            ]),
          ),
          SizedBox(height: 20),
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 40),
              child: MediaBox(url: w.imageUrl, label: w.title, radius: 32, color: AppTheme.yellowLight.withValues(alpha: .7)),
            ),
          ),
          SizedBox(height: 20),
          Text('Раунд', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          SizedBox(height: 10),
          SizedBox(
            height: 76,
            child: ListView.builder(
              controller: _scroll,
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 24),
              itemCount: _roundOptions.length,
              itemBuilder: (_, i) {
                final n = _roundOptions[i];
                final sel = n == _rounds;
                return Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Semantics(
                    button: true,
                    selected: sel,
                    label: '$n раунд',
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _rounds = n);
                        _center();
                      },
                      child: AnimatedContainer(
                        duration: Duration(milliseconds: 200),
                        width: sel ? 96 : 68,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: sel ? AppTheme.contrastBg : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: sel ? [BoxShadow(color: AppTheme.shadow, blurRadius: 20, offset: Offset(0, 8))] : null,
                        ),
                        child: Text(
                          '$n',
                          style: TextStyle(
                            fontSize: sel ? 36 : 28,
                            fontWeight: sel ? FontWeight.w600 : FontWeight.w500,
                            color: sel ? AppTheme.contrastFg : AppTheme.ink.withValues(alpha: .55),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          SizedBox(height: 22),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Column(children: [
              _row(Icons.timer_outlined, durationLabel(_work), 'Раундын хугацаа', () => _edit('Раундын хугацаа', _work, 10, 180, (v) => _work = v)),
              SizedBox(height: 12),
              _row(Icons.hourglass_empty_rounded, durationLabel(_rest), 'Амралт', () => _edit('Амралт', _rest, 0, 120, (v) => _rest = v)),
              SizedBox(height: 18),
              PillButton(
                label: 'Эхлэх',
                subtitle: 'Нийт ${durationLabel(total)}',
                dark: false,
                onTap: () => Navigator.of(context).pushReplacement(MaterialPageRoute(
                  builder: (_) => ActiveWorkoutPage(workout: w, rounds: _rounds, workSeconds: _work, restSeconds: _rest, startExercise: widget.exerciseIndex),
                )),
              ),
              SizedBox(height: bottom + 20),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _row(IconData icon, String value, String label, VoidCallback onTap) => Glass(
        radius: 22,
        height: 64,
        padding: EdgeInsets.symmetric(horizontal: 20),
        onTap: onTap,
        child: Row(children: [
          Icon(icon, size: 22),
          SizedBox(width: 12),
          Expanded(child: Text(value, style: Txt.item)),
          Text(label, style: TextStyle(fontSize: 14, color: AppTheme.soft)),
          SizedBox(width: 6),
          Icon(Icons.edit_outlined, size: 16, color: AppTheme.muted),
        ]),
      );

  Future<void> _edit(String title, int initial, int min, int max, void Function(int) apply) async {
    var v = initial;
    final result = await showModalBottomSheet<int>(
      context: context,
      builder: (sheet) => StatefulBuilder(
        builder: (sheet, setLocal) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, 20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(title, style: Txt.h2),
              SizedBox(height: 8),
              Text(durationLabel(v), style: Txt.num),
              Slider(
                value: v.toDouble(),
                min: min.toDouble(),
                max: max.toDouble(),
                divisions: (max - min) ~/ 5,
                activeColor: AppTheme.ink,
                onChanged: (x) => setLocal(() => v = (x / 5).round() * 5),
              ),
              SizedBox(height: 8),
              PillButton(label: 'Хадгалах', height: 54, onTap: () => Navigator.pop(sheet, v)),
            ]),
          ),
        ),
      ),
    );
    if (result != null) setState(() => apply(result));
  }
}
