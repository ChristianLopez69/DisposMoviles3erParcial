import '../core/constants/app_roles.dart';
import '../core/constants/database_constants.dart';

class UserModel {
  const UserModel({
    required this.id,
    required this.email,
    required this.passwordHash,
    required this.salt,
    required this.role,
    required this.createdAt,
    required this.updatedAt,
    this.isActive = true,
  });

  final String id;
  final String email;
  final String passwordHash;
  final String salt;
  final String role;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isActive;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      DatabaseConstants.id: id,
      DatabaseConstants.email: email,
      DatabaseConstants.passwordHash: passwordHash,
      DatabaseConstants.salt: salt,
      DatabaseConstants.role: role,
      DatabaseConstants.createdAt: createdAt.toUtc().toIso8601String(),
      DatabaseConstants.updatedAt: updatedAt.toUtc().toIso8601String(),
      DatabaseConstants.isActive: isActive ? 1 : 0,
    };
  }

  factory UserModel.fromMap(Map<String, Object?> map) {
    return UserModel(
      id: map[DatabaseConstants.id] as String,
      email: map[DatabaseConstants.email] as String,
      passwordHash: map[DatabaseConstants.passwordHash] as String,
      salt: map[DatabaseConstants.salt] as String,
      role: map[DatabaseConstants.role] as String,
      createdAt: DateTime.parse(map[DatabaseConstants.createdAt] as String),
      updatedAt: DateTime.parse(map[DatabaseConstants.updatedAt] as String),
      isActive: (map[DatabaseConstants.isActive] as int) == 1,
    );
  }

  UserModel copyWith({
    String? id,
    String? email,
    String? passwordHash,
    String? salt,
    String? role,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isActive,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      passwordHash: passwordHash ?? this.passwordHash,
      salt: salt ?? this.salt,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isActive: isActive ?? this.isActive,
    );
  }

  bool get isStandardReporter => role == AppRoles.student;
}
