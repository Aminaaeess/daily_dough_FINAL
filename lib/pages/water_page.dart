import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/fitness_repository.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../services/push.dart';
import '../utils/settings.dart';
import '../widgets/detail_widgets.dart';
import '../widgets/glass.dart';

class WaterPage extends StatefulWidget {
  WaterPage({super.key, this.day});
  final DateTime? day;

  @override
  State<WaterPage> createState() => _WaterPageState();
}

class _WaterPageState extends State<WaterPage> with SingleTickerProviderStateMixin {
  final repo = FitnessRepository.instance;
  late final DateTime _day = dayOnly(widget.day ?? DateTime.now());
  late final AnimationController _wave = AnimationController(vsync: this, duration: Duration(seconds: 4));
  int _tab = 0;
  int _size = 250;
  static const _cup = 250;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _wave.stop();
    } else if (!_wave.isAnimating) {
      _wave.repeat();
    }
  }

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  Future<void> _change(int current, int delta) async {
    HapticFeedback.lightImpact();
    try {
      await repo.addWaterMl(_day, delta, current: current);
    } catch (_) {
      if (mounted) toast(context, 'Хадгалж чадсангүй');
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      body: AppBackground(
        child: ListenableBuilder(
          listenable: Listenable.merge([Settings.waterGoalMl, Settings.waterReminder]),
          builder: (context, _) {
            final goal = Settings.waterGoalMl.value;
            return StreamBuilder<int>(
              stream: repo.waterMl(_day),
              builder: (context, snap) {
                final ml = snap.data ?? 0;
                return Column(children: [
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(24, top + 12, 24, 20),
                      children: [
                        DetailHeader(
                          title: 'Усны баланс',
                          action: GlassIconButton(
                            icon: Settings.waterReminder.value ? Icons.notifications_active_rounded : Icons.notifications_off_outlined,
                            label: Settings.waterReminder.value ? 'Сануулга унтраах' : 'Сануулга асаах',
                            tint: Settings.waterReminder.value ? AppTheme.yellow : null,
                            onTap: () {
                              final on = !Settings.waterReminder.value;
                              Settings.setWaterReminder(on);
                              Push.setWaterTopic(on);
                              toast(context, on ? 'Сануулга асаалаа' : 'Сануулга унтарлаа');
                            },
                          ),
                        ),
                        SizedBox(height: 20),
                        SegmentTabs(index: _tab, onChanged: (i) => setState(() => _tab = i)),
                        SizedBox(height: 24),
                        if (_tab == 0) ...[
                          Center(
                            child: Semantics(
                              label: 'Өнөөдөр $ml мл уусан, зорилгын ${(ml / goal * 100).round()}%',
                              child: SizedBox(
                                width: 260,
                                height: 320,
                                child: Stack(children: [
                                  AnimatedBuilder(
                                    animation: _wave,
                                    builder: (_, _) => TweenAnimationBuilder<double>(
                                      tween: Tween(end: math.min(ml / goal, 1).toDouble()),
                                      duration: Duration(milliseconds: 700),
                                      curve: Curves.easeOutCubic,
                                      builder: (_, level, _) => CustomPaint(size: Size(260, 320), painter: _CupPainter(level, _wave.value)),
                                    ),
                                  ),
                                  Positioned(
                                    left: 0,
                                    right: 0,
                                    top: 118,
                                    child: Column(children: [
                                      Text('${(ml / goal * 100).round()}%', style: TextStyle(fontSize: 64, fontWeight: FontWeight.w700, letterSpacing: -2, height: 1)),
                                      SizedBox(height: 6),
                                      Container(
                                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                        decoration: BoxDecoration(color: AppTheme.surface.withValues(alpha: .7), borderRadius: BorderRadius.circular(12)),
                                        child: Text('$ml / $goal мл', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                                      ),
                                    ]),
                                  ),
                                ]),
                              ),
                            ),
                          ),
                          SizedBox(height: 22),
                          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                            for (final s in [150, 250, 500]) ...[
                              ChoicePill(label: '$s мл', selected: s == _size, onTap: () => setState(() => _size = s)),
                              if (s != 500) SizedBox(width: 8),
                            ],
                          ]),
                        ] else
                          _history(goal),
                      ],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(24, 0, 24, bottom + 12),
                    child: Column(children: [
                      CounterBar(
                        minusLabel: '$_size мл хасах',
                        plusLabel: '$_size мл нэмэх',
                        onMinus: ml == 0 ? null : () => _change(ml, -_size),
                        onPlus: () => _change(ml, _size),
                        child: GestureDetector(
                          onTap: _editGoal,
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            Text('${ml ~/ _cup}', style: TextStyle(fontSize: 40, fontWeight: FontWeight.w700, letterSpacing: -1, height: 1)),
                            SizedBox(height: 4),
                            Text('${goal ~/ _cup} аяганаас ($goal мл)', style: TextStyle(fontSize: 13, color: AppTheme.soft)),
                          ]),
                        ),
                      ),
                      SizedBox(height: 14),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.schedule_rounded, size: 16),
                        SizedBox(width: 6),
                        Text(
                          Settings.waterReminder.value ? _nextReminder() : 'Сануулга унтраалттай',
                          style: TextStyle(fontSize: 13, color: AppTheme.soft),
                        ),
                      ]),
                    ]),
                  ),
                ]);
              },
            );
          },
        ),
      ),
    );
  }

  String _nextReminder() {
    final now = DateTime.now();
    var h = now.hour + 1;
    if (h.isOdd) h++;
    if (h < 8 || h > 22) h = 8;
    return 'Дараагийн сануулга $h:00-д · 2 цаг тутам';
  }

  Widget _history(int goal) {
    final n = _tab == 1 ? 7 : 30;
    final from = _day.subtract(Duration(days: n - 1));
    return StreamBuilder<Map<String, int>>(
      stream: repo.waterHistory(from, _day),
      builder: (context, snap) {
        final m = snap.data ?? <String, int>{};
        final values = [for (var i = 0; i < n; i++) m[dayKey(from.add(Duration(days: i)))] ?? 0];
        return HistoryBars(values: values, labels: historyLabels(n, _day), goal: goal, unit: 'мл', height: 300);
      },
    );
  }

  Future<void> _editGoal() async {
    var v = Settings.waterGoalMl.value;
    final result = await showModalBottomSheet<int>(
      context: context,
      builder: (sheet) => StatefulBuilder(
        builder: (sheet, setLocal) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, 20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('Өдрийн зорилго', style: Txt.h2),
              SizedBox(height: 8),
              Text('$v мл · ${v ~/ _cup} аяга', style: Txt.num),
              Slider(
                value: v.toDouble(),
                min: 1000,
                max: 4000,
                divisions: 12,
                activeColor: AppTheme.ink,
                onChanged: (x) => setLocal(() => v = x.round()),
              ),
              PillButton(label: 'Хадгалах', height: 54, onTap: () => Navigator.pop(sheet, v)),
            ]),
          ),
        ),
      ),
    );
    if (result != null) await Settings.setWaterGoal(result);
  }
}

/// Tumbler with a waving liquid level (0..1).
class _CupPainter extends CustomPainter {
  _CupPainter(this.level, this.phase);
  final double level;
  final double phase;

  Path _cup(Size s) {
    final sx = s.width / 260, sy = s.height / 320;
    return Path()
      ..moveTo(22 * sx, 14 * sy)
      ..lineTo(238 * sx, 14 * sy)
      ..lineTo(212 * sx, 296 * sy)
      ..quadraticBezierTo(210 * sx, 310 * sy, 196 * sx, 310 * sy)
      ..lineTo(64 * sx, 310 * sy)
      ..quadraticBezierTo(50 * sx, 310 * sy, 48 * sx, 296 * sy)
      ..close();
  }

  Path _wave(Size s, double y, double amp, double shift) {
    final p = Path()..moveTo(-s.width, y);
    for (var x = -s.width; x <= s.width * 2; x += 4) {
      p.lineTo(x, y + math.sin((x / s.width * 2 + shift) * math.pi * 2) * amp);
    }
    return p
      ..lineTo(s.width * 2, s.height)
      ..lineTo(-s.width, s.height)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cup = _cup(size);
    canvas.drawPath(cup, Paint()..color = AppTheme.surface.withValues(alpha: .55));
    final y = size.height - 20 - level * (size.height - 44);
    canvas.save();
    canvas.clipPath(cup);
    if (level > 0) {
      canvas.drawPath(_wave(size, y - 4, 9, -phase), Paint()..color = AppTheme.yellow.withValues(alpha: .45));
      canvas.drawPath(
        _wave(size, y, 7, phase),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFE98F), AppTheme.yellow],
          ).createShader(Rect.fromLTWH(0, y, size.width, size.height - y)),
      );
      final b = Paint()..color = AppTheme.surface.withValues(alpha: .75);
      for (final (bx, r, off) in [(92.0, 5.0, 0.0), (150.0, 3.5, .33), (176.0, 6.0, .66)]) {
        final t = (phase + off) % 1;
        final by = size.height - 20 - t * (size.height - 20 - y);
        if (by > y + 8) canvas.drawCircle(Offset(bx * size.width / 260, by), r, b);
      }
    }
    canvas.restore();
    canvas.drawLine(
      Offset(40 * size.width / 260, 30),
      Offset(58 * size.width / 260, size.height - 40),
      Paint()
        ..color = AppTheme.surface.withValues(alpha: .6)
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round,
    );
    final stroke = Paint()
      ..color = AppTheme.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(cup, stroke);
    canvas.drawLine(Offset(16 * size.width / 260, 14), Offset(244 * size.width / 260, 14), stroke..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(_CupPainter old) => old.level != level || old.phase != phase;
}
