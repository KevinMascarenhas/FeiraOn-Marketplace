import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Escala tipográfica do protótipo (Plus Jakarta Sans).
///
/// Uso: `Text('Ofertas', style: AppText.headlineSm)` ou
/// `AppText.labelMd.copyWith(color: AppColors.primary)`.
abstract final class AppText {
  static TextStyle _style(
    double size,
    FontWeight weight,
    double lineHeight, {
    double letterSpacing = 0,
  }) => GoogleFonts.plusJakartaSans(
    fontSize: size,
    fontWeight: weight,
    height: lineHeight / size,
    letterSpacing: letterSpacing * size,
  );

  static TextStyle get displayLg =>
      _style(32, FontWeight.w700, 40, letterSpacing: -0.02);
  static TextStyle get headlineLg =>
      _style(24, FontWeight.w700, 32, letterSpacing: -0.01);
  static TextStyle get headlineMd => _style(20, FontWeight.w600, 28);
  static TextStyle get headlineSm => _style(18, FontWeight.w600, 24);
  static TextStyle get bodyLg => _style(16, FontWeight.w400, 24);
  static TextStyle get bodyMd => _style(14, FontWeight.w400, 20);
  static TextStyle get bodySm => _style(12, FontWeight.w400, 16);
  static TextStyle get labelLg => _style(14, FontWeight.w600, 20);
  static TextStyle get labelMd => _style(12, FontWeight.w600, 16);
  static TextStyle get labelSm =>
      _style(10, FontWeight.w700, 14, letterSpacing: 0.02);
}
