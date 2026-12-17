import 'package:flutter/material.dart';

import '../data/fitness_repository.dart';
import '../models/fitness.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import 'glass.dart';

/// Bottom sheet: log a workout done without the app (walk, run, bike…).
Future<void> showManualLog(BuildContext context) async {
  var activity = 0;
  var minutes = 30;
  var daysAgo = 0;
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => StatefulBuilder(
      builder: (sheet, setLocal) {
        final (name, _, _, perMin) = manualActivities[activity];
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, 20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Text('Дасгал гараар нэмэх', style: Txt.h2)),
              SizedBox(height: 16),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (var i = 0; i < manualActivities.length; i++)
                  ChoicePill(label: manualActivities[i].$1, selected: i == activity, onTap: () => setLocal(() => activity = i)),
              ]),
              SizedBox(height: 18),
              Row(children: [
                Icon(manualActivities[activity].$3, color: AppTheme.ink),
                SizedBox(width: 10),
                Text('$minutes мин', style: Txt.num),
                Spacer(),
                Text('≈ ${minutes * perMin} ккал', style: Txt.sub.copyWith(fontSize: 14)),
              ]),
              Slider(
                value: minutes.toDouble(),
                min: 5,
                max: 180,
                divisions: 35,
                activeColor: AppTheme.ink,
                onChanged: (v) => setLocal(() => minutes = v.round()),
              ),
              Text('Хэзээ', style: Txt.sub),
              SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (var d = 0; d <= 6; d++)
                  ChoicePill(
                    label: d == 0 ? 'Өнөөдөр' : d == 1 ? 'Өчигдөр' : weekdayShort(DateTime.now().subtract(Duration(days: d))),
                    selected: d == daysAgo,
                    onTap: () => setLocal(() => daysAgo = d),
                  ),
              ]),
              SizedBox(height: 20),
              PillButton(label: '$name нэмэх', dark: false, height: 56, onTap: () => Navigator.pop(sheet, true)),
            ]),
          ),
        );
      },
    ),
  );
  if (saved != true) return;
  final (name, category, _, perMin) = manualActivities[activity];
  final now = DateTime.now();
  final date = daysAgo == 0 ? now : DateTime(now.year, now.month, now.day - daysAgo, 18);
  try {
    await FitnessRepository.instance.addManualSession(name: name, category: category, minutes: minutes, kcal: minutes * perMin, date: date);
    if (context.mounted) toast(context, '$name · $minutes мин нэмэгдлээ');
  } catch (_) {
    if (context.mounted) toast(context, 'Хадгалж чадсангүй. firestore.rules-ээ deploy хийсэн эсэхээ шалгана уу.');
  }
}
