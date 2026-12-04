import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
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
    location: 'Bloque B - Aula 204',
    category: 'Eléctrico e Iluminación',
    now: now,
  );
  final anotherReport = _report(
    id: 'report-b',
    userId: 'student-b',
    status: 'RESUELTO',
    urgency: 'BAJA',
    location: 'Bloque A - Pasillo',
    category: 'Infraestructura',
    now: now,
  );
  final thirdReport = _report(
    id: 'report-c',
    userId: 'student-c',
    status: 'EN_REVISION',
    urgency: 'MEDIA',
    location: 'Aula 205, Bloque B',
    category: 'Eléctrico e Iluminación',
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
        allReports: <ProblemReportModel>[
          studentReport,
          anotherReport,
          thirdReport,
        ],
        studentReports: const <ProblemReportModel>[],
      );
      final controller = HomeController(authService, repository);

      await controller.loadReports();
      controller.setStatusFilter('PENDIENTE');
      controller.setUrgencyFilter('ALTA');

      expect(repository.allReportsRequested, isTrue);
      expect(controller.countByStatus('RESUELTO'), 1);
      expect(controller.mostReportedLocations.first.label, 'Bloque B');
      expect(controller.mostReportedLocations.first.count, 2);
      expect(controller.mostCommonProblemTypes.first.label, 'Eléctrico e Iluminación');
      expect(controller.mostCommonProblemTypes.first.count, 2);
      expect(controller.visibleReports.map((report) => report.id), <String>[
        studentReport.id,
      ]);
    },
  );

  testWidgets('ADMIN puede marcar una tarjeta como resuelta', (tester) async {
    final authService = AuthService(
      AuthRepository(AppDatabase(databasePath: 'unused.db')),
    )..currentUser.value = admin;
    final repository = _RecordingReportRepository(
      allReports: <ProblemReportModel>[studentReport],
      studentReports: const <ProblemReportModel>[],
    );
    final controller = HomeController(authService, repository);
    controller.reports.assignAll(<ProblemReportModel>[studentReport]);

    await tester.pumpWidget(
      const GetMaterialApp(home: Scaffold(body: SizedBox())),
    );
    await controller.markResolved(studentReport);
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    expect(repository.updatedStatus, 'RESUELTO');
    expect(controller.reports.single.status, 'RESUELTO');
    expect(controller.countByStatus('RESUELTO'), 1);
  });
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
  String? updatedStatus;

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

  @override
  Future<void> updateReportStatus({
    required String reportId,
    required String status,
    required UserModel requester,
  }) async {
    updatedStatus = status;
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
  required String location,
  required String category,
  required DateTime now,
}) {
  return ProblemReportModel(
    id: id,
    userId: userId,
    reporterType: 'ESTUDIANTE',
    title: 'Incidente $id',
    description: 'Descripción',
    location: location,
    category: category,
    urgency: urgency,
    status: status,
    createdAt: now,
    updatedAt: now,
  );
}
