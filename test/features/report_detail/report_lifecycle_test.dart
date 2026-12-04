import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proyectofinaxd/core/constants/app_roles.dart';
import 'package:proyectofinaxd/core/constants/report_constants.dart';
import 'package:proyectofinaxd/data/database/app_database.dart';
import 'package:proyectofinaxd/data/database/bootstrap_admin_credentials.dart';
import 'package:proyectofinaxd/data/database/database_factory_initializer.dart';
import 'package:proyectofinaxd/data/local_storage/image_local_storage.dart';
import 'package:proyectofinaxd/data/repositories/auth_repository.dart';
import 'package:proyectofinaxd/data/repositories/report_repository.dart';
import 'package:proyectofinaxd/models/problem_report_model.dart';
import 'package:proyectofinaxd/services/auth_service.dart';

void main() {
  test('crea, cambia estado y elimina reporte con su foto privada', () async {
    initializeDatabaseFactoryForCurrentPlatform();

    final temporaryDirectory = await Directory.systemTemp.createTemp(
      'campus-pulse-report-flow-',
    );
    final database = AppDatabase(
      databasePath:
          '${temporaryDirectory.path}${Platform.pathSeparator}reports.db',
    );
    addTearDown(() async {
      await database.close();
      await temporaryDirectory.delete(recursive: true);
    });

    await database.initialize(
      bootstrapAdmin: BootstrapAdminCredentials(
        email: 'admin-local',
        password: 'admin-test-password',
      ),
    );
    final authRepository = AuthRepository(database);
    final authService = AuthService(authRepository);
    final admin = await authRepository.findByIdentifier('admin-local');
    final student = await authService.register(
      email: 'identificador libre',
      password: 'student-test-password',
    );
    expect(admin?.role, AppRoles.admin);

    final source = File(
      '${temporaryDirectory.path}${Platform.pathSeparator}photo.jpg',
    );
    await source.writeAsBytes(<int>[1, 2, 3]);
    final imageStorage = ImageLocalStorage(rootDirectory: temporaryDirectory);
    final privateImagePath = await imageStorage.savePickedImage(source);

    final now = DateTime.utc(2026, 12, 1, 12);
    final report = ProblemReportModel(
      id: 'report-flow-1',
      userId: student.id,
      reporterType: 'ESTUDIANTE',
      title: 'Luz dañada',
      description: 'La luminaria del pasillo no enciende.',
      location: 'Bloque B - Aula 204',
      category: 'Eléctrico e Iluminación',
      urgency: ReportUrgencies.high,
      status: ReportStatuses.pending,
      imagePath: privateImagePath,
      createdAt: now,
      updatedAt: now,
    );
    final reportRepository = ReportRepository(database);

    await reportRepository.createReport(report);
    await reportRepository.updateReportStatus(
      reportId: report.id,
      status: ReportStatuses.inReview,
      requester: admin!,
    );
    final updated = await reportRepository.getReportById(
      reportId: report.id,
      requester: student,
    );
    expect(updated?.status, ReportStatuses.inReview);

    expect(await imageStorage.deleteImage(privateImagePath), isTrue);
    await reportRepository.deleteReport(reportId: report.id, requester: admin);
    expect(
      await reportRepository.getReportById(
        reportId: report.id,
        requester: admin,
      ),
      isNull,
    );
    expect(await imageStorage.imageExists(privateImagePath), isFalse);
    expect(await source.exists(), isTrue);
  }, skip: !(Platform.isWindows || Platform.isLinux || Platform.isMacOS));
}
