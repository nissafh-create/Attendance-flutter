/// Centralized UI strings in French for the School Attendance Management Platform.
class AppStrings {
  // App
  static const String appTitle = 'Gestion des Absences Scolaires';
  static const String appSubtitle = 'Plateforme de suivi et de gestion des présences';

  // Auth & Roles
  static const String loginTitle = 'Connexion';
  static const String loginSubtitle = 'Accédez à votre espace scolaire';
  static const String emailLabel = 'Adresse email';
  static const String passwordLabel = 'Mot de passe';
  static const String loginButton = 'Se connecter';
  static const String forgotPassword = 'Mot de passe oublié ?';
  static const String resetPasswordSent = 'Un email de réinitialisation vous a été envoyé.';
  static const String logout = 'Déconnexion';
  static const String logoutConfirm = 'Êtes-vous sûr de vouloir vous déconnecter ?';
  static const String roleStudent = 'Élève';
  static const String roleTeacher = 'Enseignant';
  static const String roleDirector = 'Directeur';
  static const String accountDeactivated = 'Votre compte est désactivé. Veuillez contacter l\'administration.';
  static const String invalidCredentials = 'Email ou mot de passe incorrect.';
  static const String networkError = 'Erreur réseau. Vérifiez votre connexion.';
  static const String unexpectedError = 'Une erreur inattendue est survenue.';

  // Navigation
  static const String navHome = 'Accueil';
  static const String navTimetable = 'Emploi du temps';
  static const String navHistory = 'Historique';
  static const String navClaims = 'Réclamations';
  static const String navDashboard = 'Tableau de bord';
  static const String navUsers = 'Utilisateurs';
  static const String navClasses = 'Classes & Cours';
  static const String navAudit = 'Journal d\'audit';
  static const String navAssistant = 'Assistant IA';

  // Attendance Statuses
  static const String statusPresent = 'Présent';
  static const String statusAbsent = 'Absent';
  static const String statusLate = 'En retard';
  static const String statusExcused = 'Excusé';
  static const String statusPending = 'En attente';
  static const String statusValidated = 'Validé';

  // Student Screen
  static const String studentTodaySessions = 'Séances d\'aujourd\'hui';
  static const String studentAttendanceRate = 'Taux de présence';
  static const String studentAbsencesCount = 'Nombre d\'absences';
  static const String studentPendingClaims = 'Réclamations en cours';
  static const String selfDeclare = 'Auto-déclaration';
  static const String declarePresence = 'Déclarer ma présence';
  static const String declareAbsence = 'Signaler une absence';
  static const String declarationSubmitted = 'Votre déclaration a été enregistrée.';
  static const String claimAbsence = 'Contester cette absence';
  static const String claimReason = 'Motif de contestation';
  static const String claimProofUrl = 'Lien du justificatif (optionnel)';
  static const String submitClaim = 'Envoyer la réclamation';
  static const String filterByCourse = 'Filtrer par cours';
  static const String filterByStatus = 'Filtrer par statut';
  static const String allCourses = 'Tous les cours';
  static const String allStatuses = 'Tous les statuts';

  // Teacher Screen
  static const String teacherTodaySessions = 'Mes cours du jour';
  static const String teacherPendingReviews = 'Déclarations à valider';
  static const String attendanceSheet = 'Feuille d\'appel';
  static const String markAllPresent = 'Tous présents';
  static const String validateAttendance = 'Valider l\'appel';
  static const String attendanceValidatedSuccess = 'Feuille d\'appel validée avec succès.';
  static const String studentDeclarationNotice = 'Déclaration de l\'élève :';
  static const String teacherAcceptClaim = 'Accepter la réclamation';
  static const String teacherRejectClaim = 'Refuser la réclamation';
  static const String teacherEscalateClaim = 'Transférer à la direction';
  static const String teacherComment = 'Commentaire enseignant';

  // Director Screen
  static const String directorDashboard = 'Tableau de bord Direction';
  static const String absenceRatePerClass = 'Taux d\'absence par classe';
  static const String topAbsentStudents = 'Élèves les plus absents';
  static const String escalatedClaims = 'Réclamations escaladées';
  static const String schoolRules = 'Règles de l\'établissement';
  static const String maxUnexcusedAbsences = 'Seuil d\'absences injustifiées autorisées';
  static const String warningThresholdExceeded = 'Seuil d\'alerte dépassé';
  static const String finalDecision = 'Décision finale';
  static const String acceptClaimFinal = 'Accepter définitivement (Excusé)';
  static const String rejectClaimFinal = 'Rejeter définitivement';
  static const String directorComment = 'Commentaire de la direction';

  // User Management
  static const String manageUsers = 'Gestion des utilisateurs';
  static const String addUser = 'Ajouter un utilisateur';
  static const String editUser = 'Modifier l\'utilisateur';
  static const String fullNameLabel = 'Nom complet';
  static const String roleLabel = 'Rôle';
  static const String classLabel = 'Classe / Groupe';
  static const String statusActive = 'Actif';
  static const String statusInactive = 'Désactivé';
  static const String deactivateUser = 'Désactiver le compte';
  static const String reactivateUser = 'Réactiver le compte';
  static const String userCreatedSuccess = 'Utilisateur créé. Un email de configuration lui a été envoyé.';

  // Timetable Management
  static const String addSession = 'Nouvelle séance';
  static const String editSession = 'Modifier la séance';
  static const String courseLabel = 'Cours';
  static const String teacherLabel = 'Enseignant';
  static const String roomLabel = 'Salle';
  static const String dayLabel = 'Jour de la semaine';
  static const String startTimeLabel = 'Heure de début';
  static const String endTimeLabel = 'Heure de fin';
  static const String recurringLabel = 'Séance hebdomadaire récurrente';

  // Audit
  static const String auditTrail = 'Journal d\'audit';
  static const String filterByActor = 'Filtrer par auteur';
  static const String filterByAction = 'Filtrer par action';
  static const String actionUserCreated = 'Création d\'utilisateur';
  static const String actionUserUpdated = 'Modification d\'utilisateur';
  static const String actionAttendanceValidated = 'Validation d\'appel';
  static const String actionAttendanceDeclared = 'Auto-déclaration';
  static const String actionClaimCreated = 'Dépôt de réclamation';
  static const String actionClaimDecided = 'Décision sur réclamation';
  static const String actionSessionCreated = 'Création de séance';

  // AI Assistant (Groq)
  static const String aiAssistantTitle = 'Assistant Scolaire IA';
  static const String aiAssistantSubtitle = 'Posez des questions sur vos présences et cours';
  static const String aiInputHint = 'Posez votre question ici en français...';
  static const String aiThinking = 'L\'assistant réfléchit...';
  static const String aiClearHistory = 'Effacer la conversation';
  static const String aiEmptyPrompt = 'Bonjour ! Que souhaitez-vous savoir aujourd\'hui ?';
  static const String aiSuggestedTitle = 'Questions suggérées :';
  static const String aiErrorNetwork = 'Impossible de contacter l\'assistant. Vérifiez votre connexion.';
  static const String aiErrorApiKey = 'Clé API Groq invalide ou manquante dans .env.';
  static const String aiErrorRateLimit = 'Trop de requêtes. Veuillez patienter un instant.';
  static const String aiErrorTimeout = 'Le délai de réponse a expiré. Réessayez.';
  static const String aiReadOnlyNotice = 'Cet assistant consulte uniquement les données auxquelles vous avez droit.';

  // Common UI
  static const String save = 'Enregistrer';
  static const String cancel = 'Annuler';
  static const String confirm = 'Confirmer';
  static const String close = 'Fermer';
  static const String search = 'Rechercher...';
  static const String noDataFound = 'Aucune donnée disponible';
  static const String loading = 'Chargement en cours...';
  static const String refresh = 'Actualiser';
  static const String details = 'Détails';
  static const String actions = 'Actions';
}
