import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_roles.dart';
import '../../core/constants/database_constants.dart';
import '../../core/constants/report_constants.dart';
import '../../data/database/app_database.dart';
import '../../models/problem_report_model.dart';
import '../../models/user_model.dart';

/// Proporciona CRUD de reportes y aplica permisos básicos según el rol local.
class ReportRepository {
  ReportRepository(this._database);

  final AppDatabase _database;

  /// Inserta un reporte y devuelve el mismo modelo persistido.
  Future<ProblemReportModel> createReport(ProblemReportModel report) async {
    try {
      await (await _database.database).insert(
        DatabaseConstants.reportsTable,
        report.toMap(),
      );
      return report;
    } on DatabaseException catch (error) {
      throw ReportRepositoryException(
        'No se pudo crear el reporte local.',
        cause: error,
      );
    }
  }

  /// Lista todos los reportes; la operación queda reservada a ADMIN.
  Future<List<ProblemReportModel>> getAllReports({
    required UserModel requester,
  }) async {
    _requireAdmin(requester);
    try {
      final rows = await (await _database.database).query(
        DatabaseConstants.reportsTable,
        orderBy: '${DatabaseConstants.createdAt} DESC',
      );
      return rows.map(ProblemReportModel.fromMap).toList(growable: false);
    } on DatabaseException catch (error) {
      throw ReportRepositoryException(
        'No se pudieron consultar los reportes locales.',
        cause: error,
      );
    }
  }

  /// Lista únicamente los reportes propios de un usuario STUDENT.
  Future<List<ProblemReportModel>> getReportsByUserId({
    required String userId,
    required UserModel requester,
  }) async {
    if (requester.role != AppRoles.student || requester.id != userId) {
      throw ReportRepositoryException(
        'Un usuario STUDENT solo puede consultar sus propios reportes.',
      );
    }
    try {
      final rows = await (await _database.database).query(
        DatabaseConstants.reportsTable,
        where: '${DatabaseConstants.userId} = ?',
        whereArgs: <Object?>[userId],
        orderBy: '${DatabaseConstants.createdAt} DESC',
      );
      return rows.map(ProblemReportModel.fromMap).toList(growable: false);
    } on DatabaseException catch (error) {
      throw ReportRepositoryException(
        'No se pudieron consultar los reportes de la cuenta.',
        cause: error,
      );
    }
  }

  /// Recupera un reporte por ID, comprobando que el solicitante pueda verlo.
  Future<ProblemReportModel?> getReportById({
    required String reportId,
    required UserModel requester,
  }) async {
    try {
      final rows = await (await _database.database).query(
        DatabaseConstants.reportsTable,
        where: '${DatabaseConstants.id} = ?',
        whereArgs: <Object?>[reportId],
        limit: 1,
      );
      if (rows.isEmpty) return null;

      final report = ProblemReportModel.fromMap(rows.first);
      if (requester.role != AppRoles.admin &&
          (requester.role != AppRoles.student ||
              requester.id != report.userId)) {
        throw ReportRepositoryException(
          'No tienes permiso para consultar este reporte.',
        );
      }
      return report;
    } on DatabaseException catch (error) {
      throw ReportRepositoryException(
        'No se pudo recuperar el reporte local.',
        cause: error,
      );
    }
  }

  /// Actualiza todos los campos de un reporte si pertenece al solicitante o es ADMIN.
  Future<void> updateReport({
    required ProblemReportModel report,
    required UserModel requester,
  }) async {
    try {
      final database = await _database.database;
      final existingRows = await database.query(
        DatabaseConstants.reportsTable,
        columns: <String>[DatabaseConstants.userId],
        where: '${DatabaseConstants.id} = ?',
        whereArgs: <Object?>[report.id],
        limit: 1,
      );
      if (existingRows.isEmpty) {
        throw ReportRepositoryException('El reporte ya no existe.');
      }

      final persistedOwnerId =
          existingRows.first[DatabaseConstants.userId] as String;
      _requireOwnerOrAdmin(persistedOwnerId, requester);
      if (report.userId != persistedOwnerId) {
        throw ReportRepositoryException(
          'No se puede transferir un reporte a otra cuenta.',
        );
      }

      final count = await (await _database.database).update(
        DatabaseConstants.reportsTable,
        report.toMap(),
        where: '${DatabaseConstants.id} = ?',
        whereArgs: <Object?>[report.id],
      );
      if (count == 0) {
        throw ReportRepositoryException('El reporte ya no existe.');
      }
    } on DatabaseException catch (error) {
      throw ReportRepositoryException(
        'No se pudo actualizar el reporte local.',
        cause: error,
      );
    }
  }

  /// Cambia el estado solo a uno de los valores admitidos y solo por un ADMIN.
  Future<void> updateReportStatus({
    required String reportId,
    required String status,
    required UserModel requester,
  }) async {
    _requireAdmin(requester);
    if (!ReportStatuses.values.contains(status)) {
      throw ArgumentError.value(
        status,
        'status',
        'Estado de reporte inválido.',
      );
    }
    try {
      final count = await (await _database.database).update(
        DatabaseConstants.reportsTable,
        <String, Object?>{
          DatabaseConstants.status: status,
          DatabaseConstants.updatedAt: DateTime.now().toUtc().toIso8601String(),
        },
        where: '${DatabaseConstants.id} = ?',
        whereArgs: <Object?>[reportId],
      );
      if (count == 0) {
        throw ReportRepositoryException('El reporte ya no existe.');
      }
    } on DatabaseException catch (error) {
      throw ReportRepositoryException(
        'No se pudo actualizar el estado del reporte.',
        cause: error,
      );
    }
  }

  /// Elimina la fila con permiso del propietario o de un ADMIN.
  ///
  /// La eliminación física de la fotografía corresponde a `ImageService`; el
  /// llamador debe recuperar primero el modelo y coordinar ambas operaciones.
  Future<void> deleteReport({
    required String reportId,
    required UserModel requester,
  }) async {
    final report = await getReportById(
      reportId: reportId,
      requester: requester,
    );
    if (report == null) {
      throw ReportRepositoryException('El reporte ya no existe.');
    }
    _requireOwnerOrAdmin(report.userId, requester);
    try {
      await (await _database.database).delete(
        DatabaseConstants.reportsTable,
        where: '${DatabaseConstants.id} = ?',
        whereArgs: <Object?>[reportId],
      );
    } on DatabaseException catch (error) {
      throw ReportRepositoryException(
        'No se pudo eliminar el reporte local.',
        cause: error,
      );
    }
  }

  void _requireAdmin(UserModel requester) {
    if (requester.role != AppRoles.admin) {
      throw ReportRepositoryException(
        'Esta operación está reservada a cuentas ADMIN.',
      );
    }
  }

  void _requireOwnerOrAdmin(String ownerId, UserModel requester) {
    if (requester.role != AppRoles.admin &&
        (requester.role != AppRoles.student || requester.id != ownerId)) {
      throw ReportRepositoryException(
        'No tienes permiso para modificar este reporte.',
      );
    }
  }
}

/// Excepción de consultas o permisos de reportes con causa diagnóstica opcional.
class ReportRepositoryException implements Exception {
  const ReportRepositoryException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'ReportRepositoryException: $message';
}
