import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/constants/report_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/problem_report_model.dart';

/// Tarjeta común del dashboard con miniatura, metadatos técnicos e insignias.
class ReportCard extends StatelessWidget {
  const ReportCard({
    required this.report,
    required this.onTap,
    this.onMarkResolved,
    super.key,
  });

  final ProblemReportModel report;
  final VoidCallback onTap;
  final VoidCallback? onMarkResolved;

  @override
  Widget build(BuildContext context) {
    final urgencyColor = _urgencyColor(report.urgency);
    final statusColor = _statusColor(report.status);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _ReportThumbnail(imagePath: report.imagePath),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            report.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.title,
                          ),
                        ),
                        if (onMarkResolved != null) ...<Widget>[
                          const SizedBox(width: 4),
                          IconButton(
                            tooltip: 'Marcar como resuelto',
                            visualDensity: VisualDensity.compact,
                            onPressed: onMarkResolved,
                            icon: const Icon(
                              Icons.check_circle_outline_rounded,
                              color: AppColors.secondary,
                            ),
                          ),
                        ] else ...<Widget>[
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 7),
                    _MetadataLine(
                      icon: Icons.place_outlined,
                      text: report.location,
                    ),
                    const SizedBox(height: 4),
                    _MetadataLine(
                      icon: Icons.category_outlined,
                      text: report.category,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: <Widget>[
                        _ReportBadge(
                          label: _statusLabel(report.status),
                          color: statusColor,
                        ),
                        _ReportBadge(
                          label: _urgencyLabel(report.urgency),
                          color: urgencyColor,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _formatDate(report.createdAt),
                      style: AppTextStyles.metadata.copyWith(
                        color: AppColors.textSecondary,
                      ),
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

  static Color _statusColor(String status) {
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

  static Color _urgencyColor(String urgency) {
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

  static String _statusLabel(String status) {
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

  static String _urgencyLabel(String urgency) =>
      urgency == ReportUrgencies.critical ? 'CRÍTICA' : urgency;

  static String _formatDate(DateTime date) {
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/${local.year}  $hour:$minute';
  }
}

class _ReportThumbnail extends StatelessWidget {
  const _ReportThumbnail({required this.imagePath});

  final String? imagePath;

  @override
  Widget build(BuildContext context) {
    final image = imagePath;
    if (image == null || image.isEmpty) return _fallback();

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 82,
        height: 92,
        child: FutureBuilder<bool>(
          future: File(image).exists(),
          builder: (context, snapshot) {
            if (snapshot.data != true) return _fallback();
            return Image.file(
              File(image),
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => _fallback(),
            );
          },
        ),
      ),
    );
  }

  Widget _fallback() {
    return Container(
      width: 82,
      height: 92,
      decoration: BoxDecoration(
        color: AppColors.elevatedSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.outline),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(
            Icons.image_not_supported_outlined,
            color: AppColors.disabledText,
          ),
          SizedBox(height: 4),
          Text('SIN FOTO', style: AppTextStyles.metadata),
        ],
      ),
    );
  }
}

class _MetadataLine extends StatelessWidget {
  const _MetadataLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 14, color: AppColors.textSecondary),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySecondary.copyWith(fontSize: 12),
          ),
        ),
      ],
    );
  }
}

class _ReportBadge extends StatelessWidget {
  const _ReportBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        border: Border.all(color: color.withValues(alpha: 0.8)),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        style: AppTextStyles.metadata.copyWith(color: color, fontSize: 10),
      ),
    );
  }
}
