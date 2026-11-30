import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/claim_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/claim_service.dart';

class TeacherClaimsScreen extends StatefulWidget {
  const TeacherClaimsScreen({super.key});

  @override
  State<TeacherClaimsScreen> createState() => _TeacherClaimsScreenState();
}

class _TeacherClaimsScreenState extends State<TeacherClaimsScreen> {
  String _selectedStatus = 'all'; // 'all', 'submitted', 'accepted', 'rejected', 'escalated'
  String _searchQuery = '';
  final ClaimService _claimService = ClaimService();

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    if (user == null) return const SizedBox();

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search Bar
          TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search, size: 20),
              hintText: 'Rechercher par motif...',
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            onChanged: (val) => setState(() => _searchQuery = val.toLowerCase().trim()),
          ),
          const SizedBox(height: 12),

          // Status Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildStatusChip('all', 'Toutes'),
                const SizedBox(width: 8),
                _buildStatusChip('submitted', 'En attente'),
                const SizedBox(width: 8),
                _buildStatusChip('accepted', 'Acceptées'),
                const SizedBox(width: 8),
                _buildStatusChip('rejected', 'Refusées'),
                const SizedBox(width: 8),
                _buildStatusChip('escalated', 'Transférées'),
              ],
            ),
          ),
          const SizedBox(height: 16),

          Expanded(
            child: StreamBuilder<List<ClaimModel>>(
              stream: _claimService.getTeacherClaimsStream(user.uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final claims = snapshot.data ?? [];
                var filtered = claims.where((c) {
                  if (_selectedStatus == 'submitted' && c.status != 'submitted') {
                    return false;
                  } else if (_selectedStatus == 'accepted' && !c.status.startsWith('accepted')) {
                    return false;
                  } else if (_selectedStatus == 'rejected' && !c.status.startsWith('rejected')) {
                    return false;
                  } else if (_selectedStatus == 'escalated' && c.status != 'escalated_to_director') {
                    return false;
                  }

                  if (_searchQuery.isNotEmpty) {
                    final q = _searchQuery;
                    final matchReason = c.reason.toLowerCase().contains(q);
                    final matchComment = (c.teacherComment ?? '').toLowerCase().contains(q);
                    if (!matchReason && !matchComment) return false;
                  }

                  return true;
                }).toList();

                filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));

                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_circle_outline, size: 48, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        const Text(
                          'Aucune contestation d\'absence correspondante.',
                          style: TextStyle(color: AppTheme.textMuted),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final claim = filtered[index];
                    final isPending = claim.status == 'submitted';

                    return Card(
                      margin: const EdgeInsets.only(bottom: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: Color(0xFFE5E7EB)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    const CircleAvatar(
                                      radius: 12,
                                      backgroundColor: Color(0xFFF1F5F9),
                                      child: Icon(Icons.school_rounded, size: 14, color: Color(0xFF475569)),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      DateFormat('dd/MM/yyyy HH:mm').format(claim.createdAt),
                                      style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                                    ),
                                  ],
                                ),
                                _buildStatusBadge(claim.status),
                              ],
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Motif de contestation :',
                              style: TextStyle(fontSize: 12, color: AppTheme.textMuted, fontWeight: FontWeight.bold),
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
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(String key, String label) {
    final isSelected = _selectedStatus == key;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: AppTheme.seedTeacher,
      onSelected: (val) {
        if (val) setState(() => _selectedStatus = key);
      },
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bg = const Color(0xFFF1F5F9);
    Color text = const Color(0xFF475569);
    String label = status;

    switch (status) {
      case 'submitted':
        bg = const Color(0xFFFFFBEB);
        text = const Color(0xFFB45309);
        label = 'En attente';
        break;
      case 'accepted_by_teacher':
        bg = AppTheme.statusPresentBg;
        text = AppTheme.statusPresentText;
        label = 'Acceptée';
        break;
      case 'rejected_by_teacher':
        bg = AppTheme.statusAbsentBg;
        text = AppTheme.statusAbsentText;
        label = 'Refusée';
        break;
      case 'escalated_to_director':
        bg = const Color(0xFFFBE8D3);
        text = const Color(0xFF9A4200);
        label = 'Transférée direction';
        break;
      case 'accepted_by_director':
        bg = AppTheme.statusPresentBg;
        text = AppTheme.statusPresentText;
        label = 'Acceptée par direction';
        break;
      case 'rejected_by_director':
        bg = AppTheme.statusAbsentBg;
        text = AppTheme.statusAbsentText;
        label = 'Refusée par direction';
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
        style: TextStyle(
          color: text,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
  }

  void _openDecisionDialog(
    BuildContext context,
    ClaimModel claim,
    dynamic teacher,
    String action,
  ) {
    final commentCtrl = TextEditingController();
    String title = 'Accepter la contestation';
    if (action == 'reject') title = 'Refuser la contestation';
    if (action == 'escalate') title = 'Transférer à la direction';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              action == 'escalate'
                  ? 'La décision finale sera prise par la direction.'
                  : (action == 'accept'
                      ? 'L\'absence sera passée à "Excusé".'
                      : 'L\'absence restera "Absent".'),
              style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: commentCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Votre commentaire (optionnel)',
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
              Navigator.pop(ctx);
              final claimService = ClaimService();
              if (action == 'escalate') {
                await claimService.escalateClaim(
                  claim: claim,
                  comment: commentCtrl.text.trim(),
                  teacher: teacher,
                );
              } else {
                await claimService.teacherDecideClaim(
                  claim: claim,
                  accepted: action == 'accept',
                  comment: commentCtrl.text.trim(),
                  teacher: teacher,
                );
              }
            },
            child: const Text(AppStrings.confirm),
          ),
        ],
      ),
    );
  }
}
