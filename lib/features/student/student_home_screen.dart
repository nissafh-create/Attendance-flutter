import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/status_chip.dart';
import '../../models/attendance_model.dart';
import '../../models/session_model.dart';
import '../../models/claim_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/attendance_service.dart';
import '../../services/claim_service.dart';
import '../../services/stats_service.dart';
import '../../services/timetable_service.dart';

class StudentHomeScreen extends StatelessWidget {
  final VoidCallback onGoToTimetable;
  final VoidCallback onGoToClaims;

  const StudentHomeScreen({
    super.key,
    required this.onGoToTimetable,
    required this.onGoToClaims,
  });

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    if (user == null) return const SizedBox();

    final attService = AttendanceService();
    final claimService = ClaimService();
    final timetableService = TimetableService();

    final today = DateTime.now();
    final todayStr = DateFormat('yyyy-MM-dd').format(today);
    final todayDayOfWeek = today.weekday; // 1 = Monday, 7 = Sunday

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Greeting Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.seedStudent.withOpacity(0.4),
                  AppTheme.seedStudent.withOpacity(0.15),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.seedStudent.withOpacity(0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bonjour, ${user.fullName}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textCharcoal,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Classe : ${user.classId ?? "Non assignée"}  •  ${DateFormat('EEEE d MMMM yyyy', 'fr_FR').format(today)}',
                  style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Stream attendance to calculate personal stats
          StreamBuilder<List<AttendanceModel>>(
            stream: attService.getStudentAttendanceStream(user.uid),
            builder: (context, snapshot) {
              final records = snapshot.data ?? [];
              final metrics = StatsService.calculateStudentMetrics(records);

              return StreamBuilder<List<ClaimModel>>(
                stream: claimService.getStudentClaimsStream(user.uid),
                builder: (context, claimSnap) {
                  final claims = claimSnap.data ?? [];
                  final pendingClaims = claims
                      .where((c) => c.status == 'submitted' || c.status == 'escalated')
                      .length;

                  return Row(
                    children: [
                      Expanded(
                        child: _buildStatCard(
                          context,
                          title: AppStrings.studentAttendanceRate,
                          value: '${metrics['rate'].toStringAsFixed(1)}%',
                          icon: Icons.pie_chart_rounded,
                          accentColor: AppTheme.statusPresentText,
                          bgColor: AppTheme.statusPresentBg.withOpacity(0.5),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildStatCard(
                          context,
                          title: AppStrings.studentAbsencesCount,
                          value: '${metrics['absent']}',
                          icon: Icons.cancel_outlined,
                          accentColor: AppTheme.statusAbsentText,
                          bgColor: AppTheme.statusAbsentBg.withOpacity(0.5),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildStatCard(
                          context,
                          title: AppStrings.studentPendingClaims,
                          value: '$pendingClaims',
                          icon: Icons.pending_actions_rounded,
                          accentColor: const Color(0xFF4A4F5C),
                          bgColor: AppTheme.statusPendingBg.withOpacity(0.7),
                          onTap: onGoToClaims,
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
          const SizedBox(height: 28),

          // Today's Sessions Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                AppStrings.studentTodaySessions,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textCharcoal,
                ),
              ),
              TextButton(
                onPressed: onGoToTimetable,
                child: const Text('Voir tout'),
              ),
            ],
          ),
          const SizedBox(height: 12),

          StreamBuilder<List<SessionModel>>(
            stream: timetableService.getSessionsForClass(user.classId ?? ''),
            builder: (context, snapSessions) {
              if (snapSessions.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final allSessions = snapSessions.data ?? [];
              final todaySessions = allSessions.where((s) {
                if (s.recurring) {
                  return s.dayOfWeek == todayDayOfWeek;
                } else {
                  return s.date == todayStr;
                }
              }).toList();

              if (todaySessions.isEmpty) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.event_available_rounded, size: 40, color: Colors.grey.shade400),
                          const SizedBox(height: 8),
                          const Text(
                            'Aucun cours prévu aujourd\'hui.',
                            style: TextStyle(color: AppTheme.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              return Column(
                children: todaySessions.map((session) {
                  return _buildSessionCard(context, session, todayStr, user, attService);
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    required Color accentColor,
    required Color bgColor,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFEDEFF2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: accentColor, size: 20),
            ),
            const SizedBox(height: 14),
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: accentColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionCard(
    BuildContext context,
    SessionModel session,
    String todayStr,
    dynamic user,
    AttendanceService attService,
  ) {
    return StreamBuilder<List<AttendanceModel>>(
      stream: attService.getSessionAttendanceStream(session.id, todayStr),
      builder: (context, snap) {
        final records = snap.data ?? [];
        final myRecord = records.where((r) => r.studentId == user.uid).firstOrNull;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.seedStudent.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(
                        session.startTime,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      const Text('à', style: TextStyle(fontSize: 10, color: AppTheme.textMuted)),
                      Text(
                        session.endTime,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.courseId,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Salle : ${session.room}',
                        style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                      ),
                      if (myRecord?.studentDeclaration != null && !myRecord!.validated) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Déclaration : ${myRecord.studentDeclaration == "present" ? "Présent" : "Absent"}',
                          style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Color(0xFF636979)),
                        ),
                      ],
                    ],
                  ),
                ),
                if (myRecord != null)
                  StatusChip(
                    status: myRecord.status,
                    isValidated: myRecord.validated,
                  )
                else
                  ElevatedButton(
                    onPressed: () => _showSelfDeclareDialog(context, session, todayStr, user, attService),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    child: const Text('Déclarer', style: TextStyle(fontSize: 12)),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showSelfDeclareDialog(
    BuildContext context,
    SessionModel session,
    String todayStr,
    dynamic user,
    AttendanceService attService,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(AppStrings.selfDeclare),
        content: Text('Voulez-vous déclarer votre présence pour le cours ${session.courseId} ?'),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await attService.selfDeclare(
                sessionId: session.id,
                date: todayStr,
                courseId: session.courseId,
                classId: session.classId,
                student: user,
                declaration: 'absent',
              );
            },
            child: const Text(AppStrings.declareAbsence, style: TextStyle(color: AppTheme.statusAbsentText)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await attService.selfDeclare(
                sessionId: session.id,
                date: todayStr,
                courseId: session.courseId,
                classId: session.classId,
                student: user,
                declaration: 'present',
              );
            },
            child: const Text(AppStrings.declarePresence),
          ),
        ],
      ),
    );
  }
}
