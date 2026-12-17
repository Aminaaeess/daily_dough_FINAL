import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

/// Firebase Analytics events. Every call is safe: if Analytics is not
/// turned on for the project, nothing breaks.
class Track {
  Track._();

  static FirebaseAnalytics? get _a {
    try {
      return FirebaseAnalytics.instance;
    } catch (_) {
      return null;
    }
  }

  static Future<void> _run(Future<void> Function(FirebaseAnalytics a) f) async {
    final a = _a;
    if (a == null) return;
    try {
      await f(a);
    } catch (e) {
      debugPrint('Analytics: $e');
    }
  }

  static Future<void> user(String uid) => _run((a) => a.setUserId(id: uid));
  static Future<void> screen(String name) => _run((a) => a.logScreenView(screenName: name));
  static Future<void> event(String name, [Map<String, Object>? params]) => _run((a) => a.logEvent(name: name, parameters: params));
}
