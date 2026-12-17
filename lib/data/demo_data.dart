import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/fitness.dart';
import '../utils/dates.dart';
import 'fitness_repository.dart';
import 'seed_data.dart';

/// Demo content for development.
///
/// * [seedHistory] writes 30 days of the signed-in user's own history
///   (workouts, water, two joined challenges). [clearHistory] removes it.
/// * [posts] are sample community posts shown ONLY in debug builds
///   (`kDebugMode`); release builds never show them. Likes and comments on
///   them stay on the device.
class DemoData {
  DemoData._();

  static const demoUsers = {
    'demo_bolor': 'Болор',
    'demo_temuulen': 'Тэмүүлэн',
    'demo_anu': 'Ану',
    'demo_saraa': 'Сараа',
    'demo_erdene': 'Эрдэнэ',
    'demo_nomin': 'Номин',
  };

  static bool get showPosts => kDebugMode;

  /// Members shown in the "active" row, with their streaks.
  static const activeMembers = [
    ('demo_bolor', 12),
    ('demo_saraa', 10),
    ('demo_anu', 7),
    ('demo_temuulen', 7),
    ('demo_erdene', 5),
    ('demo_nomin', 3),
  ];

  static const demoFavorites = [
    'morning-stretch/Кобра',
    'strength-base/Планк',
    'cardio-15/Үсрэлт',
    'yoga-flow/Хүүхдийн поз',
    'strength-base/Суулт',
  ];

  /// Bumped whenever a local like/comment changes, so the feed rebuilds.
  static final version = ValueNotifier<int>(0);

  static final _likes = <String, List<String>>{};
  static final _comments = <String, List<Comment>>{};

  static List<Post> get posts {
    final now = DateTime.now();
    String yt(String id) => 'https://img.youtube.com/vi/$id/hqdefault.jpg';
    Post p(String id, String by, int hoursAgo, int streak, String text, List<String> likes, {String img = '', Map<String, int>? card}) => Post(
          id: id,
          uid: by,
          author: demoUsers[by]!,
          text: text,
          createdAt: now.subtract(Duration(hours: hoursAgo)),
          likes: _likes.putIfAbsent(id, () => likes),
          streak: streak,
          imageUrl: img,
          card: card,
        );
    return [
      p('demo_p1', 'demo_bolor', 2, 12, 'Өглөөний сунгалтаа 12 дахь өдрөө хийлээ! Эхэндээ хэцүү байсан ч одоо дасчихлаа.', ['demo_anu', 'demo_nomin', 'demo_saraa'], img: yt('Fa4ZMS5M7xA')),
      p('demo_p2', 'demo_temuulen', 5, 0, 'Кобра дасгалыг хэдэн секунд барих нь зөв бэ? Анхлан суралцагчдад зөвлөгөө өгөөч.', ['demo_erdene'], img: yt('S9LN6B8cR_I')),
      p('demo_p3', 'demo_saraa', 9, 10, '"6 кубик гэдэс" сорилтын 10 дахь өдөр. Планкаа 40 секунд барьж чадлаа!', ['demo_bolor', 'demo_anu', 'demo_temuulen', 'demo_nomin'], img: yt('ASdvN_XEl_c')),
      p('demo_p4', 'demo_anu', 20, 7, 'Өнөөдөр 2 литр ус ууж зорилгодоо хүрлээ. Утсандаа сануулга тавьсан нь их тусалсан.', ['demo_saraa', 'demo_erdene'], card: {'minutes': 35, 'kcal': 240, 'streak': 7}),
      p('demo_p5', 'demo_erdene', 27, 5, 'Оройн иога хийснээс хойш нойр минь сайжирсан юм шиг санагдаж байна.', ['demo_nomin'], img: yt('1OZSjXQmdak')),
      p('demo_p6', 'demo_nomin', 31, 3, 'Хамтдаа 15 минутын кардио хийх хүн байна уу? Орой 7 цагт эхэлье.', ['demo_temuulen', 'demo_bolor'], img: yt('U1bG8Ai8uO8')),
      p('demo_p7', 'demo_bolor', 46, 11, 'Олс үсрэлт хэцүү байвал эхлээд олсгүйгээр хэмнэлээ олоорой. Надад их тусалсан.', ['demo_anu', 'demo_saraa'], img: yt('3dwMzERxpRw')),
      p('demo_p8', 'demo_temuulen', 70, 7, 'Анхны 7 хоногийн дараалал! Энд урам өгсөн бүгдэд баярлалаа.', ['demo_bolor', 'demo_saraa', 'demo_erdene', 'demo_anu'], card: {'minutes': 30, 'kcal': 205, 'streak': 7}),
    ];
  }

  static List<Comment> commentsFor(String postId) => _comments.putIfAbsent(postId, () {
        final now = DateTime.now();
        Comment c(String by, int hoursAgo, String text) =>
            Comment(id: '$postId-$by', uid: by, author: demoUsers[by]!, text: text, createdAt: now.subtract(Duration(hours: hoursAgo)));
        return switch (postId) {
          'demo_p1' => [c('demo_anu', 1, 'Гоё байна! Би ч бас 7 хоног болж байна.'), c('demo_nomin', 1, 'Урам өгч байна, баярлалаа!')],
          'demo_p2' => [
              c('demo_anu', 4, '15–20 секундээс эхэлж, нуруу өвдөхгүй бол аажмаар 30 секунд болгоорой.'),
              c('demo_erdene', 3, 'Мөрөө доош суллахаа мартаж болохгүй шүү.'),
            ],
          'demo_p3' => [c('demo_bolor', 8, 'Хүчтэй! Дараа нь 1 минут болгоорой.')],
          'demo_p5' => [c('demo_saraa', 25, 'Тийм ээ, хүүхдийн поз унтахын өмнө хамгийн тохиромжтой.')],
          'demo_p6' => [c('demo_temuulen', 30, 'Би орно!'), c('demo_bolor', 30, 'Би ч бас.')],
          'demo_p8' => [c('demo_saraa', 69, 'Баяр хүргэе!')],
          _ => <Comment>[],
        };
      });

  static void toggleLike(Post p, String uid) {
    final list = _likes.putIfAbsent(p.id, () => List.of(p.likes));
    list.contains(uid) ? list.remove(uid) : list.add(uid);
    version.value++;
  }

  static void addComment(String postId, String uid, String author, String text) {
    commentsFor(postId).add(Comment(id: '$postId-${DateTime.now().millisecondsSinceEpoch}', uid: uid, author: author, text: text, createdAt: DateTime.now()));
    version.value++;
  }

  // ---------- the user's own history ----------

  static Future<void> seedHistory() async {
    final repo = FitnessRepository.instance;
    final db = FirebaseFirestore.instance;
    final me = db.collection('users').doc(repo.uid);
    final batch = db.batch();
    final today = dayOnly(DateTime.now());
    DateTime at(int daysAgo, int h, int m) => today.subtract(Duration(days: daysAgo)).add(Duration(hours: h, minutes: m));
    final w = {for (final x in SeedData.workouts) x.id: x};

    void session(String id, int daysAgo, int h, int m, [int? minutes]) {
      final wk = w[id]!;
      final min = minutes ?? wk.minutes;
      batch.set(me.collection('sessions').doc(), {
        'workoutId': wk.id,
        'title': wk.title,
        'category': wk.category,
        'minutes': min,
        'kcal': (wk.kcal / wk.minutes * min).round(),
        'date': Timestamp.fromDate(at(daysAgo, h, m)),
        'demo': true,
      });
    }

    // Yesterday: 30 minutes in total; a 12-day streak ending yesterday.
    session('morning-stretch', 1, 7, 30);
    session('strength-base', 1, 18, 40);
    const plan = ['cardio-15', 'yoga-flow', 'strength-base', 'morning-stretch'];
    for (var d = 2; d <= 30; d++) {
      if (d > 12 && d % 3 == 0) continue;
      session(plan[d % plan.length], d, d.isEven ? 7 : 19, d % 4 * 15, null);
      if (d % 5 == 0) session('morning-stretch', d, 6, 50);
    }

    // Water: 1000 ml today, 1200–2400 ml before.
    final days = <String>[];
    for (var d = 0; d <= 30; d++) {
      final key = dayKey(at(d, 12, 0));
      days.add(key);
      batch.set(me.collection('days').doc(key), {'waterMl': d == 0 ? 1000 : 1200 + (d * 370) % 1250 ~/ 50 * 50}, SetOptions(merge: true));
    }

    // Two joined challenges.
    batch.set(me.collection('challenges').doc('abs-30'), {'title': '6 кубик гэдэс', 'joinedAt': Timestamp.fromDate(at(7, 9, 0))});
    batch.set(me.collection('challenges').doc('flex-24'), {'title': 'Уян хатан бие', 'joinedAt': Timestamp.fromDate(at(2, 9, 0))});
    for (final id in ['abs-30', 'flex-24']) {
      if (!repo.joinedVN.value.containsKey(id)) {
        batch.set(db.doc('challenges/$id/members/${repo.uid}'), {'joinedAt': FieldValue.serverTimestamp()});
      }
    }

    // Weight: 30 days, slowly going down; plan for the week; one own workout.
    for (var d = 30; d >= 0; d -= 3) {
      final kg = 66.0 + d * 0.06 + (d % 2 == 0 ? 0.2 : -0.1);
      batch.set(me.collection('weights').doc(dayKey(at(d, 12, 0))), {
        'kg': double.parse(kg.toStringAsFixed(1)),
        'date': Timestamp.fromDate(at(d, 12, 0)),
      });
    }
    batch.set(me.collection('myWorkouts').doc('demo_core'), {
      'title': 'Миний 10 минут',
      'category': 'Хүч',
      'refs': ['morning-stretch/Кобра', 'strength-base/Планк', 'strength-base/Суулт', 'yoga-flow/Хүүхдийн поз'],
      'createdAt': FieldValue.serverTimestamp(),
    });

    batch.set(me, {
      'heightCm': 165,
      'goalKg': 63,
      'plan': {'1': 'morning-stretch', '2': 'cardio-15', '3': 'strength-base', '5': 'my_demo_core', '6': 'yoga-flow'},
      'demoAuto': true,
      'demoDays': days,
      'following': FieldValue.arrayUnion(['demo_bolor', 'demo_saraa']),
      'favorites': FieldValue.arrayUnion(demoFavorites),
    }, SetOptions(merge: true));
    await batch.commit();
  }

  /// Debug builds only: the first time a user signs in, fill their history
  /// once. Never runs again for that user (even after [clearHistory]).
  static Future<bool> autoSeedIfNeeded() async {
    if (!kDebugMode) return false;
    final repo = FitnessRepository.instance;
    final me = FirebaseFirestore.instance.collection('users').doc(repo.uid);
    final snap = await me.get();
    if (snap.data()?['demoAuto'] == true) return false;
    await seedHistory();
    return true;
  }

  static Future<void> clearHistory() async {
    final repo = FitnessRepository.instance;
    final db = FirebaseFirestore.instance;
    final me = db.collection('users').doc(repo.uid);
    final batch = db.batch();
    final today = dayOnly(DateTime.now());
    final demoSessions = await me.collection('sessions').where('demo', isEqualTo: true).get();
    for (final d in demoSessions.docs) {
      batch.delete(d.reference);
    }
    for (final key in List<String>.from(repo.profileVN.value['demoDays'] as List? ?? const [])) {
      batch.delete(me.collection('days').doc(key));
    }
    for (var d = 30; d >= 0; d -= 3) {
      batch.delete(me.collection('weights').doc(dayKey(today.subtract(Duration(days: d)))));
    }
    batch.delete(me.collection('myWorkouts').doc('demo_core'));
    for (final id in ['abs-30', 'flex-24']) {
      batch.delete(me.collection('challenges').doc(id));
      batch.delete(db.doc('challenges/$id/members/${repo.uid}'));
    }
    batch.set(me, {
      'demoDays': FieldValue.delete(),
      'plan': FieldValue.delete(),
      'following': FieldValue.arrayRemove(demoUsers.keys.toList()),
      'favorites': FieldValue.arrayRemove(demoFavorites),
    }, SetOptions(merge: true));
    await batch.commit();
  }
}
