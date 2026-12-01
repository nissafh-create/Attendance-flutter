import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/interactive_timetable.dart';
import '../../models/attendance_model.dart';
import '../../models/audit_log_model.dart';
import '../../models/course_model.dart';
import '../../models/school_class_model.dart';
import '../../models/session_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/audit_service.dart';
import '../../services/auth_service.dart';
import '../../services/timetable_service.dart';

class DirectorTimetableScreen extends StatefulWidget {
  const DirectorTimetableScreen({super.key});

  @override
  State<DirectorTimetableScreen> createState() =>
      _DirectorTimetableScreenState();
}

class _DirectorTimetableScreenState extends State<DirectorTimetableScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TimetableService _timetableService = TimetableService();
  final AuthService _authService = AuthService();
  final AuditService _auditService = AuditService();

  // Filters for Sessions tab
  String? _sessionClassFilter;
  String? _sessionTeacherFilter;
  String? _sessionRoomFilter;
  String _sessionSearch = '';

  // Filters for Classes tab
  String _classYearFilter = 'all';
  String _classSectionFilter = 'all';
  String _classSearch = '';

  // Filters for Courses tab
  String _courseSearch = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final director = context.watch<AuthProvider>().currentUser;
    if (director == null) return const SizedBox();

    return Column(
      children: [
        TabBar(
          controller: _tabController,
          labelColor: AppTheme.textCharcoal,
          indicatorColor: AppTheme.seedDirector,
          tabs: const [
            Tab(text: 'Séances'),
            Tab(text: 'Classes'),
            Tab(text: 'Cours'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildSessionsTab(director),
              _buildClassesTab(director),
              _buildCoursesTab(director),
            ],
          ),
        ),
      ],
    );
  }

  // --- SESSIONS TAB (Interactive Timetable) ---
  Widget _buildSessionsTab(UserModel director) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: StreamBuilder<List<UserModel>>(
        stream: _authService.getUsersStream(),
        builder: (context, usersSnap) {
          final allUsers = usersSnap.data ?? [];
          final teachers =
              allUsers.where((u) => u.role == UserRole.teacher).toList();
          final students =
              allUsers.where((u) => u.role == UserRole.student).toList();

          final teacherNames = {
            for (final t in teachers) t.uid: t.fullName,
          };
          final classCounts = <String, int>{};
          for (final st in students) {
            if (st.classId != null) {
              classCounts.update(st.classId!, (v) => v + 1, ifAbsent: () => 1);
            }
          }

          return StreamBuilder<List<SessionModel>>(
            stream: _timetableService.getAllSessionsStream(),
            builder: (context, sessionSnap) {
              final allSessions = sessionSnap.data ?? [];
              final availableRooms = allSessions
                  .map((s) => s.room)
                  .where((r) => r.trim().isNotEmpty)
                  .toSet()
                  .toList()
                ..sort();

              var filtered = allSessions.where((s) {
                if (_sessionClassFilter != null &&
                    _sessionClassFilter!.isNotEmpty &&
                    s.classId.toLowerCase() !=
                        _sessionClassFilter!.toLowerCase()) {
                  return false;
                }
                if (_sessionTeacherFilter != null &&
                    _sessionTeacherFilter!.isNotEmpty &&
                    s.teacherId != _sessionTeacherFilter) {
                  return false;
                }
                if (_sessionRoomFilter != null &&
                    _sessionRoomFilter!.isNotEmpty &&
                    s.room.toLowerCase() != _sessionRoomFilter!.toLowerCase()) {
                  return false;
                }
                if (_sessionSearch.isNotEmpty) {
                  final tName =
                      (teacherNames[s.teacherId] ?? '').toLowerCase();
                  return s.courseId.toLowerCase().contains(_sessionSearch) ||
                      s.classId.toLowerCase().contains(_sessionSearch) ||
                      s.room.toLowerCase().contains(_sessionSearch) ||
                      tName.contains(_sessionSearch);
                }
                return true;
              }).toList();

              return InteractiveTimetable(
                currentUser: director,
                sessions: filtered,
                isLoading:
                    sessionSnap.connectionState == ConnectionState.waiting,
                errorMessage: sessionSnap.hasError
                    ? 'Erreur de chargement des séances.'
                    : null,
                teacherNames: teacherNames,
                classStudentCounts: classCounts,
                filterBar: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.search),
                              hintText: 'Rechercher par cours, classe, salle...',
                              isDense: true,
                            ),
                            onChanged: (val) => setState(
                                () => _sessionSearch = val.toLowerCase()),
                          ),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text(AppStrings.addSession),
                          onPressed: () => _openAddSessionDialog(director),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        // Class Filter
                        Expanded(
                          child: StreamBuilder<List<SchoolClassModel>>(
                            stream: _timetableService.getClassesStream(),
                            builder: (context, snapClasses) {
                              final classes = snapClasses.data ?? [];
                              return DropdownButtonFormField<String?>(
                                value: classes.any((c) => c.name == _sessionClassFilter)
                                    ? _sessionClassFilter
                                    : null,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Classe',
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 10,
                                  ),
                                ),
                                items: [
                                  const DropdownMenuItem(
                                    value: null,
                                    child: Text('Toutes classes'),
                                  ),
                                  ...classes.map(
                                    (c) => DropdownMenuItem(
                                      value: c.name,
                                      child: Text(c.name.toUpperCase()),
                                    ),
                                  ),
                                ],
                                onChanged: (val) =>
                                    setState(() => _sessionClassFilter = val),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Teacher Filter
                        Expanded(
                          child: DropdownButtonFormField<String?>(
                            value: teachers.any((t) => t.uid == _sessionTeacherFilter)
                                ? _sessionTeacherFilter
                                : null,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Enseignant',
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                            ),
                            items: [
                              const DropdownMenuItem(
                                value: null,
                                child: Text('Tous profs'),
                              ),
                              ...teachers.map(
                                (t) => DropdownMenuItem(
                                  value: t.uid,
                                  child: Text(
                                    t.fullName,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                            onChanged: (val) =>
                                setState(() => _sessionTeacherFilter = val),
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Room Filter
                        Expanded(
                          child: DropdownButtonFormField<String?>(
                            value: availableRooms.contains(_sessionRoomFilter)
                                ? _sessionRoomFilter
                                : null,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Salle',
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                            ),
                            items: [
                              const DropdownMenuItem(
                                value: null,
                                child: Text('Toutes salles'),
                              ),
                              ...availableRooms.map(
                                (r) => DropdownMenuItem(
                                  value: r,
                                  child: Text(
                                    r,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                            onChanged: (val) =>
                                setState(() => _sessionRoomFilter = val),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                onEmptySlotTap: (dayOfWeek, startTime, endTime, date) {
                  _openAddSessionDialog(
                    director,
                    initialDay: dayOfWeek,
                    initialStart: startTime,
                    initialEnd: endTime,
                  );
                },
                onSessionTap: (session, sessionDate, dateStr, timing, sessAtt) {
                  _openDirectorSessionDetails(
                    director: director,
                    session: session,
                    dateStr: dateStr,
                    teacherName:
                        teacherNames[session.teacherId] ?? 'Enseignant',
                    sessAtt: sessAtt,
                    totalClassStudents: classCounts[session.classId] ?? 0,
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  void _openDirectorSessionDetails({
    required UserModel director,
    required SessionModel session,
    required String dateStr,
    required String teacherName,
    required List<AttendanceModel> sessAtt,
    required int totalClassStudents,
  }) {
    final presentCount = sessAtt.where((a) => a.status == 'present').length;
    final absentCount = sessAtt.where((a) => a.status == 'absent').length;
    final lateCount = sessAtt.where((a) => a.status == 'late').length;
    final excusedCount = sessAtt.where((a) => a.status == 'excused').length;

    showAdaptiveSessionPanel(
      context: context,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          16,
          24,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.seedDirector.withOpacity(0.35),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.event_note_rounded,
                      size: 22, color: AppTheme.textCharcoal),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.courseId,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Classe ${session.classId.toUpperCase()}  •  $teacherName',
                        style: const TextStyle(
                            fontSize: 13, color: AppTheme.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Date : $dateStr  •  ${session.startTime} – ${session.endTime}  •  Salle ${session.room}',
              style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 14),
            const Divider(),
            const SizedBox(height: 10),

            Text(
              'Résumé de présence ($dateStr) — ${sessAtt.length}/$totalClassStudents enregistrés',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _statChip('Présents: $presentCount', AppTheme.statusPresentBg,
                    AppTheme.statusPresentText),
                _statChip('Absents: $absentCount', AppTheme.statusAbsentBg,
                    AppTheme.statusAbsentText),
                _statChip('Retards: $lateCount', AppTheme.statusLateBg,
                    AppTheme.statusLateText),
                _statChip('Excusés: $excusedCount', AppTheme.statusExcusedBg,
                    AppTheme.statusExcusedText),
              ],
            ),
            const SizedBox(height: 14),

            const Text(
              'Historique d\'audit de la séance :',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            const SizedBox(height: 6),
            StreamBuilder<List<AuditLogModel>>(
              stream: _auditService.getAuditLogsStream(limit: 80),
              builder: (context, logSnap) {
                final logs = (logSnap.data ?? [])
                    .where((l) =>
                        l.targetId == session.id ||
                        l.targetId == '${session.id}_$dateStr')
                    .take(4)
                    .toList();
                if (logs.isEmpty) {
                  return const Text(
                    'Aucune entrée d\'audit récente pour cette séance.',
                    style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                  );
                }
                return Column(
                  children: logs
                      .map((l) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              children: [
                                const Icon(Icons.history_rounded,
                                    size: 14, color: AppTheme.textMuted),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '${DateFormat('dd/MM HH:mm').format(l.timestamp)} • ${l.actorName} (${l.action})',
                                    style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppTheme.textMuted),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ))
                      .toList(),
                );
              },
            ),
            const SizedBox(height: 18),

            // Edit / Delete actions
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    label: const Text('Modifier / Déplacer'),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _openAddSessionDialog(director, existingSession: session);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.delete_outline, size: 17),
                    label: const Text('Supprimer'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.statusAbsentBg,
                      foregroundColor: AppTheme.statusAbsentText,
                    ),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await _timetableService.deleteSession(
                          session.id, director);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Séance supprimée.')),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statChip(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
      child: Text(
        label,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: fg),
      ),
    );
  }

  // --- CLASSES TAB ---
  Widget _buildClassesTab(UserModel director) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search + Add Button
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Rechercher une classe (ex: ti11, dsi21)...',
                    isDense: true,
                  ),
                  onChanged: (val) =>
                      setState(() => _classSearch = val.toLowerCase()),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Ajouter une classe'),
                onPressed: () => _openAddClassDialog(director),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Dropdown filters row: Year & Section
          Row(
            children: [
              // Year Filter Dropdown
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _classYearFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Filtrer par année',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'all',
                      child: Text('Toutes les années'),
                    ),
                    DropdownMenuItem(
                      value: '1st year',
                      child: Text('1ère année (1st year)'),
                    ),
                    DropdownMenuItem(
                      value: '2nd year',
                      child: Text('2ème année (2nd year)'),
                    ),
                    DropdownMenuItem(
                      value: '3rd year',
                      child: Text('3ème année (3rd year)'),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _classYearFilter = val);
                  },
                ),
              ),
              const SizedBox(width: 12),

              // Section Filter Dropdown
              Expanded(
                child: StreamBuilder<List<String>>(
                  stream: _timetableService.getSectionsStream(),
                  builder: (context, snapSections) {
                    final sections = [
                      'all',
                      ...(snapSections.data ??
                          TimetableService.defaultSections),
                    ];
                    final currentValue = sections.contains(_classSectionFilter)
                        ? _classSectionFilter
                        : 'all';

                    return DropdownButtonFormField<String>(
                      value: currentValue,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Filtrer par filière / section',
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      items: sections.map((sec) {
                        return DropdownMenuItem(
                          value: sec,
                          child: Text(
                            sec == 'all' ? 'Toutes les filières' : sec,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _classSectionFilter = val;
                            // If selecting Information Technology, auto-reset year to 'all' if user had 2nd/3rd year selected
                            if (val.toLowerCase().contains('technology') &&
                                (_classYearFilter == '2nd year' ||
                                    _classYearFilter == '3rd year')) {
                              _classYearFilter = 'all';
                            }
                          });
                        }
                      },
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Classes List
          Expanded(
            child: StreamBuilder<List<SchoolClassModel>>(
              stream: _timetableService.getClassesStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                var classes = snapshot.data ?? [];

                // Year filter
                if (_classYearFilter != 'all') {
                  classes = classes
                      .where(
                        (c) =>
                            c.year.trim().toLowerCase() ==
                            _classYearFilter.trim().toLowerCase(),
                      )
                      .toList();
                }

                // Section filter
                if (_classSectionFilter != 'all') {
                  classes = classes.where((c) {
                    final cSec = c.section.trim().toLowerCase();
                    final fSec = _classSectionFilter.trim().toLowerCase();
                    return cSec == fSec ||
                        cSec.contains(fSec) ||
                        fSec.contains(cSec);
                  }).toList();
                }

                // Search query
                if (_classSearch.isNotEmpty) {
                  classes = classes
                      .where(
                        (c) =>
                            c.name.toLowerCase().contains(_classSearch) ||
                            c.section.toLowerCase().contains(_classSearch),
                      )
                      .toList();
                }

                classes.sort((a, b) => a.name.compareTo(b.name));

                if (classes.isEmpty) {
                  return const Center(
                    child: Text(
                      'Aucune classe ne correspond aux filtres.',
                      style: TextStyle(color: AppTheme.textMuted),
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: classes.length,
                  itemBuilder: (context, index) {
                    final c = classes[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3E8FF),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            c.year.contains('1')
                                ? '1ère'
                                : (c.year.contains('2') ? '2ème' : '3ème'),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: Color(0xFF6B21A8),
                            ),
                          ),
                        ),
                        title: Row(
                          children: [
                            Flexible(
                              child: Text(
                                c.name.toUpperCase(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                c.year,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF475569),
                                ),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Text(
                          c.section,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.textMuted,
                          ),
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

  // --- COURSES TAB ---
  Widget _buildCoursesTab(UserModel director) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: Search + Actions
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Rechercher une matière / cours...',
                    isDense: true,
                  ),
                  onChanged: (val) =>
                      setState(() => _courseSearch = val.toLowerCase().trim()),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Ajouter un cours'),
                onPressed: () => _openAddCourseDialog(director),
              ),
            ],
          ),
          const SizedBox(height: 16),

          Expanded(
            child: StreamBuilder<List<UserModel>>(
              stream: _authService.getUsersStream(roleFilter: UserRole.teacher),
              builder: (context, snapTeachers) {
                final teachers = snapTeachers.data ?? [];
                final teacherMap = {
                  for (final t in teachers) t.uid: t.fullName,
                };

                return StreamBuilder<List<CourseModel>>(
                  stream: _timetableService.getCoursesStream(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    var courses = snapshot.data ?? [];
                    if (_courseSearch.isNotEmpty) {
                      courses = courses.where((c) {
                        final tName = teacherMap[c.teacherId] ?? '';
                        return c.name.toLowerCase().contains(_courseSearch) ||
                            tName.toLowerCase().contains(_courseSearch) ||
                            c.classIds.any(
                              (cls) =>
                                  cls.toLowerCase().contains(_courseSearch),
                            );
                      }).toList();
                    }

                    courses.sort((a, b) => a.name.compareTo(b.name));

                    if (courses.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.menu_book_outlined,
                              size: 48,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Aucun cours configuré.',
                              style: TextStyle(color: AppTheme.textMuted),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      itemCount: courses.length,
                      itemBuilder: (context, index) {
                        final c = courses[index];
                        final teacherName =
                            teacherMap[c.teacherId] ?? 'Enseignant non assigné';

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: const BorderSide(color: Color(0xFFEEF0F4)),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: AppTheme.seedDirector
                                            .withOpacity(0.35),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Icon(
                                        Icons.menu_book_rounded,
                                        size: 20,
                                        color: AppTheme.textCharcoal,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            c.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.co_present_rounded,
                                                size: 14,
                                                color: AppTheme.textMuted,
                                              ),
                                              const SizedBox(width: 4),
                                              Expanded(
                                                child: Text(
                                                  teacherName,
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    color: AppTheme.textMuted,
                                                  ),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'Classes assignées :',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: c.classIds.map((cls) {
                                    return Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF1F5F9),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        cls.toUpperCase(),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF334155),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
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

  void _openAddClassDialog(UserModel director) {
    final nameCtrl = TextEditingController();
    String selectedYear = TimetableService.defaultYears.first;
    String selectedSection = TimetableService.defaultSections.first;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Nouvelle Classe'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nom de la classe (ex: ti11, dsi21)',
                    ),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    value: selectedYear,
                    decoration: const InputDecoration(
                      labelText: 'Année / Niveau',
                    ),
                    items: TimetableService.defaultYears
                        .map((y) => DropdownMenuItem(value: y, child: Text(y)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setDialogState(() => selectedYear = val);
                    },
                  ),
                  const SizedBox(height: 14),
                  StreamBuilder<List<String>>(
                    stream: _timetableService.getSectionsStream(),
                    builder: (context, snap) {
                      final sections =
                          snap.data ?? TimetableService.defaultSections;
                      if (!sections.contains(selectedSection)) {
                        selectedSection = sections.first;
                      }
                      return DropdownButtonFormField<String>(
                        value: selectedSection,
                        decoration: const InputDecoration(
                          labelText: 'Filière / Section',
                        ),
                        items: sections
                            .map(
                              (s) => DropdownMenuItem(value: s, child: Text(s)),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null)
                            setDialogState(() => selectedSection = val);
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(AppStrings.cancel),
              ),
              ElevatedButton(
                onPressed: () async {
                  final name = nameCtrl.text.trim();
                  if (name.isEmpty) return;
                  Navigator.pop(ctx);
                  await _timetableService.createClass(
                    name,
                    selectedYear,
                    selectedSection,
                    director,
                  );
                },
                child: const Text(AppStrings.save),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openAddCourseDialog(UserModel director) {
    final nameCtrl = TextEditingController();
    String? teacherId;
    final selectedClasses = <String>{};

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Nouveau Cours'),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nom du cours (ex: Mathématiques)',
                      ),
                    ),
                    const SizedBox(height: 14),
                    StreamBuilder<List<UserModel>>(
                      stream: _authService.getUsersStream(
                        roleFilter: UserRole.teacher,
                      ),
                      builder: (context, snap) {
                        final teachers = snap.data ?? [];
                        return DropdownButtonFormField<String>(
                          value: teacherId,
                          decoration: const InputDecoration(
                            labelText: 'Enseignant responsable',
                          ),
                          items: teachers
                              .map(
                                (t) => DropdownMenuItem(
                                  value: t.uid,
                                  child: Text(t.fullName),
                                ),
                              )
                              .toList(),
                          onChanged: (val) => setDialogState(() => teacherId = val),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Classes concernées (${selectedClasses.length}) :',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        StreamBuilder<List<SchoolClassModel>>(
                          stream: _timetableService.getClassesStream(),
                          builder: (context, snap) {
                            final classes = snap.data ?? [];
                            final allSelected = classes.isNotEmpty &&
                                selectedClasses.length == classes.length;
                            return TextButton(
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(50, 30),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: () {
                                setDialogState(() {
                                  if (allSelected) {
                                    selectedClasses.clear();
                                  } else {
                                    selectedClasses.addAll(classes.map((c) => c.name));
                                  }
                                });
                              },
                              child: Text(
                                allSelected ? 'Désélectionner tout' : 'Tout sélectionner',
                                style: const TextStyle(fontSize: 11),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    StreamBuilder<List<SchoolClassModel>>(
                      stream: _timetableService.getClassesStream(),
                      builder: (context, snap) {
                        if (snap.connectionState == ConnectionState.waiting) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(8.0),
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          );
                        }
                        final classes = snap.data ?? [];
                        if (classes.isEmpty) {
                          return const Text(
                            'Aucune classe trouvée.',
                            style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                          );
                        }
                        classes.sort((a, b) => a.name.compareTo(b.name));

                        return Container(
                          constraints: const BoxConstraints(maxHeight: 180),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: SingleChildScrollView(
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: classes.map((c) {
                                final isSelected = selectedClasses.contains(c.name);
                                return FilterChip(
                                  label: Text(
                                    c.name.toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                      color: isSelected ? const Color(0xFF1E1B4B) : Colors.black87,
                                    ),
                                  ),
                                  selected: isSelected,
                                  selectedColor: const Color(0xFFC7D2FE),
                                  backgroundColor: const Color(0xFFF1F5F9),
                                  checkmarkColor: const Color(0xFF1E1B4B),
                                  onSelected: (val) {
                                    setDialogState(() {
                                      if (val) {
                                        selectedClasses.add(c.name);
                                      } else {
                                        selectedClasses.remove(c.name);
                                      }
                                    });
                                  },
                                );
                              }).toList(),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(AppStrings.cancel),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty) return;
                  Navigator.pop(ctx);
                  await _timetableService.createCourse(
                    nameCtrl.text.trim(),
                    teacherId ?? director.uid,
                    selectedClasses.toList(),
                    director,
                  );
                },
                child: const Text(AppStrings.save),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openAddSessionDialog(
    UserModel director, {
    int? initialDay,
    String? initialStart,
    String? initialEnd,
    SessionModel? existingSession,
  }) {
    final isEdit = existingSession != null;
    String? selectedCourse = existingSession?.courseId;
    String? selectedClass = existingSession?.classId;
    String? selectedTeacher = existingSession?.teacherId;
    final roomCtrl = TextEditingController(
      text: existingSession?.room ?? 'Salle 101',
    );
    int dayOfWeek = existingSession?.dayOfWeek ?? initialDay ?? 1;
    final startCtrl = TextEditingController(
      text: existingSession?.startTime ?? initialStart ?? '08:30',
    );
    final endCtrl = TextEditingController(
      text: existingSession?.endTime ?? initialEnd ?? '10:30',
    );

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text(isEdit ? 'Modifier / Déplacer la séance' : AppStrings.addSession),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  StreamBuilder<List<CourseModel>>(
                    stream: _timetableService.getCoursesStream(),
                    builder: (context, snap) {
                      final courses = snap.data ?? [];
                      return DropdownButtonFormField<String>(
                        value: courses.any((c) => c.name == selectedCourse)
                            ? selectedCourse
                            : null,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Cours'),
                        items: courses
                            .map(
                              (c) => DropdownMenuItem(
                                value: c.name,
                                child: Text(
                                  c.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          setDialogState(() {
                            selectedCourse = v;
                            final match = courses.where((c) => c.name == v).toList();
                            if (match.isNotEmpty) {
                              selectedTeacher ??= match.first.teacherId;
                            }
                          });
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  StreamBuilder<List<SchoolClassModel>>(
                    stream: _timetableService.getClassesStream(),
                    builder: (context, snap) {
                      final classes = snap.data ?? [];
                      return DropdownButtonFormField<String>(
                        value: classes.any((c) => c.name == selectedClass)
                            ? selectedClass
                            : null,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Classe'),
                        items: classes
                            .map(
                              (c) => DropdownMenuItem(
                                value: c.name,
                                child: Text(c.name.toUpperCase()),
                              ),
                            )
                            .toList(),
                        onChanged: (v) =>
                            setDialogState(() => selectedClass = v),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  StreamBuilder<List<UserModel>>(
                    stream: _authService.getUsersStream(
                      roleFilter: UserRole.teacher,
                    ),
                    builder: (context, snap) {
                      final teachers = snap.data ?? [];
                      return DropdownButtonFormField<String>(
                        value: teachers.any((t) => t.uid == selectedTeacher)
                            ? selectedTeacher
                            : null,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Enseignant',
                        ),
                        items: teachers
                            .map(
                              (t) => DropdownMenuItem(
                                value: t.uid,
                                child: Text(
                                  t.fullName,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) =>
                            setDialogState(() => selectedTeacher = v),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    value: dayOfWeek,
                    decoration: const InputDecoration(
                      labelText: 'Jour de la semaine',
                    ),
                    items: const [
                      DropdownMenuItem(value: 1, child: Text('Lundi')),
                      DropdownMenuItem(value: 2, child: Text('Mardi')),
                      DropdownMenuItem(value: 3, child: Text('Mercredi')),
                      DropdownMenuItem(value: 4, child: Text('Jeudi')),
                      DropdownMenuItem(value: 5, child: Text('Vendredi')),
                      DropdownMenuItem(value: 6, child: Text('Samedi')),
                    ],
                    onChanged: (v) => setDialogState(() => dayOfWeek = v ?? 1),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: startCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Début (HH:mm)',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: endCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Fin (HH:mm)',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: roomCtrl,
                    decoration: const InputDecoration(labelText: 'Salle'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(AppStrings.cancel),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (selectedCourse == null || selectedClass == null) return;
                  Navigator.pop(ctx);
                  final newModel = SessionModel(
                    id: existingSession?.id ?? '',
                    courseId: selectedCourse!,
                    classId: selectedClass!,
                    teacherId: selectedTeacher ?? director.uid,
                    room: roomCtrl.text.trim(),
                    dayOfWeek: dayOfWeek,
                    startTime: startCtrl.text.trim(),
                    endTime: endCtrl.text.trim(),
                    recurring: existingSession?.recurring ?? true,
                    date: existingSession?.date,
                  );
                  if (isEdit) {
                    await _timetableService.updateSession(
                      existingSession,
                      newModel,
                      director,
                    );
                  } else {
                    await _timetableService.createSession(newModel, director);
                  }
                },
                child: const Text(AppStrings.save),
              ),
            ],
          );
        },
      ),
    );
  }
}
