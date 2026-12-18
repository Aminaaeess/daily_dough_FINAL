import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' show IconData, Icons;

/// One move inside a workout (e.g. "Кобра", 30 seconds).
class Exercise {
  const Exercise({
    required this.name,
    required this.detail,
    this.seconds = 30,
    this.focus = '',
    this.steps = const [],
    this.warning = 'Өвдвөл шууд зогсоогоорой.',
    this.imageUrl = '',
    this.youtubeId = '',
    this.videoUrl = '',
  });

  final String name;
  final String detail;
  final int seconds;
  final String focus;
  final List<String> steps;
  final String warning;
  final String imageUrl;
  final String youtubeId;
  final String videoUrl;

  factory Exercise.fromMap(Map<String, dynamic> m) => Exercise(
        name: m['name'] as String? ?? '',
        detail: m['detail'] as String? ?? '',
        seconds: (m['seconds'] as num?)?.toInt() ?? 30,
        focus: m['focus'] as String? ?? '',
        steps: List<String>.from(m['steps'] as List? ?? const []),
        warning: m['warning'] as String? ?? 'Өвдвөл шууд зогсоогоорой.',
        imageUrl: m['imageUrl'] as String? ?? '',
        youtubeId: m['youtubeId'] as String? ?? '',
        videoUrl: m['videoUrl'] as String? ?? '',
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'detail': detail,
        'seconds': seconds,
        'focus': focus,
        'steps': steps,
        'warning': warning,
        'imageUrl': imageUrl,
        'youtubeId': youtubeId,
        'videoUrl': videoUrl,
      };
}

class Workout {
  const Workout({
    required this.id,
    required this.title,
    required this.category,
    required this.level,
    required this.minutes,
    required this.kcal,
    this.order = 0,
    this.imageUrl = '',
    this.youtubeId = '',
    this.videoUrl = '',
    this.exercises = const [],
  });

  final String id;
  final String title;
  final String category;
  final String level;
  final int minutes;
  final int kcal;
  final int order;
  final String imageUrl;
  final String youtubeId;
  final String videoUrl;
  final List<Exercise> exercises;

  factory Workout.fromMap(String id, Map<String, dynamic> m) => Workout(
        id: id,
        title: m['title'] as String? ?? '',
        category: m['category'] as String? ?? 'Сунгалт',
        level: m['level'] as String? ?? 'Анхан шат',
        minutes: (m['minutes'] as num?)?.toInt() ?? 10,
        kcal: (m['kcal'] as num?)?.toInt() ?? 50,
        order: (m['order'] as num?)?.toInt() ?? 0,
        imageUrl: m['imageUrl'] as String? ?? '',
        youtubeId: m['youtubeId'] as String? ?? '',
        videoUrl: m['videoUrl'] as String? ?? '',
        exercises: [
          for (final e in (m['exercises'] as List? ?? const [])) Exercise.fromMap(Map<String, dynamic>.from(e as Map)),
        ],
      );

  Map<String, dynamic> toMap() => {
        'title': title,
        'category': category,
        'level': level,
        'minutes': minutes,
        'kcal': kcal,
        'order': order,
        'imageUrl': imageUrl,
        'youtubeId': youtubeId,
        'videoUrl': videoUrl,
        'exercises': [for (final e in exercises) e.toMap()],
      };
}

class ChallengeItem {
  const ChallengeItem({required this.title, required this.minutes, required this.workoutId, this.imageUrl = ''});
  final String title;
  final int minutes;
  final String workoutId;
  final String imageUrl;

  factory ChallengeItem.fromMap(Map<String, dynamic> m) => ChallengeItem(
        title: m['title'] as String? ?? '',
        minutes: (m['minutes'] as num?)?.toInt() ?? 10,
        workoutId: m['workoutId'] as String? ?? '',
        imageUrl: m['imageUrl'] as String? ?? '',
      );

  Map<String, dynamic> toMap() => {'title': title, 'minutes': minutes, 'workoutId': workoutId, 'imageUrl': imageUrl};
}

class Challenge {
  const Challenge({
    required this.id,
    required this.title,
    required this.days,
    required this.minutesPerDay,
    required this.color,
    this.baseMembers = 0,
    this.order = 0,
    this.imageUrl = '',
    this.items = const [],
  });

  final String id;
  final String title;
  final int days;
  final int minutesPerDay;
  final int color;
  final int baseMembers;
  final int order;
  final String imageUrl;
  final List<ChallengeItem> items;

  factory Challenge.fromMap(String id, Map<String, dynamic> m) => Challenge(
        id: id,
        title: m['title'] as String? ?? '',
        days: (m['days'] as num?)?.toInt() ?? 30,
        minutesPerDay: (m['minutesPerDay'] as num?)?.toInt() ?? 20,
        color: (m['color'] as num?)?.toInt() ?? 0xFFFFD84D,
        baseMembers: (m['baseMembers'] as num?)?.toInt() ?? 0,
        order: (m['order'] as num?)?.toInt() ?? 0,
        imageUrl: m['imageUrl'] as String? ?? '',
        items: [
          for (final e in (m['items'] as List? ?? const [])) ChallengeItem.fromMap(Map<String, dynamic>.from(e as Map)),
        ],
      );

  Map<String, dynamic> toMap() => {
        'title': title,
        'days': days,
        'minutesPerDay': minutesPerDay,
        'color': color,
        'baseMembers': baseMembers,
        'order': order,
        'imageUrl': imageUrl,
        'items': [for (final i in items) i.toMap()],
      };
}

/// A finished workout, saved under users/{uid}/sessions.
class Session {
  const Session({
    required this.id,
    required this.workoutId,
    required this.title,
    required this.category,
    required this.minutes,
    required this.kcal,
    required this.date,
  });

  final String id;
  final String workoutId;
  final String title;
  final String category;
  final int minutes;
  final int kcal;
  final DateTime date;

  factory Session.fromMap(String id, Map<String, dynamic> m) => Session(
        id: id,
        workoutId: m['workoutId'] as String? ?? '',
        title: m['title'] as String? ?? '',
        category: m['category'] as String? ?? '',
        minutes: (m['minutes'] as num?)?.toInt() ?? 0,
        kcal: (m['kcal'] as num?)?.toInt() ?? 0,
        date: (m['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );
}

class Post {
  const Post({
    required this.id,
    required this.uid,
    required this.author,
    required this.text,
    required this.createdAt,
    required this.likes,
    required this.streak,
    this.imageUrl = '',
    this.photoId = '',
    this.authorPhoto = '',
    this.card,
  });

  final String id;
  final String uid;
  final String author;
  final String text;
  final DateTime createdAt;
  final List<String> likes;
  final int streak;

  /// Optional picture shown under the text.
  final String imageUrl;

  /// Optional photo from the phone (Firestore `photos/{id}`).
  final String photoId;

  /// The author's profile photo id, if they set one.
  final String authorPhoto;

  /// Optional "today's result" card: {minutes, kcal, streak}.
  final Map<String, int>? card;

  factory Post.fromMap(String id, Map<String, dynamic> m) => Post(
        id: id,
        uid: m['uid'] as String? ?? '',
        author: m['author'] as String? ?? 'Хэрэглэгч',
        text: m['text'] as String? ?? '',
        createdAt: (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        likes: List<String>.from(m['likes'] as List? ?? const []),
        streak: (m['streak'] as num?)?.toInt() ?? 0,
        imageUrl: m['imageUrl'] as String? ?? '',
        photoId: m['photoId'] as String? ?? '',
        authorPhoto: m['authorPhoto'] as String? ?? '',
        card: m['card'] is Map
            ? {for (final e in (m['card'] as Map).entries) '${e.key}': (e.value as num?)?.toInt() ?? 0}
            : null,
      );
}

class Comment {
  const Comment({required this.id, required this.uid, required this.author, required this.text, required this.createdAt});
  final String id;
  final String uid;
  final String author;
  final String text;
  final DateTime createdAt;

  factory Comment.fromMap(String id, Map<String, dynamic> m) => Comment(
        id: id,
        uid: m['uid'] as String? ?? '',
        author: m['author'] as String? ?? 'Хэрэглэгч',
        text: m['text'] as String? ?? '',
        createdAt: (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );
}

const workoutCategories = ['Сунгалт', 'Хүч', 'Кардио', 'Иога'];

/// One weight measurement (users/{uid}/weights/{yyyy-mm-dd}).
class WeightEntry {
  const WeightEntry({required this.day, required this.kg, required this.date});
  final String day;
  final double kg;
  final DateTime date;

  factory WeightEntry.fromMap(String id, Map<String, dynamic> m) => WeightEntry(
        day: id,
        kg: (m['kg'] as num?)?.toDouble() ?? 0,
        date: (m['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );
}

/// A workout the user put together (users/{uid}/myWorkouts/{id}).
/// [refs] are "workoutId/exerciseName" keys into the exercise library.
class MyWorkout {
  const MyWorkout({required this.id, required this.title, required this.category, required this.refs});
  final String id;
  final String title;
  final String category;
  final List<String> refs;

  factory MyWorkout.fromMap(String id, Map<String, dynamic> m) => MyWorkout(
        id: id,
        title: m['title'] as String? ?? 'Миний дасгал',
        category: m['category'] as String? ?? 'Сунгалт',
        refs: List<String>.from(m['refs'] as List? ?? const []),
      );
}

/// One row of the weekly leaderboard (leaderboard/{uid}).
class LeaderRow {
  const LeaderRow({required this.uid, required this.name, required this.minutes});
  final String uid;
  final String name;
  final int minutes;
}

/// Things the user can log without the app's timer.
const manualActivities = <(String, String, IconData, int)>[
  // name, category, icon, kcal per minute
  ('Алхалт', 'Кардио', Icons.directions_walk_rounded, 4),
  ('Гүйлт', 'Кардио', Icons.directions_run_rounded, 10),
  ('Дугуй', 'Кардио', Icons.directions_bike_rounded, 8),
  ('Усан сэлэлт', 'Кардио', Icons.pool_rounded, 9),
  ('Хүчний дасгал', 'Хүч', Icons.fitness_center_rounded, 7),
  ('Иога', 'Иога', Icons.self_improvement_rounded, 3),
  ('Сунгалт', 'Сунгалт', Icons.accessibility_new_rounded, 3),
  ('Бүжиг', 'Кардио', Icons.music_note_rounded, 6),
];
