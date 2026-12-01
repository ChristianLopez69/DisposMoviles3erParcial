import 'package:get/get.dart';

import '../core/constants/app_config.dart';
import '../core/constants/app_roles.dart';
import '../core/utils/password_hasher.dart';
import '../data/repositories/auth_repository.dart';
import '../models/user_model.dart';

/// Orquesta registro, autenticación y sesión reactiva en memoria.
///
/// La sesión no se conserva entre reinicios en esta fase: evita introducir un
/// mecanismo de persistencia de credenciales que aún no tiene UX definida.
class AuthService {
  AuthService(this._authRepository);

  final AuthRepository _authRepository;

  /// Usuario autenticado accesible de forma reactiva por controladores GetX.
  final Rxn<UserModel> currentUser = Rxn<UserModel>();

  /// Atajo que permite a la UI decidir qué destino corresponde al rol activo.
  bool get isAdmin => currentUser.value?.role == AppRoles.admin;

  /// Crea un usuario público; el rol nunca proviene del formulario.
  Future<UserModel> register({
    required String email,
    required String password,
  }) async {
    if (email.trim().isEmpty || password.isEmpty) {
      throw const AuthException(
        'Completa el identificador y la contraseña para registrarte.',
      );
    }

    final normalizedIdentifier = email.trim();
    final salt = PasswordHasher.generateSalt(
      lengthBytes: AppConfig.passwordSaltLengthBytes,
    );
    final now = DateTime.now().toUtc();
    final user = UserModel(
      id: _createUserId(),
      email: normalizedIdentifier,
      passwordHash: PasswordHasher.hashPassword(password, salt),
      salt: salt,
      role: AppRoles.student,
      createdAt: now,
      updatedAt: now,
    );

    try {
      await _authRepository.registerUser(user);
      currentUser.value = user;
      return user;
    } on AuthRepositoryException catch (error) {
      throw AuthException(error.message, cause: error);
    }
  }

  /// Autentica por correo o ID local sin validar formato de correo.
  Future<UserModel> login({
    required String identifier,
    required String password,
  }) async {
    if (identifier.trim().isEmpty || password.isEmpty) {
      throw const AuthException('Escribe tu identificador y contraseña.');
    }

    try {
      final user = await _authRepository.findByIdentifier(identifier.trim());
      if (user == null ||
          !user.isActive ||
          !PasswordHasher.verifyPassword(
            password: password,
            salt: user.salt,
            passwordHash: user.passwordHash,
          )) {
        throw const AuthException('Identificador o contraseña incorrectos.');
      }
      currentUser.value = user;
      return user;
    } on AuthRepositoryException catch (error) {
      throw AuthException(error.message, cause: error);
    }
  }

  /// Cierra la sesión activa y borra el usuario reactivo en memoria.
  void logout() {
    currentUser.value = null;
  }

  String _createUserId() {
    return '${DateTime.now().microsecondsSinceEpoch}-'
        '${PasswordHasher.generateSalt(lengthBytes: 8)}';
  }
}

/// Fallo de autenticación con mensaje apto para la interfaz.
class AuthException implements Exception {
  const AuthException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'AuthException: $message';
}
