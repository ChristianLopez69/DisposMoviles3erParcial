import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Estilos tipográficos compartidos y legibles en superficies oscuras.
class AppTextStyles {
  AppTextStyles._();

  static const TextStyle display = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 30,
    height: 1.15,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
  );

  static const TextStyle headline = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 22,
    height: 1.25,
    fontWeight: FontWeight.w700,
  );

  static const TextStyle title = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 18,
    height: 1.3,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle body = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 15,
    height: 1.5,
  );

  static const TextStyle bodySecondary = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 14,
    height: 1.45,
  );

  /// Tipografía técnica para identificadores, estados y metadatos.
  static const TextStyle metadata = TextStyle(
    color: AppColors.secondary,
    fontFamily: 'monospace',
    fontSize: 12,
    height: 1.35,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.3,
  );

  static const TextStyle button = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.3,
  );
}
