import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/fitness_repository.dart';
import '../services/analytics.dart';
import '../theme/app_theme.dart';
import '../utils/settings.dart';
import '../widgets/glass.dart';

String _yt(String id) => 'https://img.youtube.com/vi/$id/hqdefault.jpg';

const _goals = [
  ('lose', 'Жин хасах', 'Илчлэг шатааж, хөнгөн болох', 'U1bG8Ai8uO8'),
  ('muscle', 'Булчин нэмэх', 'Хүч, тэсвэрээ сайжруулах', 'WDIpL0pjun0'),
  ('healthy', 'Эрүүл байх', 'Өдөр бүр идэвхтэй байх', 'gOlXrhOXq6E'),
  ('flex', 'Уян хатан болох', 'Сунгалт, иога, тэнцвэр', 'UkUIBDHolKk'),
];

const _activity = [
  ('low', 'Бага', 'Ихэнхдээ сууж ажилладаг', Icons.weekend_outlined, 15),
  ('mid', 'Дунд', '7 хоногт 2–3 удаа хөдөлдөг', Icons.directions_walk_rounded, 30),
  ('high', 'Их', 'Бараг өдөр бүр дасгал хийдэг', Icons.directions_run_rounded, 45),
];

/// First-run questions: goal, gender, age, height, weight, activity.
/// Saves them to the profile and sets the daily goals from the answers.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, this.editing = false});
  final bool editing;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final repo = FitnessRepository.instance;
  final _pages = PageController();
  int _step = 0;
  bool _saving = false;

  late String _goal = repo.profileVN.value['goal'] as String? ?? 'healthy';
  late String _gender = repo.profileVN.value['gender'] as String? ?? '';
  late int _age = (repo.profileVN.value['age'] as num?)?.toInt() ?? 25;
  late int _height = (repo.heightCm ?? 165).round();
  late double _weight = repo.weightsVN.value.lastOrNull?.kg ?? 65;
  late double _target = repo.goalKg ?? 60;
  late String _act = repo.profileVN.value['activity'] as String? ?? 'mid';

  static const _count = 7;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  bool get _hasTarget => _goal == 'lose' || _goal == 'muscle';

  double get _bmi => _weight / math.pow(_height / 100, 2);
  int get _water => ((_weight * 35) / 250).round() * 250;
  int get _minutes => _activity.firstWhere((a) => a.$1 == _act).$5;
  int get _kcal {
    final base = switch (_goal) { 'lose' => 400, 'muscle' => 300, 'flex' => 200, _ => 300 };
    final f = switch (_act) { 'low' => .8, 'high' => 1.25, _ => 1.0 };
    return ((base * f) / 50).round() * 50;
  }

  void _next() {
    if (_step == 1 && _gender.isEmpty) {
      toast(context, 'Нэгийг нь сонгоорой');
      return;
    }
    if (_step < _count - 1) {
      _pages.nextPage(duration: Duration(milliseconds: 320), curve: Curves.easeOutCubic);
    } else {
      _finish();
    }
  }

  void _back() {
    if (_step == 0) {
      if (widget.editing) Navigator.pop(context);
      return;
    }
    _pages.previousPage(duration: Duration(milliseconds: 320), curve: Curves.easeOutCubic);
  }

  Future<void> _finish() async {
    setState(() => _saving = true);
    try {
      await repo.updateProfile({
        'goal': _goal,
        'gender': _gender,
        'age': _age,
        'heightCm': _height,
        if (_hasTarget) 'goalKg': double.parse(_target.toStringAsFixed(1)),
        'activity': _act,
        'onboarded': true,
      });
      await repo.addWeight(DateTime.now(), double.parse(_weight.toStringAsFixed(1)));
      await Settings.setWaterGoal(_water.clamp(1000, 4000).toInt());
      await Settings.setDailyGoal(_minutes);
      await Settings.setKcalGoal(_kcal);
      Track.event('onboarding_complete', {'goal': _goal, 'activity': _act});
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        toast(context, 'Хадгалж чадсангүй. firestore.rules-ээ deploy хийсэн эсэхээ шалгана уу.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return PopScope(
      canPop: widget.editing,
      child: Scaffold(
        body: AppBackground(
          child: Column(children: [
            SizedBox(height: top + 12),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Row(children: [
                Opacity(
                  opacity: _step == 0 && !widget.editing ? 0 : 1,
                  child: GlassIconButton(icon: Icons.arrow_back_rounded, label: 'Буцах', size: 46, onTap: _back),
                ),
                SizedBox(width: 14),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: (_step + 1) / _count),
                      duration: Duration(milliseconds: 300),
                      builder: (_, v, _) => LinearProgressIndicator(value: v, minHeight: 8, backgroundColor: AppTheme.grayLight, color: AppTheme.yellow),
                    ),
                  ),
                ),
                SizedBox(width: 14),
                Text('${_step + 1}/$_count', style: Txt.sub.copyWith(fontWeight: FontWeight.w700)),
              ]),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                physics: NeverScrollableScrollPhysics(),
                onPageChanged: (i) => setState(() => _step = i),
                children: [
                  _goalStep(),
                  _genderStep(),
                  _numberStep('Хэдэн настай вэ?', 'Илчлэгийн тооцоонд хэрэгтэй', '$_age', 'нас', _age.toDouble(), 12, 90, 78, (v) => _age = v.round()),
                  _numberStep('Өндөр тань?', 'BMI тооцоход хэрэгтэй', '$_height', 'см', _height.toDouble(), 120, 220, 100, (v) => _height = v.round()),
                  _weightStep(),
                  _activityStep(),
                  _summaryStep(),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(24, 0, 24, bottom + 16),
              child: _saving
                  ? Center(child: CircularProgressIndicator(color: AppTheme.ink))
                  : PillButton(label: _step == _count - 1 ? 'Эхлэх' : 'Үргэлжлүүлэх', dark: false, onTap: _next),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _title(String t, String sub) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t, style: Txt.h1),
        SizedBox(height: 6),
        Text(sub, style: Txt.sub.copyWith(fontSize: 15)),
        SizedBox(height: 24),
      ]);

  Widget _goalStep() => ListView(
        padding: EdgeInsets.fromLTRB(24, 26, 24, 16),
        children: [
          _title('Таны зорилго юу вэ?', 'Тохирох дасгал, зорилгыг санал болгоно'),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: .82,
            children: [
              for (final g in _goals)
                GestureDetector(
                  onTap: () => setState(() => _goal = g.$1),
                  child: AnimatedContainer(
                    duration: Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: _goal == g.$1 ? AppTheme.yellow : Colors.transparent, width: 3),
                      boxShadow: _goal == g.$1 ? [BoxShadow(color: AppTheme.yellow.withValues(alpha: AppTheme.glow), blurRadius: 18)] : null,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(fit: StackFit.expand, children: [
                      MediaBox(url: _yt(g.$4), label: ''),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Colors.black.withValues(alpha: .75)],
                            stops: [.3, 1],
                          ),
                        ),
                      ),
                      if (_goal == g.$1)
                        Positioned(
                          top: 10,
                          right: 10,
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(color: AppTheme.yellow, shape: BoxShape.circle),
                            child: Icon(Icons.check_rounded, size: 18, color: AppTheme.onAccent),
                          ),
                        ),
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 12,
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(g.$2, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white)),
                          Text(g.$3, maxLines: 2, style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: .85))),
                        ]),
                      ),
                    ]),
                  ),
                ),
            ],
          ),
        ],
      );

  Widget _genderStep() => ListView(
        padding: EdgeInsets.fromLTRB(24, 26, 24, 16),
        children: [
          _title('Та хэн бэ?', 'Илчлэгийн тооцоог нарийвчлахад тусална'),
          for (final (id, label, icon) in [
            ('female', 'Эмэгтэй', Icons.female_rounded),
            ('male', 'Эрэгтэй', Icons.male_rounded),
            ('none', 'Хэлэхгүй', Icons.remove_circle_outline_rounded),
          ])
            Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: _choice(icon, label, null, _gender == id, () => setState(() => _gender = id)),
            ),
        ],
      );

  Widget _choice(IconData icon, String label, String? sub, bool on, VoidCallback onTap) => Glass(
        radius: 24,
        padding: EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        tint: on ? AppTheme.yellow : null,
        onTap: onTap,
        child: Row(children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: on ? AppTheme.onAccent : AppTheme.grayLight, shape: BoxShape.circle),
            child: Icon(icon, color: on ? AppTheme.yellow : AppTheme.ink),
          ),
          SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: on ? AppTheme.onAccent : AppTheme.ink)),
              if (sub != null) Text(sub, style: TextStyle(fontSize: 13, color: on ? AppTheme.onAccent.withValues(alpha: .75) : AppTheme.muted)),
            ]),
          ),
          if (on) Icon(Icons.check_circle_rounded, color: AppTheme.onAccent),
        ]),
      );

  Widget _numberStep(String title, String sub, String value, String unit, double v, double min, double max, int divisions, void Function(double) set) {
    return ListView(
      padding: EdgeInsets.fromLTRB(24, 26, 24, 16),
      children: [
        _title(title, sub),
        SizedBox(height: 30),
        _bigValue(value, unit),
        SizedBox(height: 30),
        _slider(v, min, max, divisions, set),
      ],
    );
  }

  Widget _bigValue(String value, String unit) => Center(
        child: Text.rich(TextSpan(children: [
          TextSpan(text: value, style: TextStyle(fontSize: 84, fontWeight: FontWeight.w700, letterSpacing: -3, color: AppTheme.ink, height: 1)),
          TextSpan(text: ' $unit', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: AppTheme.muted)),
        ])),
      );

  Widget _slider(double v, double min, double max, int divisions, void Function(double) set) => Row(children: [
        IconButton.filledTonal(onPressed: () => setState(() => set(math.max(min, v - (max - min) / divisions))), icon: Icon(Icons.remove_rounded)),
        Expanded(
          child: Slider(
            value: v.clamp(min, max).toDouble(),
            min: min,
            max: max,
            divisions: divisions,
            activeColor: AppTheme.yellow,
            thumbColor: AppTheme.ink,
            onChanged: (x) => setState(() => set(x)),
          ),
        ),
        IconButton.filledTonal(onPressed: () => setState(() => set(math.min(max, v + (max - min) / divisions))), icon: Icon(Icons.add_rounded)),
      ]);

  Widget _weightStep() => ListView(
        padding: EdgeInsets.fromLTRB(24, 26, 24, 16),
        children: [
          _title('Жин тань?', 'Ахицаа хянахад хэрэгтэй'),
          SizedBox(height: 10),
          _bigValue(_weight.toStringAsFixed(1), 'кг'),
          SizedBox(height: 16),
          _slider(_weight, 30, 200, 340, (x) => _weight = (x * 2).round() / 2),
          if (_hasTarget) ...[
            SizedBox(height: 26),
            Glass(
              radius: 24,
              padding: EdgeInsets.fromLTRB(18, 16, 18, 8),
              child: Column(children: [
                Row(children: [
                  Expanded(child: Text('Зорилтот жин', style: Txt.item)),
                  Text('${_target.toStringAsFixed(1)} кг', style: Txt.num.copyWith(fontSize: 22)),
                ]),
                _slider(_target, 30, 200, 340, (x) => _target = (x * 2).round() / 2),
              ]),
            ),
          ],
        ],
      );

  Widget _activityStep() => ListView(
        padding: EdgeInsets.fromLTRB(24, 26, 24, 16),
        children: [
          _title('Хэр идэвхтэй вэ?', 'Өдрийн дасгалын зорилгыг үүнээс тооцно'),
          for (final a in _activity)
            Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: _choice(a.$4, '${a.$2} · өдөрт ${a.$5} мин', a.$3, _act == a.$1, () => setState(() => _act = a.$1)),
            ),
        ],
      );

  Widget _summaryStep() {
    final bmi = _bmi;
    final label = bmi < 18.5 ? 'Тураал' : bmi < 25 ? 'Хэвийн' : bmi < 30 ? 'Илүүдэл жин' : 'Таргалалт';
    final goal = _goals.firstWhere((g) => g.$1 == _goal);
    Widget tile(IconData icon, String value, String unit, String sub, Color bg, Color fg) => Glass(
          radius: 22,
          padding: EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 36, height: 36, decoration: BoxDecoration(color: bg, shape: BoxShape.circle), child: Icon(icon, size: 19, color: fg)),
            SizedBox(height: 10),
            Text.rich(TextSpan(children: [
              TextSpan(text: value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppTheme.ink)),
              TextSpan(text: ' $unit', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.ink)),
            ])),
            Text(sub, style: Txt.sub),
          ]),
        );
    return ListView(
      padding: EdgeInsets.fromLTRB(24, 26, 24, 16),
      children: [
        _title('Таны төлөвлөгөө бэлэн!', 'Эдгээрийг дараа нь Профайлаас өөрчилж болно'),
        Container(
          height: 150,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(26)),
          clipBehavior: Clip.antiAlias,
          child: Stack(fit: StackFit.expand, children: [
            MediaBox(url: _yt(goal.$4), label: ''),
            DecoratedBox(decoration: BoxDecoration(color: Colors.black.withValues(alpha: .45))),
            Padding(
              padding: EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.end, children: [
                Tag('Зорилго'),
                SizedBox(height: 6),
                Text(goal.$2, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Colors.white)),
                if (_hasTarget) Text('${_weight.toStringAsFixed(1)} → ${_target.toStringAsFixed(1)} кг', style: TextStyle(fontSize: 14, color: Colors.white)),
              ]),
            ),
          ]),
        ),
        SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.25,
          children: [
            tile(Icons.monitor_weight_outlined, bmi.toStringAsFixed(1), 'BMI', label, AppTheme.yellowLight, AppTheme.ink),
            tile(Icons.water_drop_outlined, (_water / 1000).toStringAsFixed(2).replaceAll(RegExp(r'0$'), ''), 'л', 'өдөрт ус', AppTheme.yellowLight, AppTheme.ink),
            tile(Icons.timer_outlined, '$_minutes', 'мин', 'өдөрт дасгал', AppTheme.yellow, AppTheme.onAccent),
            tile(Icons.local_fire_department_rounded, '$_kcal', 'ккал', 'өдөрт шатаах', AppTheme.pinkLight, AppTheme.red),
          ],
        ),
      ],
    );
  }
}
