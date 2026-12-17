import 'package:flutter/material.dart';

import '../data/fitness_repository.dart';
import '../data/stats.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/detail_widgets.dart';
import '../widgets/glass.dart';

class StreakPage extends StatefulWidget {
  StreakPage({super.key, this.onOpenWorkouts});
  final VoidCallback? onOpenWorkouts;

  @override
  State<StreakPage> createState() => _StreakPageState();
}

class _StreakPageState extends State<StreakPage> with SingleTickerProviderStateMixin {
  final repo = FitnessRepository.instance;
  late final AnimationController _flicker = AnimationController(vsync: this, duration: Duration(milliseconds: 1200));
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _flicker.stop();
    } else if (!_flicker.isAnimating) {
      _flicker.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _flicker.dispose();
    super.dispose();
  }

  Future<void> _share(int streak) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dctx) => AlertDialog(
        title: Text('Хамт олонд хуваалцах уу?'),
        content: Text('"$streak өдөр дараалан дасгал хийлээ!" гэсэн пост нийтлэгдэнэ.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dctx, false), child: Text('Болих')),
          FilledButton(onPressed: () => Navigator.pop(dctx, true), child: Text('Нийтлэх')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await repo.addPost('$streak өдөр дараалан дасгал хийлээ!', streak: streak);
      if (mounted) toast(context, 'Хамт олонд нийтэллээ');
    } catch (_) {
      if (mounted) toast(context, 'Нийтэлж чадсангүй');
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      body: AppBackground(
        child: ValueListenableBuilder(
          valueListenable: repo.sessionsVN,
          builder: (context, sessions, _) {
            final stats = Stats(sessions);
            final streak = stats.streak();
            final best = stats.bestStreak();
            final doneToday = stats.hasOn(DateTime.now());
            return Column(children: [
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(24, top + 12, 24, 20),
                  children: [
                    DetailHeader(
                      title: 'Дараалал',
                      action: GlassIconButton(icon: Icons.ios_share_rounded, label: 'Хамт олонд хуваалцах', onTap: streak == 0 ? () => toast(context, 'Эхлээд дасгал хийгээрэй') : () => _share(streak)),
                    ),
                    SizedBox(height: 18),
                    Center(
                      child: Semantics(
                        label: '$streak өдөр дараалан дасгал хийсэн',
                        child: SizedBox(
                          width: 150,
                          height: 170,
                          child: Stack(children: [
                            AnimatedBuilder(
                              animation: _flicker,
                              builder: (_, child) => Transform(
                                alignment: Alignment(0, .8),
                                transform: Matrix4.diagonal3Values(1 + _flicker.value * .04, 1 - _flicker.value * .03, 1),
                                child: child,
                              ),
                              child: CustomPaint(size: Size(150, 170), painter: _FlamePainter(streak > 0)),
                            ),
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 22,
                              child: Text('$streak', textAlign: TextAlign.center, style: TextStyle(fontSize: 40, fontWeight: FontWeight.w700, letterSpacing: -1)),
                            ),
                          ]),
                        ),
                      ),
                    ),
                    SizedBox(height: 4),
                    Text('өдөр дараалан', textAlign: TextAlign.center, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -.3)),
                    Text('Хамгийн урт дараалал: $best өдөр', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: AppTheme.soft)),
                    SizedBox(height: 22),
                    Row(children: [
                      for (final m in [7, 14, 30]) ...[
                        Expanded(child: _milestone(m, streak)),
                        if (m != 30) SizedBox(width: 8),
                      ],
                    ]),
                    SizedBox(height: 16),
                    _calendar(stats),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(24, 0, 24, bottom + 12),
                child: PillButton(
                  label: doneToday ? 'Өнөөдрийн дасгал хийгдсэн' : 'Өнөөдрийн дасгалаа хийх',
                  subtitle: doneToday ? 'Маргааш ${streak + 1} болгоорой' : 'Хийвэл дараалал ${streak + 1} болно',
                  dark: false,
                  onTap: () {
                    Navigator.pop(context);
                    widget.onOpenWorkouts?.call();
                  },
                ),
              ),
            ]);
          },
        ),
      ),
    );
  }

  Widget _milestone(int m, int streak) {
    final reached = streak >= m;
    final text = reached ? '$m өдөр' : (streak > 0 && m - streak <= 7 ? '$m · ${m - streak} дутуу' : '$m өдөр');
    if (reached) {
      return Container(
        height: 40,
        decoration: BoxDecoration(color: AppTheme.contrastBg, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.check_rounded, color: AppTheme.yellow, size: 16),
          SizedBox(width: 4),
          Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.contrastFg)),
        ]),
      );
    }
    return Glass(
      radius: 20,
      height: 40,
      padding: EdgeInsets.zero,
      shadow: false,
      child: Center(child: Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
    );
  }

  Widget _calendar(Stats stats) {
    final today = dayOnly(DateTime.now());
    final first = DateTime(_month.year, _month.month);
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final offset = first.weekday - 1;
    final canNext = DateTime(_month.year, _month.month + 1).isBefore(today.add(Duration(days: 1)));
    return Glass(
      radius: 28,
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(children: [
        Row(children: [
          IconButton(
            tooltip: 'Өмнөх сар',
            icon: Icon(Icons.chevron_left_rounded),
            onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1)),
          ),
          Expanded(child: Text('${_month.year} оны ${_month.month}-р сар', textAlign: TextAlign.center, style: Txt.cardTitle)),
          IconButton(
            tooltip: 'Дараагийн сар',
            icon: Icon(Icons.chevron_right_rounded),
            onPressed: canNext ? () => setState(() => _month = DateTime(_month.year, _month.month + 1)) : null,
          ),
        ]),
        SizedBox(height: 6),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          mainAxisSpacing: 5,
          crossAxisSpacing: 5,
          childAspectRatio: 1.25,
          padding: EdgeInsets.zero,
          children: [
            for (final d in ['Да', 'Мя', 'Лх', 'Пү', 'Ба', 'Бя', 'Ня'])
              Center(child: Text(d, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.muted))),
            for (var i = 0; i < offset; i++) SizedBox.shrink(),
            for (var d = 1; d <= days; d++) _cell(DateTime(_month.year, _month.month, d), stats, today),
          ],
        ),
      ]),
    );
  }

  Widget _cell(DateTime d, Stats stats, DateTime today) {
    final done = stats.hasOn(d);
    final isToday = sameDay(d, today);
    final future = d.isAfter(today);
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: done ? AppTheme.yellow : (future || isToday ? Colors.transparent : AppTheme.grayLight),
        borderRadius: BorderRadius.circular(11),
        border: isToday && !done ? Border.all(color: AppTheme.ink, width: 2) : null,
      ),
      child: Text(
        '${d.day}',
        style: TextStyle(
          fontSize: 13,
          fontWeight: done || isToday ? FontWeight.w700 : FontWeight.w500,
          color: future ? AppTheme.muted : (done ? AppTheme.onAccent : AppTheme.muted),
        ),
      ),
    );
  }
}

class _FlamePainter extends CustomPainter {
  _FlamePainter(this.lit);
  final bool lit;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 150, sy = size.height / 170;
    Offset p(double x, double y) => Offset(x * sx, y * sy);
    final outer = Path()
      ..moveTo(p(75, 6).dx, p(75, 6).dy)
      ..cubicTo(p(92, 36).dx, p(92, 36).dy, p(128, 58).dx, p(128, 58).dy, p(128, 106).dx, p(128, 106).dy)
      ..arcToPoint(p(22, 106), radius: Radius.elliptical(53 * sx, 53 * sy))
      ..cubicTo(p(22, 80).dx, p(22, 80).dy, p(36, 66).dx, p(36, 66).dy, p(46, 54).dx, p(46, 54).dy)
      ..cubicTo(p(48, 70).dx, p(48, 70).dy, p(56, 80).dx, p(56, 80).dy, p(66, 82).dx, p(66, 82).dy)
      ..cubicTo(p(60, 56).dx, p(60, 56).dy, p(64, 30).dx, p(64, 30).dy, p(75, 6).dx, p(75, 6).dy)
      ..close();
    final inner = Path()
      ..moveTo(p(75, 70).dx, p(75, 70).dy)
      ..cubicTo(p(86, 88).dx, p(86, 88).dy, p(102, 98).dx, p(102, 98).dy, p(102, 120).dx, p(102, 120).dy)
      ..arcToPoint(p(48, 120), radius: Radius.elliptical(27 * sx, 27 * sy))
      ..cubicTo(p(48, 104).dx, p(48, 104).dy, p(60, 96).dx, p(60, 96).dy, p(66, 86).dx, p(66, 86).dy)
      ..cubicTo(p(68, 96).dx, p(68, 96).dy, p(72, 100).dx, p(72, 100).dy, p(76, 100).dx, p(76, 100).dy)
      ..cubicTo(p(74, 90).dx, p(74, 90).dy, p(72, 80).dx, p(72, 80).dy, p(75, 70).dx, p(75, 70).dy)
      ..close();
    final rect = Offset.zero & size;
    canvas.drawPath(
      outer,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: lit ? [AppTheme.red, Color(0xFFFFB03A), AppTheme.yellow] : [AppTheme.muted, AppTheme.grayDark, AppTheme.grayLight],
        ).createShader(rect),
    );
    canvas.drawPath(
      inner,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: lit ? [AppTheme.yellow, AppTheme.yellowLight] : [AppTheme.grayLight, AppTheme.surface],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_FlamePainter old) => old.lit != lit;
}
