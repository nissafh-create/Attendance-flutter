import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '../core/theme/app_theme.dart';
import '../models/user_model.dart';
import 'audit_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuditService _auditService = AuditService();

  User? get currentFirebaseUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Reads current user profile from Firestore
  Future<UserModel?> getCurrentUserProfile() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    final doc = await _firestore.collection('users').doc(user.uid).get();
    if (!doc.exists || doc.data() == null) return null;

    return UserModel.fromMap(doc.data()!, doc.id);
  }

  /// Sign in with email and password
  Future<UserModel> signIn(String email, String password) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final uid = credential.user!.uid;
      final doc = await _firestore.collection('users').doc(uid).get();

      if (!doc.exists || doc.data() == null) {
        await _auth.signOut();
        throw Exception('Profil introuvable dans Firestore. Avez-vous créé le document users/$uid ?');
      }

      final userModel = UserModel.fromMap(doc.data()!, uid);

      if (!userModel.active) {
        await _auth.signOut();
        throw Exception('Compte désactivé. Veuillez contacter l\'administration.');
      }

      return userModel;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'invalid-api-key' || e.message?.contains('API key not valid') == true) {
        throw Exception('Clé Firebase invalide. Veuillez exécuter flutterfire configure avec votre vrai projet.');
      } else if (e.code == 'user-not-found' || e.code == 'wrong-password' || e.code == 'invalid-credential') {
        throw Exception('Email ou mot de passe incorrect.');
      } else if (e.code == 'user-disabled') {
        throw Exception('Ce compte utilisateur a été désactivé.');
      } else if (e.code == 'operation-not-allowed') {
        throw Exception('L\'authentification par Email/Mot de passe n\'est pas activée dans la console Firebase.');
      } else {
        throw Exception(e.message ?? 'Erreur d\'authentification (${e.code})');
      }
    }
  }

  /// Sends a password reset email
  Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  /// Sign out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  /// Creates a new user (Student or Teacher) using a SECONDARY Firebase app instance
  /// so that the current Director user is NEVER logged out!
  Future<UserModel> createUserByDirector({
    required String email,
    required String fullName,
    required UserRole role,
    String? classId,
    String? specialty,
    required UserModel directorUser,
  }) async {
    // Generate temporary random password
    final tempPassword = _generateRandomPassword();

    // Secondary Firebase app initialization
    FirebaseApp secondaryApp;
    const secondaryAppName = 'UserCreationApp';

    try {
      secondaryApp = Firebase.app(secondaryAppName);
    } catch (_) {
      // If not yet initialized, initialize with the default app's options
      secondaryApp = await Firebase.initializeApp(
        name: secondaryAppName,
        options: Firebase.app().options,
      );
    }

    final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);

    try {
      // 1. Create auth user in secondary instance
      final userCred = await secondaryAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: tempPassword,
      );

      final newUid = userCred.user!.uid;

      // 2. Prepare user model
      final newUser = UserModel(
        uid: newUid,
        fullName: fullName.trim(),
        email: email.trim(),
        role: role,
        classId: classId,
        specialty: specialty,
        active: true,
        createdAt: DateTime.now(),
      );

      // 3. Batch write user in Firestore and log audit trail
      final batch = _firestore.batch();
      final userDocRef = _firestore.collection('users').doc(newUid);
      batch.set(userDocRef, newUser.toMap());

      _auditService.addLogToBatch(
        batch: batch,
        actorId: directorUser.uid,
        actorName: directorUser.fullName,
        actorRole: directorUser.role.keyName,
        action: 'user_created',
        targetType: 'user',
        targetId: newUid,
        oldValue: null,
        newValue: {
          'email': newUser.email,
          'role': newUser.role.keyName,
          'classId': newUser.classId,
          'specialty': newUser.specialty,
        },
      );

      await batch.commit();

      // 4. Send password reset email so user sets their permanent password
      await _auth.sendPasswordResetEmail(email: email.trim());

      // 5. Sign out secondary auth instance to keep it clean
      await secondaryAuth.signOut();

      return newUser;
    } finally {
      // On some platforms or tests, delete secondary app if needed or keep for next creation
    }
  }

  /// Update user profile details
  Future<void> updateUser({
    required UserModel targetUser,
    required String fullName,
    String? classId,
    String? specialty,
    required UserModel directorUser,
  }) async {
    final batch = _firestore.batch();
    final userRef = _firestore.collection('users').doc(targetUser.uid);

    final updates = <String, dynamic>{
      'fullName': fullName.trim(),
      'classId': classId,
      'specialty': specialty,
    };

    batch.update(userRef, updates);

    _auditService.addLogToBatch(
      batch: batch,
      actorId: directorUser.uid,
      actorName: directorUser.fullName,
      actorRole: directorUser.role.keyName,
      action: 'user_updated',
      targetType: 'user',
      targetId: targetUser.uid,
      oldValue: {
        'fullName': targetUser.fullName,
        'classId': targetUser.classId,
        'specialty': targetUser.specialty,
      },
      newValue: updates,
    );

    await batch.commit();
  }

  /// Toggle user active status (deactivate / reactivate)
  Future<void> toggleUserActive({
    required UserModel targetUser,
    required bool newActiveState,
    required UserModel directorUser,
  }) async {
    final batch = _firestore.batch();
    final userRef = _firestore.collection('users').doc(targetUser.uid);

    batch.update(userRef, {'active': newActiveState});

    _auditService.addLogToBatch(
      batch: batch,
      actorId: directorUser.uid,
      actorName: directorUser.fullName,
      actorRole: directorUser.role.keyName,
      action: newActiveState ? 'user_reactivated' : 'user_deactivated',
      targetType: 'user',
      targetId: targetUser.uid,
      oldValue: {'active': targetUser.active},
      newValue: {'active': newActiveState},
    );

    await batch.commit();
  }

  /// Streams users list with optional role/class filter
  Stream<List<UserModel>> getUsersStream({UserRole? roleFilter, String? classFilter}) {
    Query query = _firestore.collection('users');
    if (roleFilter != null) {
      query = query.where('role', isEqualTo: roleFilter.keyName);
    }
    if (classFilter != null && classFilter.isNotEmpty) {
      query = query.where('classId', isEqualTo: classFilter);
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => UserModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
          .toList();
    });
  }

  String _generateRandomPassword() {
    const chars = 'AaBbCcDdEeFfGgHhIiJjKkLlMmNnOoPpQqRrSsTtUuVvWwXxYyZz1234567890!@#\$%';
    final rnd = Random.secure();
    return List.generate(14, (i) => chars[rnd.nextInt(chars.length)]).join();
  }
}
