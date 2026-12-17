import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

// ============================================================
// TASK MODEL
// ============================================================

class Task {
  final String id;
  String title;
  bool completed;
  DateTime date;
  TimeOfDay? time;
  String category;
  String note;

  Task({
    required this.id,
    required this.title,
    required this.date,
    this.completed = false,
    this.time,
    this.category = 'Personal',
    this.note = '',
  });

  /// Data written to Firestore. The id is the document id, so it is
  /// not stored inside the document. Keys here must match the
  /// allowed keys in firestore.rules.
  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'completed': completed,
      'date': Timestamp.fromDate(
        DateTime(date.year, date.month, date.day),
      ),
      if (time != null) 'hour': time!.hour,
      if (time != null) 'minute': time!.minute,
      'category': category,
      'note': note,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory Task.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final json = doc.data() ?? {};

    TimeOfDay? taskTime;
    if (json['hour'] != null && json['minute'] != null) {
      taskTime = TimeOfDay(
        hour: json['hour'],
        minute: json['minute'],
      );
    }

    final rawDate = json['date'];

    return Task(
      id: doc.id,
      title: json['title'] ?? '',
      completed: json['completed'] ?? false,
      date: rawDate is Timestamp ? rawDate.toDate() : DateTime.now(),
      time: taskTime,
      category: json['category'] ?? 'Personal',
      note: json['note'] ?? '',
    );
  }
}
