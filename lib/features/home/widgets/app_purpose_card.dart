import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

class AppPurposeCard extends StatefulWidget {
  const AppPurposeCard({required this.isAdmin, super.key});

  final bool isAdmin;

  @override
  State<AppPurposeCard> createState() => _AppPurposeCardState();
}

class _AppPurposeCardState extends State<AppPurposeCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => setState(() => _expanded = !_expanded),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.elevatedSurface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.outline),
                    ),
                    child: const Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.titleBlue,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '¿Para qué sirve esta app?',
                          style: AppTextStyles.title,
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Conoce el objetivo y cómo funciona el reporte con IA',
                          style: AppTextStyles.bodySecondary,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
              if (_expanded) ...<Widget>[
                const SizedBox(height: 14),
                const Divider(color: AppColors.outline, height: 1),
                const SizedBox(height: 14),
                const Text(
                  'Objetivo del proyecto',
                  style: TextStyle(
                    color: AppColors.titleBlue,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Facilitar que la comunidad universitaria reporte daños, fallas '
                  'de infraestructura o problemas de mantenimiento en los bloques '
                  'de la UCB de forma rápida y ordenada.',
                  style: AppTextStyles.body,
                ),
                const SizedBox(height: 12),
                const Text(
                  '¿Cómo ayuda la Inteligencia Artificial?',
                  style: TextStyle(
                    color: AppColors.titleBlue,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.isAdmin
                      ? 'Clasifica automáticamente cada fotografía por categoría, '
                            'prioridad y diagnóstico técnico para que puedas '
                            'priorizar los bloques con más incidencias.'
                      : 'Al tomar una foto del problema e indicar el bloque y piso, '
                            'la IA identifica el tipo de falla, asigna su prioridad '
                            'y redacta el diagnóstico técnico automáticamente.',
                  style: AppTextStyles.body,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
