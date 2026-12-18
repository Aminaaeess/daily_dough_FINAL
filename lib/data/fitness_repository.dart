import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/fitness.dart';
import '../services/analytics.dart';
import '../utils/dates.dart';
import 'seed_data.dart';

/// Every read and write the fitness screens make.
///
///   workouts/{id}                       PUBLIC  — content (Console only)
///   challenges/{id}                     PUBLIC  — content (Console only)
///   challenges/{id}/members/{uid}       who joined (owner writes own doc)
///   posts/{id}, posts/{id}/comments     community feed
///   users/{uid}                         profile fields, favorites, following, goals
///   users/{uid}/sessions/{id}           finished workouts
///   users/{uid}/days/{yyyy-mm-dd}       water per day
///   users/{uid}/challenges/{id}         joined challenges
class FitnessRepository {
  FitnessRepository._();
  static final instance = FitnessRepository._();

  final _db = FirebaseFirestore.instance;

  // Live values the screens listen to (filled by [start] after sign-in).
  final sessionsVN = ValueNotifier<List<Session>>(const []);
  final profileVN = ValueNotifier<Map<String, dynamic>>(const {});
  final joinedVN = ValueNotifier<Map<String, DateTime>>(const {});
  final workoutsVN = ValueNotifier<List<Workout>>(SeedData.workouts);
  final challengesVN = ValueNotifier<List<Challenge>>(SeedData.challenges);
  final myWorkoutsVN = ValueNotifier<List<MyWorkout>>(const []);
  final weightsVN = ValueNotifier<List<WeightEntry>>(const []);
  final _subs = <StreamSubscription<dynamic>>[];

  void start() {
    stop();
    _subs.addAll([
      sessions().listen((v) => sessionsVN.value = v, onError: (Object _) {}),
      profile().listen((v) => profileVN.value = v, onError: (Object _) {}),
      joinedChallenges().listen((v) => joinedVN.value = v, onError: (Object _) {}),
      workouts().listen((v) => workoutsVN.value = v, onError: (Object _) {}),
      challenges().listen((v) => challengesVN.value = v, onError: (Object _) {}),
      myWorkouts().listen((v) => myWorkoutsVN.value = v, onError: (Object _) {}),
      weights().listen((v) => weightsVN.value = v, onError: (Object _) {}),
    ]);
  }

  void stop() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    sessionsVN.value = const [];
    profileVN.value = const {};
    joinedVN.value = const {};
    myWorkoutsVN.value = const [];
    weightsVN.value = const [];
  }

  /// Everything a screen may need to rebuild on.
  Listenable get all => Listenable.merge([sessionsVN, profileVN, joinedVN, workoutsVN, challengesVN, myWorkoutsVN, weightsVN]);

  int get monthlyGoal => (profileVN.value['monthlyGoal'] as num?)?.toInt() ?? 20;
  List<String> get favorites => List<String>.from(profileVN.value['favorites'] as List? ?? const []);
  List<String> get following => List<String>.from(profileVN.value['following'] as List? ?? const []);

  Workout? findWorkout(String id) {
    for (final w in workoutsVN.value) {
      if (w.id == id) return w;
    }
    if (id.startsWith('my_')) {
      for (final m in myWorkoutsVN.value) {
        if ('my_${m.id}' == id) return asWorkout(m);
      }
    }
    return null;
  }

  /// Looks up "workoutId/exerciseName" in the library.
  (Workout, Exercise)? findExercise(String ref) {
    final slash = ref.indexOf('/');
    if (slash < 0) return null;
    final w = findWorkout(ref.substring(0, slash));
    if (w == null) return null;
    for (final e in w.exercises) {
      if (e.name == ref.substring(slash + 1)) return (w, e);
    }
    return null;
  }

  /// A user-made workout as a normal [Workout] (id "my_<docId>").
  Workout asWorkout(MyWorkout m) {
    final found = [for (final r in m.refs) findExercise(r)].whereType<(Workout, Exercise)>().toList();
    final seconds = found.fold<int>(0, (a, x) => a + x.$2.seconds);
    final minutes = (seconds * 3 / 60).ceil().clamp(1, 600);
    final perMin = found.isEmpty ? 5.0 : found.fold<double>(0, (a, x) => a + x.$1.kcal / x.$1.minutes) / found.length;
    return Workout(
      id: 'my_${m.id}',
      title: m.title,
      category: m.category,
      level: 'Миний дасгал',
      minutes: minutes,
      kcal: (minutes * perMin).round(),
      imageUrl: found.isEmpty ? '' : found.first.$2.imageUrl,
      exercises: [for (final x in found) x.$2],
    );
  }

  /// Library exercises in a stable order: "workoutId/name".
  List<String> get allExerciseRefs => [
        for (final w in workoutsVN.value)
          for (final e in w.exercises) '${w.id}/${e.name}',
      ];

  // ---------- my workouts ----------

  Stream<List<MyWorkout>> myWorkouts() => _me
      .collection('myWorkouts')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => MyWorkout.fromMap(d.id, d.data())).toList());

  Future<void> saveMyWorkout({String? id, required String title, required String category, required List<String> refs}) {
    final data = {'title': title, 'category': category, 'refs': refs, 'createdAt': FieldValue.serverTimestamp()};
    final col = _me.collection('myWorkouts');
    if (id == null) Track.event('workout_built', {'exercises': refs.length});
    return id == null ? col.add(data) : col.doc(id).set(data);
  }

  Future<void> deleteMyWorkout(String id) => _me.collection('myWorkouts').doc(id).delete();

  // ---------- weekly plan: weekday (1..7) -> workout id ----------

  Map<int, String> get plan {
    final raw = profileVN.value['plan'];
    if (raw is! Map) return {};
    return {for (final e in raw.entries) int.tryParse('${e.key}') ?? 0: '${e.value}'}..remove(0);
  }

  Future<void> setPlanDay(int weekday, String? workoutId) => updateProfile({
        'plan': {'$weekday': workoutId ?? FieldValue.delete()},
      });

  // ---------- body ----------

  Stream<List<WeightEntry>> weights() => _me
      .collection('weights')
      .orderBy('date')
      .limitToLast(365)
      .snapshots()
      .map((s) => s.docs.map((d) => WeightEntry.fromMap(d.id, d.data())).toList());

  Future<void> addWeight(DateTime day, double kg) {
    Track.event('weight_logged');
    return _me.collection('weights').doc(dayKey(day)).set({
        'kg': kg,
        'date': Timestamp.fromDate(DateTime(day.year, day.month, day.day, 12)),
      });
  }

  Future<void> deleteWeight(String day) => _me.collection('weights').doc(day).delete();

  double? get heightCm => (profileVN.value['heightCm'] as num?)?.toDouble();
  double? get goalKg => (profileVN.value['goalKg'] as num?)?.toDouble();

  // ---------- manual log ----------

  Future<void> addManualSession({
    required String name,
    required String category,
    required int minutes,
    required int kcal,
    required DateTime date,
  }) {
    Track.event('manual_log', {'category': category, 'minutes': minutes});
    return _me.collection('sessions').add({
        'workoutId': 'manual',
        'title': name,
        'category': category,
        'minutes': minutes,
        'kcal': kcal,
        'date': sameDay(date, DateTime.now()) ? FieldValue.serverTimestamp() : Timestamp.fromDate(date),
      });
  }

  Future<void> deleteSession(String id) => _me.collection('sessions').doc(id).delete();

  // ---------- leaderboard (leaderboard/{uid}: this week's minutes) ----------

  Future<void> publishWeek(int minutes) => _db.collection('leaderboard').doc(uid).set({
        'name': displayName,
        'minutes': minutes,
        'week': dayKey(startOfWeek(DateTime.now())),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Future<List<LeaderRow>> leaderboard(List<String> uids) async {
    final week = dayKey(startOfWeek(DateTime.now()));
    final rows = <LeaderRow>[];
    for (var i = 0; i < uids.length; i += 10) {
      final chunk = uids.sublist(i, (i + 10).clamp(0, uids.length));
      try {
        final s = await _db.collection('leaderboard').where(FieldPath.documentId, whereIn: chunk).get();
        for (final d in s.docs) {
          final m = d.data();
          rows.add(LeaderRow(uid: d.id, name: m['name'] as String? ?? 'Хэрэглэгч', minutes: m['week'] == week ? (m['minutes'] as num?)?.toInt() ?? 0 : 0));
        }
      } catch (_) {}
    }
    return rows;
  }

  User get user => FirebaseAuth.instance.currentUser!;
  String get uid => user.uid;
  DocumentReference<Map<String, dynamic>> get _me => _db.collection('users').doc(uid);

  String get displayName {
    final saved = (profileVN.value['name'] as String?)?.trim() ?? '';
    if (saved.isNotEmpty) return saved;
    final n = user.displayName?.trim() ?? '';
    if (n.isNotEmpty) return n;
    final e = user.email ?? '';
    return e.contains('@') ? e.split('@').first : 'Хэрэглэгч';
  }

  // ---------- content ----------

  Stream<List<Workout>> workouts() async* {
    yield SeedData.workouts;
    try {
      await for (final s in _db.collection('workouts').snapshots()) {
        if (s.docs.isEmpty) {
          yield SeedData.workouts;
        } else {
          yield s.docs.map((d) => Workout.fromMap(d.id, d.data())).toList()..sort((a, b) => a.order.compareTo(b.order));
        }
      }
    } catch (_) {
      // Offline or rules not deployed yet: keep the built-in list.
    }
  }

  Future<Workout?> workoutById(String id) async {
    try {
      final d = await _db.collection('workouts').doc(id).get();
      if (d.exists) return Workout.fromMap(d.id, d.data()!);
    } catch (_) {}
    for (final w in SeedData.workouts) {
      if (w.id == id) return w;
    }
    return null;
  }

  Stream<List<Challenge>> challenges() async* {
    yield SeedData.challenges;
    try {
      await for (final s in _db.collection('challenges').snapshots()) {
        if (s.docs.isEmpty) {
          yield SeedData.challenges;
        } else {
          yield s.docs.map((d) => Challenge.fromMap(d.id, d.data())).toList()..sort((a, b) => a.order.compareTo(b.order));
        }
      }
    } catch (_) {}
  }

  // ---------- me ----------

  Stream<Map<String, dynamic>> profile() => _me.snapshots().map((d) => d.data() ?? <String, dynamic>{});

  Future<void> updateProfile(Map<String, dynamic> data) => _me.set(data, SetOptions(merge: true));

  /// Saves this device's push token so Console can send to it.
  Future<void> saveFcmToken(String token) => _me.set({
        'fcmTokens': FieldValue.arrayUnion([token]),
      }, SetOptions(merge: true));

  /// True until the user has answered the first-run questions.
  Future<bool> needsOnboarding() async {
    final d = await _me.get();
    return d.data()?['onboarded'] != true;
  }

  Future<void> setName(String name) async {
    await updateProfile({'name': name});
    await user.updateDisplayName(name);
    await user.reload();
  }

  Future<void> toggleFavorite(String key, bool on) =>
      updateProfile({'favorites': on ? FieldValue.arrayUnion([key]) : FieldValue.arrayRemove([key])});

  Future<void> setFollowing(String otherUid, bool follow) =>
      updateProfile({'following': follow ? FieldValue.arrayUnion([otherUid]) : FieldValue.arrayRemove([otherUid])});

  Stream<List<Session>> sessions() => _me
      .collection('sessions')
      .orderBy('date', descending: true)
      .limit(500)
      .snapshots()
      .map((s) => s.docs.map((d) => Session.fromMap(d.id, d.data())).toList());

  Future<void> addSession(Workout w, {required int minutes, required int kcal}) {
    Track.event('workout_complete', {'workout': w.id, 'category': w.category, 'minutes': minutes});
    return _me.collection('sessions').add({
      'workoutId': w.id,
      'title': w.title,
      'category': w.category,
      'minutes': minutes,
      'kcal': kcal,
      'date': FieldValue.serverTimestamp(),
    });
  }

  static int _ml(Map<String, dynamic>? m) =>
      (m?['waterMl'] as num?)?.toInt() ?? (((m?['water'] as num?)?.toInt() ?? 0) * 250);

  /// Water drunk on [day], in ml.
  Stream<int> waterMl(DateTime day) => _me.collection('days').doc(dayKey(day)).snapshots().map((d) => _ml(d.data()));

  /// dayKey -> ml for every day from [from] to [to].
  Stream<Map<String, int>> waterHistory(DateTime from, DateTime to) => _me
      .collection('days')
      .where(FieldPath.documentId, isGreaterThanOrEqualTo: dayKey(from))
      .where(FieldPath.documentId, isLessThanOrEqualTo: dayKey(to))
      .snapshots()
      .map((s) => {for (final d in s.docs) d.id: _ml(d.data())});

  /// Adds (or with a negative [ml], removes) water, never going below 0.
  Future<void> addWaterMl(DateTime day, int ml, {required int current}) {
    final next = (current + ml).clamp(0, 10000);
    if (ml > 0) Track.event('water_add', {'ml': ml});
    return _me.collection('days').doc(dayKey(day)).set({'waterMl': next}, SetOptions(merge: true));
  }

  // ---------- challenges ----------

  /// challengeId -> joinedAt
  Stream<Map<String, DateTime>> joinedChallenges() => _me.collection('challenges').snapshots().map((s) => {
        for (final d in s.docs) d.id: (d.data()['joinedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      });

  Future<void> joinChallenge(Challenge c) async {
    final batch = _db.batch()
      ..set(_me.collection('challenges').doc(c.id), {'title': c.title, 'joinedAt': FieldValue.serverTimestamp()})
      ..set(_db.collection('challenges').doc(c.id).collection('members').doc(uid), {'joinedAt': FieldValue.serverTimestamp()});
    await batch.commit();
    _memberCache.remove(c.id);
    Track.event('challenge_join', {'challenge': c.id});
  }

  Future<void> leaveChallenge(Challenge c) async {
    final batch = _db.batch()
      ..delete(_me.collection('challenges').doc(c.id))
      ..delete(_db.collection('challenges').doc(c.id).collection('members').doc(uid));
    await batch.commit();
    _memberCache.remove(c.id);
  }

  final _memberCache = <String, Future<int>>{};
  final _commentCache = <String, Future<int>>{};

  Future<int> memberCount(Challenge c) => _memberCache.putIfAbsent(c.id, () => _countMembers(c));

  Future<int> _countMembers(Challenge c) async {
    try {
      final agg = await _db.collection('challenges').doc(c.id).collection('members').count().get();
      return c.baseMembers + (agg.count ?? 0);
    } catch (_) {
      return c.baseMembers;
    }
  }

  // ---------- community ----------

  Stream<List<Post>> posts() => _db
      .collection('posts')
      .orderBy('createdAt', descending: true)
      .limit(50)
      .snapshots()
      .map((s) => s.docs.map((d) => Post.fromMap(d.id, d.data())).toList());

  Future<void> addPost(String text, {required int streak, String imageUrl = '', String photoId = '', Map<String, int>? card}) {
    Track.event('post_create', {'photo': photoId.isNotEmpty ? 1 : 0});
    final authorPhoto = profileVN.value['photoId'] as String? ?? '';
    return _db.collection('posts').add({
      'uid': uid,
      'author': displayName,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
      'likes': <String>[],
      'streak': streak,
      if (imageUrl.isNotEmpty) 'imageUrl': imageUrl,
      if (photoId.isNotEmpty) 'photoId': photoId,
      if (authorPhoto.isNotEmpty) 'authorPhoto': authorPhoto,
      if (card != null) 'card': card,
    });
  }

  Future<void> deletePost(Post p) => _db.collection('posts').doc(p.id).delete();

  Future<void> toggleLike(Post p) => _db.collection('posts').doc(p.id).update({
        'likes': p.likes.contains(uid) ? FieldValue.arrayRemove([uid]) : FieldValue.arrayUnion([uid]),
      });

  Stream<List<Comment>> comments(String postId) => _db
      .collection('posts')
      .doc(postId)
      .collection('comments')
      .orderBy('createdAt')
      .snapshots()
      .map((s) => s.docs.map((d) => Comment.fromMap(d.id, d.data())).toList());

  Future<int> commentCount(String postId) => _commentCache.putIfAbsent(postId, () => _countComments(postId));

  Future<int> _countComments(String postId) async {
    try {
      final agg = await _db.collection('posts').doc(postId).collection('comments').count().get();
      return agg.count ?? 0;
    } catch (_) {
      return 0;
    }
  }

  Future<void> addComment(String postId, String text) async {
    await _db.collection('posts').doc(postId).collection('comments').add({
      'uid': uid,
      'author': displayName,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });
    _commentCache.remove(postId);
  }
}
