import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/report_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../models/problem_report_model.dart';
import '../controllers/report_detail_controller.dart';

/// Presenta la ficha completa y, para ADMIN, controles de gestión del reporte.
class ReportDetailPage extends GetView<ReportDetailController> {
  const ReportDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('FICHA DEL REPORTE')),
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }
          final report = controller.report.value;
          if (report == null) {
            return const _DetailUnavailable();
          }
          return _ReportDetails(report: report, controller: controller);
        }),
      ),
    );
  }
}

class _ReportDetails extends StatelessWidget {
  const _ReportDetails({required this.report, required this.controller});

  final ProblemReportModel report;
  final ReportDetailController controller;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      children: <Widget>[
        _ReportImage(imagePath: report.imagePath),
        const SizedBox(height: 18),
        Text(report.title, style: AppTextStyles.headline),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            _Tag(
              label: _statusLabel(report.status),
              color: _statusColor(report.status),
            ),
            _Tag(
              label: _urgencyLabel(report.urgency),
              color: _urgencyColor(report.urgency),
            ),
          ],
        ),
        const SizedBox(height: 18),
        _MetadataPanel(report: report),
        const SizedBox(height: 16),
        _DescriptionPanel(report: report),
        if (controller.isAdmin) ...<Widget>[
          const SizedBox(height: 18),
          Obx(
            () => _AdminStatusControl(
              report: controller.report.value ?? report,
              controller: controller,
            ),
          ),
        ],
        const SizedBox(height: 20),
        Obx(
          () => OutlinedButton.icon(
            onPressed: controller.isDeleting.value
                ? null
                : controller.confirmDelete,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.coral,
              side: const BorderSide(color: AppColors.coral, width: 1.5),
            ),
            icon: controller.isDeleting.value
                ? const SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.coral,
                    ),
                  )
                : const Icon(Icons.delete_outline_rounded),
            label: Text(
              controller.isDeleting.value
                  ? 'ELIMINANDO...'
                  : 'ELIMINAR REPORTE Y FOTO',
            ),
          ),
        ),
      ],
    );
  }
}

class _ReportImage extends StatelessWidget {
  const _ReportImage({required this.imagePath});

  final String? imagePath;

  @override
  Widget build(BuildContext context) {
    final path = imagePath;
    return Container(
      height: 270,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: path == null
          ? _fallback()
          : FutureBuilder<bool>(
              future: File(path).exists(),
              builder: (context, snapshot) {
                if (snapshot.data != true) return _fallback();
                return Image.file(
                  File(path),
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => _fallback(),
                );
              },
            ),
    );
  }

  Widget _fallback() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.image_not_supported_outlined,
            size: 44,
            color: AppColors.disabledText,
          ),
          SizedBox(height: 8),
          Text('FOTOGRAFÍA NO DISPONIBLE', style: AppTextStyles.metadata),
        ],
      ),
    );
  }
}

class _MetadataPanel extends StatelessWidget {
  const _MetadataPanel({required this.report});

  final ProblemReportModel report;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text('DATOS TÉCNICOS', style: AppTextStyles.metadata),
            const SizedBox(height: 14),
            _MetadataRow(label: 'ID', value: report.id),
            _MetadataRow(label: 'UBICACIÓN', value: report.location),
            _MetadataRow(label: 'CATEGORÍA', value: report.category),
            _MetadataRow(label: 'REPORTANTE', value: report.reporterType),
            _MetadataRow(label: 'USER_ID', value: report.userId),
            _MetadataRow(
              label: 'CREADO',
              value: report.createdAt.toLocal().toString(),
            ),
            _MetadataRow(
              label: 'ACTUALIZADO',
              value: report.updatedAt.toLocal().toString(),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetadataRow extends StatelessWidget {
  const _MetadataRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: AppTextStyles.metadata.copyWith(
                color: AppColors.textSecondary,
                fontSize: 10,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: AppTextStyles.metadata.copyWith(
                color: AppColors.textPrimary,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DescriptionPanel extends StatelessWidget {
  const _DescriptionPanel({required this.report});

  final ProblemReportModel report;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'DESCRIPCIÓN DEL PROBLEMA',
              style: AppTextStyles.metadata,
            ),
            const SizedBox(height: 10),
            Text(report.description, style: AppTextStyles.body),
            if (report.aiAnalysis != null &&
                report.aiAnalysis!.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: 18),
              const Divider(),
              const SizedBox(height: 8),
              const Row(
                children: <Widget>[
                  Icon(
                    Icons.auto_awesome_outlined,
                    size: 17,
                    color: AppColors.secondary,
                  ),
                  SizedBox(width: 8),
                  Text('ANÁLISIS IA', style: AppTextStyles.metadata),
                ],
              ),
              const SizedBox(height: 8),
              Text(report.aiAnalysis!, style: AppTextStyles.bodySecondary),
            ],
          ],
        ),
      ),
    );
  }
}

class _AdminStatusControl extends StatelessWidget {
  const _AdminStatusControl({required this.report, required this.controller});

  final ProblemReportModel report;
  final ReportDetailController controller;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Text(
              'ADMIN / ESTADO DE ATENCIÓN',
              style: AppTextStyles.metadata,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: report.status,
              decoration: const InputDecoration(
                labelText: 'Estado del reporte',
                prefixIcon: Icon(Icons.sync_alt_rounded),
              ),
              items: ReportStatuses.values
                  .map(
                    (status) => DropdownMenuItem<String>(
                      value: status,
                      child: Text(_statusLabel(status)),
                    ),
                  )
                  .toList(growable: false),
              onChanged: controller.isUpdatingStatus.value
                  ? null
                  : (status) {
                      if (status != null) {
                        controller.updateStatus(status);
                      }
                    },
            ),
            if (controller.isUpdatingStatus.value) ...<Widget>[
              const SizedBox(height: 12),
              const LinearProgressIndicator(color: AppColors.primary),
            ],
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label, style: AppTextStyles.metadata.copyWith(color: color)),
    );
  }
}

class _DetailUnavailable extends StatelessWidget {
  const _DetailUnavailable();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'El detalle no está disponible para esta cuenta o el reporte ya fue eliminado.',
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySecondary,
        ),
      ),
    );
  }
}

String _statusLabel(String status) {
  switch (status) {
    case ReportStatuses.pending:
      return 'PENDIENTE';
    case ReportStatuses.inReview:
      return 'EN REVISIÓN';
    case ReportStatuses.resolved:
      return 'RESUELTO';
    default:
      return status;
  }
}

Color _statusColor(String status) {
  switch (status) {
    case ReportStatuses.pending:
      return AppColors.amber;
    case ReportStatuses.inReview:
      return AppColors.primary;
    case ReportStatuses.resolved:
      return AppColors.secondary;
    default:
      return AppColors.textSecondary;
  }
}

String _urgencyLabel(String urgency) =>
    urgency == ReportUrgencies.critical ? 'CRÍTICA' : urgency;

Color _urgencyColor(String urgency) {
  switch (urgency) {
    case ReportUrgencies.low:
      return AppColors.secondary;
    case ReportUrgencies.medium:
      return AppColors.primary;
    case ReportUrgencies.high:
      return AppColors.amber;
    case ReportUrgencies.critical:
      return AppColors.coral;
    default:
      return AppColors.textSecondary;
  }
}
