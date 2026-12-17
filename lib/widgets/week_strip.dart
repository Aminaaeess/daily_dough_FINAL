import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/dates.dart';
import 'glass.dart';

/// Mon–Sun row of day pills; the selected day is yellow, days with a
/// workout get a small dot.
class WeekStrip extends StatelessWidget {
  WeekStrip({super.key, required this.selected, required this.onSelect, required this.marked});
  final DateTime selected;
  final ValueChanged<DateTime> onSelect;
  final bool Function(DateTime day) marked;

  @override
  Widget build(BuildContext context) {
    final monday = startOfWeek(selected);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < 7; i++) _day(monday.add(Duration(days: i))),
      ],
    );
  }

  Widget _day(DateTime d) {
    final sel = sameDay(d, selected);
    final content = Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text(weekdayShort(d), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
      SizedBox(height: 2),
      Text('${d.day}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      SizedBox(height: 3),
      Container(
        width: 5,
        height: 5,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: marked(d) ? (sel ? AppTheme.onAccent : AppTheme.red) : Colors.transparent,
        ),
      ),
    ]);
    final label = '${weekdayShort(d)} ${d.day}';
    if (sel) {
      return Semantics(
        button: true,
        selected: true,
        label: label,
        child: Container(
          width: 46,
          height: 72,
          decoration: BoxDecoration(
            color: AppTheme.yellow,
            borderRadius: BorderRadius.circular(23),
            boxShadow: [BoxShadow(color: AppTheme.yellow.withValues(alpha: .55), blurRadius: 16, offset: Offset(0, 6))],
          ),
          child: DefaultTextStyle.merge(style: TextStyle(color: AppTheme.onAccent), child: content),
        ),
      );
    }
    return Semantics(
      button: true,
      label: label,
      child: Glass(radius: 23, width: 46, height: 72, padding: EdgeInsets.zero, shadow: false, onTap: () => onSelect(d), child: content),
    );
  }
}
