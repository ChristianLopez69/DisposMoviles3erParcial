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

class ReportRepositoryException implements Exception {
  const ReportRepositoryException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'ReportRepositoryException: $message';
}
