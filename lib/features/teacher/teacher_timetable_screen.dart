import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/session_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/timetable_service.dart';

class TeacherTimetableScreen extends StatefulWidget {
  final ValueChanged<SessionModel> onOpenAttendance;

  const TeacherTimetableScreen({super.key, required this.onOpenAttendance});

  @override
  State<TeacherTimetableScreen> createState() => _TeacherTimetableScreenState();
}

class _TeacherTimetableScreenState extends State<TeacherTimetableScreen> {
  int _selectedDay = DateTime.now().weekday;
  final TimetableService _timetableService = TimetableService();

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
                    selectedColor: AppTheme.seedTeacher,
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

          Expanded(
            child: StreamBuilder<List<SessionModel>>(
              stream: _timetableService.getSessionsForTeacher(user.uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final sessions = snapshot.data ?? [];
                final daySessions = sessions.where((s) => s.dayOfWeek == _selectedDay).toList()
                  ..sort((a, b) => a.startTime.compareTo(b.startTime));

                if (daySessions.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.calendar_month_outlined, size: 48, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        Text(
                          'Aucun cours planifié le ${days[_selectedDay - 1]}.',
                          style: const TextStyle(color: AppTheme.textMuted),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: daySessions.length,
                  itemBuilder: (context, index) {
                    final session = daySessions[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.seedTeacher.withOpacity(0.3),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.class_outlined, color: AppTheme.textCharcoal),
                        ),
                        title: Text(
                          session.courseId,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        subtitle: Text(
                          '${session.startTime} - ${session.endTime}  •  Classe ${session.classId}  •  Salle ${session.room}',
                          style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
                        ),
                        trailing: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.seedTeacher,
                            foregroundColor: AppTheme.textCharcoal,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          ),
                          icon: const Icon(Icons.fact_check_outlined, size: 16),
                          label: const Text('Appel', style: TextStyle(fontSize: 12)),
                          onPressed: () => widget.onOpenAttendance(session),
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
}
