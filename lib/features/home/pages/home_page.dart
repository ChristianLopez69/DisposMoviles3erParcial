import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_roles.dart';
import '../../../core/constants/report_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../models/problem_report_model.dart';
import '../../../routes/app_routes.dart';
import '../../../shared/widgets/report_card.dart';
import '../controllers/home_controller.dart';

/// Dashboard adaptable que muestra datos privados para STUDENT y datos globales para ADMIN.
class HomePage extends GetView<HomeController> {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final isAdmin = controller.isAdmin;
    return Scaffold(
      appBar: AppBar(
        title: Text(isAdmin ? 'CENTRO DE INCIDENCIAS' : 'MIS REPORTES'),
        actions: <Widget>[
          _RoleBadge(isAdmin: isAdmin),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: controller.logout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateReport,
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onAccent,
        icon: const Icon(Icons.add_a_photo_outlined),
        label: const Text('NUEVO REPORTE', style: AppTextStyles.button),
      ),
      body: SafeArea(
        child: Obx(() {
          final reports = controller.visibleReports;
          return RefreshIndicator(
            color: AppColors.primary,
            backgroundColor: AppColors.surface,
            onRefresh: controller.loadReports,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: <Widget>[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _WelcomePanel(
                          isAdmin: isAdmin,
                          name: controller.currentUser?.email ?? '',
                        ),
                        const SizedBox(height: 14),
                        _MetricPanel(controller: controller),
                        if (isAdmin) ...<Widget>[
                          const SizedBox(height: 20),
                          _AdminAnalytics(controller: controller),
                          const SizedBox(height: 20),
                          _AdminFilters(controller: controller),
                        ],
                        const SizedBox(height: 18),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                isAdmin
                                    ? 'FEED / UNIVERSIDAD'
                                    : 'ACTIVIDAD RECIENTE',
                                style: AppTextStyles.metadata,
                              ),
                            ),
                            Text(
                              '${reports.length} VISIBLES',
                              style: AppTextStyles.metadata.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
                if (controller.isLoading.value && controller.reports.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                  )
                else if (reports.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _EmptyReports(
                      isFiltered:
                          controller.selectedStatus.value != 'TODOS' ||
                          controller.selectedUrgency.value != 'TODAS',
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 100),
                    sliver: SliverList.separated(
                      itemCount: reports.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 10),
                      itemBuilder: (context, index) => ReportCard(
                        report: reports[index],
                        onTap: () => _openReport(reports[index]),
                        onMarkResolved:
                            isAdmin &&
                                reports[index].status != ReportStatuses.resolved
                            ? () => controller.markResolved(reports[index])
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  /// Recarga el feed al volver del formulario o del detalle.
  Future<void> _openCreateReport() async {
    await Get.toNamed(AppRoutes.createReport);
    await controller.loadReports();
  }

  Future<void> _openReport(ProblemReportModel report) async {
    await Get.toNamed(AppRoutes.reportDetail, arguments: report.id);
    await controller.loadReports();
  }
}

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.isAdmin});

  final bool isAdmin;

  @override
  Widget build(BuildContext context) {
    final color = isAdmin ? AppColors.magenta : AppColors.secondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        isAdmin ? AppRoles.admin : 'REPORTANTE',
        style: AppTextStyles.metadata.copyWith(color: color),
      ),
    );
  }
}

class _WelcomePanel extends StatelessWidget {
  const _WelcomePanel({required this.isAdmin, required this.name});

  final bool isAdmin;
  final String name;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: <Widget>[
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: AppColors.primary),
              ),
              child: Icon(
                isAdmin ? Icons.admin_panel_settings : Icons.radar_rounded,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    isAdmin ? 'Vista general del campus' : 'Hola, reportante',
                    style: AppTextStyles.title,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isAdmin
                        ? 'Supervisa y prioriza problemas reportados.'
                        : 'Contribuye a mantener el campus en buen estado.',
                    style: AppTextStyles.bodySecondary,
                  ),
                  if (name.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 7),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.metadata,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricPanel extends StatelessWidget {
  const _MetricPanel({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    if (controller.isAdmin) {
      return Row(
        children: <Widget>[
          Expanded(
            child: _MetricTile(
              label: 'PENDIENTE',
              value: controller.countByStatus(ReportStatuses.pending),
              color: AppColors.amber,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _MetricTile(
              label: 'EN REVISIÓN',
              value: controller.countByStatus(ReportStatuses.inReview),
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _MetricTile(
              label: 'RESUELTO',
              value: controller.countByStatus(ReportStatuses.resolved),
              color: AppColors.secondary,
            ),
          ),
        ],
      );
    }

    return Row(
      children: <Widget>[
        Expanded(
          child: _MetricTile(
            label: 'ACTIVOS',
            value: controller.activeCount,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetricTile(
            label: 'RESUELTOS',
            value: controller.resolvedCount,
            color: AppColors.secondary,
          ),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: color.withValues(alpha: 0.65)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.metadata.copyWith(color: color, fontSize: 10),
          ),
          const SizedBox(height: 6),
          Text(
            '$value',
            style: TextStyle(
              color: color,
              fontFamily: 'monospace',
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminFilters extends StatelessWidget {
  const _AdminFilters({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Text('FILTRAR POR ESTADO', style: AppTextStyles.metadata),
        const SizedBox(height: 8),
        _FilterRow(
          values: HomeController.statusFilters,
          selectedValue: controller.selectedStatus.value,
          onSelected: controller.setStatusFilter,
        ),
        const SizedBox(height: 12),
        const Text('FILTRAR POR URGENCIA', style: AppTextStyles.metadata),
        const SizedBox(height: 8),
        _FilterRow(
          values: HomeController.urgencyFilters,
          selectedValue: controller.selectedUrgency.value,
          onSelected: controller.setUrgencyFilter,
        ),
      ],
    );
  }
}

/// Resume ubicaciones y categorías más frecuentes en todos los reportes.
class _AdminAnalytics extends StatelessWidget {
  const _AdminAnalytics({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(
                  Icons.query_stats_rounded,
                  color: AppColors.primary,
                  size: 19,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'INTELIGENCIA DE INCIDENCIAS',
                    style: AppTextStyles.metadata,
                  ),
                ),
                Text(
                  'GLOBAL',
                  style: AppTextStyles.metadata.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _StatisticsSection(
              title: 'BLOQUES / UBICACIONES CON MÁS REPORTES',
              emptyText: 'Aún no hay ubicaciones registradas.',
              statistics: controller.mostReportedLocations,
              accent: AppColors.magenta,
            ),
            const SizedBox(height: 16),
            _StatisticsSection(
              title: 'TIPOS DE PROBLEMA MÁS COMUNES',
              emptyText: 'Aún no hay categorías registradas.',
              statistics: controller.mostCommonProblemTypes,
              accent: AppColors.amber,
            ),
          ],
        ),
      ),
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
          style: AppTextStyles.metadata.copyWith(
            color: AppColors.textSecondary,
            fontSize: 10,
          ),
        ),
        const SizedBox(height: 9),
        if (statistics.isEmpty)
          Text(emptyText, style: AppTextStyles.bodySecondary)
        else
          ...statistics.indexed.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: 20,
                    child: Text(
                      '${entry.$1 + 1}.',
                      style: AppTextStyles.metadata.copyWith(
                        color: accent,
                        fontSize: 10,
                      ),
                    ),
                  ),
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
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: entry.$2.count / maximum,
                            minHeight: 4,
                            backgroundColor: AppColors.outline,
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
              final label = value == 'TODOS'
                  ? 'TODOS'
                  : value == 'TODAS'
                  ? 'TODAS'
                  : value.replaceAll('_', ' ');
              return Padding(
                padding: const EdgeInsets.only(right: 7),
                child: FilterChip(
                  label: Text(label),
                  selected: selected,
                  onSelected: (_) => onSelected(value),
                  showCheckmark: false,
                  selectedColor: AppColors.primary.withValues(alpha: 0.18),
                  backgroundColor: AppColors.surface,
                  side: BorderSide(
                    color: selected ? AppColors.primary : AppColors.outline,
                  ),
                  labelStyle: AppTextStyles.metadata.copyWith(
                    color: selected
                        ? AppColors.primary
                        : AppColors.textSecondary,
                    fontSize: 10,
                  ),
                ),
              );
            })
            .toList(growable: false),
      ),
    );
  }
}

class _EmptyReports extends StatelessWidget {
  const _EmptyReports({required this.isFiltered});

  final bool isFiltered;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.radar_rounded, color: AppColors.primary, size: 44),
            const SizedBox(height: 12),
            Text(
              isFiltered ? 'SIN COINCIDENCIAS' : 'TODO TRANQUILO',
              style: AppTextStyles.metadata,
            ),
            const SizedBox(height: 8),
            Text(
              isFiltered
                  ? 'Prueba otros filtros para ver reportes.'
                  : 'Todavía no hay reportes. Crea uno para empezar.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySecondary,
            ),
          ],
        ),
      ),
    );
  }
}
