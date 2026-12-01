import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/attendance_model.dart';
import '../models/user_model.dart';
import 'audit_service.dart';

class AttendanceService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuditService _auditService = AuditService();

  CollectionReference get _attendanceRef => _firestore.collection('attendance');

  /// Student self-declares presence or absence
  Future<void> selfDeclare({
    required String sessionId,
    required String date,
    required String courseId,
    required String classId,
    required UserModel student,
    required String declaration, // 'present' or 'absent'
  }) async {
    // Generate deterministic id for student-session-date to prevent duplicates
    final docId = '${student.uid}_${sessionId}_$date';
    final docRef = _attendanceRef.doc(docId);

    final existingSnap = await docRef.get();

    // If teacher already validated, student cannot override
    if (existingSnap.exists) {
      final data = existingSnap.data() as Map<String, dynamic>;
      if (data['validated'] == true) {
        throw Exception('La feuille d\'appel a déjà été validée par l\'enseignant.');
      }
    }

    final attendance = AttendanceModel(
      id: docId,
      sessionId: sessionId,
      date: date,
      studentId: student.uid,
      courseId: courseId,
      classId: classId,
      status: 'pending', // Pending teacher review
      declaredBy: 'student',
      studentDeclaration: declaration,
      validated: false,
      updatedAt: DateTime.now(),
    );

    final batch = _firestore.batch();
    batch.set(docRef, attendance.toMap());

    _auditService.addLogToBatch(
      batch: batch,
      actorId: student.uid,
      actorName: student.fullName,
      actorRole: student.role.keyName,
      action: 'attendance_self_declared',
      targetType: 'attendance',
      targetId: docId,
      oldValue: existingSnap.exists ? existingSnap.data() : null,
      newValue: {'declaration': declaration, 'date': date, 'sessionId': sessionId},
    );

    await batch.commit();
  }

  /// Teacher validates / saves attendance sheet for an entire class in a session
  Future<void> validateSessionAttendance({
    required String sessionId,
    required String date,
    required String courseId,
    required String classId,
    required UserModel teacher,
    required Map<String, String> studentStatuses, // studentId -> status ('present', 'absent', 'late', 'excused')
  }) async {
    final batch = _firestore.batch();

    for (final entry in studentStatuses.entries) {
      final studentId = entry.key;
      final status = entry.value;
      final docId = '${studentId}_${sessionId}_$date';
      final docRef = _attendanceRef.doc(docId);

      final attendance = AttendanceModel(
        id: docId,
        sessionId: sessionId,
        date: date,
        studentId: studentId,
        courseId: courseId,
        classId: classId,
        status: status,
        declaredBy: 'teacher',
        validated: true,
        validatedBy: teacher.uid,
        updatedAt: DateTime.now(),
      );

      batch.set(docRef, attendance.toMap(), SetOptions(merge: true));
    }

    _auditService.addLogToBatch(
      batch: batch,
      actorId: teacher.uid,
      actorName: teacher.fullName,
      actorRole: teacher.role.keyName,
      action: 'attendance_validated',
      targetType: 'session_attendance',
      targetId: '${sessionId}_$date',
      newValue: {
        'sessionId': sessionId,
        'date': date,
        'validatedCount': studentStatuses.length,
      },
    );

    await batch.commit();
  }

  /// Streams attendance records for a specific session and date
  Stream<List<AttendanceModel>> getSessionAttendanceStream(String sessionId, String date) {
    return _attendanceRef
        .where('sessionId', isEqualTo: sessionId)
        .where('date', isEqualTo: date)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => AttendanceModel.fromMap(d.data() as Map<String, dynamic>, d.id)).toList());
  }

  /// Streams attendance records for a student
  Stream<List<AttendanceModel>> getStudentAttendanceStream(String studentId) {
    return _attendanceRef
        .where('studentId', isEqualTo: studentId)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => AttendanceModel.fromMap(d.data() as Map<String, dynamic>, d.id)).toList());
  }

  /// Streams all attendance records (for Director & Stats)
  Stream<List<AttendanceModel>> getAllAttendanceStream() {
    return _attendanceRef.snapshots().map((snap) =>
        snap.docs.map((d) => AttendanceModel.fromMap(d.data() as Map<String, dynamic>, d.id)).toList());
  }

  /// Streams attendance records within an inclusive YYYY-MM-DD date range
  Stream<List<AttendanceModel>> getAttendanceForDateRangeStream(
      String startDate, String endDate) {
    return _attendanceRef
        .where('date', isGreaterThanOrEqualTo: startDate)
        .where('date', isLessThanOrEqualTo: endDate)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => AttendanceModel.fromMap(d.data() as Map<String, dynamic>, d.id))
            .toList());
  }
}
