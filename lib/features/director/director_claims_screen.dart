import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/claim_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/claim_service.dart';

class DirectorClaimsScreen extends StatelessWidget {
  const DirectorClaimsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final director = context.watch<AuthProvider>().currentUser;
    if (director == null) return const SizedBox();

    final claimService = ClaimService();

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: StreamBuilder<List<ClaimModel>>(
        stream: claimService.getEscalatedClaimsStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final claims = snapshot.data ?? [];
          claims.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

          if (claims.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.verified_outlined, size: 48, color: Colors.grey.shade400),
                  const SizedBox(height: 12),
                  const Text(
                    'Aucune réclamation escaladée en attente de décision.',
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
                            'Escaladée le ${DateFormat('dd/MM/yyyy HH:mm').format(claim.updatedAt)}',
                            style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFBE8D3),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'Arbitrage Direction',
                              style: TextStyle(
                                color: Color(0xFF9A4200),
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Motif élève : ${claim.reason}',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      if (claim.proofUrl != null) ...[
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
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Avis enseignant : ${claim.teacherComment}',
                            style: const TextStyle(fontSize: 12, color: Color(0xFF334155)),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppTheme.statusAbsentText),
                              foregroundColor: AppTheme.statusAbsentText,
                            ),
                            onPressed: () => _openFinalDecisionDialog(context, claim, director, false),
                            child: const Text(AppStrings.rejectClaimFinal),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.statusPresentBg,
                              foregroundColor: AppTheme.statusPresentText,
                            ),
                            onPressed: () => _openFinalDecisionDialog(context, claim, director, true),
                            child: const Text(AppStrings.acceptClaimFinal),
                          ),
                        ],
                      ),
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

  void _openFinalDecisionDialog(
    BuildContext context,
    ClaimModel claim,
    dynamic director,
    bool accepted,
  ) {
    final commentCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(accepted ? 'Accepter définitivement' : 'Rejeter définitivement'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              accepted
                  ? 'L\'absence sera officiellement classée comme EXCUSÉE.'
                  : 'L\'absence restera INJUSTIFIÉE.',
              style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: commentCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: AppStrings.directorComment),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text(AppStrings.cancel)),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final claimService = ClaimService();
              await claimService.directorDecideClaim(
                claim: claim,
                accepted: accepted,
                comment: commentCtrl.text.trim(),
                director: director,
              );
            },
            child: const Text(AppStrings.confirm),
          ),
        ],
      ),
    );
  }
}
