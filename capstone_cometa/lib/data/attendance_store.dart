import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/student.dart';

enum MarkResult { success, alreadyMarked, invalidCode, noSession, expired }

const List<String> attendanceStatuses = ['present', 'late'];

const List<Student> dummyStudents = [
  Student(id: 's01', name: 'Ana Reyes'),
  Student(id: 's02', name: 'Ben Santos'),
  Student(id: 's03', name: 'Carla Mendoza'),
  Student(id: 's04', name: 'Dan Cruz'),
  Student(id: 's05', name: 'Eli Torres'),
  Student(id: 's06', name: 'Faith Lim'),
  Student(id: 's07', name: 'Gabe Ramos'),
  Student(id: 's08', name: 'Hana Flores'),
  Student(id: 's09', name: 'Ivan Garcia'),
  Student(id: 's10', name: 'Jade Villanueva'),
];

// Turns a date into the session ID used in Firestore and in the QR code, e.g. "2026-11-25"
String dateId(DateTime d) {
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '${d.year}-$m-$day';
}

class AttendanceStore extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final List<Student> roster = dummyStudents;
  final List<AttendanceRecord> _records = [];
  String? _sessionId;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  String? get sessionId => _sessionId;
  List<AttendanceRecord> get records => List.unmodifiable(_records);

  CollectionReference<Map<String, dynamic>> _recordsRef(String id) =>
      _db.collection('sessions').doc(id).collection('records');

  // TEACHER: create (or reopen) the session for a date and watch its records
  Future<void> openSession(String id) async {
    await _db.collection('sessions').doc(id).set(
      {'createdAt': FieldValue.serverTimestamp()},
      SetOptions(merge: true),
    );
    await _listenTo(id);
  }

  // STUDENT: check the scanned QR is for today, then mark the student present
  Future<MarkResult> markPresent(String scannedValue, Student student) async {
    if (!scannedValue.startsWith('ATT|')) return MarkResult.invalidCode;
    final id = scannedValue.substring(4);

    if (id != dateId(DateTime.now())) return MarkResult.expired;

    if (_sessionId != id) {
      final doc = await _db.collection('sessions').doc(id).get();
      if (!doc.exists) return MarkResult.noSession;
      await _listenTo(id);
    }

    if (recordFor(student) != null) return MarkResult.alreadyMarked;

    await _recordsRef(id).doc(student.id).set({
      'time': FieldValue.serverTimestamp(),
      'status': 'present',
    });
    return MarkResult.success;
  }

  // TEACHER: tap a student to mark present, or tap again to remove
  Future<void> toggleManual(Student student) async {
    final id = _sessionId;
    if (id == null) return;

    final ref = _recordsRef(id).doc(student.id);
    if (recordFor(student) != null) {
      await ref.delete();
    } else {
      await ref.set({
        'time': FieldValue.serverTimestamp(),
        'status': 'present',
      });
    }
  }

  // TEACHER: change a present student's status (e.g. to 'late')
  Future<void> updateStatus(Student student, String status) async {
    final id = _sessionId;
    if (id == null || recordFor(student) == null) return;

    await _recordsRef(id).doc(student.id).set(
      {'status': status},
      SetOptions(merge: true),
    );
  }

  AttendanceRecord? recordFor(Student student) {
    for (final r in _records) {
      if (r.student.id == student.id) return r;
    }
    return null;
  }

  // Keeps _records in sync with Firestore, so every device sees live changes
  Future<void> _listenTo(String id) async {
    await _sub?.cancel();
    _sessionId = id;
    _sub = _recordsRef(id).snapshots().listen((snap) {
      _records
        ..clear()
        ..addAll(snap.docs.map(_fromDoc).whereType<AttendanceRecord>());
      notifyListeners();
    });
  }

  AttendanceRecord? _fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    Student? student;
    for (final s in roster) {
      if (s.id == doc.id) student = s;
    }
    if (student == null) return null;

    final data = doc.data();
    final ts = data['time'] as Timestamp?;
    return AttendanceRecord(
      student: student,
      time: ts?.toDate() ?? DateTime.now(),
      status: data['status'] as String? ?? 'present',
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}