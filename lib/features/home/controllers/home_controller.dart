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
  final RxList<ProblemReportModel> reports = <ProblemReportModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxString selectedStatus = 'TODOS'.obs;
  final RxString selectedUrgency = 'TODAS'.obs;
  UserModel? get currentUser => _authService.currentUser.value;
  bool get isAdmin => currentUser?.role == AppRoles.admin;
  bool get isStudent => currentUser?.role == AppRoles.student;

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

  int get totalCount => reports.length;

  int get activeCount => reports
      .where((report) => report.status != ReportStatuses.resolved)
      .length;

  int get resolvedCount => reports
      .where((report) => report.status == ReportStatuses.resolved)
      .length;

  int countByStatus(String status) =>
      reports.where((report) => report.status == status).length;

  List<ReportStatistic> get mostReportedLocations =>
      _rankReportsBy((report) => _locationGroup(report.location));

  List<ReportStatistic> get mostCommonProblemTypes =>
      _rankReportsBy((report) => report.category);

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

  void setStatusFilter(String status) {
    selectedStatus.value = status;
  }

  void setUrgencyFilter(String urgency) {
    selectedUrgency.value = urgency;
  }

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

class ReportStatistic {
  const ReportStatistic({required this.label, required this.count});

  final String label;
  final int count;
}
