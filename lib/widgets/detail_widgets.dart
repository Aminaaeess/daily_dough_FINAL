import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'glass.dart';

/// Back button · centered title · action button.
class DetailHeader extends StatelessWidget {
  DetailHeader({super.key, required this.title, this.action});
  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      GlassIconButton(icon: Icons.arrow_back_rounded, label: 'Буцах', onTap: () => Navigator.pop(context)),
      Expanded(child: Text(title, textAlign: TextAlign.center, style: Txt.navTitle)),
      action ?? SizedBox(width: 52),
    ]);
  }
}

/// Glass segmented control: Өнөөдөр / 7 хоног / 30 хоног.
class SegmentTabs extends StatelessWidget {
  SegmentTabs({super.key, required this.index, required this.onChanged, this.labels = const ['Өнөөдөр', '7 хоног', '30 хоног']});
  final int index;
  final ValueChanged<int> onChanged;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    return Glass(
      radius: 25,
      height: 50,
      padding: EdgeInsets.all(4),
      child: Row(children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: Semantics(
              button: true,
              selected: i == index,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: Duration(milliseconds: 200),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: i == index ? AppTheme.contrastBg : Colors.transparent, borderRadius: BorderRadius.circular(21)),
                  child: Text(
                    labels[i],
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: i == index ? AppTheme.contrastFg : AppTheme.ink),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

/// Bars for the last 7 or 30 days with a dashed goal line.
class HistoryBars extends StatelessWidget {
  HistoryBars({
    super.key,
    required this.values,
    required this.labels,
    required this.goal,
    required this.unit,
    this.overColor = AppTheme.yellow,
    this.underColor,
    this.height = 300,
  });

  final List<int> values;
  final List<String> labels;
  final int goal;
  final String unit;
  final Color overColor;
  final Color? underColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final avg = values.isEmpty ? 0 : (values.reduce((a, b) => a + b) / values.length).round();
    final hit = values.where((v) => v >= goal).length;
    final maxV = [goal * 1.25, ...values.map((v) => v.toDouble())].reduce((a, b) => a > b ? a : b);
    final dense = values.length > 10;
    return Glass(
      radius: 28,
      padding: EdgeInsets.all(22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Өдрийн дундаж', style: Txt.sub),
              Text('$avg $unit', style: Txt.num.copyWith(fontSize: 30)),
            ]),
          ),
          Tag('$hit өдөр биелсэн'),
        ]),
        SizedBox(height: 20),
        SizedBox(
          height: height,
          child: LayoutBuilder(builder: (context, box) {
            final barArea = box.maxHeight - 22;
            return Stack(children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 22 + barArea * (goal / maxV),
                child: Container(height: 1.5, color: AppTheme.ink.withValues(alpha: .45)),
              ),
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                for (var i = 0; i < values.length; i++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: dense ? 1.5 : 5),
                      child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: values[i] / maxV),
                          duration: Duration(milliseconds: 500),
                          builder: (_, f, _) => Container(
                            height: (barArea * f).clamp(4, barArea).toDouble(),
                            decoration: BoxDecoration(
                              color: i == values.length - 1 ? AppTheme.ink : (values[i] >= goal ? overColor : (underColor ?? AppTheme.yellowLight)),
                              borderRadius: BorderRadius.circular(dense ? 5 : 12),
                            ),
                          ),
                        ),
                        SizedBox(height: 6),
                        SizedBox(
                          height: 16,
                          child: Text(
                            labels[i],
                            maxLines: 1,
                            overflow: TextOverflow.visible,
                            softWrap: false,
                            style: TextStyle(
                              fontSize: dense ? 10 : 12,
                              color: i == values.length - 1 ? AppTheme.ink : AppTheme.muted,
                              fontWeight: i == values.length - 1 ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ),
              ]),
            ]);
          }),
        ),
      ]),
    );
  }
}

/// − value + bar at the bottom of a detail screen.
class CounterBar extends StatelessWidget {
  CounterBar({super.key, required this.onMinus, required this.onPlus, required this.child, this.minusLabel = 'Хасах', this.plusLabel = 'Нэмэх'});
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  final Widget child;
  final String minusLabel;
  final String plusLabel;

  @override
  Widget build(BuildContext context) {
    return Glass(
      radius: 32,
      height: 92,
      padding: EdgeInsets.symmetric(horizontal: 14),
      child: Row(children: [
        Semantics(
          button: true,
          label: minusLabel,
          child: Material(
            shape: CircleBorder(side: BorderSide(color: AppTheme.ink, width: 2)),
            color: Colors.transparent,
            child: InkWell(
              customBorder: CircleBorder(),
              onTap: onMinus,
              child: SizedBox(width: 62, height: 62, child: Icon(Icons.remove_rounded, size: 26)),
            ),
          ),
        ),
        Expanded(child: Center(child: child)),
        AccentCircleButton(icon: Icons.add_rounded, label: plusLabel, size: 62, onTap: onPlus),
      ]),
    );
  }
}

List<String> historyLabels(int n, DateTime today) {
  const dows = ['Да', 'Мя', 'Лх', 'Пү', 'Ба', 'Бя', 'Ня'];
  return [
    for (var i = n - 1; i >= 0; i--)
      () {
        final d = today.subtract(Duration(days: i));
        if (i == 0) return 'Өнөө';
        if (n <= 7) return dows[d.weekday - 1];
        return (n - i) % 5 == 0 ? '${d.day}' : '';
      }(),
  ];
}
