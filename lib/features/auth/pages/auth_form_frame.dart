import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

/// Marco adaptable que unifica identidad visual en login y registro.
class AuthFormFrame extends StatelessWidget {
  const AuthFormFrame({
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.form,
    super.key,
  });

  final String eyebrow;
  final String title;
  final String description;
  final Widget form;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = constraints.maxWidth < 420 ? 20.0 : 32.0;
            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                  vertical: 32,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const _BrandMark(),
                      const SizedBox(height: 32),
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.outline,
                            width: 1,
                          ),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.06),
                              blurRadius: 28,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Text(eyebrow, style: AppTextStyles.metadata),
                            const SizedBox(height: 12),
                            Text(title, style: AppTextStyles.display),
                            const SizedBox(height: 10),
                            Text(
                              description,
                              style: AppTextStyles.bodySecondary,
                            ),
                            const SizedBox(height: 28),
                            form,
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'CAMPUS PULSE  /  LOCAL-FIRST',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.metadata,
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

/// Emblema visual compacto que mantiene legible la marca en móvil y escritorio.
class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.elevatedSurface,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: AppColors.primary, width: 1.2),
          ),
          child: const Icon(
            Icons.bolt_rounded,
            color: AppColors.primary,
            size: 25,
          ),
        ),
        const SizedBox(width: 12),
        const Text(
          'CAMPUS PULSE',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.8,
          ),
        ),
      ],
    );
  }
}
