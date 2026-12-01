import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Tipografía limpia y moderna: encabezados en blanco/azul claro, sin monospace.
class AppTextStyles {
  AppTextStyles._();

  static const TextStyle display = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 26,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
  );

  static const TextStyle headline = TextStyle(
    color: AppColors.titleBlue,
    fontSize: 21,
    height: 1.25,
    fontWeight: FontWeight.w700,
  );

  static const TextStyle title = TextStyle(
    color: AppColors.titleBlue,
    fontSize: 17,
    height: 1.3,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle body = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 15,
    height: 1.45,
  );

  static const TextStyle bodySecondary = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 13.5,
    height: 1.4,
  );

  /// Etiquetas, badges y metadatos limpios (sin monospace).
  static const TextStyle metadata = TextStyle(
    color: AppColors.titleBlue,
    fontSize: 12,
    height: 1.35,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
  );

  static const TextStyle button = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 14.5,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
  );
}
