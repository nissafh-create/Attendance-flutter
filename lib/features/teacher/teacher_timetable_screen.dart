import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/interactive_timetable.dart';
import '../../models/attendance_model.dart';
import '../../models/session_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/attendance_service.dart';
import '../../services/auth_service.dart';
import '../../services/timetable_service.dart';
import 'teacher_session_attendance_screen.dart';

class TeacherTimetableScreen extends StatefulWidget {
  final ValueChanged<SessionModel> onOpenAttendance;

  const TeacherTimetableScreen({super.key, required this.onOpenAttendance});

  @override
  State<TeacherTimetableScreen> createState() => _TeacherTimetableScreenState();
}

class _TeacherTimetableScreenState extends State<TeacherTimetableScreen> {
  String? _selectedClass;
  String _searchQuery = '';
  final TimetableService _timetableService = TimetableService();
  final AuthService _authService = AuthService();
  final AttendanceService _attService = AttendanceService();

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    if (user == null) return const SizedBox();

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: StreamBuilder<List<UserModel>>(
        stream: _authService.getUsersStream(roleFilter: UserRole.student),
        builder: (context, studentsSnap) {
          final allStudents = studentsSnap.data ?? [];
          final classCounts = <String, int>{};
          for (final st in allStudents) {
            if (st.classId != null) {
              classCounts.update(st.classId!, (v) => v + 1, ifAbsent: () => 1);
            }
          }

          return StreamBuilder<List<SessionModel>>(
            stream: _timetableService.getSessionsForTeacher(user.uid),
            builder: (context, sessionSnap) {
              final allSessions = sessionSnap.data ?? [];
              final availableClasses = allSessions
                  .map((s) => s.classId)
                  .toSet()
                  .toList()
                ..sort();

              final filtered = allSessions.where((s) {
                if (_selectedClass != null &&
                    s.classId.toLowerCase() != _selectedClass!.toLowerCase()) {
                  return false;
                }
                if (_searchQuery.isNotEmpty) {
                  if (!s.courseId.toLowerCase().contains(_searchQuery) &&
                      !s.room.toLowerCase().contains(_searchQuery) &&
                      !s.classId.toLowerCase().contains(_searchQuery)) {
                    return false;
                  }
                }
                return true;
              }).toList();

              return InteractiveTimetable(
                currentUser: user,
                sessions: filtered,
                isLoading: sessionSnap.connectionState == ConnectionState.waiting,
                errorMessage: sessionSnap.hasError
                    ? 'Erreur de chargement de l\'emploi du temps.'
                    : null,
                teacherNames: {user.uid: user.fullName},
                classStudentCounts: classCounts,
                filterBar: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search, size: 20),
                          hintText: 'Rechercher un cours, salle...',
                          isDense: true,
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        onChanged: (val) =>
                            setState(() => _searchQuery = val.toLowerCase().trim()),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String?>(
                        value: availableClasses.contains(_selectedClass)
                            ? _selectedClass
                            : null,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Classe',
                          isDense: true,
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        items: [
                          const DropdownMenuItem(
                              value: null, child: Text('Toutes')),
                          ...availableClasses.map((c) => DropdownMenuItem(
                                value: c,
                                child: Text(c.toUpperCase()),
                              )),
                        ],
                        onChanged: (val) => setState(() => _selectedClass = val),
                      ),
                    ),
                  ],
                ),
                onSessionTap: (session, sessionDate, dateStr, timing, sessAtt) {
                  final classStudents = allStudents
                      .where((st) =>
                          st.classId?.toLowerCase() ==
                          session.classId.toLowerCase())
                      .toList();
                  _openDetails(
                    context: context,
                    session: session,
                    dateStr: dateStr,
                    teacher: user,
                    classStudents: classStudents,
                    records: sessAtt,
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  void _openDetails({
    required BuildContext context,
    required SessionModel session,
    required String dateStr,
    required UserModel teacher,
    required List<UserModel> classStudents,
    required List<AttendanceModel> records,
  }) {
    showAdaptiveSessionPanel(
      context: context,
      builder: (ctx) => _TeacherSessionDetailPanel(
        session: session,
        dateStr: dateStr,
        teacher: teacher,
        classStudents: classStudents,
        records: records,
        attService: _attService,
        onOpenFullSheet: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => TeacherSessionAttendanceScreen(
                session: session,
                initialDate: dateStr,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TeacherSessionDetailPanel extends StatefulWidget {
  final SessionModel session;
  final String dateStr;
  final UserModel teacher;
  final List<UserModel> classStudents;
  final List<AttendanceModel> records;
  final AttendanceService attService;
  final VoidCallback onOpenFullSheet;

  const _TeacherSessionDetailPanel({
    required this.session,
    required this.dateStr,
    required this.teacher,
    required this.classStudents,
    required this.records,
    required this.attService,
    required this.onOpenFullSheet,
  });

  @override
  State<_TeacherSessionDetailPanel> createState() =>
      _TeacherSessionDetailPanelState();
}

class _TeacherSessionDetailPanelState
    extends State<_TeacherSessionDetailPanel> {
  bool _savingAll = false;

  bool get _canRecordAttendance {
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    return widget.dateStr.compareTo(todayStr) <= 0;
  }

  Future<void> _markAllPresentAndValidate() async {
    if (widget.classStudents.isEmpty) return;
    setState(() => _savingAll = true);
    try {
      final statuses = {
        for (final st in widget.classStudents) st.uid: 'present',
      };
      await widget.attService.validateSessionAttendance(
        sessionId: widget.session.id,
        date: widget.dateStr,
        courseId: widget.session.courseId,
        classId: widget.session.classId,
        teacher: widget.teacher,
        studentStatuses: statuses,
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Tous présents validés (${statuses.length} élèves) pour le ${widget.dateStr}.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _savingAll = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = widget.records
        .where((a) => !a.validated && a.declaredBy == 'student')
        .length;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        16,
        24,
        MediaQuery.of(context).viewInsets.bottom + 24,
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
                  color: AppTheme.seedTeacher.withOpacity(0.35),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.co_present_rounded,
                    size: 22, color: AppTheme.textCharcoal),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.session.courseId,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Classe ${widget.session.classId.toUpperCase()} (${widget.classStudents.length} élèves) • Salle ${widget.session.room}',
                      style: const TextStyle(
                          fontSize: 13, color: AppTheme.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          Text(
            'Séance du ${widget.dateStr}  •  ${widget.session.startTime} – ${widget.session.endTime}',
            style: const TextStyle(color: AppTheme.textMuted),
          ),
          const SizedBox(height: 14),
          const Divider(),
          const SizedBox(height: 10),

          const Text('État de l\'appel :',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),

          if (widget.records.isEmpty)
            const Text(
              'Aucune présence enregistrée pour cette date.',
              style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _summaryChip(
                  'Présents',
                  widget.records.where((a) => a.status == 'present').length,
                  AppTheme.statusPresentBg,
                  AppTheme.statusPresentText,
                ),
                _summaryChip(
                  'Absents',
                  widget.records.where((a) => a.status == 'absent').length,
                  AppTheme.statusAbsentBg,
                  AppTheme.statusAbsentText,
                ),
                _summaryChip(
                  'En retard',
                  widget.records.where((a) => a.status == 'late').length,
                  AppTheme.statusLateBg,
                  AppTheme.statusLateText,
                ),
                _summaryChip(
                  'Excusés',
                  widget.records.where((a) => a.status == 'excused').length,
                  AppTheme.statusExcusedBg,
                  AppTheme.statusExcusedText,
                ),
                if (pendingCount > 0)
                  _summaryChip(
                    'Non validés',
                    pendingCount,
                    AppTheme.statusPendingBg,
                    AppTheme.statusPendingText,
                  ),
              ],
            ),

          const SizedBox(height: 20),

          if (!_canRecordAttendance)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(
                children: [
                  Icon(Icons.schedule_rounded,
                      size: 16, color: AppTheme.textMuted),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'La saisie des présences sera disponible le jour de la séance.',
                      style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            if (_savingAll)
              const Center(child: CircularProgressIndicator())
            else ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.fact_check_outlined, size: 18),
                  label: const Text('Ouvrir la feuille d\'appel'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.seedTeacher,
                    foregroundColor: AppTheme.textCharcoal,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    widget.onOpenFullSheet();
                  },
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.done_all_rounded, size: 18),
                  label: const Text('Marquer tous présents & Valider'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.statusPresentText,
                    side: const BorderSide(color: AppTheme.statusPresentText),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: _markAllPresentAndValidate,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _summaryChip(String label, int count, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(
        '$label : $count',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: fg),
      ),
    );
  }
}
