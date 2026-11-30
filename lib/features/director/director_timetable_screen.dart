import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/course_model.dart';
import '../../models/school_class_model.dart';
import '../../models/session_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/auth_service.dart';
import '../../services/timetable_service.dart';

class DirectorTimetableScreen extends StatefulWidget {
  const DirectorTimetableScreen({super.key});

  @override
  State<DirectorTimetableScreen> createState() => _DirectorTimetableScreenState();
}

class _DirectorTimetableScreenState extends State<DirectorTimetableScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TimetableService _timetableService = TimetableService();
  final AuthService _authService = AuthService();

  // Filters for Sessions tab
  int _sessionDayFilter = 0; // 0 = Tous, 1..6 = Lun..Sam
  String? _sessionClassFilter;
  String? _sessionTeacherFilter;
  String _sessionSearch = '';

  // Filters for Classes tab
  String _classYearFilter = 'all';
  String _classSectionFilter = 'all';
  String _classSearch = '';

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

  // --- SESSIONS TAB ---
  Widget _buildSessionsTab(UserModel director) {
    const days = ['Tous', 'Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam'];

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: Search + Add button
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Rechercher par cours, classe, salle...',
                    isDense: true,
                  ),
                  onChanged: (val) => setState(() => _sessionSearch = val.toLowerCase()),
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
          const SizedBox(height: 12),

          // Day Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(days.length, (idx) {
                final isSelected = _sessionDayFilter == idx;
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ChoiceChip(
                    label: Text(days[idx]),
                    selected: isSelected,
                    selectedColor: AppTheme.seedDirector.withOpacity(0.5),
                    onSelected: (val) {
                      if (val) setState(() => _sessionDayFilter = idx);
                    },
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 10),

          // Dropdown filters row: Class & Teacher
          Row(
            children: [
              // Class Filter
              Expanded(
                child: StreamBuilder<List<SchoolClassModel>>(
                  stream: _timetableService.getClassesStream(),
                  builder: (context, snapClasses) {
                    final classes = snapClasses.data ?? [];
                    return DropdownButtonFormField<String?>(
                      value: _sessionClassFilter,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Filtrer par classe',
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('Toutes les classes')),
                        ...classes.map((c) => DropdownMenuItem(
                              value: c.name,
                              child: Text(c.name.toUpperCase()),
                            )),
                      ],
                      onChanged: (val) => setState(() => _sessionClassFilter = val),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),

              // Teacher Filter
              Expanded(
                child: StreamBuilder<List<UserModel>>(
                  stream: _authService.getUsersStream(roleFilter: UserRole.teacher),
                  builder: (context, snapTeachers) {
                    final teachers = snapTeachers.data ?? [];
                    return DropdownButtonFormField<String?>(
                      value: _sessionTeacherFilter,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Filtrer par enseignant',
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('Tous les enseignants')),
                        ...teachers.map((t) => DropdownMenuItem(
                              value: t.uid,
                              child: Text(t.fullName, overflow: TextOverflow.ellipsis),
                            )),
                      ],
                      onChanged: (val) => setState(() => _sessionTeacherFilter = val),
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Sessions Stream & Filtered List
          Expanded(
            child: StreamBuilder<List<SessionModel>>(
              stream: _timetableService.getAllSessionsStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                var sessions = snapshot.data ?? [];

                // Filter by Day
                if (_sessionDayFilter > 0) {
                  sessions = sessions.where((s) => s.dayOfWeek == _sessionDayFilter).toList();
                }

                // Filter by Class
                if (_sessionClassFilter != null && _sessionClassFilter!.isNotEmpty) {
                  sessions = sessions
                      .where((s) => s.classId.toLowerCase() == _sessionClassFilter!.toLowerCase())
                      .toList();
                }

                // Filter by Teacher
                if (_sessionTeacherFilter != null && _sessionTeacherFilter!.isNotEmpty) {
                  sessions = sessions.where((s) => s.teacherId == _sessionTeacherFilter).toList();
                }

                // Filter by search
                if (_sessionSearch.isNotEmpty) {
                  sessions = sessions.where((s) {
                    return s.courseId.toLowerCase().contains(_sessionSearch) ||
                        s.classId.toLowerCase().contains(_sessionSearch) ||
                        s.room.toLowerCase().contains(_sessionSearch);
                  }).toList();
                }

                // Sort by day then by start time
                sessions.sort((a, b) {
                  final dayComp = a.dayOfWeek.compareTo(b.dayOfWeek);
                  if (dayComp != 0) return dayComp;
                  return a.startTime.compareTo(b.startTime);
                });

                if (sessions.isEmpty) {
                  return const Center(
                    child: Text(
                      'Aucune séance ne correspond aux filtres.',
                      style: TextStyle(color: AppTheme.textMuted),
                    ),
                  );
                }

                const dayLabels = ['', 'Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi', 'Dimanche'];

                return ListView.builder(
                  itemCount: sessions.length,
                  itemBuilder: (context, index) {
                    final s = sessions[index];
                    final dayText = s.dayOfWeek >= 1 && s.dayOfWeek <= 7 ? dayLabels[s.dayOfWeek] : '';

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppTheme.seedDirector.withOpacity(0.35),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                dayText.substring(0, 3),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              Text(
                                s.startTime,
                                style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
                              ),
                            ],
                          ),
                        ),
                        title: Row(
                          children: [
                            Text(
                              s.courseId,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE0E7FF),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                s.classId.toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF3730A3),
                                ),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Text(
                          '${s.startTime} - ${s.endTime}  •  Salle ${s.room}',
                          style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: AppTheme.statusAbsentText),
                          onPressed: () => _timetableService.deleteSession(s.id, director),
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

  // --- CLASSES TAB ---
  Widget _buildClassesTab(UserModel director) {
    const years = ['all', '1st year', '2nd year', '3rd year'];
    const yearLabels = ['Toutes les années', '1ère année (1st year)', '2ème année (2nd year)', '3ème année (3rd year)'];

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
                  onChanged: (val) => setState(() => _classSearch = val.toLowerCase()),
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

          // Year Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(years.length, (idx) {
                final isSelected = _classYearFilter == years[idx];
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ChoiceChip(
                    label: Text(yearLabels[idx]),
                    selected: isSelected,
                    selectedColor: AppTheme.seedDirector.withOpacity(0.5),
                    onSelected: (val) {
                      if (val) setState(() => _classYearFilter = years[idx]);
                    },
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 10),

          // Section Filter Chips
          StreamBuilder<List<String>>(
            stream: _timetableService.getSectionsStream(),
            builder: (context, snapSections) {
              final sections = ['all', ...(snapSections.data ?? TimetableService.defaultSections)];
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: sections.map((sec) {
                    final isSelected = _classSectionFilter == sec;
                    final label = sec == 'all' ? 'Toutes les filières' : sec;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: FilterChip(
                        label: Text(label),
                        selected: isSelected,
                        selectedColor: const Color(0xFFE2DCF7),
                        onSelected: (val) {
                          setState(() => _classSectionFilter = val ? sec : 'all');
                        },
                      ),
                    );
                  }).toList(),
                ),
              );
            },
          ),
          const SizedBox(height: 14),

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
                  classes = classes.where((c) => c.year.toLowerCase() == _classYearFilter.toLowerCase()).toList();
                }

                // Section filter
                if (_classSectionFilter != 'all') {
                  classes = classes.where((c) => c.section.toLowerCase() == _classSectionFilter.toLowerCase()).toList();
                }

                // Search query
                if (_classSearch.isNotEmpty) {
                  classes = classes
                      .where((c) =>
                          c.name.toLowerCase().contains(_classSearch) ||
                          c.section.toLowerCase().contains(_classSearch))
                      .toList();
                }

                classes.sort((a, b) => a.name.compareTo(b.name));

                if (classes.isEmpty) {
                  return const Center(
                    child: Text('Aucune classe ne correspond aux filtres.', style: TextStyle(color: AppTheme.textMuted)),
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
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3E8FF),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            c.year.contains('1') ? '1ère' : (c.year.contains('2') ? '2ème' : '3ème'),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF6B21A8)),
                          ),
                        ),
                        title: Row(
                          children: [
                            Text(
                              c.name.toUpperCase(),
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                c.year,
                                style: const TextStyle(fontSize: 11, color: Color(0xFF475569)),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Text(
                          c.section,
                          style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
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
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Matières et Cours',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Ajouter un cours'),
                onPressed: () => _openAddCourseDialog(director),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder<List<CourseModel>>(
              stream: _timetableService.getCoursesStream(),
              builder: (context, snapshot) {
                final courses = snapshot.data ?? [];
                if (courses.isEmpty) {
                  return const Center(
                    child: Text('Aucun cours configuré.', style: TextStyle(color: AppTheme.textMuted)),
                  );
                }

                return ListView.builder(
                  itemCount: courses.length,
                  itemBuilder: (context, index) {
                    final c = courses[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: const Icon(Icons.book_outlined, color: Color(0xFF4C458A)),
                        title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('Classes: ${c.classIds.join(", ")}'),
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
                    decoration: const InputDecoration(labelText: 'Nom de la classe (ex: ti11, dsi21)'),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    value: selectedYear,
                    decoration: const InputDecoration(labelText: 'Année / Niveau'),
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
                      final sections = snap.data ?? TimetableService.defaultSections;
                      if (!sections.contains(selectedSection)) {
                        selectedSection = sections.first;
                      }
                      return DropdownButtonFormField<String>(
                        value: selectedSection,
                        decoration: const InputDecoration(labelText: 'Filière / Section'),
                        items: sections
                            .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) setDialogState(() => selectedSection = val);
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text(AppStrings.cancel)),
              ElevatedButton(
                onPressed: () async {
                  final name = nameCtrl.text.trim();
                  if (name.isEmpty) return;
                  Navigator.pop(ctx);
                  await _timetableService.createClass(name, selectedYear, selectedSection, director);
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

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Nouveau Cours'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nom du cours (ex: Mathématiques)')),
                const SizedBox(height: 14),
                StreamBuilder<List<UserModel>>(
                  stream: _authService.getUsersStream(roleFilter: UserRole.teacher),
                  builder: (context, snap) {
                    final teachers = snap.data ?? [];
                    return DropdownButtonFormField<String>(
                      value: teacherId,
                      decoration: const InputDecoration(labelText: 'Enseignant responsable'),
                      items: teachers.map((t) => DropdownMenuItem(value: t.uid, child: Text(t.fullName))).toList(),
                      onChanged: (val) => setDialogState(() => teacherId = val),
                    );
                  },
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text(AppStrings.cancel)),
              ElevatedButton(
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty) return;
                  Navigator.pop(ctx);
                  await _timetableService.createCourse(
                    nameCtrl.text.trim(),
                    teacherId ?? director.uid,
                    [],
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

  void _openAddSessionDialog(UserModel director) {
    String? selectedCourse;
    String? selectedClass;
    String? selectedTeacher;
    final roomCtrl = TextEditingController(text: 'Salle 101');
    int dayOfWeek = 1;
    final startCtrl = TextEditingController(text: '08:30');
    final endCtrl = TextEditingController(text: '10:30');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text(AppStrings.addSession),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  StreamBuilder<List<CourseModel>>(
                    stream: _timetableService.getCoursesStream(),
                    builder: (context, snap) {
                      final courses = snap.data ?? [];
                      return DropdownButtonFormField<String>(
                        value: selectedCourse,
                        decoration: const InputDecoration(labelText: 'Cours'),
                        items: courses.map((c) => DropdownMenuItem(value: c.name, child: Text(c.name))).toList(),
                        onChanged: (v) => setDialogState(() => selectedCourse = v),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  StreamBuilder<List<SchoolClassModel>>(
                    stream: _timetableService.getClassesStream(),
                    builder: (context, snap) {
                      final classes = snap.data ?? [];
                      return DropdownButtonFormField<String>(
                        value: selectedClass,
                        decoration: const InputDecoration(labelText: 'Classe'),
                        items: classes.map((c) => DropdownMenuItem(value: c.name, child: Text(c.name))).toList(),
                        onChanged: (v) => setDialogState(() => selectedClass = v),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  StreamBuilder<List<UserModel>>(
                    stream: _authService.getUsersStream(roleFilter: UserRole.teacher),
                    builder: (context, snap) {
                      final teachers = snap.data ?? [];
                      return DropdownButtonFormField<String>(
                        value: selectedTeacher,
                        decoration: const InputDecoration(labelText: 'Enseignant'),
                        items: teachers.map((t) => DropdownMenuItem(value: t.uid, child: Text(t.fullName))).toList(),
                        onChanged: (v) => setDialogState(() => selectedTeacher = v),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    value: dayOfWeek,
                    decoration: const InputDecoration(labelText: 'Jour de la semaine'),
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
                          decoration: const InputDecoration(labelText: 'Début (HH:mm)'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: endCtrl,
                          decoration: const InputDecoration(labelText: 'Fin (HH:mm)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: roomCtrl, decoration: const InputDecoration(labelText: 'Salle')),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text(AppStrings.cancel)),
              ElevatedButton(
                onPressed: () async {
                  if (selectedCourse == null || selectedClass == null) return;
                  Navigator.pop(ctx);
                  await _timetableService.createSession(
                    SessionModel(
                      id: '',
                      courseId: selectedCourse!,
                      classId: selectedClass!,
                      teacherId: selectedTeacher ?? director.uid,
                      room: roomCtrl.text.trim(),
                      dayOfWeek: dayOfWeek,
                      startTime: startCtrl.text.trim(),
                      endTime: endCtrl.text.trim(),
                      recurring: true,
                    ),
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
}
