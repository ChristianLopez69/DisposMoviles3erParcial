import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../controllers/create_report_controller.dart';
import '../widgets/ai_diagnosis_card.dart';
import '../widgets/location_selector_card.dart';
import '../widgets/photo_evidence_card.dart';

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
            title: const Text('Nuevo reporte'),
            leading: IconButton(
              tooltip: 'Volver',
              onPressed: _cancel,
              icon: const Icon(Icons.arrow_back_rounded),
            ),
          ),
          body: SafeArea(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: <Widget>[
                  PhotoEvidenceCard(controller: controller),
                  const SizedBox(height: 16),
                  LocationSelectorCard(controller: controller),
                  const SizedBox(height: 16),
                  AiDiagnosisCard(controller: controller),
                  const SizedBox(height: 22),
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
                        : const Text('Publicar reporte'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: _cancel,
                    child: const Text('Cancelar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    // Validamos que la IA haya analizado la imagen antes de publicar
    if (controller.titleController.text.trim().isEmpty ||
        controller.categoryController.text.trim().isEmpty) {
      Get.snackbar(
        'Falta el análisis',
        'Primero toma o elige una foto y presiona "Analizar foto con IA".',
        backgroundColor: AppColors.elevatedSurface,
        colorText: AppColors.textPrimary,
      );
      return;
    }

    // Combinamos Bloque + Aula/Ambiente para guardarlo en SQLite
    controller.locationController.text =
        '${controller.selectedBlock.value} - ${controller.roomDetailController.text.trim()}';

    await controller.saveReport();
  }

  Future<void> _cancel() async {
    if (await controller.discardDraft()) Get.back<bool>();
  }
}
