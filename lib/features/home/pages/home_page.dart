import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/report_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../models/problem_report_model.dart';
import '../../../routes/app_routes.dart';
import '../../../shared/widgets/report_card.dart';
import '../controllers/home_controller.dart';
import '../widgets/admin_dashboard_section.dart';
import '../widgets/app_purpose_card.dart';
import '../widgets/home_summary_banner.dart';

class HomePage extends GetView<HomeController> {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final isAdmin = controller.isAdmin;
    return Scaffold(
      appBar: AppBar(
        title: Text(isAdmin ? 'Centro de incidencias' : 'Mis reportes'),
        actions: <Widget>[
          _RoleBadge(isAdmin: isAdmin),
          const SizedBox(width: 6),
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: controller.logout,
            icon: const Icon(Icons.logout_rounded, size: 22),
          ),
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: isAdmin
          ? null
          : FloatingActionButton.extended(
              onPressed: _openCreateReport,
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              icon: const Icon(Icons.add_a_photo_outlined),
              label: const Text('Nuevo reporte', style: AppTextStyles.button),
            ),
      body: SafeArea(
        child: Obx(() {
          final reports = controller.visibleReports;
          return RefreshIndicator(
            color: AppColors.titleBlue,
            backgroundColor: AppColors.surface,
            onRefresh: controller.loadReports,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: <Widget>[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        HomeSummaryBanner(
                          isAdmin: isAdmin,
                          email: controller.currentUser?.email ?? '',
                          controller: controller,
                        ),
                        const SizedBox(height: 14),
                        AppPurposeCard(isAdmin: isAdmin),
                        if (isAdmin) ...<Widget>[
                          const SizedBox(height: 18),
                          AdminDashboardSection(controller: controller),
                        ],
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Text(
                              isAdmin
                                  ? 'Reportes del campus'
                                  : 'Actividad reciente',
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.elevatedSurface,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${reports.length} visibles',
                                style: AppTextStyles.bodySecondary.copyWith(
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
                if (controller.isLoading.value && controller.reports.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.titleBlue,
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
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                    sliver: SliverList.separated(
                      itemCount: reports.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 12),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.elevatedSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outline),
      ),
      child: Text(
        isAdmin ? 'Admin' : 'Estudiante',
        style: AppTextStyles.metadata.copyWith(color: AppColors.titleBlue),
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
            const Icon(
              Icons.inbox_outlined,
              color: AppColors.titleBlue,
              size: 44,
            ),
            const SizedBox(height: 12),
            Text(
              isFiltered ? 'Sin coincidencias' : 'Aún no hay reportes',
              style: AppTextStyles.title,
            ),
            const SizedBox(height: 6),
            Text(
              isFiltered
                  ? 'Prueba con otros filtros para ver incidencias.'
                  : 'Crea tu primer reporte usando el botón de abajo.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySecondary,
            ),
          ],
        ),
      ),
    );
  }
}
