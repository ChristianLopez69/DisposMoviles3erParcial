import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../controllers/home_controller.dart';

class AdminDashboardSection extends StatelessWidget {
  const AdminDashboardSection({required this.controller, super.key});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Text('Filtrar por estado', style: AppTextStyles.bodySecondary),
        const SizedBox(height: 8),
        _FilterRow(
          values: HomeController.statusFilters,
          selectedValue: controller.selectedStatus.value,
          onSelected: controller.setStatusFilter,
        ),
        const SizedBox(height: 12),
        const Text('Filtrar por urgencia', style: AppTextStyles.bodySecondary),
        const SizedBox(height: 8),
        _FilterRow(
          values: HomeController.urgencyFilters,
          selectedValue: controller.selectedUrgency.value,
          onSelected: controller.setUrgencyFilter,
        ),
        const SizedBox(height: 18),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Icon(
                      Icons.insights_rounded,
                      color: AppColors.titleBlue,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Resumen de incidencias',
                        style: AppTextStyles.title,
                      ),
                    ),
                    Text(
                      'Global',
                      style: AppTextStyles.bodySecondary.copyWith(fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _StatisticsSection(
                  title: 'Ubicaciones con más reportes',
                  emptyText: 'Aún no hay ubicaciones registradas.',
                  statistics: controller.mostReportedLocations,
                  accent: AppColors.titleBlue,
                ),
                const SizedBox(height: 16),
                _StatisticsSection(
                  title: 'Tipos de problema más comunes',
                  emptyText: 'Aún no hay categorías registradas.',
                  statistics: controller.mostCommonProblemTypes,
                  accent: AppColors.secondary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StatisticsSection extends StatelessWidget {
  const _StatisticsSection({
    required this.title,
    required this.emptyText,
    required this.statistics,
    required this.accent,
  });

  final String title;
  final String emptyText;
  final List<ReportStatistic> statistics;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final maximum = statistics.isEmpty ? 1 : statistics.first.count;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          title,
          style: AppTextStyles.bodySecondary.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        if (statistics.isEmpty)
          Text(emptyText, style: AppTextStyles.bodySecondary)
        else
          ...statistics.indexed.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: <Widget>[
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: AppColors.elevatedSurface,
                    child: Text(
                      '${entry.$1 + 1}',
                      style: AppTextStyles.metadata.copyWith(
                        color: accent,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                entry.$2.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.body,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${entry.$2.count}',
                              style: AppTextStyles.metadata.copyWith(
                                color: accent,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: entry.$2.count / maximum,
                            minHeight: 5,
                            backgroundColor: AppColors.elevatedSurface,
                            color: accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({
    required this.values,
    required this.selectedValue,
    required this.onSelected,
  });

  final List<String> values;
  final String selectedValue;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: values
            .map((value) {
              final selected = value == selectedValue;
              final raw = value.replaceAll('_', ' ').toLowerCase();
              final label = raw[0].toUpperCase() + raw.substring(1);
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text(label),
                  selected: selected,
                  onSelected: (_) => onSelected(value),
                  showCheckmark: false,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  selectedColor: AppColors.heroBlue,
                  backgroundColor: AppColors.surface,
                  side: BorderSide(
                    color: selected ? AppColors.heroBorder : AppColors.outline,
                  ),
                  labelStyle: AppTextStyles.metadata.copyWith(
                    color: selected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
              );
            })
            .toList(growable: false),
      ),
    );
  }
}
