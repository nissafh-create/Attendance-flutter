import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/course_model.dart';
import '../models/school_class_model.dart';
import '../models/session_model.dart';
import '../models/user_model.dart';

class SeedService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Quick seed helper to populate sample classes, courses, and timetable sessions
  Future<void> seedInitialData(UserModel director) async {
    final batch = _firestore.batch();

    // 1. Classes
    final classes = [
      SchoolClassModel(id: 'class_ts1', name: 'Terminale S1', level: 'Lycée'),
      SchoolClassModel(id: 'class_ts2', name: 'Terminale S2', level: 'Lycée'),
      SchoolClassModel(id: 'class_1ere', name: '1ère Générale', level: 'Lycée'),
    ];

    for (final c in classes) {
      batch.set(_firestore.collection('classes').doc(c.id), c.toMap());
    }

    // 2. Courses
    final courses = [
      CourseModel(id: 'course_math', name: 'Mathématiques', teacherId: director.uid, classIds: ['Terminale S1', 'Terminale S2']),
      CourseModel(id: 'course_phys', name: 'Physique-Chimie', teacherId: director.uid, classIds: ['Terminale S1']),
      CourseModel(id: 'course_info', name: 'Informatique', teacherId: director.uid, classIds: ['Terminale S1', 'Terminale S2']),
    ];

    for (final co in courses) {
      batch.set(_firestore.collection('courses').doc(co.id), co.toMap());
    }

    // 3. Timetable Sessions (Monday to Friday)
    final sessions = [
      SessionModel(
        id: 'sess_1',
        courseId: 'Mathématiques',
        classId: 'Terminale S1',
        teacherId: director.uid,
        room: 'Salle 101',
        dayOfWeek: 1, // Lundi
        startTime: '08:30',
        endTime: '10:30',
        recurring: true,
      ),
      SessionModel(
        id: 'sess_2',
        courseId: 'Physique-Chimie',
        classId: 'Terminale S1',
        teacherId: director.uid,
        room: 'Labo 2',
        dayOfWeek: 1, // Lundi
        startTime: '10:45',
        endTime: '12:45',
        recurring: true,
      ),
      SessionModel(
        id: 'sess_3',
        courseId: 'Informatique',
        classId: 'Terminale S1',
        teacherId: director.uid,
        room: 'Salle Info 3',
        dayOfWeek: 2, // Mardi
        startTime: '14:00',
        endTime: '16:00',
        recurring: true,
      ),
      SessionModel(
        id: 'sess_4',
        courseId: 'Mathématiques',
        classId: 'Terminale S2',
        teacherId: director.uid,
        room: 'Salle 102',
        dayOfWeek: 3, // Mercredi
        startTime: '08:30',
        endTime: '10:30',
        recurring: true,
      ),
    ];

    for (final s in sessions) {
      batch.set(_firestore.collection('sessions').doc(s.id), s.toMap());
    }

    await batch.commit();
  }
}
