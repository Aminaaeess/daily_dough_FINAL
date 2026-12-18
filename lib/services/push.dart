import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../data/fitness_repository.dart';
import '../utils/settings.dart';

/// Web push needs a key: Firebase Console → Project settings → Cloud Messaging
/// → Web configuration → Generate key pair. Paste the long key here.
const String webVapidKey = '';

/// Firebase Cloud Messaging (push notifications).
///
/// Reminders are sent from Firebase Console → Messaging (free):
///   topic "water"   → water reminders (phone users who left the reminder on)
///   topic "all"     → everyone on a phone
/// On the web, topics are not supported; send to the device token instead.
class Push {
  Push._();
  static StreamSubscription<RemoteMessage>? _sub;

  /// Shows a message that arrives while the app is open.
  static void Function(String title, String body)? onForeground;

  static Future<void> init() async {
    try {
      final m = FirebaseMessaging.instance;
      final s = await m.requestPermission();
      if (s.authorizationStatus == AuthorizationStatus.denied) return;
      if (!kIsWeb || webVapidKey.isNotEmpty) {
        final token = await m.getToken(vapidKey: kIsWeb ? webVapidKey : null);
        if (token != null) await FitnessRepository.instance.saveFcmToken(token);
      }
      await setWaterTopic(Settings.waterReminder.value);
      _sub ??= FirebaseMessaging.onMessage.listen((msg) {
        final n = msg.notification;
        if (n != null) onForeground?.call(n.title ?? 'Daily Dough', n.body ?? '');
      });
    } catch (e) {
      debugPrint('Push off: $e');
    }
  }

  /// Water reminder switch → joins or leaves the "water" topic (phones only).
  static Future<void> setWaterTopic(bool on) async {
    if (kIsWeb) return;
    try {
      final m = FirebaseMessaging.instance;
      await m.subscribeToTopic('all');
      on ? await m.subscribeToTopic('water') : await m.unsubscribeFromTopic('water');
    } catch (e) {
      debugPrint('Topic: $e');
    }
  }
}
