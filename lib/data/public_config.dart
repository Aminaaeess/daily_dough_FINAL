import 'package:cloud_firestore/cloud_firestore.dart';

// ============================================================
// PUBLIC DATA: public/app_config
// Everyone can READ, nobody can WRITE from the app.
// Edit it only from the Firebase Console (or Admin SDK on a server).
// ============================================================

class PublicConfig {
  final String tipTitle;
  final String tipMessage;
  final String latestVersion;

  const PublicConfig({
    required this.tipTitle,
    required this.tipMessage,
    required this.latestVersion,
  });

  static const fallback = PublicConfig(
    tipTitle: 'Keep it simple',
    tipMessage:
        'Daily Dough is made for the little things that keep your day moving.',
    latestVersion: '1.0',
  );

  factory PublicConfig.fromMap(Map<String, dynamic>? data) {
    if (data == null) return fallback;
    return PublicConfig(
      tipTitle: data['tipTitle'] ?? fallback.tipTitle,
      tipMessage: data['tipMessage'] ?? fallback.tipMessage,
      latestVersion: data['latestVersion'] ?? fallback.latestVersion,
    );
  }

  static Stream<PublicConfig> watch() {
    return FirebaseFirestore.instance
        .collection('public')
        .doc('app_config')
        .snapshots()
        .map((doc) => PublicConfig.fromMap(doc.data()))
        .handleError((_) {});
  }
}
