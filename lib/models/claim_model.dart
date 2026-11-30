import 'package:cloud_firestore/cloud_firestore.dart';

class ClaimModel {
  final String id;
  final String attendanceId;
  final String studentId;
  final String teacherId;
  final String reason;
  final String? proofUrl;
  final String status; // 'submitted', 'accepted_by_teacher', 'rejected_by_teacher', 'escalated', 'accepted_by_director', 'rejected_by_director'
  final String? teacherComment;
  final String? directorComment;
  final DateTime createdAt;
  final DateTime updatedAt;

  ClaimModel({
    required this.id,
    required this.attendanceId,
    required this.studentId,
    required this.teacherId,
    required this.reason,
    this.proofUrl,
    required this.status,
    this.teacherComment,
    this.directorComment,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ClaimModel.fromMap(Map<String, dynamic> data, String id) {
    return ClaimModel(
      id: id,
      attendanceId: data['attendanceId'] as String? ?? '',
      studentId: data['studentId'] as String? ?? '',
      teacherId: data['teacherId'] as String? ?? '',
      reason: data['reason'] as String? ?? '',
      proofUrl: data['proofUrl'] as String?,
      status: data['status'] as String? ?? 'submitted',
      teacherComment: data['teacherComment'] as String?,
      directorComment: data['directorComment'] as String?,
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] is Timestamp
              ? (data['createdAt'] as Timestamp).toDate()
              : DateTime.tryParse(data['createdAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] is Timestamp
              ? (data['updatedAt'] as Timestamp).toDate()
              : DateTime.tryParse(data['updatedAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'attendanceId': attendanceId,
      'studentId': studentId,
      'teacherId': teacherId,
      'reason': reason,
      'proofUrl': proofUrl,
      'status': status,
      'teacherComment': teacherComment,
      'directorComment': directorComment,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  String get statusDisplayFr {
    switch (status) {
      case 'submitted':
        return 'Soumise';
      case 'accepted_by_teacher':
        return 'Acceptée par l\'enseignant';
      case 'rejected_by_teacher':
        return 'Rejetée par l\'enseignant';
      case 'escalated':
        return 'Transférée à la direction';
      case 'accepted_by_director':
        return 'Acceptée par la direction';
      case 'rejected_by_director':
        return 'Rejetée par la direction';
      default:
        return status;
    }
  }
}
