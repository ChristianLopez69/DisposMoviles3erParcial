import 'package:flutter_test/flutter_test.dart';
import 'package:proyectofinaxd/core/constants/app_roles.dart';
import 'package:proyectofinaxd/models/problem_report_model.dart';
import 'package:proyectofinaxd/models/user_model.dart';

void main() {
  group('Serialización de modelos', () {
    test('UserModel conserva valores y permite email sin validar formato', () {
      final createdAt = DateTime.utc(2026, 1, 2, 3, 4);
      final user = UserModel(
        id: 'user-1',
        email: 'correo-sin-validar',
        passwordHash: 'hash',
        salt: 'salt',
        role: AppRoles.student,
        createdAt: createdAt,
        updatedAt: createdAt,
      );

      final restored = UserModel.fromMap(user.toMap());

      expect(restored.email, 'correo-sin-validar');
      expect(restored.createdAt, createdAt);
      expect(restored.isStandardReporter, isTrue);
      expect(user.copyWith(isActive: false).isActive, isFalse);
    });

    test(
      'ProblemReportModel conserva campos nullable y permite limpiarlos',
      () {
        final createdAt = DateTime.utc(2026, 2, 3, 4, 5);
        final report = ProblemReportModel(
          id: 'report-1',
          userId: 'user-1',
          reporterType: ReporterTypes.teacher,
          title: 'Luminaria dañada',
          description: 'La luz del pasillo no enciende.',
          location: 'Edificio A, piso 2',
          category: 'INFRAESTRUCTURA',
          urgency: 'MEDIA',
          status: 'PENDIENTE',
          imagePath: r'C:\private\report.jpg',
          aiAnalysis: 'Pendiente',
          createdAt: createdAt,
          updatedAt: createdAt,
        );

        final restored = ProblemReportModel.fromMap(report.toMap());
        final cleared = report.copyWith(
          clearImagePath: true,
          clearAiAnalysis: true,
        );

        expect(restored.imagePath, report.imagePath);
        expect(restored.reporterType, ReporterTypes.teacher);
        expect(cleared.imagePath, isNull);
        expect(cleared.aiAnalysis, isNull);
      },
    );
  });
}
