import 'package:flutter/material.dart';

/// Paleta oscura limpia: negro mate, gris carbón, azul profundo y azul claro.
class AppColors {
  AppColors._();

  // Superficies neutras oscuras (estilo moderno limpio)
  static const Color background = Color(0xFF0F1115); // Negro mate suave
  static const Color surface = Color(0xFF181B20); // Gris carbón para tarjetas
  static const Color elevatedSurface = Color(
    0xFF21262E,
  ); // Contenedores internos / pills
  static const Color outline = Color(0xFF2A303C); // Borde sutil

  // Azules (Hero card, botones y títulos)
  static const Color heroBlue = Color(
    0xFF15345B,
  ); // Azul profundo para tarjeta principal
  static const Color heroBorder = Color(
    0xFF2B5B96,
  ); // Borde azul de tarjeta principal
  static const Color primary = Color(
    0xFF2563EB,
  ); // Azul vibrante para botones/acciones
  static const Color primaryPressed = Color(0xFF1D4ED8);
  static const Color titleBlue = Color(
    0xFF74A8F7,
  ); // Azul claro suave para títulos y códigos
  static const Color secondary = Color(0xFF60A5FA); // Azul cielo de apoyo

  // Estados
  static const Color coral = Color(0xFFF87171);
  static const Color amber = Color(0xFFFBBF24);
  static const Color success = Color(0xFF34D399);

  // Textos
  static const Color textPrimary = Color(0xFFF8FAFC); // Blanco limpio
  static const Color textSecondary = Color(0xFF9CA3AF); // Gris claro legible
  static const Color disabled = Color(0xFF272B33);
  static const Color disabledText = Color(0xFF6B7280);
  static const Color onAccent = Color(0xFFFFFFFF);
}
