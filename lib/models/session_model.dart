class SessionModel {
  final String id;
  final String courseId;
  final String classId;
  final String teacherId;
  final String room;
  final int dayOfWeek; // 1 = Monday, 7 = Sunday
  final String startTime; // "08:30"
  final String endTime; // "10:30"
  final bool recurring;
  final String? date; // "YYYY-MM-DD" if concrete date

  SessionModel({
    required this.id,
    required this.courseId,
    required this.classId,
    required this.teacherId,
    required this.room,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    this.recurring = true,
    this.date,
  });

  factory SessionModel.fromMap(Map<String, dynamic> data, String id) {
    return SessionModel(
      id: id,
      courseId: data['courseId'] as String? ?? '',
      classId: data['classId'] as String? ?? '',
      teacherId: data['teacherId'] as String? ?? '',
      room: data['room'] as String? ?? '',
      dayOfWeek: data['dayOfWeek'] as int? ?? 1,
      startTime: data['startTime'] as String? ?? '08:00',
      endTime: data['endTime'] as String? ?? '10:00',
      recurring: data['recurring'] as bool? ?? true,
      date: data['date'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'courseId': courseId,
      'classId': classId,
      'teacherId': teacherId,
      'room': room,
      'dayOfWeek': dayOfWeek,
      'startTime': startTime,
      'endTime': endTime,
      'recurring': recurring,
      if (date != null) 'date': date,
    };
  }
}
