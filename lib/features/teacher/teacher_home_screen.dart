import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/claim_model.dart';
import '../../models/session_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/claim_service.dart';
import '../../services/timetable_service.dart';

class TeacherHomeScreen extends StatelessWidget {
  final ValueChanged<SessionModel> onOpenAttendanceSheet;
  final VoidCallback onGoToClaims;

  const TeacherHomeScreen({
    super.key,
    required this.onOpenAttendanceSheet,
    required this.onGoToClaims,
  });

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    if (user == null) return const SizedBox();

    final timetableService = TimetableService();
    final claimService = ClaimService();

    final today = DateTime.now();
    final todayStr = DateFormat('yyyy-MM-dd').format(today);
    final todayDayOfWeek = today.weekday;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.seedTeacher.withOpacity(0.4),
                  AppTheme.seedTeacher.withOpacity(0.15),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.seedTeacher.withOpacity(0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bienvenue, ${user.fullName}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textCharcoal,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Espace Enseignant  •  ${DateFormat('EEEE d MMMM yyyy', 'fr_FR').format(today)}',
                  style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Stats cards
          StreamBuilder<List<ClaimModel>>(
            stream: claimService.getTeacherClaimsStream(user.uid),
            builder: (context, snapClaims) {
              final claims = snapClaims.data ?? [];
              final pendingClaims =
                  claims.where((c) => c.status == 'submitted').length;

              return StreamBuilder<List<SessionModel>>(
                stream: timetableService.getSessionsForTeacher(user.uid),
                builder: (context, snapSessions) {
                  final sessions = snapSessions.data ?? [];
                  final todaySessions = sessions.where((s) {
                    if (s.recurring) return s.dayOfWeek == todayDayOfWeek;
                    return s.date == todayStr;
                  }).toList();

                  return Row(
                    children: [
                      Expanded(
                        child: _buildMetricCard(
                          title: AppStrings.teacherTodaySessions,
                          value: '${todaySessions.length}',
                          icon: Icons.event_note_rounded,
                          color: AppTheme.statusPresentText,
                          bgColor: AppTheme.statusPresentBg.withOpacity(0.5),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildMetricCard(
                          title: 'Réclamations à traiter',
                          value: '$pendingClaims',
                          icon: Icons.assignment_late_outlined,
                          color: const Color(0xFF8A5200),
                          bgColor: AppTheme.statusLateBg.withOpacity(0.6),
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
          const Text(
            AppStrings.teacherTodaySessions,
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          StreamBuilder<List<SessionModel>>(
            stream: timetableService.getSessionsForTeacher(user.uid),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final sessions = snap.data ?? [];
              final todaySessions = sessions.where((s) {
                if (s.recurring) return s.dayOfWeek == todayDayOfWeek;
                return s.date == todayStr;
              }).toList();

              if (todaySessions.isEmpty) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.check_circle_outline, size: 40, color: Colors.grey.shade400),
                          const SizedBox(height: 8),
                          const Text(
                            'Aucune séance d\'appel prévue aujourd\'hui.',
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
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      leading: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.seedTeacher.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          session.startTime,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      title: Text(
                        session.courseId,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        'Classe : ${session.classId}  •  Salle : ${session.room}',
                        style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
                      ),
                      trailing: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.seedTeacher,
                          foregroundColor: AppTheme.textCharcoal,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        ),
                        icon: const Icon(Icons.fact_check_outlined, size: 18),
                        label: const Text('Faire l\'appel'),
                        onPressed: () => onOpenAttendanceSheet(session),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required Color bgColor,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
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
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color),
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
}
