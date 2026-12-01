import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/report_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/repositories/report_repository.dart';
import '../../../models/problem_report_model.dart';
import '../../../models/user_model.dart';
import '../../../services/auth_service.dart';
import '../../../services/gemini_backend_service.dart';
import '../../../services/image_service.dart';

/// Coordina selección privada de imagen, análisis opcional y alta SQLite del reporte.
class CreateReportController extends GetxController {
  CreateReportController(
    this._authService,
    this._imageService,
    this._reportRepository,
    this._geminiBackendService,
  );

  final AuthService _authService;
  final ImageService _imageService;
  final ReportRepository _reportRepository;
  final GeminiBackendService _geminiBackendService;

  /// Campos editables que reciben valores sugeridos por IA o escritos manualmente.
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final locationController = TextEditingController();
  final categoryController = TextEditingController();

  /// Ruta de la copia privada actual; se elimina si el usuario descarta el draft.
  final RxnString imagePath = RxnString();

  /// Perfil del reportante estándar de esta cuenta, seleccionable para el reporte.
  final RxString reporterType = 'ESTUDIANTE'.obs;

  /// Valores de urgencia guardados en el modelo.
  final RxString urgency = ReportUrgencies.medium.obs;

  /// Indicadores separados para picker, backend y escritura SQLite.
  final RxBool isPickingImage = false.obs;
  final RxBool isAnalyzing = false.obs;
  final RxBool isSaving = false.obs;
  final RxBool isSaved = false.obs;

  /// Resultado técnico conservado aparte de la descripción final editable.
  final RxnString aiAnalysis = RxnString();

  /// Si hay imagen pendiente, la página debe confirmar el descarte antes de salir.
  bool get canPop => imagePath.value == null || isSaved.value;

  /// El registro de fase 2 sólo tiene el rol STUDENT como reportante estándar.
  UserModel? get currentUser => _authService.currentUser.value;

  static const List<String> campusLocations = <String>[
    'Bloque B - Aula 204',
    'Laboratorio de Redes',
    'Pasillo Biblioteca',
    'Edificio principal',
    'Cafetería',
    'Otro / escribir ubicación',
  ];

  static const List<String> reporterTypes = <String>[
    'ESTUDIANTE',
    'DOCENTE',
    'ADMINISTRATIVO',
  ];

  static const List<String> categories = <String>[
    'Infraestructura',
    'Eléctrico',
    'Limpieza',
    'Mobiliario',
    'Equipos/TI',
    'Seguridad',
    'Otro',
  ];

  static const List<String> urgencies = ReportUrgencies.values;

  /// Abre cámara, guarda en almacenamiento privado y actualiza la previsualización.
  Future<void> capturePhoto() => _pickImage(_ImageSource.camera);

  /// Abre galería, guarda en almacenamiento privado y actualiza la previsualización.
  Future<void> choosePhoto() => _pickImage(_ImageSource.gallery);

  Future<void> _pickImage(_ImageSource source) async {
    if (isPickingImage.value || isSaving.value) return;
    isPickingImage.value = true;
    String? newPath;
    try {
      newPath = source == _ImageSource.camera
          ? await _imageService.captureAndSave()
          : await _imageService.selectAndSaveFromGallery();
      if (newPath == null) return;

      final previousPath = imagePath.value;
      if (previousPath != null) {
        await _imageService.deleteImage(previousPath);
      }
      imagePath.value = newPath;
      isSaved.value = false;
    } on Object catch (error) {
      if (newPath != null && newPath != imagePath.value) {
        await _deleteImageWithLogging(newPath);
      }
      _showError('No se pudo seleccionar la imagen: $error');
    } finally {
      isPickingImage.value = false;
    }
  }

  /// Elimina la imagen elegida sin salir del formulario.
  Future<void> removePhoto() async {
    final selectedPath = imagePath.value;
    if (selectedPath == null) return;
    try {
      await _imageService.deleteImage(selectedPath);
      imagePath.value = null;
      isSaved.value = false;
    } on Object catch (error) {
      _showError('No se pudo eliminar la foto local: $error');
    }
  }

  /// Solicita análisis al backend intermediario y rellena campos editables.
  Future<void> analyzeWithAi() async {
    final selectedPath = imagePath.value;
    if (selectedPath == null) {
      _showError('Primero toma o selecciona una fotografía.');
      return;
    }
    if (isAnalyzing.value) return;

    isAnalyzing.value = true;
    try {
      final result = await _geminiBackendService.analyzeImage(
        imagePath: selectedPath,
        location: locationController.text.trim(),
        context: 'Reporte universitario ${reporterType.value}',
      );
      titleController.text = result.suggestedTitle;
      categoryController.text = _normalizeCategory(result.category);
      urgency.value = _normalizeUrgency(result.urgency);
      descriptionController.text = result.technicalDescription;
      aiAnalysis.value = result.technicalDescription;
      Get.snackbar(
        'Análisis recibido',
        'Revisa las sugerencias y ajústalas antes de guardar.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.elevatedSurface,
        colorText: AppColors.textPrimary,
      );
    } on GeminiBackendException catch (error) {
      _showError(
        '${error.message} Puedes completar los campos manualmente y guardar.',
      );
    } finally {
      isAnalyzing.value = false;
    }
  }

  /// Persiste metadata asociada a la copia local de la fotografía seleccionada.
  Future<void> saveReport() async {
    if (isSaving.value) return;
    final user = currentUser;
    if (user == null) {
      _showError('La sesión terminó. Inicia sesión para guardar el reporte.');
      return;
    }
    if (imagePath.value == null) {
      _showError('Agrega una fotografía antes de guardar el reporte.');
      return;
    }
    final title = titleController.text.trim();
    final description = descriptionController.text.trim();
    final location = locationController.text.trim();
    final category = categoryController.text.trim();
    if (title.isEmpty ||
        description.isEmpty ||
        location.isEmpty ||
        category.isEmpty) {
      _showError('Completa título, ubicación, categoría y descripción.');
      return;
    }

    isSaving.value = true;
    try {
      final now = DateTime.now().toUtc();
      final report = ProblemReportModel(
        id: _createReportId(),
        userId: user.id,
        reporterType: reporterType.value,
        title: title,
        description: description,
        location: location,
        category: category,
        urgency: urgency.value,
        status: ReportStatuses.pending,
        imagePath: imagePath.value,
        aiAnalysis: aiAnalysis.value,
        createdAt: now,
        updatedAt: now,
      );
      await _reportRepository.createReport(report);
      isSaved.value = true;
      Get.back<bool>(result: true);
    } on ReportRepositoryException catch (error) {
      _showError(
        '${error.message} La fotografía se conserva para poder reintentar.',
      );
    } finally {
      isSaving.value = false;
    }
  }

  /// Descarta un draft tras confirmación y borra la imagen privada antes de salir.
  Future<bool> discardDraft() async {
    final selectedPath = imagePath.value;
    if (selectedPath == null || isSaved.value) return true;

    final shouldDiscard = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('¿Descartar reporte?'),
        content: const Text(
          'La fotografía temporal guardada en el dispositivo también se eliminará.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('SEGUIR EDITANDO'),
          ),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            child: const Text('DESCARTAR'),
          ),
        ],
      ),
      barrierDismissible: false,
    );
    if (shouldDiscard != true) return false;

    try {
      await _imageService.deleteImage(selectedPath);
      imagePath.value = null;
      return true;
    } on Object catch (error) {
      _showError(
        'No se puede descartar: no se eliminó la foto local ($error).',
      );
      return false;
    }
  }

  /// Convierte una ubicación sugerida en texto para edición directa.
  void applyLocationSuggestion(String location) {
    if (location != 'Otro / escribir ubicación') {
      locationController.text = location;
    } else {
      locationController.clear();
    }
  }

  String _normalizeCategory(String value) {
    for (final category in categories) {
      if (category.toLowerCase() == value.trim().toLowerCase()) {
        return category;
      }
    }
    return value.trim();
  }

  String _normalizeUrgency(String value) {
    final normalized = value.trim().toUpperCase().replaceAll('Í', 'I');
    return urgencies.contains(normalized) ? normalized : ReportUrgencies.medium;
  }

  String _createReportId() {
    return '${DateTime.now().microsecondsSinceEpoch}-'
        '${Random.secure().nextInt(1 << 32).toRadixString(16)}';
  }

  void _showError(String message) {
    Get.snackbar(
      'No se pudo completar',
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF3A1D2A),
      colorText: AppColors.textPrimary,
      duration: const Duration(seconds: 5),
      margin: const EdgeInsets.all(14),
    );
  }

  Future<void> _deleteImageWithLogging(String filePath) async {
    try {
      await _imageService.deleteImage(filePath);
    } on Object catch (error) {
      debugPrint('No se pudo limpiar la foto temporal $filePath: $error');
    }
  }

  @override
  void onClose() {
    final selectedPath = imagePath.value;
    if (selectedPath != null && !isSaved.value) {
      unawaited(_deleteImageWithLogging(selectedPath));
    }
    titleController.dispose();
    descriptionController.dispose();
    locationController.dispose();
    categoryController.dispose();
    super.onClose();
  }
}

enum _ImageSource { camera, gallery }
