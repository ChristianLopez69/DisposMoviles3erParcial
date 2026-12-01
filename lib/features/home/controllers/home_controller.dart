import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_roles.dart';
import '../../../core/constants/report_constants.dart';
import '../../../data/repositories/report_repository.dart';
import '../../../models/problem_report_model.dart';
import '../../../models/user_model.dart';
import '../../../routes/app_routes.dart';
import '../../../services/auth_service.dart';

/// Carga el tablero según el rol y mantiene filtros/conteos reactivos en GetX.
class HomeController extends GetxController {
  HomeController(this._authService, this._reportRepository);

  final AuthService _authService;
  final ReportRepository _reportRepository;

  /// Filas obtenidas de SQLite, antes de aplicar los filtros visuales del ADMIN.
  final RxList<ProblemReportModel> reports = <ProblemReportModel>[].obs;

  /// Estado del refresco inicial o manual del dashboard.
  final RxBool isLoading = false.obs;

  /// Estado elegido para filtrar los reportes; TODOS equivale a sin filtro.
  final RxString selectedStatus = 'TODOS'.obs;

  /// Urgencia elegida; TODAS equivale a sin filtro.
  final RxString selectedUrgency = 'TODAS'.obs;

  /// Cuenta activa; el tablero vuelve a login si la sesión ya no existe.
  UserModel? get currentUser => _authService.currentUser.value;

  /// Solo ADMIN necesita filtros de gestión global.
  bool get isAdmin => currentUser?.role == AppRoles.admin;

  /// Indica si el perfil es el reportante estándar.
  bool get isStudent => currentUser?.role == AppRoles.student;

  /// Reportes visibles tras aplicar filtros en memoria.
  List<ProblemReportModel> get visibleReports {
    return reports
        .where((report) {
          final matchesStatus =
              selectedStatus.value == 'TODOS' ||
              report.status == selectedStatus.value;
          final matchesUrgency =
              selectedUrgency.value == 'TODAS' ||
              report.urgency == selectedUrgency.value;
          return matchesStatus && matchesUrgency;
        })
        .toList(growable: false);
  }

  /// Número de reportes de acuerdo con la fila actualmente cargada.
  int get totalCount => reports.length;

  /// Reportes todavía pendientes o en atención.
  int get activeCount => reports
      .where((report) => report.status != ReportStatuses.resolved)
      .length;

  /// Reportes ya finalizados.
  int get resolvedCount => reports
      .where((report) => report.status == ReportStatuses.resolved)
      .length;

  /// Conteo individual de un estado para el panel tipo consola del ADMIN.
  int countByStatus(String status) =>
      reports.where((report) => report.status == status).length;

  /// Estados y urgencias que pueden usarse en los chips del dashboard.
  static const List<String> statusFilters = <String>[
    'TODOS',
    ...ReportStatuses.values,
  ];
  static const List<String> urgencyFilters = <String>[
    'TODAS',
    ...ReportUrgencies.values,
  ];

  @override
  void onReady() {
    super.onReady();
    loadReports();
  }

  /// Lee datos propios para STUDENT y todos los datos solo para ADMIN.
  Future<void> loadReports() async {
    final user = currentUser;
    if (user == null) {
      Get.offAllNamed(AppRoutes.login);
      return;
    }

    isLoading.value = true;
    try {
      final loaded = user.role == AppRoles.admin
          ? await _reportRepository.getAllReports(requester: user)
          : await _reportRepository.getReportsByUserId(
              userId: user.id,
              requester: user,
            );
      reports.assignAll(loaded);
    } on ReportRepositoryException catch (error) {
      _showError(error.message);
    } finally {
      isLoading.value = false;
    }
  }

  /// Actualiza el filtro de estado y hace que Obx reconstruya el listado.
  void setStatusFilter(String status) {
    selectedStatus.value = status;
  }

  /// Actualiza el filtro de urgencia.
  void setUrgencyFilter(String urgency) {
    selectedUrgency.value = urgency;
  }

  /// Cierra la sesión reactiva y elimina la pila de navegación anterior.
  void logout() {
    _authService.logout();
    Get.offAllNamed(AppRoutes.login);
  }

  void _showError(String message) {
    Get.snackbar(
      'No se pudieron cargar los reportes',
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF3A1D2A),
      colorText: Colors.white,
    );
  }
}
