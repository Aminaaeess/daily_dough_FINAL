import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/fitness_repository.dart';
import '../models/fitness.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/detail_widgets.dart';
import '../widgets/glass.dart';

/// Weight log, chart, BMI and goal.
class BodyPage extends StatefulWidget {
  const BodyPage({super.key});

  @override
  State<BodyPage> createState() => _BodyPageState();
}

class _BodyPageState extends State<BodyPage> {
  final repo = FitnessRepository.instance;
  int _range = 1; // 0 = 7 days, 1 = 30 days, 2 = all

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      body: AppBackground(
        child: ListenableBuilder(
          listenable: Listenable.merge([repo.weightsVN, repo.profileVN]),
          builder: (context, _) {
            final all = repo.weightsVN.value;
            final last = all.isEmpty ? null : all.last;
            final prev = all.length > 1 ? all[all.length - 2] : null;
            final from = switch (_range) { 0 => DateTime.now().subtract(Duration(days: 7)), 1 => DateTime.now().subtract(Duration(days: 30)), _ => DateTime(2000) };
            final shown = all.where((w) => w.date.isAfter(from)).toList();
            final h = repo.heightCm;
            final bmi = (last != null && h != null && h > 0) ? last.kg / math.pow(h / 100, 2) : null;
            final goal = repo.goalKg;
            return Column(children: [
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(24, top + 12, 24, 20),
                  children: [
                    DetailHeader(
                      title: 'Жин ба бие',
                      action: GlassIconButton(icon: Icons.tune_rounded, label: 'Өндөр, зорилго', onTap: _editProfile),
                    ),
                    SizedBox(height: 22),
                    Center(
                      child: Column(children: [
                        Text('Одоогийн жин', style: Txt.sub.copyWith(fontSize: 14)),
                        SizedBox(height: 4),
                        Text.rich(TextSpan(children: [
                          TextSpan(text: last == null ? '—' : _fmt(last.kg), style: TextStyle(fontSize: 64, fontWeight: FontWeight.w700, letterSpacing: -2, color: AppTheme.ink, height: 1)),
                          TextSpan(text: ' кг', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppTheme.ink)),
                        ])),
                        SizedBox(height: 8),
                        if (last != null && prev != null) _delta(last.kg - prev.kg),
                      ]),
                    ),
                    SizedBox(height: 22),
                    Row(children: [
                      Expanded(child: _stat('BMI', bmi == null ? '—' : bmi.toStringAsFixed(1), bmi == null ? 'Өндрөө оруулна уу' : _bmiLabel(bmi), onTap: _editProfile)),
                      SizedBox(width: 10),
                      Expanded(
                        child: _stat(
                          'Зорилт',
                          goal == null ? '—' : '${_fmt(goal)} кг',
                          (goal == null || last == null) ? 'Тохируулах' : (last.kg - goal).abs() < .05 ? 'Хүрсэн!' : '${_fmt((last.kg - goal).abs())} кг үлдсэн',
                          onTap: _editProfile,
                        ),
                      ),
                      SizedBox(width: 10),
                      Expanded(child: _stat('Өндөр', h == null ? '—' : '${h.round()}', 'см', onTap: _editProfile)),
                    ]),
                    SizedBox(height: 22),
                    SegmentTabs(index: _range, labels: ['7 хоног', '30 хоног', 'Бүгд'], onChanged: (i) => setState(() => _range = i)),
                    SizedBox(height: 14),
                    Glass(
                      radius: 26,
                      padding: EdgeInsets.fromLTRB(16, 20, 16, 14),
                      child: SizedBox(
                        height: 180,
                        child: shown.length < 2
                            ? Center(child: Text('Графикт дор хаяж 2 хэмжилт хэрэгтэй', style: Txt.sub))
                            : CustomPaint(painter: _WeightPainter(shown, goal), child: SizedBox.expand()),
                      ),
                    ),
                    SizedBox(height: 22),
                    Text('Түүх', style: Txt.h2),
                    SizedBox(height: 10),
                    if (all.isEmpty) Glass(child: Text('Доорх товчоор анхны жингээ оруулаарай', style: Txt.body)),
                    for (final w in all.reversed.take(30))
                      Dismissible(
                        key: ValueKey(w.day),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: EdgeInsets.only(right: 20),
                          child: Icon(Icons.delete_outline_rounded, color: AppTheme.red),
                        ),
                        onDismissed: (_) => repo.deleteWeight(w.day),
                        child: Padding(
                          padding: EdgeInsets.only(bottom: 10),
                          child: Glass(
                            radius: 18,
                            padding: EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                            onTap: () => _add(initial: w),
                            child: Row(children: [
                              Expanded(child: Text('${w.date.year}.${w.date.month}.${w.date.day}', style: Txt.item)),
                              Text('${_fmt(w.kg)} кг', style: Txt.item),
                            ]),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(24, 0, 24, bottom + 12),
                child: PillButton(label: 'Өнөөдрийн жин оруулах', dark: false, onTap: () => _add()),
              ),
            ]);
          },
        ),
      ),
    );
  }

  String _fmt(double kg) => kg.toStringAsFixed(kg % 1 == 0 ? 0 : 1);

  String _bmiLabel(double b) => b < 18.5 ? 'Тураал' : b < 25 ? 'Хэвийн' : b < 30 ? 'Илүүдэл' : 'Таргалалт';

  Widget _delta(double d) {
    final up = d > 0;
    final txt = d.abs() < .05 ? 'Өөрчлөлтгүй' : '${up ? '+' : '−'}${_fmt(d.abs())} кг өмнөхөөс';
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(color: up ? AppTheme.pinkLight : AppTheme.yellowLight, borderRadius: BorderRadius.circular(12)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(up ? Icons.trending_up_rounded : Icons.trending_down_rounded, size: 16, color: AppTheme.ink),
        SizedBox(width: 6),
        Text(txt, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.ink)),
      ]),
    );
  }

  Widget _stat(String label, String value, String sub, {VoidCallback? onTap}) => Glass(
        radius: 20,
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: Txt.sub),
          SizedBox(height: 2),
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppTheme.ink)),
          Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: Txt.sub.copyWith(fontSize: 12)),
        ]),
      );

  Future<void> _add({WeightEntry? initial}) async {
    var kg = initial?.kg ?? repo.weightsVN.value.lastOrNull?.kg ?? 65.0;
    final day = initial?.date ?? DateTime.now();
    final v = await showModalBottomSheet<double>(
      context: context,
      builder: (sheet) => StatefulBuilder(
        builder: (sheet, setLocal) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, 20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(initial == null ? 'Өнөөдрийн жин' : '${day.month}/${day.day}-ний жин', style: Txt.h2),
              SizedBox(height: 14),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                IconButton.filledTonal(onPressed: () => setLocal(() => kg = math.max(20, kg - .1)), icon: Icon(Icons.remove_rounded)),
                SizedBox(width: 18),
                Text('${kg.toStringAsFixed(1)} кг', style: Txt.num.copyWith(fontSize: 36)),
                SizedBox(width: 18),
                IconButton.filledTonal(onPressed: () => setLocal(() => kg = math.min(400, kg + .1)), icon: Icon(Icons.add_rounded)),
              ]),
              Slider(
                value: kg.clamp(30, 200).toDouble(),
                min: 30,
                max: 200,
                divisions: 1700,
                activeColor: AppTheme.ink,
                onChanged: (x) => setLocal(() => kg = (x * 10).round() / 10),
              ),
              SizedBox(height: 6),
              PillButton(label: 'Хадгалах', height: 54, onTap: () => Navigator.pop(sheet, kg)),
            ]),
          ),
        ),
      ),
    );
    if (v == null) return;
    try {
      await repo.addWeight(day, v);
    } catch (_) {
      if (mounted) toast(context, 'Хадгалж чадсангүй. firestore.rules-ээ deploy хийсэн эсэхээ шалгана уу.');
    }
  }

  Future<void> _editProfile() async {
    final h = TextEditingController(text: repo.heightCm?.round().toString() ?? '');
    final g = TextEditingController(text: repo.goalKg == null ? '' : _fmt(repo.goalKg!));
    final ok = await showDialog<bool>(
      context: context,
      builder: (dctx) => AlertDialog(
        title: Text('Өндөр ба зорилт'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: h, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'Өндөр (см)')),
          TextField(controller: g, keyboardType: TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: 'Зорилтот жин (кг)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dctx, false), child: Text('Болих')),
          FilledButton(onPressed: () => Navigator.pop(dctx, true), child: Text('Хадгалах')),
        ],
      ),
    );
    if (ok == true) {
      final hv = double.tryParse(h.text.replaceAll(',', '.'));
      final gv = double.tryParse(g.text.replaceAll(',', '.'));
      await repo.updateProfile({
        if (hv != null && hv > 50 && hv < 260) 'heightCm': hv,
        if (gv != null && gv > 20 && gv < 400) 'goalKg': gv,
      });
    }
    h.dispose();
    g.dispose();
  }
}

class _WeightPainter extends CustomPainter {
  _WeightPainter(this.data, this.goal);
  final List<WeightEntry> data;
  final double? goal;

  @override
  void paint(Canvas canvas, Size size) {
    final values = [for (final d in data) d.kg, if (goal != null) goal!];
    var lo = values.reduce(math.min) - 1, hi = values.reduce(math.max) + 1;
    if (hi - lo < 3) {
      final mid = (hi + lo) / 2;
      lo = mid - 1.5;
      hi = mid + 1.5;
    }
    final t0 = data.first.date.millisecondsSinceEpoch.toDouble();
    final span = math.max(1.0, data.last.date.millisecondsSinceEpoch - t0);
    Offset pt(WeightEntry e) => Offset(
          (e.date.millisecondsSinceEpoch - t0) / span * (size.width - 16) + 8,
          size.height - 8 - (e.kg - lo) / (hi - lo) * (size.height - 24),
        );
    if (goal != null) {
      final y = size.height - 8 - (goal! - lo) / (hi - lo) * (size.height - 24);
      final p = Paint()
        ..color = AppTheme.ink.withValues(alpha: .45)
        ..strokeWidth = 1.5;
      for (double x = 0; x < size.width; x += 8) {
        canvas.drawLine(Offset(x, y), Offset(x + 4, y), p);
      }
    }
    final line = Path()..moveTo(pt(data.first).dx, pt(data.first).dy);
    for (final e in data.skip(1)) {
      line.lineTo(pt(e).dx, pt(e).dy);
    }
    final area = Path.from(line)
      ..lineTo(pt(data.last).dx, size.height)
      ..lineTo(pt(data.first).dx, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppTheme.yellow.withValues(alpha: .45), AppTheme.yellow.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = Color(0xFFE0B825)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    final last = pt(data.last);
    canvas.drawCircle(last, 7, Paint()..color = AppTheme.surface);
    canvas.drawCircle(
      last,
      7,
      Paint()
        ..color = AppTheme.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(_WeightPainter old) => old.data != data || old.goal != goal;
}
