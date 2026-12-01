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
  int _selectedDay = 0; // 0 = Tous, 1..6 = Lun..Sam
  String? _selectedClass;
  String _searchQuery = '';
  final TimetableService _timetableService = TimetableService();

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
    // Default to today if Mon..Sat (1..6), else Tous (0)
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
          // Search + Class filter
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search, size: 20),
                    hintText: 'Rechercher un cours, salle...',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val.toLowerCase().trim()),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: StreamBuilder<List<SessionModel>>(
                  stream: _timetableService.getSessionsForTeacher(user.uid),
                  builder: (context, snapshot) {
                    final allSessions = snapshot.data ?? [];
                    final availableClasses = allSessions
                        .map((s) => s.classId)
                        .toSet()
                        .toList()
                      ..sort();

                    return DropdownButtonFormField<String?>(
                      value: _selectedClass,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Classe',
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('Toutes')),
                        ...availableClasses.map((c) => DropdownMenuItem(
                              value: c,
                              child: Text(c.toUpperCase()),
                            )),
                      ],
                      onChanged: (val) => setState(() => _selectedClass = val),
                    );
                  },
                ),
              ),
            ],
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
                    selectedColor: AppTheme.seedTeacher,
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

          Expanded(
            child: StreamBuilder<List<SessionModel>>(
              stream: _timetableService.getSessionsForTeacher(user.uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final sessions = snapshot.data ?? [];
                var filtered = sessions.where((s) {
                  // Day filter (0 = all)
                  if (_selectedDay > 0 && s.dayOfWeek != _selectedDay) return false;
                  // Class filter
                  if (_selectedClass != null && s.classId.toLowerCase() != _selectedClass!.toLowerCase()) {
                    return false;
                  }
                  // Search query
                  if (_searchQuery.isNotEmpty) {
                    final q = _searchQuery;
                    final matchCourse = s.courseId.toLowerCase().contains(q);
                    final matchRoom = s.room.toLowerCase().contains(q);
                    final matchClass = s.classId.toLowerCase().contains(q);
                    if (!matchCourse && !matchRoom && !matchClass) return false;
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
                        Icon(Icons.calendar_month_outlined, size: 48, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        Text(
                          _selectedDay > 0
                              ? 'Aucun cours trouvé pour le ${days[_selectedDay]}.'
                              : 'Aucun cours trouvé avec ces filtres.',
                          style: const TextStyle(color: AppTheme.textMuted),
                        ),
                      ],
                    ),
                  );
                }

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
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.seedTeacher.withOpacity(0.35),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.co_present_rounded, color: AppTheme.textCharcoal),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                session.courseId,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.seedTeacher.withOpacity(0.3),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                session.classId.toUpperCase(),
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4.0),
                          child: Text(
                            '$dayName  •  ${session.startTime} - ${session.endTime}  •  Salle ${session.room}',
                            style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
                          ),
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
