import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_roles.dart';
import '../../../core/constants/report_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/repositories/report_repository.dart';
import '../../../models/problem_report_model.dart';
import '../../../models/user_model.dart';
import '../../../services/auth_service.dart';
import '../../../services/image_service.dart';

/// Obtiene detalles locales y aplica operaciones administrativas o del propietario.
class ReportDetailController extends GetxController {
  ReportDetailController(
    this._authService,
    this._imageService,
    this._reportRepository,
  );

  final AuthService _authService;
  final ImageService _imageService;
  final ReportRepository _reportRepository;

  /// Reporte autorizado para la sesión actual.
  final Rxn<ProblemReportModel> report = Rxn<ProblemReportModel>();

  /// Estados de lectura y escritura observados por la página con Obx.
  final RxBool isLoading = false.obs;
  final RxBool isUpdatingStatus = false.obs;
  final RxBool isDeleting = false.obs;

  UserModel? get currentUser => _authService.currentUser.value;
  bool get isAdmin => currentUser?.role == AppRoles.admin;

  @override
  void onInit() {
    super.onInit();
    loadReport();
  }

  /// Resuelve el ID desde argumentos de ruta y solicita al repositorio autorizado.
  Future<void> loadReport() async {
    final requester = currentUser;
    final reportId = _readReportId(Get.arguments);
    if (requester == null) {
      _showError('La sesión ya no está activa.');
      return;
    }
    if (reportId == null || reportId.isEmpty) {
      _showError('No se recibió el identificador del reporte.');
      return;
    }

    isLoading.value = true;
    try {
      final loaded = await _reportRepository.getReportById(
        reportId: reportId,
        requester: requester,
      );
      if (loaded == null) {
        _showError('El reporte solicitado ya no existe.');
        return;
      }
      report.value = loaded;
    } on ReportRepositoryException catch (error) {
      _showError(error.message);
    } finally {
      isLoading.value = false;
    }
  }

  /// ADMIN cambia estado validado y persiste el cambio antes de reflejarlo en UI.
  Future<void> updateStatus(String nextStatus) async {
    final loadedReport = report.value;
    final requester = currentUser;
    if (loadedReport == null || requester == null) return;
    if (!isAdmin) {
      _showError('Solo ADMIN puede cambiar el estado del reporte.');
      return;
    }
    if (!ReportStatuses.values.contains(nextStatus)) {
      _showError('El estado solicitado no es válido.');
      return;
    }

    isUpdatingStatus.value = true;
    try {
      await _reportRepository.updateReportStatus(
        reportId: loadedReport.id,
        status: nextStatus,
        requester: requester,
      );
      report.value = loadedReport.copyWith(
        status: nextStatus,
        updatedAt: DateTime.now().toUtc(),
      );
      Get.snackbar(
        'Estado actualizado',
        'El cambio se guardó localmente.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.elevatedSurface,
        colorText: AppColors.textPrimary,
      );
    } on ReportRepositoryException catch (error) {
      _showError(error.message);
    } finally {
      isUpdatingStatus.value = false;
    }
  }

  /// Borra primero la fotografía privada y después el registro SQLite.
  ///
  /// El orden prioriza no dejar archivos huérfanos. Si la eliminación física
  /// falla, el registro se conserva para permitir reintentar; si SQLite falla
  /// después de borrar la foto, se informa explícitamente del estado parcial.
  Future<void> deleteReport() async {
    final loadedReport = report.value;
    final requester = currentUser;
    if (loadedReport == null || requester == null || isDeleting.value) return;

    isDeleting.value = true;
    var imageWasDeleted = false;
    try {
      final imagePath = loadedReport.imagePath;
      if (imagePath != null && await _imageService.imageExists(imagePath)) {
        imageWasDeleted = await _imageService.deleteImage(imagePath);
        if (!imageWasDeleted) {
          throw const FileSystemException(
            'No se pudo eliminar la foto privada; el reporte se conserva.',
          );
        }
      }

      await _reportRepository.deleteReport(
        reportId: loadedReport.id,
        requester: requester,
      );
      report.value = null;
      Get.back<bool>(result: true);
    } on ReportRepositoryException catch (error) {
      final message = imageWasDeleted
          ? 'La foto se eliminó, pero el registro no: ${error.message}'
          : error.message;
      _showError(message);
    } on FileSystemException catch (error) {
      _showError(error.message);
    } finally {
      isDeleting.value = false;
    }
  }

  /// Solicita confirmación antes de realizar el borrado irreversible.
  Future<void> confirmDelete() async {
    final shouldDelete = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Eliminar reporte'),
        content: const Text(
          'Se eliminará el registro local y también su fotografía privada. Esta acción no se puede deshacer.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('CONSERVAR'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.coral,
              foregroundColor: AppColors.onAccent,
            ),
            onPressed: () => Get.back(result: true),
            child: const Text('ELIMINAR TODO'),
          ),
        ],
      ),
      barrierDismissible: false,
    );
    if (shouldDelete == true) await deleteReport();
  }

  String? _readReportId(Object? arguments) {
    if (arguments is String) return arguments;
    if (arguments is Map) {
      final id = arguments['id'];
      if (id is String) return id;
    }
    if (arguments is ProblemReportModel) return arguments.id;
    return null;
  }

  void _showError(String message) {
    Get.snackbar(
      'No se pudo completar',
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF3A1D2A),
      colorText: AppColors.textPrimary,
      duration: const Duration(seconds: 5),
    );
  }
}
