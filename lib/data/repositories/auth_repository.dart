import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_roles.dart';
import '../../core/constants/database_constants.dart';
import '../../data/database/app_database.dart';
import '../../models/user_model.dart';

/// Encapsula las consultas de autenticación contra SQLite.
///
/// El repositorio no decide cómo se valida una contraseña: recibe modelos con
/// hash ya calculado desde `AuthService` y únicamente persiste/recupera datos.
class AuthRepository {
  AuthRepository(this._database);

  final AppDatabase _database;

  /// Busca una cuenta por su identificador local o por el correo exacto.
  ///
  /// El correo se trata como identificador opaco; no se valida su formato ni
  /// dominio. La consulta usa parámetros para evitar concatenar entrada SQL.
  Future<UserModel?> findByIdentifier(String identifier) async {
    try {
      final rows = await (await _database.database).query(
        DatabaseConstants.usersTable,
        where: '${DatabaseConstants.id} = ? OR ${DatabaseConstants.email} = ?',
        whereArgs: <Object?>[identifier, identifier],
        limit: 1,
      );
      if (rows.isEmpty) return null;
      return UserModel.fromMap(rows.first);
    } on DatabaseException catch (error) {
      throw AuthRepositoryException(
        'No se pudo consultar la cuenta local.',
        cause: error,
      );
    }
  }

  /// Inserta cuentas públicas exclusivamente con el rol estándar STUDENT.
  ///
  /// Se vuelve a comprobar el rol aunque el servicio lo establezca por defecto,
  /// para impedir que este límite dependa de la interfaz o del llamador.
  Future<void> registerUser(UserModel user) async {
    if (user.role != AppRoles.student) {
      throw AuthRepositoryException(
        'El registro público solo permite crear cuentas STUDENT.',
      );
    }
    try {
      await _database.createUser(user);
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError()) {
        throw AuthRepositoryException(
          'Ya existe una cuenta con ese identificador.',
          cause: error,
        );
      }
      throw AuthRepositoryException(
        'No se pudo guardar la cuenta local.',
        cause: error,
      );
    } on ArgumentError catch (error) {
      throw AuthRepositoryException(
        'El rol solicitado no está permitido para el registro público.',
        cause: error,
      );
    }
  }

  /// Recupera un usuario por su clave primaria local.
  Future<UserModel?> getUserById(String id) async {
    try {
      final rows = await (await _database.database).query(
        DatabaseConstants.usersTable,
        where: '${DatabaseConstants.id} = ?',
        whereArgs: <Object?>[id],
        limit: 1,
      );
      if (rows.isEmpty) return null;
      return UserModel.fromMap(rows.first);
    } on DatabaseException catch (error) {
      throw AuthRepositoryException(
        'No se pudo recuperar la cuenta local.',
        cause: error,
      );
    }
  }
}

/// Error de persistencia que conserva la causa original para diagnóstico.
class AuthRepositoryException implements Exception {
  const AuthRepositoryException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'AuthRepositoryException: $message';
}
