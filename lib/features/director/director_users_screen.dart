import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/school_class_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/auth_service.dart';
import '../../services/timetable_service.dart';
import '../../services/seed_service.dart';

class DirectorUsersScreen extends StatefulWidget {
  const DirectorUsersScreen({super.key});

  @override
  State<DirectorUsersScreen> createState() => _DirectorUsersScreenState();
}

class _DirectorUsersScreenState extends State<DirectorUsersScreen> {
  final AuthService _authService = AuthService();
  final TimetableService _timetableService = TimetableService();

  UserRole? _filterRole;
  String _searchQuery = '';
  bool _isSeeding = false;

  @override
  Widget build(BuildContext context) {
    final director = context.watch<AuthProvider>().currentUser;
    if (director == null) return const SizedBox();

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top controls
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Rechercher par nom ou email...',
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                label: const Text(AppStrings.addUser),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.seedDirector,
                  foregroundColor: AppTheme.textCharcoal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
                onPressed: () => _openAddUserDialog(context, director),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                icon: _isSeeding
                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.cloud_upload_outlined, size: 18),
                label: const Text('Charger les 19 classes, 10 profs et 60 élèves', style: TextStyle(fontSize: 12)),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                ),
                onPressed: _isSeeding ? null : () => _confirmSeedData(context, director),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Role Filter chips
          Row(
            children: [
              ChoiceChip(
                label: const Text('Tous'),
                selected: _filterRole == null,
                onSelected: (val) => setState(() => _filterRole = null),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Élèves'),
                selected: _filterRole == UserRole.student,
                onSelected: (val) => setState(() => _filterRole = val ? UserRole.student : null),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Enseignants'),
                selected: _filterRole == UserRole.teacher,
                onSelected: (val) => setState(() => _filterRole = val ? UserRole.teacher : null),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // User list
          Expanded(
            child: StreamBuilder<List<UserModel>>(
              stream: _authService.getUsersStream(roleFilter: _filterRole),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                var users = snapshot.data ?? [];
                if (_searchQuery.isNotEmpty) {
                  users = users
                      .where((u) =>
                          u.fullName.toLowerCase().contains(_searchQuery) ||
                          u.email.toLowerCase().contains(_searchQuery))
                      .toList();
                }

                users.sort((a, b) {
                  final aIsDirector = a.role == UserRole.director;
                  final bIsDirector = b.role == UserRole.director;
                  if (aIsDirector && !bIsDirector) return -1;
                  if (!aIsDirector && bIsDirector) return 1;
                  return a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase());
                });

                if (users.isEmpty) {
                  return const Center(
                    child: Text(
                      'Aucun utilisateur correspondant.',
                      style: TextStyle(color: AppTheme.textMuted),
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final u = users[index];
                    final isDirectorUser = u.role == UserRole.director;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      color: isDirectorUser ? const Color(0xFFFAF8FE) : Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: isDirectorUser ? const Color(0xFFD6C8F2) : const Color(0xFFEEF0F4),
                          width: isDirectorUser ? 1.5 : 1.0,
                        ),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppTheme.getSeedForRole(u.role).withOpacity(0.5),
                          child: isDirectorUser
                              ? const Icon(Icons.admin_panel_settings_rounded, size: 20, color: Color(0xFF4C458A))
                              : Text(
                                  u.fullName.isNotEmpty ? u.fullName[0].toUpperCase() : '?',
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textCharcoal),
                                ),
                        ),
                        title: Row(
                          children: [
                            Text(
                              u.fullName,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            if (isDirectorUser) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppTheme.seedDirector.withOpacity(0.5),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.push_pin_rounded, size: 12, color: Color(0xFF4C458A)),
                                    SizedBox(width: 3),
                                    Text('Épinglé', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF4C458A))),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(width: 8),
                            _buildActiveBadge(u.active),
                          ],
                        ),
                        subtitle: Text(
                          '${u.email}  •  ${u.role.labelFr}${u.role == UserRole.student && u.classId != null ? " (${u.classId!.toUpperCase()})" : ""}${u.role == UserRole.teacher && u.specialty != null ? " - " + u.specialty! : ""}',
                          style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (val) {
                            if (val == 'edit') {
                              _openEditUserDialog(context, u, director);
                            } else if (val == 'toggle_active') {
                              _authService.toggleUserActive(
                                targetUser: u,
                                newActiveState: !u.active,
                                directorUser: director,
                              );
                            }
                          },
                          itemBuilder: (ctx) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(Icons.edit_outlined, size: 18),
                                  SizedBox(width: 8),
                                  Text('Modifier'),
                                ],
                              ),
                            ),
                            if (u.uid != director.uid)
                              PopupMenuItem(
                                value: 'toggle_active',
                                child: Row(
                                  children: [
                                    Icon(
                                      u.active ? Icons.block : Icons.check_circle_outline,
                                      size: 18,
                                      color: u.active ? AppTheme.statusAbsentText : AppTheme.statusPresentText,
                                    ),
                                    SizedBox(width: 8),
                                    Text(u.active ? 'Désactiver' : 'Réactiver'),
                                  ],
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
          ),
        ],
      ),
    );
  }

  Widget _buildActiveBadge(bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: active ? AppTheme.statusPresentBg : AppTheme.statusAbsentBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        active ? 'Actif' : 'Désactivé',
        style: TextStyle(
          color: active ? AppTheme.statusPresentText : AppTheme.statusAbsentText,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  void _confirmSeedData(BuildContext context, UserModel director) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Charger les données académiques'),
        content: const Text(
          'Voulez-vous charger automatiquement dans la base de données :\n\n'
          '• 4 Filières / Sections\n'
          '• 19 Classes (TI, DSI, RSI, EMB)\n'
          '• 10 Professeurs avec spécialités\n'
          '• 60 Étudiants tunisiens répartis dans les classes',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              setState(() => _isSeeding = true);
              try {
                await SeedService().seedTunisianAcademicData(director);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Les 19 classes, 10 professeurs et 60 étudiants ont été enregistrés avec succès dans Firestore !'),
                      backgroundColor: AppTheme.statusPresentText,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Erreur : $e'),
                      backgroundColor: AppTheme.statusAbsentText,
                    ),
                  );
                }
              } finally {
                if (mounted) setState(() => _isSeeding = false);
              }
            },
            child: const Text('Confirmer et charger'),
          ),
        ],
      ),
    );
  }

  void _openAddUserDialog(BuildContext context, UserModel director) {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final specialtyCtrl = TextEditingController();
    UserRole selectedRole = UserRole.student;
    String? selectedClass;
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text(AppStrings.addUser),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: AppStrings.fullNameLabel),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: AppStrings.emailLabel),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<UserRole>(
                    value: selectedRole,
                    decoration: const InputDecoration(labelText: AppStrings.roleLabel),
                    items: const [
                      DropdownMenuItem(value: UserRole.student, child: Text('Élève')),
                      DropdownMenuItem(value: UserRole.teacher, child: Text('Enseignant')),
                    ],
                    onChanged: (val) {
                      if (val != null) setDialogState(() => selectedRole = val);
                    },
                  ),
                  if (selectedRole == UserRole.student) ...[
                    const SizedBox(height: 16),
                    StreamBuilder<List<SchoolClassModel>>(
                      stream: _timetableService.getClassesStream(),
                      builder: (context, snapClasses) {
                        final classes = snapClasses.data ?? [];
                        return DropdownButtonFormField<String>(
                          value: selectedClass,
                          decoration: const InputDecoration(labelText: AppStrings.classLabel),
                          items: classes.map((c) {
                            return DropdownMenuItem(
                              value: c.name,
                              child: Text('${c.name.toUpperCase()} (${c.section})'),
                            );
                          }).toList(),
                          onChanged: (val) => setDialogState(() => selectedClass = val),
                        );
                      },
                    ),
                  ],
                  if (selectedRole == UserRole.teacher) ...[
                    const SizedBox(height: 16),
                    TextField(
                      controller: specialtyCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Spécialité',
                        hintText: 'Ex: Développement Web, Réseaux, IOT...',
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(AppStrings.cancel),
              ),
              ElevatedButton(
                onPressed: isSubmitting
                    ? null
                    : () async {
                        final name = nameCtrl.text.trim();
                        final email = emailCtrl.text.trim();
                        if (name.isEmpty || email.isEmpty) return;

                        setDialogState(() => isSubmitting = true);
                        try {
                          await _authService.createUserByDirector(
                            email: email,
                            fullName: name,
                            role: selectedRole,
                            classId: selectedRole == UserRole.student ? selectedClass : null,
                            specialty: selectedRole == UserRole.teacher ? specialtyCtrl.text.trim() : null,
                            directorUser: director,
                          );

                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(AppStrings.userCreatedSuccess),
                                backgroundColor: AppTheme.statusPresentText,
                              ),
                            );
                          }
                        } catch (e) {
                          setDialogState(() => isSubmitting = false);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Erreur : ${e.toString().replaceAll("Exception: ", "")}'),
                                backgroundColor: AppTheme.statusAbsentText,
                              ),
                            );
                          }
                        }
                      },
                child: isSubmitting
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text(AppStrings.save),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openEditUserDialog(BuildContext context, UserModel user, UserModel director) {
    final nameCtrl = TextEditingController(text: user.fullName);
    final specialtyCtrl = TextEditingController(text: user.specialty ?? '');
    String? selectedClass = user.classId;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text(AppStrings.editUser),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: AppStrings.fullNameLabel),
                ),
                if (user.role == UserRole.student) ...[
                  const SizedBox(height: 16),
                  StreamBuilder<List<SchoolClassModel>>(
                    stream: _timetableService.getClassesStream(),
                    builder: (context, snapClasses) {
                      final classes = snapClasses.data ?? [];
                      return DropdownButtonFormField<String>(
                        value: selectedClass,
                        decoration: const InputDecoration(labelText: AppStrings.classLabel),
                        items: classes.map((c) {
                          return DropdownMenuItem(
                            value: c.name,
                            child: Text('${c.name.toUpperCase()} (${c.section})'),
                          );
                        }).toList(),
                        onChanged: (val) => setDialogState(() => selectedClass = val),
                      );
                    },
                  ),
                ],
                if (user.role == UserRole.teacher) ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: specialtyCtrl,
                    decoration: const InputDecoration(labelText: 'Spécialité'),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(AppStrings.cancel),
              ),
              ElevatedButton(
                onPressed: () async {
                  final name = nameCtrl.text.trim();
                  if (name.isEmpty) return;

                  Navigator.pop(ctx);
                  await _authService.updateUser(
                    targetUser: user,
                    fullName: name,
                    classId: user.role == UserRole.student ? selectedClass : null,
                    specialty: user.role == UserRole.teacher ? specialtyCtrl.text.trim() : null,
                    directorUser: director,
                  );
                },
                child: const Text(AppStrings.save),
              ),
            ],
          );
        },
      ),
    );
  }
}
