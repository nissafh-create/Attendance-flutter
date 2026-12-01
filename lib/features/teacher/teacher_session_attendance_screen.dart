import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/attendance_model.dart';
import '../../models/session_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/attendance_service.dart';
import '../../services/auth_service.dart';

class TeacherSessionAttendanceScreen extends StatefulWidget {
  final SessionModel session;
  final String? initialDate;

  const TeacherSessionAttendanceScreen({
    super.key,
    required this.session,
    this.initialDate,
  });

  @override
  State<TeacherSessionAttendanceScreen> createState() => _TeacherSessionAttendanceScreenState();
}

class _TeacherSessionAttendanceScreenState extends State<TeacherSessionAttendanceScreen> {
  final AttendanceService _attService = AttendanceService();
  final AuthService _authService = AuthService();

  late String _selectedDate;
  final Map<String, String> _statuses = {}; // studentId -> status
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate ?? DateFormat('yyyy-MM-dd').format(DateTime.now());
  }

  void _markAllPresent(List<UserModel> students) {
    setState(() {
      for (final s in students) {
        _statuses[s.uid] = 'present';
      }
    });
  }

  Future<void> _validateAndSave(dynamic teacher) async {
    setState(() => _isSaving = true);
    try {
      await _attService.validateSessionAttendance(
        sessionId: widget.session.id,
        date: _selectedDate,
        courseId: widget.session.courseId,
        classId: widget.session.classId,
        teacher: teacher,
        studentStatuses: _statuses,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(AppStrings.attendanceValidatedSuccess),
            backgroundColor: AppTheme.statusPresentText,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur : ${e.toString().replaceAll('Exception: ', '')}'),
            backgroundColor: AppTheme.statusAbsentText,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final teacher = context.watch<AuthProvider>().currentUser;
    if (teacher == null) return const SizedBox();

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.session.courseId} - ${widget.session.classId}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.date_range_rounded),
            tooltip: 'Changer la date',
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: DateTime.tryParse(_selectedDate) ?? DateTime.now(),
                firstDate: DateTime.now().subtract(const Duration(days: 30)),
                lastDate: DateTime.now().add(const Duration(days: 7)),
              );
              if (picked != null) {
                setState(() {
                  _selectedDate = DateFormat('yyyy-MM-dd').format(picked);
                  _statuses.clear();
                });
              }
            },
          ),
        ],
      ),
      body: StreamBuilder<List<UserModel>>(
        stream: _authService.getUsersStream(
          roleFilter: UserRole.student,
          classFilter: widget.session.classId,
        ),
        builder: (context, snapStudents) {
          if (snapStudents.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final students = (snapStudents.data ?? [])
            ..sort((a, b) => a.fullName.compareTo(b.fullName));

          return StreamBuilder<List<AttendanceModel>>(
            stream: _attService.getSessionAttendanceStream(widget.session.id, _selectedDate),
            builder: (context, snapRecords) {
              if (snapRecords.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final existingRecords = snapRecords.data ?? [];
              final recordMap = {for (var r in existingRecords) r.studentId: r};

              // Initialize statuses once records are loaded
              for (final s in students) {
                if (!_statuses.containsKey(s.uid)) {
                  if (recordMap.containsKey(s.uid)) {
                    final rec = recordMap[s.uid]!;
                    _statuses[s.uid] = (rec.status == 'pending' && rec.studentDeclaration != null)
                        ? rec.studentDeclaration!.toLowerCase()
                        : rec.status.toLowerCase();
                  } else {
                    _statuses[s.uid] = 'present';
                  }
                }
              }

              // Sort students: unvalidated self-declarations first, then alphabetical
              students.sort((a, b) {
                final recA = recordMap[a.uid];
                final recB = recordMap[b.uid];
                final pendA = recA != null && !recA.validated && recA.declaredBy == 'student';
                final pendB = recB != null && !recB.validated && recB.declaredBy == 'student';
                if (pendA && !pendB) return -1;
                if (!pendA && pendB) return 1;
                return a.fullName.compareTo(b.fullName);
              });

              final pendingSelfCount = existingRecords
                  .where((r) => !r.validated && r.declaredBy == 'student')
                  .length;

              return Column(
                children: [
                  // Header Banner with Info & Shortcut
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: const Border(bottom: BorderSide(color: Color(0xFFEDEFF2))),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Date : $_selectedDate',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            Text(
                              '${students.length} élèves inscrits  •  Salle ${widget.session.room}',
                              style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                            ),
                            if (pendingSelfCount > 0)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  '$pendingSelfCount auto-déclaration(s) à valider en haut de liste',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.orange.shade800,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.done_all_rounded, size: 16),
                          label: const Text(AppStrings.markAllPresent, style: TextStyle(fontSize: 12)),
                          onPressed: () => _markAllPresent(students),
                        ),
                      ],
                    ),
                  ),

                  // Students List
                  Expanded(
                    child: students.isEmpty
                        ? const Center(
                            child: Text(
                              'Aucun élève trouvé dans cette classe.',
                              style: TextStyle(color: AppTheme.textMuted),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: students.length,
                            separatorBuilder: (ctx, idx) => const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final student = students[index];
                              final existing = recordMap[student.uid];
                              final isPendingSelf = existing != null &&
                                  !existing.validated &&
                                  existing.declaredBy == 'student';

                              return Card(
                                color: isPendingSelf ? const Color(0xFFFFFBEB) : Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: BorderSide(
                                    color: isPendingSelf ? Colors.orange.shade400 : const Color(0xFFEEF0F4),
                                    width: isPendingSelf ? 1.5 : 1.0,
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Row(
                                              children: [
                                                const CircleAvatar(
                                                  radius: 14,
                                                  backgroundColor: Color(0xFFF1F5F9),
                                                  child: Icon(Icons.school_rounded, size: 16, color: Color(0xFF475569)),
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(
                                                    student.fullName,
                                                    style: const TextStyle(
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 15,
                                                    ),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (existing?.studentDeclaration != null) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                              decoration: BoxDecoration(
                                                color: isPendingSelf
                                                    ? Colors.orange.shade100
                                                    : const Color(0xFFF0F4F8),
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                isPendingSelf
                                                    ? 'À valider : ${existing!.studentDeclaration == 'present' ? 'Présent' : 'Absent'}'
                                                    : 'Déclaré : ${existing!.studentDeclaration == 'present' ? 'Présent' : 'Absent'}',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: isPendingSelf ? FontWeight.bold : FontWeight.normal,
                                                  color: isPendingSelf
                                                      ? Colors.orange.shade900
                                                      : const Color(0xFF475569),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      // Status segmented buttons
                                      Wrap(
                                        spacing: 8,
                                        children: [
                                          _buildStatusOption(student.uid, 'present', 'Présent', AppTheme.statusPresentBg, AppTheme.statusPresentText),
                                          _buildStatusOption(student.uid, 'absent', 'Absent', AppTheme.statusAbsentBg, AppTheme.statusAbsentText),
                                          _buildStatusOption(student.uid, 'late', 'En retard', AppTheme.statusLateBg, AppTheme.statusLateText),
                                          _buildStatusOption(student.uid, 'excused', 'Excusé', AppTheme.statusExcusedBg, AppTheme.statusExcusedText),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),

                  // Bottom Validate Bar
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(top: BorderSide(color: Color(0xFFEDEFF2))),
                    ),
                    child: SafeArea(
                      child: SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : () => _validateAndSave(teacher),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.seedTeacher,
                            foregroundColor: AppTheme.textCharcoal,
                          ),
                          child: _isSaving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Text(
                                  AppStrings.validateAttendance,
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildStatusOption(
    String studentId,
    String statusKey,
    String label,
    Color bg,
    Color text,
  ) {
    final isSelected = (_statuses[studentId] ?? 'present') == statusKey;

    return InkWell(
      onTap: () {
        setState(() {
          _statuses[studentId] = statusKey;
        });
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? bg : const Color(0xFFF4F5F7),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? text : Colors.transparent,
            width: 1.2,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? text : AppTheme.textMuted,
          ),
        ),
      ),
    );
  }
}
