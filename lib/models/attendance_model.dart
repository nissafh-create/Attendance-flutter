import 'package:cloud_firestore/cloud_firestore.dart';

class AttendanceModel {
  final String id;
  final String sessionId;
  final String date; // "YYYY-MM-DD"
  final String studentId;
  final String courseId;
  final String classId;
  final String status; // 'present', 'absent', 'late', 'excused'
  final String declaredBy; // 'student' or 'teacher'
  final String? studentDeclaration; // what student declared if any
  final bool validated;
  final String? validatedBy;
  final DateTime updatedAt;

  AttendanceModel({
    required this.id,
    required this.sessionId,
    required this.date,
    required this.studentId,
    required this.courseId,
    required this.classId,
    required this.status,
    required this.declaredBy,
    this.studentDeclaration,
    this.validated = false,
    this.validatedBy,
    required this.updatedAt,
  });

  factory AttendanceModel.fromMap(Map<String, dynamic> data, String id) {
    return AttendanceModel(
      id: id,
      sessionId: data['sessionId'] as String? ?? '',
      date: data['date'] as String? ?? '',
      studentId: data['studentId'] as String? ?? '',
      courseId: data['courseId'] as String? ?? '',
      classId: data['classId'] as String? ?? '',
      status: data['status'] as String? ?? 'present',
      declaredBy: data['declaredBy'] as String? ?? 'teacher',
      studentDeclaration: data['studentDeclaration'] as String?,
      validated: data['validated'] as bool? ?? false,
      validatedBy: data['validatedBy'] as String?,
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] is Timestamp
              ? (data['updatedAt'] as Timestamp).toDate()
              : DateTime.tryParse(data['updatedAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'sessionId': sessionId,
      'date': date,
      'studentId': studentId,
      'courseId': courseId,
      'classId': classId,
      'status': status,
      'declaredBy': declaredBy,
      'studentDeclaration': studentDeclaration,
      'validated': validated,
      'validatedBy': validatedBy,
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  AttendanceModel copyWith({
    String? status,
    String? declaredBy,
    String? studentDeclaration,
    bool? validated,
    String? validatedBy,
    DateTime? updatedAt,
  }) {
    return AttendanceModel(
      id: id,
      sessionId: sessionId,
      date: date,
      studentId: studentId,
      courseId: courseId,
      classId: classId,
      status: status ?? this.status,
      declaredBy: declaredBy ?? this.declaredBy,
      studentDeclaration: studentDeclaration ?? this.studentDeclaration,
      validated: validated ?? this.validated,
      validatedBy: validatedBy ?? this.validatedBy,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
