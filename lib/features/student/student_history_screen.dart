import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/status_chip.dart';
import '../../models/attendance_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/attendance_service.dart';
import '../../services/claim_service.dart';

class StudentHistoryScreen extends StatefulWidget {
  const StudentHistoryScreen({super.key});

  @override
  State<StudentHistoryScreen> createState() => _StudentHistoryScreenState();
}

class _StudentHistoryScreenState extends State<StudentHistoryScreen> {
  final AttendanceService _attService = AttendanceService();
  final ClaimService _claimService = ClaimService();

  String _selectedStatus = 'all';
  String? _selectedCourse;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    if (user == null) return const SizedBox();

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Filter Chips by Status
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip('all', AppStrings.allStatuses),
                const SizedBox(width: 8),
                _buildFilterChip('present', AppStrings.statusPresent),
                const SizedBox(width: 8),
                _buildFilterChip('absent', AppStrings.statusAbsent),
                const SizedBox(width: 8),
                _buildFilterChip('late', AppStrings.statusLate),
                const SizedBox(width: 8),
                _buildFilterChip('excused', AppStrings.statusExcused),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Attendance Records List with Dynamic Course Filter
          Expanded(
            child: StreamBuilder<List<AttendanceModel>>(
              stream: _attService.getStudentAttendanceStream(user.uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final allRecords = snapshot.data ?? [];
                // Extract unique courses for filtering
                final courses = allRecords.map((r) => r.courseId).toSet().toList()..sort();

                var records = List<AttendanceModel>.from(allRecords);

                // Filter by Course
                if (_selectedCourse != null && _selectedCourse!.isNotEmpty) {
                  records = records.where((r) => r.courseId == _selectedCourse).toList();
                }

                // Filter by Status
                if (_selectedStatus != 'all') {
                  records = records
                      .where((r) => r.status.toLowerCase() == _selectedStatus)
                      .toList();
                }

                records.sort((a, b) => b.date.compareTo(a.date));

                return Column(
                  children: [
                    if (courses.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: DropdownButtonFormField<String?>(
                          value: _selectedCourse,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: AppStrings.filterByCourse,
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          ),
                          items: [
                            const DropdownMenuItem(value: null, child: Text(AppStrings.allCourses)),
                            ...courses.map((c) => DropdownMenuItem(value: c, child: Text(c))),
                          ],
                          onChanged: (val) => setState(() => _selectedCourse = val),
                        ),
                      ),
                    Expanded(
                      child: records.isEmpty
                          ? const Center(
                              child: Text(
                                AppStrings.noDataFound,
                                style: TextStyle(color: Colors.grey),
                              ),
                            )
                          : ListView.builder(
                              itemCount: records.length,
                              itemBuilder: (context, index) {
                                final item = records[index];
                                final isAbsent = item.status.toLowerCase() == 'absent';

                                return Card(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    side: const BorderSide(color: Color(0xFFEEF0F4)),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: AppTheme.seedStudent.withOpacity(0.35),
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Icon(Icons.menu_book_rounded, color: AppTheme.textCharcoal, size: 20),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.courseId,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 15,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                'Date : ${item.date}',
                                                style: const TextStyle(fontSize: 13, color: Colors.grey),
                                              ),
                                              if (item.studentDeclaration != null && !item.validated)
                                                Text(
                                                  'Auto-déclaration : ${item.studentDeclaration}',
                                                  style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic),
                                                ),
                                            ],
                                          ),
                                        ),
                                        StatusChip(
                                          status: item.status,
                                          isValidated: item.validated,
                                        ),
                                        if (isAbsent) ...[
                                          const SizedBox(width: 12),
                                          OutlinedButton(
                                            style: OutlinedButton.styleFrom(
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                              textStyle: const TextStyle(fontSize: 12),
                                            ),
                                            onPressed: () => _openClaimDialog(context, item, user),
                                            child: const Text(AppStrings.claimAbsence),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String key, String label) {
    final isSelected = _selectedStatus == key;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (val) {
        if (val) setState(() => _selectedStatus = key);
      },
    );
  }

  void _openClaimDialog(BuildContext context, AttendanceModel record, dynamic user) {
    final reasonController = TextEditingController();
    final proofController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(AppStrings.claimAbsence),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Séance : ${record.courseId} le ${record.date}'),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: AppStrings.claimReason,
                hintText: 'Ex: Rendez-vous médical certifié',
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: proofController,
              decoration: const InputDecoration(
                labelText: AppStrings.claimProofUrl,
                hintText: 'https://...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(AppStrings.cancel),
          ),
          ElevatedButton(
            onPressed: () async {
              final reason = reasonController.text.trim();
              if (reason.isEmpty) return;

              Navigator.pop(ctx);
              await _claimService.submitClaim(
                attendanceId: record.id,
                teacherId: record.validatedBy ?? 'unknown_teacher',
                reason: reason,
                proofUrl: proofController.text.trim().isEmpty ? null : proofController.text.trim(),
                student: user,
              );

              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Réclamation transmise avec succès.')),
                );
              }
            },
            child: const Text(AppStrings.submitClaim),
          ),
        ],
      ),
    );
  }
}
