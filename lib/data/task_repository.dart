import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/task.dart';

// ============================================================
// PRIVATE DATA: users/{uid}/tasks/{taskId}
// Only the signed-in owner can read or write (see firestore.rules).
// ============================================================

class TaskRepository {
  TaskRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('User is not signed in.');
    }
    return user.uid;
  }

  DocumentReference<Map<String, dynamic>> get _userDoc =>
      _db.collection('users').doc(_uid);

  CollectionReference<Map<String, dynamic>> get _tasks =>
      _userDoc.collection('tasks');

  /// New document id, generated locally (works offline).
  String newId() => _tasks.doc().id;

  /// Live list of the user's tasks. Firestore caches locally, so
  /// this also works offline and syncs when back online.
  Stream<List<Task>> watchTasks() {
    return _tasks.orderBy('date').snapshots().map(
          (snapshot) => snapshot.docs.map(Task.fromFirestore).toList(),
        );
  }

  // Writes are not awaited by the UI: offline, the Future only
  // completes once the server confirms. The local cache updates
  // immediately either way.

  Future<void> addTask(Task task) =>
      _tasks.doc(task.id).set(task.toFirestore());

  Future<void> updateTask(Task task) =>
      _tasks.doc(task.id).set(task.toFirestore());

  Future<void> deleteTask(String id) => _tasks.doc(id).delete();

  /// Demo tasks only on the user's first launch.
  Future<void> seedDemoTasksIfNeeded() async {
    final userSnap = await _userDoc.get();
    if (userSnap.data()?['seeded'] == true) return;

    final today = DateTime.now();
    final demo = [
      Task(
        id: newId(),
        title: 'Finish UI homework',
        date: today,
        category: 'Study',
      ),
      Task(
        id: newId(),
        title: 'Take a shower',
        date: today,
        category: 'Personal',
        time: const TimeOfDay(hour: 18, minute: 30),
      ),
      Task(
        id: newId(),
        title: 'Go to work',
        completed: true,
        date: today,
        category: 'Work',
      ),
    ];

    final batch = _db.batch();
    for (final task in demo) {
      batch.set(_tasks.doc(task.id), task.toFirestore());
    }
    batch.set(_userDoc, {
      'seeded': true,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }
}
