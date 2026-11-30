import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/claim_model.dart';
import '../models/user_model.dart';
import 'audit_service.dart';

class ClaimService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuditService _auditService = AuditService();

  CollectionReference get _claimsRef => _firestore.collection('claims');

  /// Student creates a claim on an absence
  Future<void> submitClaim({
    required String attendanceId,
    required String teacherId,
    required String reason,
    String? proofUrl,
    required UserModel student,
  }) async {
    final docRef = _claimsRef.doc();
    final now = DateTime.now();

    final claim = ClaimModel(
      id: docRef.id,
      attendanceId: attendanceId,
      studentId: student.uid,
      teacherId: teacherId,
      reason: reason.trim(),
      proofUrl: proofUrl?.trim(),
      status: 'submitted',
      createdAt: now,
      updatedAt: now,
    );

    final batch = _firestore.batch();
    batch.set(docRef, claim.toMap());

    _auditService.addLogToBatch(
      batch: batch,
      actorId: student.uid,
      actorName: student.fullName,
      actorRole: student.role.keyName,
      action: 'claim_submitted',
      targetType: 'claim',
      targetId: docRef.id,
      newValue: {'attendanceId': attendanceId, 'reason': reason},
    );

    await batch.commit();
  }

  /// Teacher decides on claim (accept / reject / escalate)
  Future<void> teacherDecideClaim({
    required ClaimModel claim,
    required String decision, // 'accept', 'reject', 'escalate'
    required String comment,
    required UserModel teacher,
  }) async {
    final batch = _firestore.batch();
    final claimRef = _claimsRef.doc(claim.id);
    final now = DateTime.now();

    String newStatus;
    if (decision == 'accept') {
      newStatus = 'accepted_by_teacher';
      // When accepted, update attendance status to excused
      final attRef = _firestore.collection('attendance').doc(claim.attendanceId);
      batch.update(attRef, {
        'status': 'excused',
        'updatedAt': Timestamp.fromDate(now),
      });
    } else if (decision == 'escalate') {
      newStatus = 'escalated';
    } else {
      newStatus = 'rejected_by_teacher';
    }

    final updates = {
      'status': newStatus,
      'teacherComment': comment.trim(),
      'updatedAt': Timestamp.fromDate(now),
    };

    batch.update(claimRef, updates);

    _auditService.addLogToBatch(
      batch: batch,
      actorId: teacher.uid,
      actorName: teacher.fullName,
      actorRole: teacher.role.keyName,
      action: 'claim_teacher_decision',
      targetType: 'claim',
      targetId: claim.id,
      oldValue: {'status': claim.status},
      newValue: {'status': newStatus, 'comment': comment},
    );

    await batch.commit();
  }

  /// Director makes final decision on escalated claim
  Future<void> directorDecideClaim({
    required ClaimModel claim,
    required bool accepted,
    required String comment,
    required UserModel director,
  }) async {
    final batch = _firestore.batch();
    final claimRef = _claimsRef.doc(claim.id);
    final now = DateTime.now();

    final newStatus = accepted ? 'accepted_by_director' : 'rejected_by_director';

    if (accepted) {
      // Mark attendance as excused
      final attRef = _firestore.collection('attendance').doc(claim.attendanceId);
      batch.update(attRef, {
        'status': 'excused',
        'updatedAt': Timestamp.fromDate(now),
      });
    }

    final updates = {
      'status': newStatus,
      'directorComment': comment.trim(),
      'updatedAt': Timestamp.fromDate(now),
    };

    batch.update(claimRef, updates);

    _auditService.addLogToBatch(
      batch: batch,
      actorId: director.uid,
      actorName: director.fullName,
      actorRole: director.role.keyName,
      action: 'claim_director_decision',
      targetType: 'claim',
      targetId: claim.id,
      oldValue: {'status': claim.status},
      newValue: {'status': newStatus, 'comment': comment},
    );

    await batch.commit();
  }

  /// Streams claims for a student
  Stream<List<ClaimModel>> getStudentClaimsStream(String studentId) {
    return _claimsRef
        .where('studentId', isEqualTo: studentId)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => ClaimModel.fromMap(d.data() as Map<String, dynamic>, d.id)).toList());
  }

  /// Streams claims for a teacher
  Stream<List<ClaimModel>> getTeacherClaimsStream(String teacherId) {
    return _claimsRef
        .where('teacherId', isEqualTo: teacherId)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => ClaimModel.fromMap(d.data() as Map<String, dynamic>, d.id)).toList());
  }

  /// Streams escalated claims for Director
  Stream<List<ClaimModel>> getEscalatedClaimsStream() {
    return _claimsRef
        .where('status', isEqualTo: 'escalated')
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => ClaimModel.fromMap(d.data() as Map<String, dynamic>, d.id)).toList());
  }

  /// Streams all claims
  Stream<List<ClaimModel>> getAllClaimsStream() {
    return _claimsRef.snapshots().map((snap) =>
        snap.docs.map((d) => ClaimModel.fromMap(d.data() as Map<String, dynamic>, d.id)).toList());
  }
}
