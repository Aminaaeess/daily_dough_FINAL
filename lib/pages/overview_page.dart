import 'package:flutter/material.dart';

import '../data/fitness_repository.dart';
import '../data/stats.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/charts.dart';
import '../widgets/glass.dart';

class OverviewPage extends StatefulWidget {
  OverviewPage({super.key});

  @override
  State<OverviewPage> createState() => _OverviewPageState();
}

class _OverviewPageState extends State<OverviewPage> {
  final repo = FitnessRepository.instance;
  bool _month = false; // minutes chart: week or 30 days
  bool _catMonth = true; // category bars: month or week

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      body: AppBackground(
        child: ValueListenableBuilder(
          valueListenable: repo.sessionsVN,
          builder: (context, sessions, _) {
            final stats = Stats(sessions);
            final today = dayOnly(DateTime.now());
            final values = _month ? stats.lastDays(30, today) : stats.week(today);
            var hi = 0;
            for (var i = 0; i < values.length; i++) {
              if (values[i] > values[hi]) hi = i;
            }
            final hiDay = _month ? today.subtract(Duration(days: 29 - hi)) : startOfWeek(today).add(Duration(days: hi));
            final from = _catMonth ? DateTime(today.year, today.month) : startOfWeek(today);
            return ListView(
              padding: EdgeInsets.fromLTRB(24, top + 16, 24, 40),
              children: [
                Row(children: [
                  GlassIconButton(icon: Icons.arrow_back_rounded, label: 'Буцах', onTap: () => Navigator.pop(context)),
                  SizedBox(width: 14),
                  Expanded(child: Text('Идэвхийн тойм', style: Txt.h1)),
                  IconButton(
                    tooltip: 'Графикийн тайлбар',
                    icon: Icon(Icons.info_outline_rounded),
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (dctx) => AlertDialog(
                        title: Text('Графикийн тайлбар'),
                        content: Text(
                          'Дээд график: өдөр бүр хэдэн минут дасгал хийснийг харуулна. Хамгийн их өдөр тэмдэглэгдэнэ.\n\n'
                          'Доод график: дасгалын төрөл бүрийг хэдэн удаа хийснийг харуулна. Тасархай зураас нь дундаж.',
                        ),
                        actions: [TextButton(onPressed: () => Navigator.pop(dctx), child: Text('Ойлголоо'))],
                      ),
                    ),
                  ),
                ]),
                SizedBox(height: 26),
                Glass(
                  radius: 26,
                  padding: EdgeInsets.all(22),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text('Идэвхтэй минут', style: Txt.cardTitle)),
                      _Range(label: _month ? '30 хоног' : '7 хоног', options: ['7 хоног', '30 хоног'], onPick: (i) => setState(() => _month = i == 1)),
                    ]),
                    SizedBox(height: 14),
                    StepChart(values: values, highlight: hi, tooltip: '${monthDay(hiDay)}\n${values.isEmpty ? 0 : values[hi]} мин'),
                    SizedBox(height: 10),
                    if (!_month)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (var i = 0; i < 7; i++)
                            Text(
                              weekdayShort(startOfWeek(today).add(Duration(days: i))),
                              style: TextStyle(
                                fontSize: 13,
                                color: i == today.weekday - 1 ? AppTheme.ink : AppTheme.muted,
                                fontWeight: i == today.weekday - 1 ? FontWeight.w700 : FontWeight.w500,
                              ),
                            ),
                        ],
                      )
                    else
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Text(monthDay(today.subtract(Duration(days: 29))), style: Txt.sub),
                        Text(monthDay(today.subtract(Duration(days: 15))), style: Txt.sub),
                        Text('Өнөөдөр', style: Txt.sub),
                      ]),
                  ]),
                ),
                SizedBox(height: 18),
                Glass(
                  radius: 26,
                  padding: EdgeInsets.all(22),
                  child: Column(children: [
                    Row(children: [
                      Expanded(child: Text('Төрлөөр', style: Txt.cardTitle)),
                      _Range(label: _catMonth ? 'Сар' : '7 хоног', options: ['Сар', '7 хоног'], onPick: (i) => setState(() => _catMonth = i == 0)),
                    ]),
                    SizedBox(height: 16),
                    CategoryBars(data: stats.countByCategory(from)),
                  ]),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Range extends StatelessWidget {
  _Range({required this.label, required this.options, required this.onPick});
  final String label;
  final List<String> options;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<int>(
      tooltip: 'Хугацаа сонгох',
      onSelected: onPick,
      color: AppTheme.cream,
      itemBuilder: (_) => [for (var i = 0; i < options.length; i++) PopupMenuItem(value: i, child: Text(options[i]))],
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 6),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          Icon(Icons.keyboard_arrow_down_rounded, size: 18),
        ]),
      ),
    );
  }
}
