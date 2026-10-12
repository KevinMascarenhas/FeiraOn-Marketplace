import 'package:flutter/material.dart';

/// Tokens de cor do FeiraOn (verde e amarelo — identidade de Feira de Santana).
/// Fonte: design.md do projeto. Altere aqui e todo o app acompanha.
abstract final class AppColors {
  // Marca
  static const green = Color(0xFF1E7B3A); // primária
  static const greenDark = Color(0xFF145A29);
  static const greenLight = Color(0xFFE6F4EA);
  static const yellow = Color(0xFFF9C80E); // secundária / destaque
  static const yellowDark = Color(0xFFC79A00);
  static const yellowLight = Color(0xFFFFF6D6);

  // Neutras
  static const background = Color(0xFFFAFAF5);
  static const surface = Colors.white;
  static const border = Color(0xFFE8E8E3);
  static const textPrimary = Color(0xFF1C1C1C);
  static const textSecondary = Color(0xFF5F6368);

  // Feedback
  static const error = Color(0xFFD93025);
  static const success = green;
  static const warning = yellowDark;
}
