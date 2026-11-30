import '../models/attendance_model.dart';
import '../models/user_model.dart';

class ClassStats {
  final String classId;
  final int totalRecords;
  final int presentCount;
  final int absentCount;
  final int lateCount;
  final int excusedCount;

  ClassStats({
    required this.classId,
    required this.totalRecords,
    required this.presentCount,
    required this.absentCount,
    required this.lateCount,
    required this.excusedCount,
  });

  double get absenceRate =>
      totalRecords == 0 ? 0.0 : (absentCount / totalRecords) * 100;

  double get presenceRate =>
      totalRecords == 0 ? 100.0 : ((presentCount + lateCount) / totalRecords) * 100;
}

class StudentAbsenceSummary {
  final String studentId;
  final String studentName;
  final String classId;
  final int unjustifiedAbsences;
  final int excusedAbsences;
  final int lates;
  final bool exceedsWarning;

  StudentAbsenceSummary({
    required this.studentId,
    required this.studentName,
    required this.classId,
    required this.unjustifiedAbsences,
    required this.excusedAbsences,
    required this.lates,
    required this.exceedsWarning,
  });
}

class StatsService {
  static const int defaultAbsenceThreshold = 5;

  /// Calculates student attendance metrics
  static Map<String, dynamic> calculateStudentMetrics(List<AttendanceModel> records) {
    if (records.isEmpty) {
      return {
        'rate': 100.0,
        'total': 0,
        'present': 0,
        'absent': 0,
        'late': 0,
        'excused': 0,
      };
    }

    int present = 0;
    int absent = 0;
    int late = 0;
    int excused = 0;

    for (final r in records) {
      final s = r.status.toLowerCase();
      if (s == 'present') {
        present++;
      } else if (s == 'absent') {
        absent++;
      } else if (s == 'late') {
        late++;
      } else if (s == 'excused') {
        excused++;
      }
    }

    final total = records.length;
    final rate = total == 0 ? 100.0 : ((present + late + excused) / total) * 100;

    return {
      'rate': rate,
      'total': total,
      'present': present,
      'absent': absent,
      'late': late,
      'excused': excused,
    };
  }

  /// Calculates statistics per class
  static Map<String, ClassStats> calculateClassStats(List<AttendanceModel> allRecords) {
    final map = <String, List<AttendanceModel>>{};
    for (final r in allRecords) {
      if (r.classId.isNotEmpty) {
        map.putIfAbsent(r.classId, () => []).add(r);
      }
    }

    final result = <String, ClassStats>{};
    for (final entry in map.entries) {
      int p = 0, a = 0, l = 0, e = 0;
      for (final r in entry.value) {
        final s = r.status.toLowerCase();
        if (s == 'present') {
          p++;
        } else if (s == 'absent') {
          a++;
        } else if (s == 'late') {
          l++;
        } else if (s == 'excused') {
          e++;
        }
      }
      result[entry.key] = ClassStats(
        classId: entry.key,
        totalRecords: entry.value.length,
        presentCount: p,
        absentCount: a,
        lateCount: l,
        excusedCount: e,
      );
    }
    return result;
  }

  /// Finds top absent students and checks thresholds
  static List<StudentAbsenceSummary> getTopAbsentStudents({
    required List<AttendanceModel> allRecords,
    required List<UserModel> students,
    int warningLimit = defaultAbsenceThreshold,
  }) {
    final counts = <String, Map<String, int>>{};

    for (final r in allRecords) {
      counts.putIfAbsent(r.studentId, () => {'absent': 0, 'excused': 0, 'late': 0});
      final s = r.status.toLowerCase();
      if (s == 'absent') counts[r.studentId]!['absent'] = (counts[r.studentId]!['absent'] ?? 0) + 1;
      if (s == 'excused') counts[r.studentId]!['excused'] = (counts[r.studentId]!['excused'] ?? 0) + 1;
      if (s == 'late') counts[r.studentId]!['late'] = (counts[r.studentId]!['late'] ?? 0) + 1;
    }

    final list = <StudentAbsenceSummary>[];
    for (final s in students) {
      final c = counts[s.uid] ?? {'absent': 0, 'excused': 0, 'late': 0};
      final unexcused = c['absent'] ?? 0;
      list.add(StudentAbsenceSummary(
        studentId: s.uid,
        studentName: s.fullName,
        classId: s.classId ?? '',
        unjustifiedAbsences: unexcused,
        excusedAbsences: c['excused'] ?? 0,
        lates: c['late'] ?? 0,
        exceedsWarning: unexcused >= warningLimit,
      ));
    }

    list.sort((a, b) => b.unjustifiedAbsences.compareTo(a.unjustifiedAbsences));
    return list;
  }
}
