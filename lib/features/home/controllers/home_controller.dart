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

  /// Bloques/ubicaciones ordenados por cantidad, sin aplicar filtros del feed.
  ///
  /// Cuando la ubicación contiene un bloque o edificio explícito, agrupa las
  /// aulas y espacios bajo ese edificio. Si no hay ese dato, utiliza la primera
  /// parte legible de la ubicación para no descartar reportes.
  List<ReportStatistic> get mostReportedLocations =>
      _rankReportsBy((report) => _locationGroup(report.location));

  /// Categorías más frecuentes, por ejemplo Eléctrico o Infraestructura.
  List<ReportStatistic> get mostCommonProblemTypes =>
      _rankReportsBy((report) => report.category);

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

  /// Marca desde la tarjeta un incidente como resuelto; solo ADMIN puede hacerlo.
  Future<void> markResolved(ProblemReportModel report) async {
    final requester = currentUser;
    if (requester == null) {
      Get.offAllNamed(AppRoutes.login);
      return;
    }
    if (!isAdmin) {
      _showError('Solo ADMIN puede marcar reportes como resueltos.');
      return;
    }
    if (report.status == ReportStatuses.resolved) return;

    try {
      await _reportRepository.updateReportStatus(
        reportId: report.id,
        status: ReportStatuses.resolved,
        requester: requester,
      );
      final index = reports.indexWhere((item) => item.id == report.id);
      if (index >= 0) {
        reports[index] = report.copyWith(
          status: ReportStatuses.resolved,
          updatedAt: DateTime.now().toUtc(),
        );
      } else {
        await loadReports();
      }
      Get.snackbar(
        'Incidente resuelto',
        report.title,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF172B27),
        colorText: Colors.white,
      );
    } on ReportRepositoryException catch (error) {
      _showError(error.message);
    }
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

  List<ReportStatistic> _rankReportsBy(
    String Function(ProblemReportModel report) keySelector,
  ) {
    final counts = <String, int>{};
    final labels = <String, String>{};
    for (final report in reports) {
      final label = keySelector(report).trim();
      if (label.isEmpty) continue;
      final key = label.toLowerCase();
      labels.putIfAbsent(key, () => label);
      counts.update(key, (count) => count + 1, ifAbsent: () => 1);
    }

    final statistics = counts.entries
        .map(
          (entry) =>
              ReportStatistic(label: labels[entry.key]!, count: entry.value),
        )
        .toList();
    statistics.sort((first, second) {
      final byCount = second.count.compareTo(first.count);
      return byCount != 0
          ? byCount
          : first.label.toLowerCase().compareTo(second.label.toLowerCase());
    });
    return statistics.take(5).toList(growable: false);
  }

  String _locationGroup(String rawLocation) {
    final location = rawLocation.trim().replaceAll(RegExp(r'\s+'), ' ');
    final buildingMatch = RegExp(
      r'\b(?:bloque|edificio|torre|pabell[oó]n|facultad)\s+[a-z0-9]+(?:\s+[a-z0-9]+)?',
      caseSensitive: false,
    ).firstMatch(location);
    if (buildingMatch != null) {
      return buildingMatch.group(0)!.trim();
    }

    return location.split(RegExp(r'\s*[-,/]\s*')).first.trim();
  }
}

/// Una fila agregada para mostrar la frecuencia de ubicación o categoría.
class ReportStatistic {
  const ReportStatistic({required this.label, required this.count});

  final String label;
  final int count;
}
