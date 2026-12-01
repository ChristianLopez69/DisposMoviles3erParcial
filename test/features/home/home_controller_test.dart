import 'package:flutter_test/flutter_test.dart';
import 'package:proyectofinaxd/core/constants/app_roles.dart';
import 'package:proyectofinaxd/data/database/app_database.dart';
import 'package:proyectofinaxd/data/repositories/auth_repository.dart';
import 'package:proyectofinaxd/data/repositories/report_repository.dart';
import 'package:proyectofinaxd/features/home/controllers/home_controller.dart';
import 'package:proyectofinaxd/models/problem_report_model.dart';
import 'package:proyectofinaxd/models/user_model.dart';
import 'package:proyectofinaxd/services/auth_service.dart';

void main() {
  final now = DateTime.utc(2026, 12, 1);
  final student = _user(id: 'student-a', role: AppRoles.student, now: now);
  final admin = _user(id: 'admin-a', role: AppRoles.admin, now: now);
  final studentReport = _report(
    id: 'report-a',
    userId: student.id,
    status: 'PENDIENTE',
    urgency: 'ALTA',
    now: now,
  );
  final anotherReport = _report(
    id: 'report-b',
    userId: 'student-b',
    status: 'RESUELTO',
    urgency: 'BAJA',
    now: now,
  );

  test('STUDENT recibe solo su consulta y ve sus métricas', () async {
    final authService = AuthService(
      AuthRepository(AppDatabase(databasePath: 'unused.db')),
    )..currentUser.value = student;
    final repository = _RecordingReportRepository(
      allReports: <ProblemReportModel>[studentReport, anotherReport],
      studentReports: <ProblemReportModel>[studentReport],
    );
    final controller = HomeController(authService, repository);

    await controller.loadReports();

    expect(repository.allReportsRequested, isFalse);
    expect(repository.requestedUserId, student.id);
    expect(controller.reports.map((report) => report.userId), <String>[
      student.id,
    ]);
    expect(controller.activeCount, 1);
    expect(controller.resolvedCount, 0);
  });

  test(
    'ADMIN carga global y filtros reactivos cuentan estado y urgencia',
    () async {
      final authService = AuthService(
        AuthRepository(AppDatabase(databasePath: 'unused.db')),
      )..currentUser.value = admin;
      final repository = _RecordingReportRepository(
        allReports: <ProblemReportModel>[studentReport, anotherReport],
        studentReports: const <ProblemReportModel>[],
      );
      final controller = HomeController(authService, repository);

      await controller.loadReports();
      controller.setStatusFilter('PENDIENTE');
      controller.setUrgencyFilter('ALTA');

      expect(repository.allReportsRequested, isTrue);
      expect(controller.countByStatus('RESUELTO'), 1);
      expect(controller.visibleReports.map((report) => report.id), <String>[
        studentReport.id,
      ]);
    },
  );
}

class _RecordingReportRepository extends ReportRepository {
  _RecordingReportRepository({
    required this.allReports,
    required this.studentReports,
  }) : super(AppDatabase(databasePath: 'unused.db'));

  final List<ProblemReportModel> allReports;
  final List<ProblemReportModel> studentReports;
  bool allReportsRequested = false;
  String? requestedUserId;

  @override
  Future<List<ProblemReportModel>> getAllReports({
    required UserModel requester,
  }) async {
    allReportsRequested = true;
    return allReports;
  }

  @override
  Future<List<ProblemReportModel>> getReportsByUserId({
    required String userId,
    required UserModel requester,
  }) async {
    requestedUserId = userId;
    return studentReports;
  }
}

UserModel _user({
  required String id,
  required String role,
  required DateTime now,
}) {
  return UserModel(
    id: id,
    email: '$id@campus.test',
    passwordHash: 'hash',
    salt: 'salt',
    role: role,
    createdAt: now,
    updatedAt: now,
  );
}

ProblemReportModel _report({
  required String id,
  required String userId,
  required String status,
  required String urgency,
  required DateTime now,
}) {
  return ProblemReportModel(
    id: id,
    userId: userId,
    reporterType: 'ESTUDIANTE',
    title: 'Incidente $id',
    description: 'Descripción',
    location: 'Bloque A',
    category: 'Infraestructura',
    urgency: urgency,
    status: status,
    createdAt: now,
    updatedAt: now,
  );
}
