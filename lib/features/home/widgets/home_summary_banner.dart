import 'package:flutter/material.dart';

import '../../../../core/constants/report_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../controllers/home_controller.dart';

class HomeSummaryBanner extends StatelessWidget {
  const HomeSummaryBanner({
    required this.isAdmin,
    required this.email,
    required this.controller,
    super.key,
  });

  final bool isAdmin;
  final String email;
  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.heroBlue,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.heroBorder, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            email.isNotEmpty ? email : 'Campus UCB',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFFBFDBFE),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isAdmin ? 'Panel de supervisión' : 'Estado de tus reportes',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          Divider(color: Colors.white.withValues(alpha: 0.14), height: 1),
          const SizedBox(height: 12),
          if (isAdmin)
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: <Widget>[
                _InlineStat(
                  icon: Icons.schedule_rounded,
                  value: controller.countByStatus(ReportStatuses.pending),
                  label: 'pendientes',
                ),
                _InlineStat(
                  icon: Icons.autorenew_rounded,
                  value: controller.countByStatus(ReportStatuses.inReview),
                  label: 'en revisión',
                ),
                _InlineStat(
                  icon: Icons.check_circle_outline_rounded,
                  value: controller.countByStatus(ReportStatuses.resolved),
                  label: 'resueltos',
                ),
              ],
            )
          else
            Row(
              children: <Widget>[
                _InlineStat(
                  icon: Icons.pending_actions_rounded,
                  value: controller.activeCount,
                  label: 'activos',
                ),
                const SizedBox(width: 20),
                _InlineStat(
                  icon: Icons.check_circle_outline_rounded,
                  value: controller.resolvedCount,
                  label: 'resueltos',
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _InlineStat extends StatelessWidget {
  const _InlineStat({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 16, color: const Color(0xFF93C5FD)),
        const SizedBox(width: 6),
        Text(
          '$value ',
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Color(0xFFDBEAFE), fontSize: 13),
        ),
      ],
    );
  }
}
