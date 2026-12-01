import 'package:flutter_test/flutter_test.dart';
import 'package:proyectofinaxd/core/constants/app_roles.dart';
import 'package:proyectofinaxd/data/database/app_database.dart';
import 'package:proyectofinaxd/data/repositories/auth_repository.dart';
import 'package:proyectofinaxd/data/repositories/report_repository.dart';
import 'package:proyectofinaxd/models/user_model.dart';

void main() {
  final database = AppDatabase(databasePath: 'unused.db');
  final timestamp = DateTime.utc(2026);
  final admin = _user(
    id: 'admin-1',
    role: AppRoles.admin,
    timestamp: timestamp,
  );
  final student = _user(
    id: 'student-1',
    role: AppRoles.student,
    timestamp: timestamp,
  );

  test(
    'el repositorio de autenticación impide registrar ADMIN públicamente',
    () {
      final repository = AuthRepository(database);

      expect(
        repository.registerUser(admin),
        throwsA(isA<AuthRepositoryException>()),
      );
    },
  );

  test('solo ADMIN puede listar todos los reportes', () {
    final repository = ReportRepository(database);

    expect(
      repository.getAllReports(requester: student),
      throwsA(isA<ReportRepositoryException>()),
    );
  });

  test('STUDENT no puede pedir reportes de otra cuenta', () {
    final repository = ReportRepository(database);

    expect(
      repository.getReportsByUserId(
        userId: 'another-student',
        requester: student,
      ),
      throwsA(isA<ReportRepositoryException>()),
    );
  });

  test('rechaza estados que no pertenecen al flujo de reportes', () {
    final repository = ReportRepository(database);

    expect(
      repository.updateReportStatus(
        reportId: 'report-1',
        status: 'CERRADO',
        requester: admin,
      ),
      throwsArgumentError,
    );
  });
}

UserModel _user({
  required String id,
  required String role,
  required DateTime timestamp,
}) {
  return UserModel(
    id: id,
    email: '$id@example.test',
    passwordHash: 'hash',
    salt: 'salt',
    role: role,
    createdAt: timestamp,
    updatedAt: timestamp,
  );
}
