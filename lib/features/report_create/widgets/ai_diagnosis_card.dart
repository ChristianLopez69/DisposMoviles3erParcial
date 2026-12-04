import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../services/gemini_backend_service.dart';
import '../controllers/create_report_controller.dart';

class AiDiagnosisCard extends StatelessWidget {
  const AiDiagnosisCard({required this.controller, super.key});

  final CreateReportController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final analyzed = controller.hasAiResult.value;
      final options = controller.diagnosisOptions.toList();
      final selectedIndex = controller.selectedOptionIndex.value;
      final isAnalyzing = controller.isAnalyzing.value;
      final hint = controller.userHint.value;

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
                    ? 'La IA propone estas opciones a partir de tu foto. Si se equivocó, elige la correcta.'
                    : 'Sube una foto y presiona "Analizar foto con IA" para completar estos campos.',
                style: AppTextStyles.bodySecondary,
              ),
              if (analyzed && options.isNotEmpty) ...<Widget>[
                const SizedBox(height: 16),
                _DiagnosisOptions(
                  options: options,
                  selectedIndex: selectedIndex,
                  enabled: !isAnalyzing,
                  onSelected: controller.selectOption,
                ),
                const SizedBox(height: 8),
                if (hint != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Reanalizado con tu aclaración: "$hint"',
                      style: AppTextStyles.bodySecondary.copyWith(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                TextButton.icon(
                  onPressed: isAnalyzing ? null : () => _askForHint(context),
                  icon: isAnalyzing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.help_outline_rounded, size: 18),
                  label: Text(
                    isAnalyzing
                        ? 'Analizando de nuevo...'
                        : 'Ninguna es correcta, volver a analizar',
                  ),
                ),
              ],
              // Antes del análisis se muestran los campos vacíos; después,
              // la opción seleccionada ya muestra título, categoría y prioridad.
              if (!analyzed) ...<Widget>[
                const SizedBox(height: 16),
                _ReadOnlyAiField(
                  label: '¿Qué está pasando?',
                  value: 'Pendiente de análisis con IA',
                  icon: Icons.report_problem_outlined,
                  isPlaceholder: true,
                ),
                const SizedBox(height: 12),
                _ReadOnlyAiField(
                  label: 'Categoría',
                  value: 'Por definir',
                  icon: Icons.category_outlined,
                  isPlaceholder: true,
                ),
                const SizedBox(height: 12),
                _ReadOnlyAiField(
                  label: 'Prioridad',
                  value: 'Por definir',
                  icon: Icons.priority_high_rounded,
                  isPlaceholder: true,
                ),
              ],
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

  Future<void> _askForHint(BuildContext context) async {
    final hint = await Get.dialog<String>(const _HintDialog());
    if (hint == null) return;
    await controller.reanalyzeWithHint(hint);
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

/// Lista de diagnósticos posibles para que el usuario confirme el correcto.
class _DiagnosisOptions extends StatelessWidget {
  const _DiagnosisOptions({
    required this.options,
    required this.selectedIndex,
    required this.enabled,
    required this.onSelected,
  });

  final List<GeminiAnalysisResult> options;
  final int selectedIndex;
  final bool enabled;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          options.length > 1
              ? '¿Cuál describe mejor el problema que quieres reportar?'
              : 'Diagnóstico detectado',
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        for (var index = 0; index < options.length; index++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _DiagnosisOptionTile(
              option: options[index],
              isSelected: index == selectedIndex,
              isMostLikely: index == 0,
              onTap: enabled ? () => onSelected(index) : null,
            ),
          ),
      ],
    );
  }
}

class _DiagnosisOptionTile extends StatelessWidget {
  const _DiagnosisOptionTile({
    required this.option,
    required this.isSelected,
    required this.isMostLikely,
    required this.onTap,
  });

  final GeminiAnalysisResult option;
  final bool isSelected;
  final bool isMostLikely;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor = isSelected ? AppColors.primary : AppColors.outline;
    return Material(
      color: isSelected
          ? AppColors.primary.withValues(alpha: 0.12)
          : AppColors.elevatedSurface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor, width: isSelected ? 1.6 : 1),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                isSelected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                size: 20,
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (isMostLikely)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          'MÁS PROBABLE',
                          style: AppTextStyles.bodySecondary.copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.success,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    Text(
                      option.suggestedTitle,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${option.category} · Prioridad ${_urgencyLabel(option.urgency)}',
                      style: AppTextStyles.bodySecondary.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pide al usuario una aclaración corta para repetir el análisis.
class _HintDialog extends StatefulWidget {
  const _HintDialog();

  @override
  State<_HintDialog> createState() => _HintDialogState();
}

class _HintDialogState extends State<_HintDialog> {
  final TextEditingController _textController = TextEditingController();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    Get.back<String>(result: text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text('¿Qué problema quieres reportar?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Describe en pocas palabras lo que la IA no detectó. '
            'Volveremos a analizar la misma foto con tu aclaración.',
            style: AppTextStyles.bodySecondary,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _textController,
            autofocus: true,
            maxLength: 120,
            textCapitalization: TextCapitalization.sentences,
            onSubmitted: (_) => _submit(),
            decoration: const InputDecoration(
              hintText: 'Ej: el tomacorriente de la pared, no la silla',
            ),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Get.back<String>(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: const Text('Volver a analizar'),
        ),
      ],
    );
  }
}

String _urgencyLabel(String value) {
  switch (value.toUpperCase()) {
    case 'BAJA':
      return 'baja';
    case 'MEDIA':
      return 'media';
    case 'ALTA':
      return 'alta';
    case 'CRITICA':
      return 'crítica';
    default:
      return value.toLowerCase();
  }
}
