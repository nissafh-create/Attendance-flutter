import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../models/audit_log_model.dart';
import '../../services/audit_service.dart';

class DirectorAuditScreen extends StatefulWidget {
  const DirectorAuditScreen({super.key});

  @override
  State<DirectorAuditScreen> createState() => _DirectorAuditScreenState();
}

class _DirectorAuditScreenState extends State<DirectorAuditScreen> {
  final AuditService _auditService = AuditService();
  String _filterAction = 'all';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildActionChip('all', 'Toutes les actions'),
                const SizedBox(width: 8),
                _buildActionChip('attendance_validated', 'Validations d\'appel'),
                const SizedBox(width: 8),
                _buildActionChip('attendance_self_declared', 'Auto-déclarations'),
                const SizedBox(width: 8),
                _buildActionChip('claim_submitted', 'Réclamations'),
                const SizedBox(width: 8),
                _buildActionChip('user_created', 'Créations d\'utilisateurs'),
                const SizedBox(width: 8),
                _buildActionChip('ai_query', 'Questions IA'),
              ],
            ),
          ),
          const SizedBox(height: 16),

          Expanded(
            child: StreamBuilder<List<AuditLogModel>>(
              stream: _auditService.getAuditLogsStream(limit: 100),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                var logs = snapshot.data ?? [];
                if (_filterAction != 'all') {
                  logs = logs.where((l) => l.action == _filterAction).toList();
                }

                if (logs.isEmpty) {
                  return const Center(
                    child: Text(
                      'Aucun enregistrement d\'audit disponible.',
                      style: TextStyle(color: AppTheme.textMuted),
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: logs.length,
                  itemBuilder: (context, index) {
                    final log = logs[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFFF1F5F9),
                          child: Icon(_getActionIcon(log.action), size: 18, color: const Color(0xFF475569)),
                        ),
                        title: Row(
                          children: [
                            Flexible(
                              child: Text(
                                log.actorName,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(_getRoleIcon(log.actorRole), size: 14, color: AppTheme.textMuted),
                            const SizedBox(width: 3),
                            Text(
                              '(${log.actorRole})',
                              style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                            ),
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 2),
                            Text(
                              'Action : ${log.action}  •  Cible : ${log.targetType}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            if (log.newValue != null)
                              Text(
                                'Détails : ${log.newValue}',
                                style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                        trailing: Text(
                          DateFormat('dd/MM HH:mm').format(log.timestamp),
                          style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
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

  Widget _buildActionChip(String actionKey, String label) {
    final isSelected = _filterAction == actionKey;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (val) {
        if (val) setState(() => _filterAction = actionKey);
      },
    );
  }

  IconData _getRoleIcon(String role) {
    switch (role.toLowerCase()) {
      case 'director':
      case 'directeur':
        return Icons.admin_panel_settings_rounded;
      case 'teacher':
      case 'enseignant':
        return Icons.co_present_rounded;
      case 'student':
      case 'eleve':
      case 'élève':
        return Icons.school_rounded;
      default:
        return Icons.person_rounded;
    }
  }

  IconData _getActionIcon(String action) {
    switch (action) {
      case 'attendance_validated':
        return Icons.fact_check_rounded;
      case 'attendance_self_declared':
        return Icons.pan_tool_outlined;
      case 'claim_submitted':
      case 'claim_teacher_decision':
      case 'claim_director_decision':
        return Icons.gavel_rounded;
      case 'user_created':
      case 'user_updated':
        return Icons.person_outline_rounded;
      case 'ai_query':
        return Icons.auto_awesome_rounded;
      default:
        return Icons.receipt_long_rounded;
    }
  }
}
