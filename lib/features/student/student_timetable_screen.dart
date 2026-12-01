import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/interactive_timetable.dart';
import '../../models/attendance_model.dart';
import '../../models/session_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/attendance_service.dart';
import '../../services/auth_service.dart';
import '../../services/claim_service.dart';
import '../../services/timetable_service.dart';

class StudentTimetableScreen extends StatefulWidget {
  const StudentTimetableScreen({super.key});

  @override
  State<StudentTimetableScreen> createState() => _StudentTimetableScreenState();
}

class _StudentTimetableScreenState extends State<StudentTimetableScreen> {
  String _searchQuery = '';
  final TimetableService _timetableService = TimetableService();
  final AuthService _authService = AuthService();
  final AttendanceService _attService = AttendanceService();
  final ClaimService _claimService = ClaimService();

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    if (user == null) return const SizedBox();

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: StreamBuilder<List<UserModel>>(
        stream: _authService.getUsersStream(roleFilter: UserRole.teacher),
        builder: (context, teacherSnap) {
          final teachers = teacherSnap.data ?? [];
          final teacherNames = {
            for (final t in teachers) t.uid: t.fullName,
          };

          return StreamBuilder<List<SessionModel>>(
            stream: _timetableService.getSessionsForClass(user.classId ?? ''),
            builder: (context, sessionSnap) {
              final allSessions = sessionSnap.data ?? [];
              final filtered = _searchQuery.isEmpty
                  ? allSessions
                  : allSessions.where((s) {
                      final tName = (teacherNames[s.teacherId] ?? '').toLowerCase();
                      return s.courseId.toLowerCase().contains(_searchQuery) ||
                          s.room.toLowerCase().contains(_searchQuery) ||
                          tName.contains(_searchQuery);
                    }).toList();

              return InteractiveTimetable(
                currentUser: user,
                sessions: filtered,
                isLoading: sessionSnap.connectionState == ConnectionState.waiting,
                errorMessage: sessionSnap.hasError
                    ? 'Erreur de chargement de l\'emploi du temps.'
                    : null,
                teacherNames: teacherNames,
                filterBar: TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search, size: 20),
                    hintText: 'Rechercher une matière, enseignant, salle...',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                  onChanged: (val) =>
                      setState(() => _searchQuery = val.toLowerCase().trim()),
                ),
                onSessionTap: (session, sessionDate, dateStr, timing, sessAtt) {
                  final myAtt = sessAtt
                      .where((a) => a.studentId == user.uid)
                      .toList();
                  _openDetails(
                    context: context,
                    session: session,
                    teacherName: teacherNames[session.teacherId] ?? 'Enseignant',
                    dateStr: dateStr,
                    timing: timing,
                    myAtt: myAtt.isNotEmpty ? myAtt.first : null,
                    student: user,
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
    required String teacherName,
    required String dateStr,
    required SessionTiming timing,
    required AttendanceModel? myAtt,
    required UserModel student,
  }) {
    showAdaptiveSessionPanel(
      context: context,
      builder: (ctx) => _StudentSessionDetailPanel(
        session: session,
        teacherName: teacherName,
        dateStr: dateStr,
        timing: timing,
        attendance: myAtt,
        student: student,
        attService: _attService,
        claimService: _claimService,
      ),
    );
  }
}

class _StudentSessionDetailPanel extends StatefulWidget {
  final SessionModel session;
  final String teacherName;
  final String dateStr;
  final SessionTiming timing;
  final AttendanceModel? attendance;
  final UserModel student;
  final AttendanceService attService;
  final ClaimService claimService;

  const _StudentSessionDetailPanel({
    required this.session,
    required this.teacherName,
    required this.dateStr,
    required this.timing,
    required this.attendance,
    required this.student,
    required this.attService,
    required this.claimService,
  });

  @override
  State<_StudentSessionDetailPanel> createState() =>
      _StudentSessionDetailPanelState();
}

class _StudentSessionDetailPanelState extends State<_StudentSessionDetailPanel> {
  bool _loading = false;

  bool get _canDeclare {
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final isTodayOrStarted = widget.dateStr == todayStr;
    return isTodayOrStarted && widget.attendance?.validated != true;
  }

  Future<void> _declare(String declaration) async {
    setState(() => _loading = true);
    try {
      await widget.attService.selfDeclare(
        sessionId: widget.session.id,
        date: widget.dateStr,
        courseId: widget.session.courseId,
        classId: widget.session.classId,
        student: widget.student,
        declaration: declaration,
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(AppStrings.declarationSubmitted)),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
        );
      }
    }
  }

  Future<void> _openClaimDialog(AttendanceModel att) async {
    final reasonCtrl = TextEditingController();
    final proofCtrl = TextEditingController();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('Déposer une réclamation'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Cours : ${widget.session.courseId} (${widget.dateStr})',
              style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Motif de l\'absence / justification *',
                hintText: 'Ex: Certificat médical, problème de transport...',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: proofCtrl,
              decoration: const InputDecoration(
                labelText: 'Référence ou lien justificatif (optionnel)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx, false),
            child: const Text(AppStrings.cancel),
          ),
          ElevatedButton(
            onPressed: () async {
              if (reasonCtrl.text.trim().isEmpty) return;
              await widget.claimService.submitClaim(
                attendanceId: att.id,
                teacherId: widget.session.teacherId,
                reason: reasonCtrl.text.trim(),
                proofUrl: proofCtrl.text.trim().isEmpty ? null : proofCtrl.text.trim(),
                student: widget.student,
              );
              if (dCtx.mounted) Navigator.pop(dCtx, true);
            },
            child: const Text('Envoyer'),
          ),
        ],
      ),
    );

    if (submitted == true && mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Réclamation envoyée à l\'enseignant.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final att = widget.attendance;
    final validated = att?.validated ?? false;
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final isToday = widget.dateStr == todayStr;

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

          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.seedStudent.withOpacity(0.35),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.school_rounded,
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
                      '${widget.teacherName} • Classe ${widget.session.classId.toUpperCase()}',
                      style: const TextStyle(
                          fontSize: 13, color: AppTheme.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          _infoRow(Icons.calendar_today_rounded,
              '${widget.dateStr}  •  ${widget.session.startTime} – ${widget.session.endTime}'),
          const SizedBox(height: 6),
          _infoRow(Icons.meeting_room_outlined, 'Salle ${widget.session.room}'),

          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 12),

          const Text('Votre statut de présence :',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          _statusBadge(att),

          if (att?.studentDeclaration != null) ...[
            const SizedBox(height: 8),
            Text(
              'Auto-déclaration soumise : ${att!.studentDeclaration}',
              style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
            ),
          ],
          if (validated) ...[
            const SizedBox(height: 8),
            const Row(
              children: [
                Icon(Icons.lock_outline, size: 14, color: AppTheme.textMuted),
                SizedBox(width: 4),
                Text(
                  'Validé par l\'enseignant — non modifiable.',
                  style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                ),
              ],
            ),
          ],

          const SizedBox(height: 16),

          // Self-declaration controls (only today and not validated)
          if (_canDeclare) ...[
            const Text('Auto-déclaration rapide :',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.cancel_outlined, size: 16),
                      label: const Text('Absent'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.statusAbsentText,
                        side: const BorderSide(color: AppTheme.statusAbsentText),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () => _declare('absent'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.check_circle_outline, size: 16),
                      label: const Text('Présent'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.statusPresentBg,
                        foregroundColor: AppTheme.statusPresentText,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () => _declare('present'),
                    ),
                  ),
                ],
              ),
          ] else if (!isToday && att == null) ...[
            const Text(
              'L\'auto-déclaration est disponible uniquement le jour de la séance.',
              style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
            ),
          ],

          // Open claim button if marked absent
          if (att != null && att.status == 'absent') ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.assignment_late_outlined, size: 18),
                label: const Text('Déposer une réclamation'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.statusLateBg,
                  foregroundColor: AppTheme.statusLateText,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () => _openClaimDialog(att),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _statusBadge(AttendanceModel? att) {
    if (att == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppTheme.statusPendingBg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Text(
          'Non enregistré',
          style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppTheme.statusPendingText),
        ),
      );
    }

    Color bg;
    Color fg;
    String label;
    switch (att.status) {
      case 'present':
        bg = AppTheme.statusPresentBg;
        fg = AppTheme.statusPresentText;
        label = 'Présent';
        break;
      case 'absent':
        bg = AppTheme.statusAbsentBg;
        fg = AppTheme.statusAbsentText;
        label = 'Absent';
        break;
      case 'late':
        bg = AppTheme.statusLateBg;
        fg = AppTheme.statusLateText;
        label = 'En retard';
        break;
      case 'excused':
        bg = AppTheme.statusExcusedBg;
        fg = AppTheme.statusExcusedText;
        label = 'Excusé';
        break;
      default:
        bg = AppTheme.statusPendingBg;
        fg = AppTheme.statusPendingText;
        label = 'En attente de validation';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
      child: Text(label,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: fg)),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppTheme.textMuted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: const TextStyle(fontSize: 13, color: AppTheme.textMuted)),
        ),
      ],
    );
  }
}
