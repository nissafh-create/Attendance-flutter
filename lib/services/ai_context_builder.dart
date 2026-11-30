import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../core/theme/app_theme.dart';
import '../models/attendance_model.dart';
import '../models/claim_model.dart';
import '../models/course_model.dart';
import '../models/user_model.dart';
import 'stats_service.dart';

class AiContextBuilder {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Builds a compact, role-scoped JSON summary string
  Future<String> buildContextForUser(UserModel user) async {
    final now = DateTime.now();
    final todayStr = DateFormat('yyyy-MM-dd').format(now);
    final sixtyDaysAgo = now.subtract(const Duration(days: 60));
    final sixtyDaysAgoStr = DateFormat('yyyy-MM-dd').format(sixtyDaysAgo);

    switch (user.role) {
      case UserRole.student:
        return _buildStudentContext(user, todayStr, sixtyDaysAgoStr);
      case UserRole.teacher:
        return _buildTeacherContext(user, todayStr, sixtyDaysAgoStr);
      case UserRole.director:
        return _buildDirectorContext(user, todayStr);
    }
  }

  Future<String> _buildStudentContext(
      UserModel student, String todayStr, String sixtyDaysAgoStr) async {
    // 1. Fetch student's own attendance
    final attSnap = await _firestore
        .collection('attendance')
        .where('studentId', isEqualTo: student.uid)
        .where('date', isGreaterThanOrEqualTo: sixtyDaysAgoStr)
        .limit(40)
        .get();

    final records = attSnap.docs
        .map((d) => AttendanceModel.fromMap(d.data(), d.id))
        .toList();

    final metrics = StatsService.calculateStudentMetrics(records);

    // 2. Fetch student's claims
    final claimsSnap = await _firestore
        .collection('claims')
        .where('studentId', isEqualTo: student.uid)
        .limit(15)
        .get();

    final claims = claimsSnap.docs
        .map((d) => ClaimModel.fromMap(d.data(), d.id))
        .map((c) => {
              'id': c.id,
              'reason': c.reason,
              'status': c.statusDisplayFr,
              'date': DateFormat('dd/MM/yyyy').format(c.createdAt),
            })
        .toList();

    // 3. Fetch courses to resolve course names
    final coursesSnap = await _firestore.collection('courses').get();
    final courseNames = {
      for (var d in coursesSnap.docs) d.id: d.data()['name'] ?? 'Cours'
    };

    final historyList = records.map((r) => {
          'course': courseNames[r.courseId] ?? r.courseId,
          'date': r.date,
          'status': r.status,
          'validated': r.validated,
        }).toList();

    final summary = {
      'role': 'student',
      'studentName': student.fullName,
      'classId': student.classId ?? 'N/A',
      'overallAttendanceRate': '${metrics['rate'].toStringAsFixed(1)}%',
      'totalRecordsLast60Days': metrics['total'],
      'presentCount': metrics['present'],
      'unjustifiedAbsences': metrics['absent'],
      'lateCount': metrics['late'],
      'excusedAbsences': metrics['excused'],
      'recentAttendance': historyList,
      'myClaims': claims,
    };

    return jsonEncode(summary);
  }

  Future<String> _buildTeacherContext(
      UserModel teacher, String todayStr, String sixtyDaysAgoStr) async {
    // 1. Get courses taught by teacher
    final coursesSnap = await _firestore
        .collection('courses')
        .where('teacherId', isEqualTo: teacher.uid)
        .get();

    final courses = coursesSnap.docs
        .map((d) => CourseModel.fromMap(d.data(), d.id))
        .toList();

    final courseIds = courses.map((c) => c.id).toList();
    final courseNames = {for (var c in courses) c.id: c.name};

    // 2. Fetch teacher's claims
    final claimsSnap = await _firestore
        .collection('claims')
        .where('teacherId', isEqualTo: teacher.uid)
        .limit(20)
        .get();

    final claims = claimsSnap.docs
        .map((d) => ClaimModel.fromMap(d.data(), d.id))
        .map((c) => {
              'id': c.id,
              'studentId': c.studentId,
              'reason': c.reason,
              'status': c.statusDisplayFr,
            })
        .toList();

    // 3. Fetch recent attendance for teacher's courses
    List<Map<String, dynamic>> recentAbsences = [];
    int pendingDeclarations = 0;

    if (courseIds.isNotEmpty) {
      // Chunking if > 10, but typically a teacher has 1-5 courses
      final attSnap = await _firestore
          .collection('attendance')
          .where('courseId', whereIn: courseIds.take(10).toList())
          .where('date', isGreaterThanOrEqualTo: sixtyDaysAgoStr)
          .limit(60)
          .get();

      for (var d in attSnap.docs) {
        final data = d.data();
        if (data['validated'] == false && data['declaredBy'] == 'student') {
          pendingDeclarations++;
        }
        if (data['status'] == 'absent') {
          recentAbsences.add({
            'studentId': data['studentId'],
            'course': courseNames[data['courseId']] ?? 'Cours',
            'date': data['date'],
          });
        }
      }
    }

    final summary = {
      'role': 'teacher',
      'teacherName': teacher.fullName,
      'myCourses': courses.map((c) => {'id': c.id, 'name': c.name}).toList(),
      'pendingDeclarationsToReview': pendingDeclarations,
      'pendingClaimsCount': claims.where((c) => c['status'] == 'Soumise').length,
      'claims': claims,
      'recentAbsencesInMyCourses': recentAbsences.take(25).toList(),
    };

    return jsonEncode(summary);
  }

  Future<String> _buildDirectorContext(UserModel director, String todayStr) async {
    // 1. Fetch classes & courses
    final classesSnap = await _firestore.collection('classes').get();
    final coursesSnap = await _firestore.collection('courses').get();
    final usersSnap = await _firestore
        .collection('users')
        .where('role', isEqualTo: 'student')
        .get();

    final students = usersSnap.docs
        .map((d) => UserModel.fromMap(d.data(), d.id))
        .toList();

    // 2. Fetch all attendance records (limit 150 for token optimization)
    final attSnap = await _firestore
        .collection('attendance')
        .orderBy('updatedAt', descending: true)
        .limit(150)
        .get();

    final records = attSnap.docs
        .map((d) => AttendanceModel.fromMap(d.data(), d.id))
        .toList();

    final classStats = StatsService.calculateClassStats(records);
    final topAbsent = StatsService.getTopAbsentStudents(
      allRecords: records,
      students: students,
      warningLimit: 5,
    );

    // 3. Fetch escalated claims
    final escalatedSnap = await _firestore
        .collection('claims')
        .where('status', isEqualTo: 'escalated')
        .get();

    final summary = {
      'role': 'director',
      'directorName': director.fullName,
      'totalStudents': students.length,
      'totalClasses': classesSnap.docs.length,
      'totalCourses': coursesSnap.docs.length,
      'escalatedClaimsWaitingDecision': escalatedSnap.docs.length,
      'classAbsenceRates': classStats.map((k, v) => MapEntry(k, {
            'absenceRate': '${v.absenceRate.toStringAsFixed(1)}%',
            'presenceRate': '${v.presenceRate.toStringAsFixed(1)}%',
            'totalSessions': v.totalRecords,
          })),
      'topAbsentStudents': topAbsent.take(10).map((s) => {
            'name': s.studentName,
            'unjustifiedAbsences': s.unjustifiedAbsences,
            'exceedsLimit': s.exceedsWarning,
          }).toList(),
      'studentsExceedingWarningLimit': topAbsent
          .where((s) => s.exceedsWarning)
          .map((s) => s.studentName)
          .toList(),
    };

    return jsonEncode(summary);
  }
}
