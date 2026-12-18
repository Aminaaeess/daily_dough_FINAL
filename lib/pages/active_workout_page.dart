import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/fitness_repository.dart';
import '../models/fitness.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../utils/settings.dart';
import '../widgets/glass.dart';
import '../widgets/video_box.dart';

/// Running workout: rounds, work/rest countdown, pause, finish → saved session.
class ActiveWorkoutPage extends StatefulWidget {
  ActiveWorkoutPage({
    super.key,
    required this.workout,
    required this.rounds,
    required this.workSeconds,
    required this.restSeconds,
    this.startExercise = 0,
  });

  final Workout workout;
  final int rounds;
  final int workSeconds;
  final int restSeconds;
  final int startExercise;

  @override
  State<ActiveWorkoutPage> createState() => _ActiveWorkoutPageState();
}

class _ActiveWorkoutPageState extends State<ActiveWorkoutPage> {
  Timer? _timer;
  int _round = 1;
  bool _rest = false;
  late int _left = widget.workSeconds;
  int _elapsed = 0;
  bool _paused = false;
  bool _saving = false;

  int get _total => widget.rounds * widget.workSeconds + (widget.rounds - 1) * widget.restSeconds;
  int get _phaseLength => _rest ? widget.restSeconds : widget.workSeconds;

  Exercise? get _exercise {
    final list = widget.workout.exercises;
    if (list.isEmpty) return null;
    return list[(widget.startExercise + _round - 1) % list.length];
  }

  Exercise? get _next {
    final list = widget.workout.exercises;
    if (list.isEmpty) return null;
    return list[(widget.startExercise + _round) % list.length];
  }

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(Duration(seconds: 1), (_) => _tick());
    _cue();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _cue() {
    if (!Settings.sound.value) return;
    SystemSound.play(SystemSoundType.alert);
    HapticFeedback.mediumImpact();
  }

  void _tick() {
    if (_paused || _saving) return;
    _elapsed++;
    _left--;
    if (_left <= 0) {
      if (!_rest && _round >= widget.rounds) {
        _left = 0;
        setState(() {});
        _finish(completed: true);
        return;
      }
      if (_rest || widget.restSeconds == 0) {
        _rest = false;
        _round++;
        _left = widget.workSeconds;
      } else {
        _rest = true;
        _left = widget.restSeconds;
      }
      _cue();
    }
    setState(() {});
  }

  Future<void> _finish({required bool completed}) async {
    if (_saving) return;
    _timer?.cancel();
    setState(() => _saving = true);
    final w = widget.workout;
    final minutes = (_elapsed / 60).ceil();
    if (minutes == 0) {
      if (mounted) Navigator.pop(context);
      return;
    }
    final perMinute = w.minutes == 0 ? 6 : w.kcal / w.minutes;
    final kcal = (minutes * perMinute).round();
    try {
      await FitnessRepository.instance.addSession(w, minutes: minutes, kcal: kcal);
    } catch (_) {
      if (mounted) toast(context, 'Хадгалж чадсангүй. Интернэтээ шалгана уу.');
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dctx) => AlertDialog(
        title: Text(completed ? 'Сайн байна!' : 'Дасгал хадгалагдлаа'),
        content: Text('$minutes мин · $kcal ккал\n${w.title}'),
        actions: [FilledButton(onPressed: () => Navigator.pop(dctx), child: Text('Болсон'))],
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  Future<void> _confirmStop() async {
    setState(() => _paused = true);
    final stop = await showDialog<bool>(
      context: context,
      builder: (dctx) => AlertDialog(
        title: Text('Дасгалаа дуусгах уу?'),
        content: Text('${durationLabel(_elapsed)} хийсэн хугацаа хадгалагдана.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dctx, false), child: Text('Үргэлжлүүлэх')),
          FilledButton(onPressed: () => Navigator.pop(dctx, true), child: Text('Дуусгах')),
        ],
      ),
    );
    if (stop == true) {
      await _finish(completed: false);
    } else if (mounted) {
      setState(() => _paused = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final ex = _exercise;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmStop();
      },
      child: Scaffold(
        body: Stack(fit: StackFit.expand, children: [
          VideoBox(
            key: ValueKey(ex?.name ?? ''),
            height: MediaQuery.sizeOf(context).height,
            imageUrl: (ex?.imageUrl.isNotEmpty ?? false) ? ex!.imageUrl : widget.workout.imageUrl,
            youtubeId: ex?.youtubeId ?? '',
            videoUrl: ex?.videoUrl ?? '',
          ),
          Positioned(
            top: top + 12,
            left: 16,
            right: 16,
            child: Row(children: [
              Expanded(child: _roundTile()),
              SizedBox(width: 8),
              Expanded(child: _phaseTile()),
              SizedBox(width: 8),
              Expanded(child: _timeTile()),
            ]),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: bottom + 20,
            child: Glass(
              radius: 30,
              padding: EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_rest ? 'Амралт · дараа нь: ${_next?.name ?? ''}' : (ex?.name ?? widget.workout.title),
                    style: Txt.item, maxLines: 1, overflow: TextOverflow.ellipsis),
                SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: SizedBox(
                        height: 66,
                        child: Stack(children: [
                          Container(color: _rest ? AppTheme.grayDark : AppTheme.yellowLight),
                          FractionallySizedBox(
                            widthFactor: _phaseLength == 0 ? 1 : 1 - _left / _phaseLength,
                            child: Container(color: _rest ? AppTheme.pinkLight : AppTheme.yellow),
                          ),
                          Center(child: Text(mmss(_left), style: Txt.num)),
                        ]),
                      ),
                    ),
                  ),
                  SizedBox(width: 12),
                  _square(
                    icon: _paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                    label: _paused ? 'Үргэлжлүүлэх' : 'Түр зогсоох',
                    onTap: () => setState(() => _paused = !_paused),
                  ),
                  SizedBox(width: 8),
                  _square(icon: Icons.stop_rounded, label: 'Дуусгах', onTap: _confirmStop, light: true),
                ]),
              ]),
            ),
          ),
          if (_saving) ColoredBox(color: Color(0x33000000), child: Center(child: CircularProgressIndicator(color: AppTheme.ink))),
        ]),
      ),
    );
  }

  Widget _square({required IconData icon, required String label, required VoidCallback onTap, bool light = false}) => Semantics(
        button: true,
        label: label,
        child: Material(
          color: light ? AppTheme.surface : AppTheme.ink,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: SizedBox(width: 66, height: 66, child: Icon(icon, color: light ? AppTheme.ink : AppTheme.contrastFg, size: 30)),
          ),
        ),
      );

  Widget _bar(double v, Color bg, Color fg) => ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: LinearProgressIndicator(value: v.clamp(0, 1).toDouble(), minHeight: 12, backgroundColor: bg, color: fg),
      );

  Widget _roundTile() => Container(
        height: 96,
        padding: EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppTheme.contrastBg, borderRadius: BorderRadius.circular(22)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text.rich(TextSpan(children: [
            TextSpan(text: '$_round', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: AppTheme.contrastFg)),
            TextSpan(text: ' / ${widget.rounds}', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: AppTheme.muted)),
          ])),
          _bar(_round / widget.rounds, AppTheme.soft, AppTheme.yellow),
        ]),
      );

  Widget _phaseTile() => Glass(
        radius: 22,
        height: 96,
        padding: EdgeInsets.zero,
        tint: (_rest ? AppTheme.pinkLight : AppTheme.yellow).withValues(alpha: .7),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('$_left', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, height: 1, color: _rest ? AppTheme.ink : AppTheme.onAccent)),
          SizedBox(height: 4),
          Text(_rest ? 'амралт' : (_paused ? 'зогссон' : 'дасгал'), style: TextStyle(fontSize: 14, color: _rest ? AppTheme.soft : AppTheme.onAccent)),
        ]),
      );

  Widget _timeTile() => Glass(
        radius: 22,
        height: 96,
        padding: EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(mmss(_elapsed), style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600)),
          _bar(_total == 0 ? 0 : _elapsed / _total, AppTheme.grayDark, AppTheme.ink),
        ]),
      );
}
