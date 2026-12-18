import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Small device-only settings (kept in SharedPreferences).
class Settings {
  Settings._();
  static final sound = ValueNotifier<bool>(true);
  static final dailyGoalMinutes = ValueNotifier<int>(30);
  static final kcalGoal = ValueNotifier<int>(500);
  static final waterGoalMl = ValueNotifier<int>(2000);
  static final waterReminder = ValueNotifier<bool>(true);

  /// null = follow the phone, true = dark, false = light (default).
  static final darkMode = ValueNotifier<bool?>(false);

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    sound.value = p.getBool('sound') ?? true;
    dailyGoalMinutes.value = p.getInt('dailyGoalMinutes') ?? 30;
    kcalGoal.value = p.getInt('kcalGoal') ?? 500;
    waterGoalMl.value = p.getInt('waterGoalMl') ?? 2000;
    waterReminder.value = p.getBool('waterReminder') ?? true;
    darkMode.value = switch (p.getString('themeMode')) { 'system' => null, 'dark' => true, _ => false };
  }

  static Future<void> setSound(bool on) async {
    sound.value = on;
    final p = await SharedPreferences.getInstance();
    await p.setBool('sound', on);
  }

  static Future<void> setKcalGoal(int v) async {
    kcalGoal.value = v;
    final p = await SharedPreferences.getInstance();
    await p.setInt('kcalGoal', v);
  }

  static Future<void> setWaterGoal(int ml) async {
    waterGoalMl.value = ml;
    final p = await SharedPreferences.getInstance();
    await p.setInt('waterGoalMl', ml);
  }

  static Future<void> setWaterReminder(bool on) async {
    waterReminder.value = on;
    final p = await SharedPreferences.getInstance();
    await p.setBool('waterReminder', on);
  }

  static Future<void> setDarkMode(bool? on) async {
    darkMode.value = on;
    final p = await SharedPreferences.getInstance();
    await p.setString('themeMode', on == null ? 'system' : (on ? 'dark' : 'light'));
  }

  static Future<void> setDailyGoal(int minutes) async {
    dailyGoalMinutes.value = minutes;
    final p = await SharedPreferences.getInstance();
    await p.setInt('dailyGoalMinutes', minutes);
  }
}
