import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/theme/app_theme.dart';

class UserModel {
  final String uid;
  final String fullName;
  final String email;
  final UserRole role;
  final String? classId;
  final bool active;
  final DateTime createdAt;

  UserModel({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.role,
    this.classId,
    this.active = true,
    required this.createdAt,
  });

  factory UserModel.fromMap(Map<String, dynamic> data, String id) {
    return UserModel(
      uid: id,
      fullName: data['fullName'] as String? ?? '',
      email: data['email'] as String? ?? '',
      role: UserRole.fromString(data['role'] as String?),
      classId: data['classId'] as String?,
      active: data['active'] as bool? ?? true,
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] is Timestamp
              ? (data['createdAt'] as Timestamp).toDate()
              : DateTime.tryParse(data['createdAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fullName': fullName,
      'email': email,
      'role': role.keyName,
      'classId': classId,
      'active': active,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  UserModel copyWith({
    String? fullName,
    String? email,
    UserRole? role,
    String? classId,
    bool? active,
    DateTime? createdAt,
  }) {
    return UserModel(
      uid: uid,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      role: role ?? this.role,
      classId: classId ?? this.classId,
      active: active ?? this.active,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
