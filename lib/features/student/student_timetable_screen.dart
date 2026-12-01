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
  int _selectedDay = 0; // 0 = Tous, 1..6 = Lun..Sam
  String _searchQuery = '';
  final TimetableService _timetableService = TimetableService();
  final AttendanceService _attService = AttendanceService();

  static const List<String> days = [
    'Tous',
    'Lundi',
    'Mardi',
    'Mercredi',
    'Jeudi',
    'Vendredi',
    'Samedi',
  ];

  @override
  void initState() {
    super.initState();
    final todayWeekday = DateTime.now().weekday;
    _selectedDay = todayWeekday <= 6 ? todayWeekday : 0;
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    if (user == null) return const SizedBox();

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search Bar
          TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search, size: 20),
              hintText: 'Rechercher une matière, salle...',
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            onChanged: (val) => setState(() => _searchQuery = val.toLowerCase().trim()),
          ),
          const SizedBox(height: 12),

          // Day selector chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(days.length, (index) {
                final isSelected = _selectedDay == index;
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
                      if (val) setState(() => _selectedDay = index);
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
                var filtered = allSessions.where((s) {
                  if (_selectedDay > 0 && s.dayOfWeek != _selectedDay) return false;
                  if (_searchQuery.isNotEmpty) {
                    final q = _searchQuery;
                    final matchCourse = s.courseId.toLowerCase().contains(q);
                    final matchRoom = s.room.toLowerCase().contains(q);
                    if (!matchCourse && !matchRoom) return false;
                  }
                  return true;
                }).toList();

                filtered.sort((a, b) {
                  final dayComp = a.dayOfWeek.compareTo(b.dayOfWeek);
                  if (dayComp != 0) return dayComp;
                  return a.startTime.compareTo(b.startTime);
                });

                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.calendar_today_outlined, size: 48, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        Text(
                          _selectedDay > 0
                              ? 'Aucun cours le ${days[_selectedDay]}.'
                              : 'Aucun cours trouvé.',
                          style: const TextStyle(color: AppTheme.textMuted),
                        ),
                      ],
                    ),
                  );
                }

                final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

                return ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final session = filtered[index];
                    final dayName = session.dayOfWeek >= 1 && session.dayOfWeek <= 6
                        ? days[session.dayOfWeek]
                        : 'Jour ${session.dayOfWeek}';

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: Color(0xFFE5E7EB)),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.seedStudent.withOpacity(0.35),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.school_rounded, color: AppTheme.textCharcoal),
                        ),
                        title: Text(
                          session.courseId,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '$dayName  •  ${session.startTime} - ${session.endTime}  •  Salle ${session.room}',
                          style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
                        ),
                        trailing: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.seedStudent,
                            foregroundColor: AppTheme.textCharcoal,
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
