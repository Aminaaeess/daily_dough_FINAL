import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Circular progress with an optional dashed outer ring (Progress screen).
class ProgressRing extends StatelessWidget {
  ProgressRing({
    super.key,
    required this.value,
    this.size = 180,
    this.stroke = 7,
    this.dashedOuter = true,
    this.filledCore = true,
    this.child,
  });

  final double value;
  final double size;
  final double stroke;
  final bool dashedOuter;
  final bool filledCore;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0, 1).toDouble()),
        duration: Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (_, v, __) => CustomPaint(
          painter: _RingPainter(v, stroke, dashedOuter, filledCore),
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.stroke, this.dashed, this.core);
  final double value;
  final double stroke;
  final bool dashed;
  final bool core;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final outer = size.width / 2 - 1;
    final r = dashed ? outer - 12 : outer - stroke / 2;
    if (dashed) {
      final p = Paint()
        ..color = AppTheme.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      const dashes = 72;
      for (var i = 0; i < dashes; i += 1) {
        final a = i / dashes * 2 * math.pi;
        canvas.drawArc(Rect.fromCircle(center: c, radius: outer), a, math.pi / dashes, false, p);
      }
    }
    if (core) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            center: Alignment(-.3, -.4),
            colors: [AppTheme.surface, AppTheme.yellowLight],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = AppTheme.ink.withValues(alpha: .06)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    if (value > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        -math.pi / 2,
        2 * math.pi * value,
        false,
        Paint()
          ..shader = const SweepGradient(
            colors: [AppTheme.yellow, Color(0xFFF2B705), AppTheme.yellow],
          ).createShader(Rect.fromCircle(center: c, radius: r))
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = stroke,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value;
}

/// Step-line chart with a highlighted point and tooltip.
class StepChart extends StatelessWidget {
  StepChart({super.key, required this.values, required this.highlight, required this.tooltip, this.height = 150});
  final List<int> values;
  final int highlight;
  final String tooltip;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth;
        final maxV = math.max(1, values.fold<int>(0, math.max));
        final step = values.length > 1 ? w / (values.length - 1) : w;
        double y(int v) => height - 8 - (v / maxV) * (height - 48);
        final hx = highlight * step;
        final hy = values.isEmpty ? height : y(values[highlight]);
        return Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(child: CustomPaint(painter: _StepPainter(values, highlight, maxV))),
          if (values.isNotEmpty)
            Positioned(
              left: (hx - 44).clamp(0, math.max(0, w - 88)).toDouble(),
              top: math.max(0, hy - 50),
              child: Container(
                width: 88,
                padding: EdgeInsets.symmetric(vertical: 5),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [BoxShadow(color: AppTheme.shadow, blurRadius: 12)],
                ),
                child: Text(tooltip, textAlign: TextAlign.center, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, height: 1.35)),
              ),
            ),
        ]);
      }),
    );
  }
}

class _StepPainter extends CustomPainter {
  _StepPainter(this.v, this.hi, this.maxV);
  final List<int> v;
  final int hi;
  final int maxV;

  @override
  void paint(Canvas canvas, Size size) {
    if (v.isEmpty) return;
    final step = v.length > 1 ? size.width / (v.length - 1) : size.width;
    double y(int n) => size.height - 8 - (n / maxV) * (size.height - 48);
    final line = Path()..moveTo(0, y(v.first));
    for (var i = 1; i < v.length; i++) {
      line
        ..lineTo(i * step, y(v[i - 1]))
        ..lineTo(i * step, y(v[i]));
    }
    final area = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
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
        ..color = const Color(0xFFE0B825)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final hx = hi * step, hy = y(v[hi]);
    final dash = Paint()
      ..color = AppTheme.ink
      ..strokeWidth = 1;
    for (var yy = hy + 8; yy < size.height; yy += 6) {
      canvas.drawLine(Offset(hx, yy), Offset(hx, math.min(yy + 3, size.height)), dash);
    }
    canvas.drawCircle(Offset(hx, hy), 6, Paint()..color = AppTheme.surface);
    canvas.drawCircle(
      Offset(hx, hy),
      6,
      Paint()
        ..color = AppTheme.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_StepPainter old) => old.v != v || old.hi != hi;
}

/// Vertical bars per category; the biggest one is yellow with a badge.
class CategoryBars extends StatelessWidget {
  CategoryBars({super.key, required this.data, this.height = 150, this.unit = 'удаа'});
  final Map<String, int> data;
  final double height;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final entries = data.entries.toList();
    final maxV = math.max(1, entries.fold<int>(0, (a, e) => math.max(a, e.value)));
    final total = entries.fold<int>(0, (a, e) => a + e.value);
    final avg = entries.isEmpty ? 0.0 : total / entries.length;
    final top = entries.isEmpty ? null : (entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first.key;
    return Column(children: [
      Row(children: [
        for (final e in entries)
          Expanded(
            child: Text(e.key, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: AppTheme.soft)),
          ),
      ]),
      SizedBox(height: 10),
      SizedBox(
        height: height,
        child: Stack(children: [
          Row(children: [
            for (final e in entries)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 5),
                  child: Container(
                    decoration: BoxDecoration(color: AppTheme.grayLight, borderRadius: BorderRadius.circular(16)),
                    alignment: Alignment.bottomCenter,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: e.value / maxV),
                      duration: Duration(milliseconds: 600),
                      curve: Curves.easeOutCubic,
                      builder: (_, f, __) => Container(
                        height: math.max(34, height * f),
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: e.key == top && e.value > 0 ? AppTheme.yellow : AppTheme.yellowLight,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        alignment: Alignment.topLeft,
                        padding: EdgeInsets.all(7),
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                          decoration: BoxDecoration(color: AppTheme.surface.withValues(alpha: .85), borderRadius: BorderRadius.circular(8)),
                          child: Text('${e.value} $unit', maxLines: 1, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
          if (total > 0)
            Positioned(
              left: 0,
              right: 0,
              top: height - math.max(34, height * (avg / maxV)),
              child: _DashedLine(),
            ),
        ]),
      ),
    ]);
  }
}

class _DashedLine extends StatelessWidget {
  _DashedLine();
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(double.infinity, 1.5), painter: _DashPainter());
}

class _DashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = AppTheme.ink.withValues(alpha: .55)
      ..strokeWidth = 1.5;
    for (double x = 0; x < size.width; x += 7) {
      canvas.drawLine(Offset(x, 0), Offset(math.min(x + 4, size.width), 0), p);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}
