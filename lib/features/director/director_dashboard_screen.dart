import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/attendance_model.dart';
import '../../models/claim_model.dart';
import '../../models/school_class_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/attendance_service.dart';
import '../../services/auth_service.dart';
import '../../services/claim_service.dart';
import '../../services/stats_service.dart';
import '../../services/timetable_service.dart';
import '../../services/seed_service.dart';

class DirectorDashboardScreen extends StatelessWidget {
  final VoidCallback onGoToClaims;
  final VoidCallback onGoToUsers;

  const DirectorDashboardScreen({
    super.key,
    required this.onGoToClaims,
    required this.onGoToUsers,
  });

  @override
  Widget build(BuildContext context) {
    final director = context.watch<AuthProvider>().currentUser;
    if (director == null) return const SizedBox();

    final attService = AttendanceService();
    final authService = AuthService();
    final claimService = ClaimService();
    final timetableService = TimetableService();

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
                  AppTheme.seedDirector.withOpacity(0.45),
                  AppTheme.seedDirector.withOpacity(0.15),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.seedDirector.withOpacity(0.4)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tableau de bord Direction',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textCharcoal,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Supervision globale de l\'établissement  •  ${director.fullName}',
                        style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white.withOpacity(0.8),
                    foregroundColor: const Color(0xFF4C458A),
                    side: const BorderSide(color: Color(0xFFC7B3E8)),
                  ),
                  icon: const Icon(Icons.auto_fix_high_rounded, size: 16),
                  label: const Text('Données de démo', style: TextStyle(fontSize: 12)),
                  onPressed: () async {
                    try {
                      await SeedService().seedInitialData(director);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Classes, cours et séances de démo initialisés avec succès !'),
                            backgroundColor: AppTheme.statusPresentText,
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Erreur : $e')),
                        );
                      }
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Top metrics summary
          StreamBuilder<List<ClaimModel>>(
            stream: claimService.getEscalatedClaimsStream(),
            builder: (context, snapClaims) {
              final escalatedCount = snapClaims.data?.length ?? 0;

              return StreamBuilder<List<AttendanceModel>>(
                stream: attService.getAllAttendanceStream(),
                builder: (context, snapAtt) {
                  final records = snapAtt.data ?? [];
                  final totalAbsences = records.where((r) => r.status == 'absent').length;

                  return Row(
                    children: [
                      Expanded(
                        child: _buildMetricCard(
                          title: 'Total fiches d\'appel',
                          value: '${records.length}',
                          icon: Icons.assignment_outlined,
                          color: const Color(0xFF4C458A),
                          bgColor: AppTheme.seedDirector.withOpacity(0.5),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildMetricCard(
                          title: 'Absences totales',
                          value: '$totalAbsences',
                          icon: Icons.person_off_outlined,
                          color: AppTheme.statusAbsentText,
                          bgColor: AppTheme.statusAbsentBg.withOpacity(0.5),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildMetricCard(
                          title: AppStrings.escalatedClaims,
                          value: '$escalatedCount',
                          icon: Icons.warning_amber_rounded,
                          color: const Color(0xFF9A4200),
                          bgColor: const Color(0xFFFBE8D3),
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

          // Charts section: Absence rate per class
          StreamBuilder<List<SchoolClassModel>>(
            stream: timetableService.getClassesStream(),
            builder: (context, snapClasses) {
              final classes = snapClasses.data ?? [];

              return StreamBuilder<List<AttendanceModel>>(
                stream: attService.getAllAttendanceStream(),
                builder: (context, snapAtt) {
                  final records = snapAtt.data ?? [];
                  final classStats = StatsService.calculateClassStats(records);

                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            AppStrings.absenceRatePerClass,
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 20),
                          if (classes.isEmpty || classStats.isEmpty)
                            const SizedBox(
                              height: 180,
                              child: Center(
                                child: Text(
                                  'Aucune donnée de présence pour générer les graphiques.',
                                  style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                                ),
                              ),
                            )
                          else
                            SizedBox(
                              height: 220,
                              child: BarChart(
                                BarChartData(
                                  alignment: BarChartAlignment.spaceAround,
                                  maxY: 100,
                                  barTouchData: BarTouchData(enabled: true),
                                  titlesData: FlTitlesData(
                                    bottomTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        getTitlesWidget: (val, meta) {
                                          final i = val.toInt();
                                          if (i >= 0 && i < classes.length) {
                                            return Padding(
                                              padding: const EdgeInsets.only(top: 8.0),
                                              child: Text(
                                                classes[i].name,
                                                style: const TextStyle(fontSize: 11),
                                              ),
                                            );
                                          }
                                          return const SizedBox();
                                        },
                                      ),
                                    ),
                                    leftTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        reservedSize: 38,
                                        getTitlesWidget: (v, m) => Text(
                                          '${v.toInt()}%',
                                          style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
                                        ),
                                      ),
                                    ),
                                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  ),
                                  gridData: const FlGridData(show: true, drawVerticalLine: false),
                                  borderData: FlBorderData(show: false),
                                  barGroups: List.generate(classes.length, (idx) {
                                    final c = classes[idx];
                                    final stat = classStats[c.id];
                                    final rate = stat?.absenceRate ?? 0.0;
                                    return BarChartGroupData(
                                      x: idx,
                                      barRods: [
                                        BarChartRodData(
                                          toY: rate,
                                          color: rate > 15
                                              ? AppTheme.statusAbsentText
                                              : const Color(0xFF6366F1),
                                          width: 18,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                      ],
                                    );
                                  }),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
          const SizedBox(height: 24),

          // Top absent students
          const Text(
            AppStrings.topAbsentStudents,
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          StreamBuilder<List<UserModel>>(
            stream: authService.getUsersStream(roleFilter: UserRole.student),
            builder: (context, snapUsers) {
              final students = snapUsers.data ?? [];

              return StreamBuilder<List<AttendanceModel>>(
                stream: attService.getAllAttendanceStream(),
                builder: (context, snapAtt) {
                  final records = snapAtt.data ?? [];
                  final topAbsent = StatsService.getTopAbsentStudents(
                    allRecords: records,
                    students: students,
                    warningLimit: 5,
                  );

                  if (topAbsent.isEmpty) {
                    return const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            'Aucun élève enregistré.',
                            style: TextStyle(color: AppTheme.textMuted),
                          ),
                        ),
                      ),
                    );
                  }

                  return Column(
                    children: topAbsent.take(5).map((s) {
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: s.exceedsWarning
                                ? AppTheme.statusAbsentBg
                                : const Color(0xFFEEF2F6),
                            child: Icon(
                              s.exceedsWarning ? Icons.warning_amber_rounded : Icons.person,
                              color: s.exceedsWarning
                                  ? AppTheme.statusAbsentText
                                  : AppTheme.textMuted,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            s.studentName,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          subtitle: Text('Classe : ${s.classId}'),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${s.unjustifiedAbsences} absences injustifiées',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: s.exceedsWarning
                                      ? AppTheme.statusAbsentText
                                      : AppTheme.textCharcoal,
                                  fontSize: 13,
                                ),
                              ),
                              if (s.exceedsWarning)
                                const Text(
                                  AppStrings.warningThresholdExceeded,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: AppTheme.statusAbsentText,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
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
