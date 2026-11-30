import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/claim_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/claim_service.dart';

class StudentClaimsScreen extends StatelessWidget {
  const StudentClaimsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    if (user == null) return const SizedBox();

    final claimService = ClaimService();

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: StreamBuilder<List<ClaimModel>>(
        stream: claimService.getStudentClaimsStream(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final claims = snapshot.data ?? [];
          claims.sort((a, b) => b.createdAt.compareTo(a.createdAt));

          if (claims.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.assignment_turned_in_outlined, size: 48, color: Colors.grey.shade400),
                  const SizedBox(height: 12),
                  const Text(
                    'Aucune réclamation déposée.',
                    style: TextStyle(color: AppTheme.textMuted),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: claims.length,
            itemBuilder: (context, index) {
              final claim = claims[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            DateFormat('dd MMMM yyyy à HH:mm', 'fr_FR').format(claim.createdAt),
                            style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                          ),
                          _buildStatusBadge(claim.status),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Motif : ${claim.reason}',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      if (claim.proofUrl != null && claim.proofUrl!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Justificatif : ${claim.proofUrl}',
                          style: const TextStyle(fontSize: 12, color: Colors.blueAccent),
                        ),
                      ],
                      if (claim.teacherComment != null && claim.teacherComment!.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0F4F8),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Commentaire enseignant : ${claim.teacherComment}',
                            style: const TextStyle(fontSize: 12, color: Color(0xFF334155)),
                          ),
                        ),
                      ],
                      if (claim.directorComment != null && claim.directorComment!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3E8FF),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Décision direction : ${claim.directorComment}',
                            style: const TextStyle(fontSize: 12, color: Color(0xFF581C87)),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bg;
    Color text;
    String label;

    switch (status) {
      case 'accepted_by_teacher':
      case 'accepted_by_director':
        bg = AppTheme.statusPresentBg;
        text = AppTheme.statusPresentText;
        label = 'Acceptée';
        break;
      case 'rejected_by_teacher':
      case 'rejected_by_director':
        bg = AppTheme.statusAbsentBg;
        text = AppTheme.statusAbsentText;
        label = 'Rejetée';
        break;
      case 'escalated':
        bg = const Color(0xFFFBE8D3);
        text = const Color(0xFF9A4200);
        label = 'Transférée';
        break;
      case 'submitted':
      default:
        bg = AppTheme.statusPendingBg;
        text = AppTheme.statusPendingText;
        label = 'En attente';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(color: text, fontWeight: FontWeight.bold, fontSize: 11),
      ),
    );
  }
}
