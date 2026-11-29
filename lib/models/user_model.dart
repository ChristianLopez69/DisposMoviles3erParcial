import '../core/constants/app_roles.dart';
import '../core/constants/database_constants.dart';

/// Representa una cuenta local, sin guardar nunca la contraseña original.
class UserModel {
  /// Crea un usuario con hash y sal ya calculados.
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

  /// Identificador local estable almacenado como texto.
  final String id;

  /// Correo de inicio de sesión; no se restringe su formato ni dominio.
  final String email;

  /// Hash SHA-256 de la contraseña combinado con `salt`.
  final String passwordHash;

  /// Sal aleatoria hexadecimal única para la contraseña de este usuario.
  final String salt;

  /// Rol de acceso: `ADMIN` o `STUDENT`.
  final String role;

  /// Fecha UTC de creación serializada en formato ISO-8601.
  final DateTime createdAt;

  /// Fecha UTC de la última modificación serializada en formato ISO-8601.
  final DateTime updatedAt;

  /// Indica si la cuenta está habilitada para iniciar sesión.
  final bool isActive;

  /// Convierte el modelo al mapa de columnas de SQLite.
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

  /// Reconstruye un usuario desde una fila SQLite.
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

  /// Crea una copia permitiendo cambiar campos puntuales.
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

  /// Comprueba si el rol corresponde al perfil reportante estándar.
  bool get isStandardReporter => role == AppRoles.student;
}
