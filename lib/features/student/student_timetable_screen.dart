import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/session_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/attendance_service.dart';
import '../../services/timetable_service.dart';

class StudentTimetableScreen extends StatefulWidget {
  const StudentTimetableScreen({super.key});

  @override
  State<StudentTimetableScreen> createState() => _StudentTimetableScreenState();
}

class _StudentTimetableScreenState extends State<StudentTimetableScreen> {
  int _selectedDay = DateTime.now().weekday; // 1 = Monday ... 7 = Sunday
  final TimetableService _timetableService = TimetableService();
  final AttendanceService _attService = AttendanceService();

  static const List<String> days = [
    'Lundi',
    'Mardi',
    'Mercredi',
    'Jeudi',
    'Vendredi',
    'Samedi',
  ];

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    if (user == null) return const SizedBox();

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Day selector chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(days.length, (index) {
                final dayNumber = index + 1;
                final isSelected = _selectedDay == dayNumber;
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ChoiceChip(
                    label: Text(days[index]),
                    selected: isSelected,
                    selectedColor: AppTheme.seedStudent,
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: isSelected ? Colors.transparent : const Color(0xFFDCE0E8),
                    ),
                    onSelected: (val) {
                      if (val) setState(() => _selectedDay = dayNumber);
                    },
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 16),

          // Sessions stream for student's class
          Expanded(
            child: StreamBuilder<List<SessionModel>>(
              stream: _timetableService.getSessionsForClass(user.classId ?? ''),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final allSessions = snapshot.data ?? [];
                final daySessions = allSessions.where((s) => s.dayOfWeek == _selectedDay).toList()
                  ..sort((a, b) => a.startTime.compareTo(b.startTime));

                if (daySessions.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.calendar_today_outlined, size: 48, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        Text(
                          'Aucun cours le ${days[_selectedDay - 1]}.',
                          style: const TextStyle(color: AppTheme.textMuted),
                        ),
                      ],
                    ),
                  );
                }

                final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

                return ListView.builder(
                  itemCount: daySessions.length,
                  itemBuilder: (context, index) {
                    final session = daySessions[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.seedStudent.withOpacity(0.3),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.school, color: AppTheme.textCharcoal),
                        ),
                        title: Text(
                          session.courseId,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        subtitle: Text(
                          '${session.startTime} - ${session.endTime}  •  Salle ${session.room}',
                          style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
                        ),
                        trailing: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          onPressed: () => _openSessionDetails(context, session, todayStr, user),
                          child: const Text('Déclarer', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _openSessionDetails(
    BuildContext context,
    SessionModel session,
    String todayStr,
    dynamic user,
  ) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              session.courseId,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Horaire : ${session.startTime} - ${session.endTime} | Salle : ${session.room}',
              style: const TextStyle(color: AppTheme.textMuted),
            ),
            const SizedBox(height: 24),
            const Text(
              'Enregistrer votre auto-déclaration :',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      try {
                        await _attService.selfDeclare(
                          sessionId: session.id,
                          date: todayStr,
                          courseId: session.courseId,
                          classId: session.classId,
                          student: user,
                          declaration: 'absent',
                        );
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text(AppStrings.declarationSubmitted)),
                          );
                        }
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
                          );
                        }
                      }
                    },
                    child: const Text('Absent', style: TextStyle(color: AppTheme.statusAbsentText)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      try {
                        await _attService.selfDeclare(
                          sessionId: session.id,
                          date: todayStr,
                          courseId: session.courseId,
                          classId: session.classId,
                          student: user,
                          declaration: 'present',
                        );
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text(AppStrings.declarationSubmitted)),
                          );
                        }
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
                          );
                        }
                      }
                    },
                    child: const Text('Présent'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
