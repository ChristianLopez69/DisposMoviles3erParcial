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

  /// Campos completados por la IA (título, categoría) y descripción editable.
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final locationController = TextEditingController();
  final categoryController = TextEditingController();
  final roomDetailController = TextEditingController();
  final floorController = TextEditingController();

  /// Ruta de la copia privada actual; se elimina si se descarta el borrador.
  final RxnString imagePath = RxnString();

  /// El reportante siempre entra como estudiante.
  final RxString reporterType = 'ESTUDIANTE'.obs;

  /// Bloque seleccionado (A - G).
  final RxString selectedBlock = 'Bloque A'.obs;

  /// Nivel de prioridad asignado por la IA.
  final RxString urgency = ReportUrgencies.medium.obs;

  /// Estados de carga y diagnóstico IA.
  final RxBool isPickingImage = false.obs;
  final RxBool isAnalyzing = false.obs;
  final RxBool isSaving = false.obs;
  final RxBool isSaved = false.obs;
  final RxBool hasAiResult = false.obs;

  /// Resultado técnico conservado aparte de la descripción final.
  final RxnString aiAnalysis = RxnString();

  /// Diagnósticos posibles devueltos por la IA (el primero es el más probable).
  final RxList<GeminiAnalysisResult> diagnosisOptions =
      <GeminiAnalysisResult>[].obs;

  /// Opción elegida por el usuario dentro de [diagnosisOptions].
  final RxInt selectedOptionIndex = 0.obs;

  /// Aclaración que el usuario escribió cuando ninguna opción era correcta.
  final RxnString userHint = RxnString();

  bool get canPop => imagePath.value == null || isSaved.value;

  UserModel? get currentUser => _authService.currentUser.value;

  /// Ubicación completa combinando bloque y ambiente específico.
  String get fullLocation {
    final floor = floorController.text.trim();
    final detail = roomDetailController.text.trim();
    final parts = <String>[
      selectedBlock.value,
      if (floor.isNotEmpty) 'Piso $floor',
      if (detail.isNotEmpty) detail,
    ];
    return parts.join(' - ');
  }

  static const List<String> campusBlocks = <String>[
    'Bloque A',
    'Bloque B',
    'Bloque C',
    'Bloque D',
    'Bloque E',
    'Bloque F',
    'Bloque G',
  ];

  static const List<String> categories = ReportCategories.values;

  static const List<String> urgencies = ReportUrgencies.values;

  Future<void> capturePhoto() => _pickImage(_ImageSource.camera);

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
      _resetAiFields();
    } on Object catch (error) {
      if (newPath != null && newPath != imagePath.value) {
        await _deleteImageWithLogging(newPath);
      }
      _showError('No se pudo seleccionar la imagen: $error');
    } finally {
      isPickingImage.value = false;
    }
  }

  Future<void> removePhoto() async {
    final selectedPath = imagePath.value;
    if (selectedPath == null) return;
    try {
      await _imageService.deleteImage(selectedPath);
      imagePath.value = null;
      isSaved.value = false;
      _resetAiFields();
    } on Object catch (error) {
      _showError('No se pudo eliminar la foto local: $error');
    }
  }

  void _resetAiFields() {
    hasAiResult.value = false;
    aiAnalysis.value = null;
    diagnosisOptions.clear();
    selectedOptionIndex.value = 0;
    userHint.value = null;
    titleController.clear();
    categoryController.clear();
    descriptionController.clear();
    urgency.value = ReportUrgencies.medium;
  }

  /// Envía la foto a Gemini y muestra el diagnóstico con sus alternativas.
  Future<void> analyzeWithAi() => _runAnalysis();

  /// Vuelve a analizar la foto usando la aclaración del usuario, para cuando
  /// ninguna de las opciones describe el problema que quiere reportar.
  Future<void> reanalyzeWithHint(String hint) {
    final cleanHint = hint.trim();
    if (cleanHint.isEmpty) {
      _showError('Escribe brevemente qué problema quieres reportar.');
      return Future<void>.value();
    }
    return _runAnalysis(hint: cleanHint);
  }

  Future<void> _runAnalysis({String? hint}) async {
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
        location: fullLocation,
        context: 'Reporte universitario ${reporterType.value}',
        userHint: hint,
      );
      userHint.value = hint;
      diagnosisOptions.assignAll(result.allOptions);
      selectOption(0);
      hasAiResult.value = true;

      Get.snackbar(
        'Análisis completado',
        diagnosisOptions.length > 1
            ? 'Revisa el diagnóstico y elige otra opción si la IA se equivocó.'
            : 'La IA identificó el problema. Puedes ajustar la descripción si deseas.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.elevatedSurface,
        colorText: AppColors.textPrimary,
      );
    } on GeminiBackendException catch (error) {
      _showError(error.message);
    } finally {
      isAnalyzing.value = false;
    }
  }

  /// Aplica al formulario el diagnóstico que el usuario confirmó.
  void selectOption(int index) {
    if (index < 0 || index >= diagnosisOptions.length) return;
    final option = diagnosisOptions[index];
    selectedOptionIndex.value = index;
    titleController.text = option.suggestedTitle;
    categoryController.text = _normalizeCategory(option.category);
    urgency.value = _normalizeUrgency(option.urgency);
    descriptionController.text = option.technicalDescription;
    aiAnalysis.value = _buildAiAnalysisNote(option, index);
  }

  /// Texto que se guarda en `ai_analysis` para que el ADMIN sepa si el
  /// usuario corrigió a la IA.
  String _buildAiAnalysisNote(GeminiAnalysisResult option, int index) {
    final hint = userHint.value;
    final origin = index == 0
        ? 'Diagnóstico principal de la IA.'
        : 'El usuario eligió la alternativa ${index + 1} de '
              '${diagnosisOptions.length} propuestas por la IA.';
    final hintNote = hint == null ? '' : ' Aclaración del usuario: "$hint".';
    return '$origin$hintNote\n\n${option.technicalDescription}';
  }

  /// Guarda el reporte en SQLite con la ubicación combinada (Bloque + Piso + Ambiente).
  Future<void> saveReport() async {
    if (isSaving.value) return;
    final user = currentUser;
    if (user == null) {
      _showError('Tu sesión expiró. Vuelve a iniciar sesión para guardar.');
      return;
    }
    if (imagePath.value == null) {
      _showError('Agrega una fotografía antes de publicar el reporte.');
      return;
    }

    final floor = floorController.text.trim();
    final roomDetail = roomDetailController.text.trim();
    if (floor.isEmpty || roomDetail.isEmpty) {
      _showError('Completa el número de piso y el ambiente exacto.');
      return;
    }

    locationController.text = fullLocation;

    final title = titleController.text.trim();
    final description = descriptionController.text.trim();
    final location = locationController.text.trim();
    final category = categoryController.text.trim();

    if (title.isEmpty ||
        description.isEmpty ||
        location.isEmpty ||
        category.isEmpty) {
      _showError(
        'Analiza la foto con IA y completa la ubicación para continuar.',
      );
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
        '${error.message} La foto se conserva para que puedas reintentar.',
      );
    } finally {
      isSaving.value = false;
    }
  }

  /// Descarta el borrador tras confirmar y borra la foto local temporal.
  Future<bool> discardDraft() async {
    final selectedPath = imagePath.value;
    if (selectedPath == null || isSaved.value) return true;

    final shouldDiscard = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('¿Descartar reporte?'),
        content: const Text(
          'Se eliminará la fotografía seleccionada y los datos del borrador.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Seguir editando'),
          ),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Descartar'),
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
        'No se pudo descartar: falló al borrar la foto local ($error).',
      );
      return false;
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
    floorController.dispose();
    roomDetailController.dispose();
    super.onClose();
  }
}

enum _ImageSource { camera, gallery }
