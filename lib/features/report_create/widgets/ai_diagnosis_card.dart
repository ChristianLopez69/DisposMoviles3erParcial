import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../controllers/create_report_controller.dart';

class AiDiagnosisCard extends StatelessWidget {
  const AiDiagnosisCard({required this.controller, super.key});

  final CreateReportController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final analyzed = controller.hasAiResult.value;
      final title = controller.titleController.text.trim();
      final category = controller.categoryController.text.trim();
      final urgency = _formatUrgency(controller.urgency.value);

      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Text('3. Diagnóstico de la IA', style: AppTextStyles.title),
              const SizedBox(height: 4),
              Text(
                analyzed
                    ? 'Estos datos fueron detectados automáticamente a partir de tu foto.'
                    : 'Sube una foto y presiona "Analizar foto con IA" para completar estos campos.',
                style: AppTextStyles.bodySecondary,
              ),
              const SizedBox(height: 16),
              _ReadOnlyAiField(
                label: '¿Qué está pasando?',
                value: title.isEmpty ? 'Pendiente de análisis con IA' : title,
                icon: Icons.report_problem_outlined,
                isPlaceholder: title.isEmpty,
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _ReadOnlyAiField(
                      label: 'Categoría',
                      value: category.isEmpty ? 'Pendiente' : category,
                      icon: Icons.folder_outlined,
                      isPlaceholder: category.isEmpty,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ReadOnlyAiField(
                      label: 'Prioridad',
                      value: title.isEmpty ? 'Pendiente' : urgency,
                      icon: Icons.flag_outlined,
                      isPlaceholder: title.isEmpty,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller.descriptionController,
                minLines: 3,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Descripción (generada por IA, editable)',
                  hintText: 'La IA redactará el detalle aquí. Puedes agregar aclaraciones si gustas...',
                  alignLabelWithHint: true,
                  prefixIcon: Icon(Icons.notes_rounded),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Analiza la foto o agrega una descripción.'
                    : null,
              ),
            ],
          ),
        ),
      );
    });
  }

  String _formatUrgency(String value) {
    switch (value.toUpperCase()) {
      case 'BAJA':
        return 'Baja';
      case 'MEDIA':
        return 'Media';
      case 'ALTA':
        return 'Alta';
      case 'CRITICA':
        return 'Crítica';
      default:
        return value;
    }
  }
}

class _ReadOnlyAiField extends StatelessWidget {
  const _ReadOnlyAiField({
    required this.label,
    required this.value,
    required this.icon,
    required this.isPlaceholder,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool isPlaceholder;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.elevatedSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 19, color: AppColors.titleBlue),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: AppTextStyles.bodySecondary.copyWith(fontSize: 11.5),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isPlaceholder
                        ? AppColors.disabledText
                        : AppColors.textPrimary,
                    fontSize: 14.5,
                    fontWeight: isPlaceholder
                        ? FontWeight.w400
                        : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
