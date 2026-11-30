import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:attendance_app/core/widgets/status_chip.dart';
import 'package:attendance_app/models/attendance_model.dart';
import 'package:attendance_app/services/stats_service.dart';

void main() {
  group('StatsService Tests', () {
    test('calculateStudentMetrics computes correct percentages', () {
      final records = [
        AttendanceModel(
          id: '1',
          sessionId: 's1',
          date: '2026-11-20',
          studentId: 'st1',
          courseId: 'Math',
          classId: 'c1',
          status: 'present',
          declaredBy: 'teacher',
          validated: true,
          updatedAt: DateTime.now(),
        ),
        AttendanceModel(
          id: '2',
          sessionId: 's2',
          date: '2026-11-21',
          studentId: 'st1',
          courseId: 'Math',
          classId: 'c1',
          status: 'absent',
          declaredBy: 'teacher',
          validated: true,
          updatedAt: DateTime.now(),
        ),
      ];

      final metrics = StatsService.calculateStudentMetrics(records);
      expect(metrics['total'], 2);
      expect(metrics['present'], 1);
      expect(metrics['absent'], 1);
      expect(metrics['rate'], 50.0);
    });
  });

  group('StatusChip Tests', () {
    testWidgets('renders Present status chip correctly', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StatusChip(status: 'present'),
          ),
        ),
      );

      expect(find.text('Présent'), findsOneWidget);
    });

    testWidgets('renders Absent status chip correctly', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StatusChip(status: 'absent'),
          ),
        ),
      );

      expect(find.text('Absent'), findsOneWidget);
    });
  });
}
