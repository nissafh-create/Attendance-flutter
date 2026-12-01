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
        .limit(80)
        .get();

    final records = attSnap.docs
        .map((d) => AttendanceModel.fromMap(d.data(), d.id))
        .toList();

    // Filter to last 60 days
    final recentRecords = records.where((r) =>
        r.date.compareTo(sixtyDaysAgoStr) >= 0).toList();

    final metrics = StatsService.calculateStudentMetrics(recentRecords);

    // 2. Fetch student's claims
    final claimsSnap = await _firestore
        .collection('claims')
        .where('studentId', isEqualTo: student.uid)
        .limit(20)
        .get();

    final claims = claimsSnap.docs
        .map((d) => ClaimModel.fromMap(d.data(), d.id))
        .map((c) => {
              'id': c.id,
              'reason': c.reason,
              'status': c.statusDisplayFr,
              'date': DateFormat('dd/MM/yyyy').format(c.createdAt),
              'teacherComment': c.teacherComment,
            })
        .toList();

    // 3. Fetch courses to resolve course names
    final coursesSnap = await _firestore.collection('courses').get();
    final courseNames = {
      for (var d in coursesSnap.docs) d.id: d.data()['name'] ?? 'Cours'
    };

    // Build attendance history with resolved course names
    final historyList = recentRecords
      ..sort((a, b) => b.date.compareTo(a.date));

    final historyItems = historyList.take(30).map((r) => {
          'course': courseNames[r.courseId] ?? r.courseId,
          'date': r.date,
          'status': r.status,
          'validated': r.validated,
        }).toList();

    // Per-course summary
    final perCourse = <String, Map<String, int>>{};
    for (final r in recentRecords) {
      final name = courseNames[r.courseId] ?? r.courseId;
      perCourse.putIfAbsent(name, () => {'present': 0, 'absent': 0, 'late': 0, 'excused': 0});
      perCourse[name]!.update(r.status, (v) => v + 1, ifAbsent: () => 1);
    }

    final summary = {
      'role': 'student',
      'studentName': student.fullName,
      'classId': student.classId ?? 'N/A',
      'today': todayStr,
      'overallAttendanceRate': '${metrics['rate'].toStringAsFixed(1)}%',
      'totalRecordsLast60Days': recentRecords.length,
      'presentCount': metrics['present'],
      'unjustifiedAbsences': metrics['absent'],
      'lateCount': metrics['late'],
      'excusedAbsences': metrics['excused'],
      'perCourseSummary': perCourse,
      'recentAttendance': historyItems,
      'totalClaims': claims.length,
      'pendingClaims': claims.where((c) => c['status'] == 'Soumise').length,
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

    // 2. Fetch teacher's sessions (class list)
    final sessionsSnap = await _firestore
        .collection('sessions')
        .where('teacherId', isEqualTo: teacher.uid)
        .get();

    final sessionClasses = sessionsSnap.docs
        .map((d) => d.data()['classId'] as String? ?? '')
        .toSet()
        .toList();

    // 3. Fetch teacher's claims
    final claimsSnap = await _firestore
        .collection('claims')
        .where('teacherId', isEqualTo: teacher.uid)
        .limit(30)
        .get();

    final claims = claimsSnap.docs
        .map((d) => ClaimModel.fromMap(d.data(), d.id))
        .toList();

    final pendingClaims = claims.where((c) => c.status == 'submitted').length;
    final escalatedClaims = claims.where((c) => c.status == 'escalated').length;

    // 4. Fetch recent attendance for teacher's courses
    List<Map<String, dynamic>> recentAbsences = [];
    int pendingDeclarations = 0;
    Map<String, Map<String, int>> perCourseStats = {};

    if (courseIds.isNotEmpty) {
      final chunks = <List<String>>[];
      for (int i = 0; i < courseIds.length; i += 10) {
        chunks.add(courseIds.sublist(i, i + 10 > courseIds.length ? courseIds.length : i + 10));
      }

      for (final chunk in chunks) {
        final attSnap = await _firestore
            .collection('attendance')
            .where('courseId', whereIn: chunk)
            .where('date', isGreaterThanOrEqualTo: sixtyDaysAgoStr)
            .limit(200)
            .get();

        for (var d in attSnap.docs) {
          final data = d.data();
          final courseId = data['courseId'] as String? ?? '';
          final status = data['status'] as String? ?? 'present';
          final courseName = courseNames[courseId] ?? courseId;

          if (data['validated'] == false && data['declaredBy'] == 'student') {
            pendingDeclarations++;
          }

          perCourseStats.putIfAbsent(courseName, () => {
            'present': 0, 'absent': 0, 'late': 0, 'excused': 0, 'total': 0
          });
          perCourseStats[courseName]!.update(status, (v) => v + 1, ifAbsent: () => 1);
          perCourseStats[courseName]!.update('total', (v) => v + 1, ifAbsent: () => 1);

          if (status == 'absent') {
            recentAbsences.add({
              'studentId': data['studentId'],
              'course': courseName,
              'date': data['date'],
              'validated': data['validated'],
            });
          }
        }
      }
    }

    final summary = {
      'role': 'teacher',
      'teacherName': teacher.fullName,
      'today': todayStr,
      'myCourses': courses.map((c) => {
        'id': c.id,
        'name': c.name,
        'assignedClasses': c.classIds,
      }).toList(),
      'myClasses': sessionClasses,
      'pendingDeclarationsToReview': pendingDeclarations,
      'pendingClaimsCount': pendingClaims,
      'escalatedClaimsCount': escalatedClaims,
      'claimsAwaitingDecision': claims
          .where((c) => c.status == 'submitted' || c.status == 'escalated')
          .map((c) => {
                'id': c.id,
                'studentId': c.studentId,
                'reason': c.reason,
                'status': c.statusDisplayFr,
              })
          .toList(),
      'perCourseAttendanceStats': perCourseStats,
      'recentAbsencesInMyCourses': recentAbsences.take(30).toList(),
    };

    return jsonEncode(summary);
  }

  Future<String> _buildDirectorContext(UserModel director, String todayStr) async {
    // 1. Fetch classes, courses, sections
    final classesSnap = await _firestore.collection('classes').get();
    final coursesSnap = await _firestore.collection('courses').get();
    final sectionsSnap = await _firestore.collection('sections').get();
    final sessionsSnap = await _firestore.collection('sessions').get();

    final courses = coursesSnap.docs
        .map((d) => CourseModel.fromMap(d.data(), d.id))
        .toList();

    // 2. Fetch all users
    final usersSnap = await _firestore.collection('users').get();
    final allUsers = usersSnap.docs
        .map((d) => UserModel.fromMap(d.data(), d.id))
        .toList();

    final students = allUsers.where((u) => u.role == UserRole.student).toList();
    final teachers = allUsers.where((u) => u.role == UserRole.teacher).toList();
    final studentNameById = {for (final s in students) s.uid: s.fullName};
    final teacherNameById = {for (final t in teachers) t.uid: t.fullName};

    // 3. Build teacher -> courses/classes mapping
    final teacherCourseMap = <String, Map<String, dynamic>>{};
    for (final t in teachers) {
      final teacherCourses = courses.where((c) => c.teacherId == t.uid).toList();
      final allClasses = teacherCourses.expand((c) => c.classIds).toSet().toList();
      teacherCourseMap[t.fullName] = {
        'specialty': t.specialty ?? 'N/A',
        'courses': teacherCourses.map((c) => c.name).toList(),
        'courseCount': teacherCourses.length,
        'classCount': allClasses.length,
        'classes': allClasses,
      };
    }

    // Sort by class count to find who teaches the most
    final teachersByLoad = teacherCourseMap.entries.toList()
      ..sort((a, b) => (b.value['classCount'] as int).compareTo(a.value['classCount'] as int));

    // 4. Fetch all attendance records
    final attSnap = await _firestore
        .collection('attendance')
        .orderBy('updatedAt', descending: true)
        .limit(1000)
        .get();

    final records = attSnap.docs
        .map((d) => AttendanceModel.fromMap(d.data(), d.id))
        .toList();

    final totalAbsences = records.where((r) => r.status == 'absent').length;
    final totalExcused = records.where((r) => r.status == 'excused').length;
    final totalLates = records.where((r) => r.status == 'late').length;
    final totalPresences = records.where((r) => r.status == 'present').length;
    final overallRate = records.isEmpty
        ? 100.0
        : ((totalPresences + totalLates + totalExcused) / records.length) * 100;

    final classStats = StatsService.calculateClassStats(records);
    final topAbsent = StatsService.getTopAbsentStudents(
      allRecords: records,
      students: students,
      warningLimit: 5,
    );

    // Per-class student count
    final studentsPerClass = <String, int>{};
    for (final s in students) {
      if (s.classId != null) {
        studentsPerClass.update(s.classId!, (v) => v + 1, ifAbsent: () => 1);
      }
    }

    // 5. Claims breakdown
    final claimsSnap = await _firestore.collection('claims').get();
    final claims = claimsSnap.docs.map((d) => ClaimModel.fromMap(d.data(), d.id)).toList();
    final claimsByStatus = <String, int>{};
    for (final c in claims) {
      claimsByStatus.update(c.status, (v) => v + 1, ifAbsent: () => 1);
    }

    final claimsDetails = claims.take(20).map((c) => {
          'student': studentNameById[c.studentId] ?? c.studentId,
          'teacher': teacherNameById[c.teacherId] ?? c.teacherId,
          'reason': c.reason,
          'status': c.statusDisplayFr,
          'teacherComment': c.teacherComment,
        }).toList();

    // 6. Sessions count per class
    final sessionsPerClass = <String, int>{};
    for (final d in sessionsSnap.docs) {
      final classId = d.data()['classId'] as String? ?? '';
      sessionsPerClass.update(classId, (v) => v + 1, ifAbsent: () => 1);
    }

    // 7. Recent absences (school-wide) with student names
    final recentAbsences = records
        .where((r) => r.status == 'absent')
        .take(20)
        .map((r) => {
              'student': studentNameById[r.studentId] ?? r.studentId,
              'course': r.courseId,
              'classId': r.classId,
              'date': r.date,
              'validated': r.validated,
            })
        .toList();

    final summary = {
      'role': 'director',
      'directorName': director.fullName,
      'today': todayStr,
      'schoolOverview': {
        'totalStudents': students.length,
        'totalTeachers': teachers.length,
        'totalClasses': classesSnap.docs.length,
        'totalCourses': courses.length,
        'totalSections': sectionsSnap.docs.length,
        'totalSessions': sessionsSnap.docs.length,
        'totalAttendanceRecords': records.length,
        'totalAbsences': totalAbsences,
        'totalExcusedAbsences': totalExcused,
        'totalLates': totalLates,
        'totalPresences': totalPresences,
        'overallAttendanceRate': '${overallRate.toStringAsFixed(1)}%',
        'totalClaims': claims.length,
      },
      'studentsPerClass': studentsPerClass,
      'sessionsPerClass': sessionsPerClass,
      'claimsByStatus': claimsByStatus,
      'claimsDetails': claimsDetails,
      'escalatedClaimsWaitingDecision':
          claims.where((c) => c.status == 'escalated').length,
      'classAbsenceRates': classStats.map((k, v) => MapEntry(k, {
            'absenceRate': '${v.absenceRate.toStringAsFixed(1)}%',
            'presenceRate': '${v.presenceRate.toStringAsFixed(1)}%',
            'totalRecords': v.totalRecords,
          })),
      'teacherWorkload': teachersByLoad
          .map((e) => {'teacher': e.key, ...e.value})
          .toList(),
      'topAbsentStudents': topAbsent.take(10).map((s) => {
            'name': s.studentName,
            'classId': s.classId,
            'unjustifiedAbsences': s.unjustifiedAbsences,
            'exceedsLimit': s.exceedsWarning,
          }).toList(),
      'studentsExceedingWarningLimit': topAbsent
          .where((s) => s.exceedsWarning)
          .map((s) => {'name': s.studentName, 'class': s.classId})
          .toList(),
      'recentSchoolWideAbsences': recentAbsences,
    };

    return jsonEncode(summary);
  }
}
