import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/claim_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/claim_service.dart';

class TeacherClaimsScreen extends StatelessWidget {
  const TeacherClaimsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    if (user == null) return const SizedBox();

    final claimService = ClaimService();

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: StreamBuilder<List<ClaimModel>>(
        stream: claimService.getTeacherClaimsStream(user.uid),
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
                  Icon(Icons.check_circle_outline, size: 48, color: Colors.grey.shade400),
                  const SizedBox(height: 12),
                  const Text(
                    'Aucune contestation d\'absence à traiter.',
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
              final isPending = claim.status == 'submitted';

              return Card(
                margin: const EdgeInsets.only(bottom: 14),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            DateFormat('dd/MM/yyyy HH:mm').format(claim.createdAt),
                            style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                          ),
                          _buildStatusBadge(claim.status),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Motif de contestation :',
                        style: const TextStyle(fontSize: 12, color: AppTheme.textMuted, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        claim.reason,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      if (claim.proofUrl != null && claim.proofUrl!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Justificatif : ${claim.proofUrl}',
                          style: const TextStyle(fontSize: 12, color: Colors.blueAccent),
                        ),
                      ],
                      if (claim.teacherComment != null && claim.teacherComment!.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          'Votre réponse : ${claim.teacherComment}',
                          style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                        ),
                      ],
                      if (isPending) ...[
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () => _openDecisionDialog(context, claim, user, 'escalate'),
                              style: TextButton.styleFrom(foregroundColor: const Color(0xFF9A4200)),
                              child: const Text('Transférer'),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: () => _openDecisionDialog(context, claim, user, 'reject'),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: AppTheme.statusAbsentText),
                                foregroundColor: AppTheme.statusAbsentText,
                              ),
                              child: const Text('Refuser'),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: () => _openDecisionDialog(context, claim, user, 'accept'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.statusPresentBg,
                                foregroundColor: AppTheme.statusPresentText,
                              ),
                              child: const Text('Accepter'),
                            ),
                          ],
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
        label = 'Transférée direction';
        break;
      case 'submitted':
      default:
        bg = AppTheme.statusPendingBg;
        text = AppTheme.statusPendingText;
        label = 'À traiter';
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

  void _openDecisionDialog(
    BuildContext context,
    ClaimModel claim,
    dynamic teacher,
    String decision,
  ) {
    final commentController = TextEditingController();
    String title;
    if (decision == 'accept') {
      title = 'Accepter la réclamation';
    } else if (decision == 'escalate') {
      title = 'Transférer à la direction';
    } else {
      title = 'Refuser la réclamation';
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ajouter un commentaire explicatif :',
              style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: commentController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Commentaire...',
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
              final comment = commentController.text.trim();
              Navigator.pop(ctx);
              final claimService = ClaimService();
              await claimService.teacherDecideClaim(
                claim: claim,
                decision: decision,
                comment: comment,
                teacher: teacher,
              );
            },
            child: const Text(AppStrings.confirm),
          ),
        ],
      ),
    );
  }
}
