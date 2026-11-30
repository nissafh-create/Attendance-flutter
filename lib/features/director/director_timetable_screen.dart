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
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Emploi du temps global',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.add, size: 18),
                label: const Text(AppStrings.addSession),
                onPressed: () => _openAddSessionDialog(director),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder<List<SessionModel>>(
              stream: _timetableService.getAllSessionsStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final sessions = snapshot.data ?? [];
                if (sessions.isEmpty) {
                  return const Center(
                    child: Text(
                      'Aucune séance planifiée.',
                      style: TextStyle(color: AppTheme.textMuted),
                    ),
                  );
                }

                const days = ['', 'Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];

                return ListView.builder(
                  itemCount: sessions.length,
                  itemBuilder: (context, index) {
                    final s = sessions[index];
                    final dayText = s.dayOfWeek >= 1 && s.dayOfWeek <= 7 ? days[s.dayOfWeek] : '';

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.seedDirector.withOpacity(0.4),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            dayText,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                        ),
                        title: Text(
                          '${s.courseId} (${s.classId})',
                          style: const TextStyle(fontWeight: FontWeight.bold),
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
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Classes de l\'établissement',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Ajouter une classe'),
                onPressed: () => _openAddClassDialog(director),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder<List<SchoolClassModel>>(
              stream: _timetableService.getClassesStream(),
              builder: (context, snapshot) {
                final classes = snapshot.data ?? [];
                if (classes.isEmpty) {
                  return const Center(
                    child: Text('Aucune classe enregistrée.', style: TextStyle(color: AppTheme.textMuted)),
                  );
                }

                return ListView.builder(
                  itemCount: classes.length,
                  itemBuilder: (context, index) {
                    final c = classes[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: const Icon(Icons.groups_outlined, color: Color(0xFF6B5ECE)),
                        title: Text(c.name.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('${c.year}  •  ${c.section}'),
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
