import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../controllers/create_report_controller.dart';

/// Formulario guiado de reporte con captura local y análisis IA opcional.
class CreateReportPage extends GetView<CreateReportController> {
  CreateReportPage({super.key});

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => PopScope<bool>(
        canPop: controller.canPop,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) return;
          if (await controller.discardDraft()) Get.back<bool>();
        },
        child: Scaffold(
          appBar: AppBar(
            title: const Text('NUEVO REPORTE'),
            leading: IconButton(
              tooltip: 'Cancelar',
              onPressed: _cancel,
              icon: const Icon(Icons.close_rounded),
            ),
          ),
          body: SafeArea(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
                children: <Widget>[
                  const Text(
                    '01 / EVIDENCIA VISUAL',
                    style: AppTextStyles.metadata,
                  ),
                  const SizedBox(height: 10),
                  _PhotoPicker(controller: controller),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: controller.isPickingImage.value
                              ? null
                              : controller.capturePhoto,
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: const Text('CÁMARA'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: controller.isPickingImage.value
                              ? null
                              : controller.choosePhoto,
                          icon: const Icon(Icons.photo_library_outlined),
                          label: const Text('GALERÍA'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed:
                        controller.imagePath.value == null ||
                            controller.isAnalyzing.value
                        ? null
                        : controller.analyzeWithAi,
                    icon: controller.isAnalyzing.value
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.onAccent,
                            ),
                          )
                        : const Icon(Icons.auto_awesome_rounded),
                    label: Text(
                      controller.isAnalyzing.value
                          ? 'ANALIZANDO CON IA...'
                          : 'ANALIZAR PROBLEMA CON IA',
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'La sugerencia puede revisarse y editarse. Si el backend no '
                    'está disponible, completa el formulario manualmente.',
                    style: AppTextStyles.bodySecondary,
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    '02 / CONTEXTO DEL REPORTE',
                    style: AppTextStyles.metadata,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: controller.reporterType.value,
                    decoration: const InputDecoration(
                      labelText: 'Tipo de reportante',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                    items: CreateReportController.reporterTypes
                        .map(
                          (type) => DropdownMenuItem<String>(
                            value: type,
                            child: Text(type),
                          ),
                        )
                        .toList(growable: false),
                    onChanged: (value) {
                      if (value != null) controller.reporterType.value = value;
                    },
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'UBICACIÓN / REFERENCIA DEL CAMPUS',
                    style: AppTextStyles.metadata,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 7,
                    runSpacing: 4,
                    children: CreateReportController.campusLocations
                        .take(5)
                        .map(
                          (location) => ActionChip(
                            label: Text(location),
                            onPressed: () =>
                                controller.applyLocationSuggestion(location),
                            backgroundColor: AppColors.surface,
                            side: const BorderSide(color: AppColors.outline),
                            labelStyle: AppTextStyles.metadata.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: 10,
                            ),
                          ),
                        )
                        .toList(growable: false),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: controller.locationController,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Bloque, aula o referencia',
                      hintText: 'Ej. Bloque B - Aula 204',
                      prefixIcon: Icon(Icons.place_outlined),
                    ),
                    validator: _requiredValidator(
                      'Indica dónde está el problema.',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: controller.titleController,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Título del problema',
                      prefixIcon: Icon(Icons.title_rounded),
                    ),
                    validator: _requiredValidator('Escribe un título.'),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: controller.categoryController,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Categoría',
                      hintText: 'Infraestructura, Limpieza, Equipos/TI...',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    validator: _requiredValidator('Indica una categoría.'),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 7,
                    runSpacing: 4,
                    children: CreateReportController.categories
                        .map(
                          (category) => ActionChip(
                            label: Text(category),
                            onPressed: () =>
                                controller.categoryController.text = category,
                            backgroundColor: AppColors.surface,
                            side: const BorderSide(color: AppColors.outline),
                            labelStyle: AppTextStyles.metadata.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: 10,
                            ),
                          ),
                        )
                        .toList(growable: false),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: controller.urgency.value,
                    decoration: const InputDecoration(
                      labelText: 'Nivel de urgencia',
                      prefixIcon: Icon(Icons.priority_high_rounded),
                    ),
                    items: CreateReportController.urgencies
                        .map(
                          (value) => DropdownMenuItem<String>(
                            value: value,
                            child: Text(_urgencyLabel(value)),
                          ),
                        )
                        .toList(growable: false),
                    onChanged: (value) {
                      if (value != null) controller.urgency.value = value;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: controller.descriptionController,
                    minLines: 4,
                    maxLines: 7,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Descripción técnica',
                      alignLabelWithHint: true,
                      prefixIcon: Icon(Icons.notes_rounded),
                    ),
                    validator: _requiredValidator('Describe el problema.'),
                  ),
                  if (controller.aiAnalysis.value != null) ...<Widget>[
                    const SizedBox(height: 10),
                    _AnalysisNote(text: controller.aiAnalysis.value!),
                  ],
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: controller.isSaving.value ? null : _save,
                    child: controller.isSaving.value
                        ? const SizedBox(
                            width: 21,
                            height: 21,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: AppColors.onAccent,
                            ),
                          )
                        : const Text('GUARDAR REPORTE'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: _cancel,
                    child: const Text('CANCELAR'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String? Function(String?) _requiredValidator(String message) {
    return (value) => value == null || value.trim().isEmpty ? message : null;
  }

  String _urgencyLabel(String value) => value == 'CRITICA' ? 'CRÍTICA' : value;

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await controller.saveReport();
  }

  Future<void> _cancel() async {
    if (await controller.discardDraft()) Get.back<bool>();
  }
}

class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({required this.controller});

  final CreateReportController controller;

  @override
  Widget build(BuildContext context) {
    final selectedPath = controller.imagePath.value;
    return Container(
      height: 230,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selectedPath == null ? AppColors.outline : AppColors.primary,
          width: 1.2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          if (selectedPath != null)
            Image.file(
              File(selectedPath),
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => _photoPlaceholder(),
            )
          else
            _photoPlaceholder(),
          if (selectedPath != null)
            Positioned(
              top: 10,
              right: 10,
              child: IconButton.filled(
                tooltip: 'Quitar fotografía',
                onPressed: controller.removePhoto,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.background.withValues(alpha: 0.85),
                  foregroundColor: AppColors.coral,
                ),
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ),
          if (controller.isPickingImage.value)
            const ColoredBox(
              color: Color(0x99090F18),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            ),
        ],
      ),
    );
  }

  Widget _photoPlaceholder() {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Icon(Icons.add_a_photo_outlined, size: 44, color: AppColors.primary),
        SizedBox(height: 10),
        Text('AÑADE UNA FOTO DEL PROBLEMA', style: AppTextStyles.metadata),
        SizedBox(height: 4),
        Text(
          'La copia se guarda en el almacenamiento privado',
          style: AppTextStyles.bodySecondary,
        ),
      ],
    );
  }
}

class _AnalysisNote extends StatelessWidget {
  const _AnalysisNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.elevatedSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.secondary.withValues(alpha: 0.65)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(
            Icons.auto_awesome_outlined,
            color: AppColors.secondary,
            size: 18,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              'SUGERENCIA IA / $text',
              style: AppTextStyles.metadata.copyWith(
                color: AppColors.secondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
