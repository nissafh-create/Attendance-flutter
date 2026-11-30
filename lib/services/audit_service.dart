import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/audit_log_model.dart';

class AuditService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference get _auditLogsRef => _firestore.collection('auditLogs');

  /// Write-once audit log creation
  Future<void> logAction({
    required String actorId,
    required String actorName,
    required String actorRole,
    required String action,
    required String targetType,
    required String targetId,
    dynamic oldValue,
    dynamic newValue,
  }) async {
    final docRef = _auditLogsRef.doc();
    final log = AuditLogModel(
      id: docRef.id,
      actorId: actorId,
      actorName: actorName,
      actorRole: actorRole,
      action: action,
      targetType: targetType,
      targetId: targetId,
      oldValue: oldValue,
      newValue: newValue,
      timestamp: DateTime.now(),
    );
    await docRef.set(log.toMap());
  }

  /// Appends an audit log entry to an existing Firestore WriteBatch
  void addLogToBatch({
    required WriteBatch batch,
    required String actorId,
    required String actorName,
    required String actorRole,
    required String action,
    required String targetType,
    required String targetId,
    dynamic oldValue,
    dynamic newValue,
  }) {
    final docRef = _auditLogsRef.doc();
    final log = AuditLogModel(
      id: docRef.id,
      actorId: actorId,
      actorName: actorName,
      actorRole: actorRole,
      action: action,
      targetType: targetType,
      targetId: targetId,
      oldValue: oldValue,
      newValue: newValue,
      timestamp: DateTime.now(),
    );
    batch.set(docRef, log.toMap());
  }

  /// Streams recent audit logs (read-only for Director)
  Stream<List<AuditLogModel>> getAuditLogsStream({int limit = 100}) {
    return _auditLogsRef
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) =>
                AuditLogModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
            .toList());
  }
}
