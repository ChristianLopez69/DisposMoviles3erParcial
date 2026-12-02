import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_roles.dart';
import '../../core/constants/database_constants.dart';
import '../../data/database/app_database.dart';
import '../../models/user_model.dart';

class AuthRepository {
  AuthRepository(this._database);

  final AppDatabase _database;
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

class AuthRepositoryException implements Exception {
  const AuthRepositoryException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'AuthRepositoryException: $message';
}
