import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/claim_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/claim_service.dart';

class DirectorClaimsScreen extends StatefulWidget {
  const DirectorClaimsScreen({super.key});

  @override
  State<DirectorClaimsScreen> createState() => _DirectorClaimsScreenState();
}

class _DirectorClaimsScreenState extends State<DirectorClaimsScreen> {
  String _selectedStatus = 'escalated'; // 'escalated', 'accepted', 'rejected', 'all'
  String _searchQuery = '';
  final ClaimService _claimService = ClaimService();

  @override
  Widget build(BuildContext context) {
    final director = context.watch<AuthProvider>().currentUser;
    if (director == null) return const SizedBox();

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search Bar
          TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search, size: 20),
              hintText: 'Rechercher par motif, cours...',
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
                _buildStatusChip('escalated', 'À arbitrer (Escaladées)'),
                const SizedBox(width: 8),
                _buildStatusChip('accepted', 'Acceptées'),
                const SizedBox(width: 8),
                _buildStatusChip('rejected', 'Refusées'),
                const SizedBox(width: 8),
                _buildStatusChip('all', 'Toutes'),
              ],
            ),
          ),
          const SizedBox(height: 16),

          Expanded(
            child: StreamBuilder<List<ClaimModel>>(
              stream: _claimService.getAllClaimsStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final allClaims = snapshot.data ?? [];
                var filtered = allClaims.where((c) {
                  // Status filter
                  if (_selectedStatus == 'escalated' && c.status != 'escalated_to_director') {
                    return false;
                  } else if (_selectedStatus == 'accepted' &&
                      c.status != 'accepted_by_director' &&
                      c.status != 'accepted_by_teacher') {
                    return false;
                  } else if (_selectedStatus == 'rejected' &&
                      c.status != 'rejected_by_director' &&
                      c.status != 'rejected_by_teacher') {
                    return false;
                  }

                  // Search query
                  if (_searchQuery.isNotEmpty) {
                    final q = _searchQuery;
                    final matchReason = c.reason.toLowerCase().contains(q);
                    final matchComment = (c.teacherComment ?? '').toLowerCase().contains(q);
                    final matchDirComment = (c.directorComment ?? '').toLowerCase().contains(q);
                    if (!matchReason && !matchComment && !matchDirComment) return false;
                  }

                  return true;
                }).toList();

                filtered.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.verified_outlined, size: 48, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        Text(
                          _selectedStatus == 'escalated'
                              ? 'Aucune réclamation escaladée en attente.'
                              : 'Aucune réclamation trouvée avec ces critères.',
                          style: const TextStyle(color: AppTheme.textMuted),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final claim = filtered[index];
                    final isEscalated = claim.status == 'escalated_to_director';

                    return Card(
                      margin: const EdgeInsets.only(bottom: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: isEscalated ? const Color(0xFFFBE8D3) : const Color(0xFFEEF0F4),
                          width: isEscalated ? 1.5 : 1.0,
                        ),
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
                                      DateFormat('dd/MM/yyyy HH:mm').format(claim.updatedAt),
                                      style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                                    ),
                                  ],
                                ),
                                _buildBadge(claim.status),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Motif élève : ${claim.reason}',
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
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
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.co_present_rounded, size: 16, color: Color(0xFF475569)),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Avis enseignant : ${claim.teacherComment}',
                                        style: const TextStyle(fontSize: 12, color: Color(0xFF334155)),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            if (claim.directorComment != null && claim.directorComment!.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppTheme.seedDirector.withOpacity(0.3),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.admin_panel_settings_rounded, size: 16, color: Color(0xFF4C458A)),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Décision direction : ${claim.directorComment}',
                                        style: const TextStyle(fontSize: 12, color: Color(0xFF4C458A), fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            if (isEscalated) ...[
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
      selectedColor: AppTheme.seedDirector.withOpacity(0.5),
      onSelected: (val) {
        if (val) setState(() => _selectedStatus = key);
      },
    );
  }

  Widget _buildBadge(String status) {
    Color bg = const Color(0xFFEEF2F6);
    Color text = const Color(0xFF475569);
    String label = status;

    if (status == 'escalated_to_director') {
      bg = const Color(0xFFFBE8D3);
      text = const Color(0xFF9A4200);
      label = 'Arbitrage Direction';
    } else if (status.startsWith('accepted')) {
      bg = AppTheme.statusPresentBg;
      text = AppTheme.statusPresentText;
      label = 'Acceptée';
    } else if (status.startsWith('rejected')) {
      bg = AppTheme.statusAbsentBg;
      text = AppTheme.statusAbsentText;
      label = 'Refusée';
    } else if (status == 'submitted') {
      bg = const Color(0xFFE0E7FF);
      text = const Color(0xFF3730A3);
      label = 'Enseignement';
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
              await _claimService.directorDecideClaim(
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
