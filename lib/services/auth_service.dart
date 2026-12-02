import 'package:get/get.dart';

import '../core/constants/app_config.dart';
import '../core/constants/app_roles.dart';
import '../core/utils/password_hasher.dart';
import '../data/repositories/auth_repository.dart';
import '../models/user_model.dart';

class AuthService {
  AuthService(this._authRepository);

  final AuthRepository _authRepository;
  final Rxn<UserModel> currentUser = Rxn<UserModel>();

  bool get isAdmin => currentUser.value?.role == AppRoles.admin;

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

  void logout() {
    currentUser.value = null;
  }

  String _createUserId() {
    return '${DateTime.now().microsecondsSinceEpoch}-'
        '${PasswordHasher.generateSalt(lengthBytes: 8)}';
  }
}

class AuthException implements Exception {
  const AuthException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'AuthException: $message';
}
