import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/course_model.dart';
import '../models/school_class_model.dart';
import '../models/session_model.dart';
import '../models/user_model.dart';
import 'audit_service.dart';

class TimetableService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuditService _auditService = AuditService();

  // --- CLASSES ---
  Stream<List<SchoolClassModel>> getClassesStream() {
    return _firestore.collection('classes').snapshots().map((snap) =>
        snap.docs.map((d) => SchoolClassModel.fromMap(d.data(), d.id)).toList());
  }

  static const List<String> defaultSections = [
    'Information Technology',
    'Development of Information Systems',
    'Réseaux',
    'Systèmes Embarqués',
  ];

  static const List<String> defaultYears = [
    '1st year',
    '2nd year',
    '3rd year',
  ];

  Stream<List<String>> getSectionsStream() {
    return _firestore.collection('sections').snapshots().map((snap) {
      if (snap.docs.isEmpty) return defaultSections;
      return snap.docs.map((d) => (d.data()['name'] as String?) ?? d.id).toList();
    });
  }

  Future<void> createClass(
      String name, String year, String section, UserModel director) async {
    final docId = name.trim().toLowerCase();
    final doc = _firestore.collection('classes').doc(docId);
    final model = SchoolClassModel(
      id: docId,
      name: name.trim().toLowerCase(),
      year: year,
      section: section,
    );

    final batch = _firestore.batch();
    batch.set(doc, model.toMap());
    _auditService.addLogToBatch(
      batch: batch,
      actorId: director.uid,
      actorName: director.fullName,
      actorRole: director.role.keyName,
      action: 'class_created',
      targetType: 'class',
      targetId: doc.id,
      newValue: model.toMap(),
    );
    await batch.commit();
  }

  // --- COURSES ---
  Stream<List<CourseModel>> getCoursesStream() {
    return _firestore.collection('courses').snapshots().map((snap) =>
        snap.docs.map((d) => CourseModel.fromMap(d.data(), d.id)).toList());
  }

  Future<void> createCourse(
      String name, String teacherId, List<String> classIds, UserModel director) async {
    final doc = _firestore.collection('courses').doc();
    final model = CourseModel(
      id: doc.id,
      name: name,
      teacherId: teacherId,
      classIds: classIds,
    );

    final batch = _firestore.batch();
    batch.set(doc, model.toMap());
    _auditService.addLogToBatch(
      batch: batch,
      actorId: director.uid,
      actorName: director.fullName,
      actorRole: director.role.keyName,
      action: 'course_created',
      targetType: 'course',
      targetId: doc.id,
      newValue: model.toMap(),
    );
    await batch.commit();
  }

  // --- SESSIONS ---
  Stream<List<SessionModel>> getSessionsForClass(String classId) {
    return _firestore
        .collection('sessions')
        .where('classId', isEqualTo: classId)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => SessionModel.fromMap(d.data(), d.id)).toList());
  }

  Stream<List<SessionModel>> getSessionsForTeacher(String teacherId) {
    return _firestore
        .collection('sessions')
        .where('teacherId', isEqualTo: teacherId)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => SessionModel.fromMap(d.data(), d.id)).toList());
  }

  Stream<List<SessionModel>> getAllSessionsStream() {
    return _firestore.collection('sessions').snapshots().map((snap) =>
        snap.docs.map((d) => SessionModel.fromMap(d.data(), d.id)).toList());
  }

  Future<void> createSession(SessionModel session, UserModel director) async {
    final doc = _firestore.collection('sessions').doc();
    final model = SessionModel(
      id: doc.id,
      courseId: session.courseId,
      classId: session.classId,
      teacherId: session.teacherId,
      room: session.room,
      dayOfWeek: session.dayOfWeek,
      startTime: session.startTime,
      endTime: session.endTime,
      recurring: session.recurring,
      date: session.date,
    );

    final batch = _firestore.batch();
    batch.set(doc, model.toMap());
    _auditService.addLogToBatch(
      batch: batch,
      actorId: director.uid,
      actorName: director.fullName,
      actorRole: director.role.keyName,
      action: 'session_created',
      targetType: 'session',
      targetId: doc.id,
      newValue: model.toMap(),
    );
    await batch.commit();
  }

  Future<void> updateSession(
      SessionModel oldSession, SessionModel updatedSession, UserModel director) async {
    final doc = _firestore.collection('sessions').doc(updatedSession.id);
    final batch = _firestore.batch();
    batch.update(doc, updatedSession.toMap());
    _auditService.addLogToBatch(
      batch: batch,
      actorId: director.uid,
      actorName: director.fullName,
      actorRole: director.role.keyName,
      action: 'session_updated',
      targetType: 'session',
      targetId: updatedSession.id,
      oldValue: oldSession.toMap(),
      newValue: updatedSession.toMap(),
    );
    await batch.commit();
  }

  Future<void> deleteSession(String sessionId, UserModel director) async {
    final doc = _firestore.collection('sessions').doc(sessionId);
    final batch = _firestore.batch();
    batch.delete(doc);
    _auditService.addLogToBatch(
      batch: batch,
      actorId: director.uid,
      actorName: director.fullName,
      actorRole: director.role.keyName,
      action: 'session_deleted',
      targetType: 'session',
      targetId: sessionId,
    );
    await batch.commit();
  }
}
