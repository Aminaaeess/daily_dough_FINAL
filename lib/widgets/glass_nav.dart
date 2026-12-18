import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'glass.dart';

class GlassNavBar extends StatelessWidget {
  GlassNavBar({super.key, required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Нүүр'),
    (Icons.fitness_center_outlined, Icons.fitness_center_rounded, 'Дасгал'),
    (Icons.groups_outlined, Icons.groups_rounded, 'Хамт олон'),
    (Icons.insert_chart_outlined_rounded, Icons.insert_chart_rounded, 'Ахиц'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Профайл'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16),
        child: Glass(
          radius: 37,
          height: 74,
          tint: AppTheme.surface.withValues(alpha: .78),
          padding: EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (var i = 0; i < _items.length; i++) _item(i),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(int i) {
    final (icon, activeIcon, label) = _items[i];
    final active = i == index;
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: Tooltip(
        message: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onTap(i),
          child: AnimatedContainer(
            duration: Duration(milliseconds: 220),
            curve: Curves.easeOut,
            width: active ? 58 : 50,
            height: active ? 58 : 50,
            decoration: active
                ? BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      center: Alignment(-.4, -.4),
                      colors: [AppTheme.yellowLight, AppTheme.yellow],
                    ),
                    boxShadow: [BoxShadow(color: AppTheme.yellow.withValues(alpha: .55), blurRadius: 18, offset: Offset(0, 6))],
                  )
                : null,
            child: Icon(active ? activeIcon : icon, color: active ? AppTheme.onAccent : AppTheme.ink, size: 24),
          ),
        ),
      ),
    );
  }
}
