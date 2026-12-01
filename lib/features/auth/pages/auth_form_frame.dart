import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

class AuthFormFrame extends StatelessWidget {
  const AuthFormFrame({
    required this.title,
    required this.description,
    required this.form,
    this.eyebrow,
    super.key,
  });

  final String? eyebrow;
  final String title;
  final String description;
  final Widget form;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = constraints.maxWidth < 420 ? 18.0 : 32.0;
            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                  vertical: 28,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const _BrandHeader(),
                      const SizedBox(height: 28),
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.outline,
                            width: 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Text(
                              title,
                              style: AppTextStyles.display.copyWith(
                                color: AppColors.titleBlue,
                                fontSize: 25,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              description,
                              style: AppTextStyles.bodySecondary,
                            ),
                            const SizedBox(height: 24),
                            form,
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Campus UCB • Gestión de incidencias',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySecondary.copyWith(
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: AppColors.heroBlue,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.heroBorder, width: 1.2),
          ),
          child: const Icon(
            Icons.school_rounded,
            color: AppColors.titleBlue,
            size: 28,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Campus Pulse',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }
}
