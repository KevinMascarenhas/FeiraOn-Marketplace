import 'package:flutter/material.dart';

/// Tokens de cor do FeiraOn, iguais aos do protótipo no Stitch
/// (design system "Local Marketplace Modern" / design.md).
/// Altere aqui e todo o app acompanha.
abstract final class AppColors {
  // Verde (marca e ações)
  static const primary = Color(0xFF006B35);
  static const primaryContainer = Color(0xFF008744);
  static const onPrimary = Colors.white;
  static const primaryFixed = Color(0xFF8CF9A9);
  static const primaryFixedDim = Color(0xFF70DC8F);
  static const onPrimaryFixed = Color(0xFF00210C);

  // Verde secundário (estados positivos, chips, badges)
  static const secondary = Color(0xFF3B674D);
  static const secondaryContainer = Color(0xFFBAEBCA);
  static const onSecondaryContainer = Color(0xFF3F6C51);
  static const secondaryFixed = Color(0xFFBDEECC);
  static const secondaryFixedDim = Color(0xFFA1D2B1);
  static const onSecondaryFixed = Color(0xFF002111);
  static const onSecondaryFixedVariant = Color(0xFF224F36);

  // Amarelo / dourado (destaques e CTAs especiais)
  static const tertiary = Color(0xFF7A5600);
  static const tertiaryContainer = Color(0xFF996D00);
  static const tertiaryFixed = Color(0xFFFFDEA8);
  static const tertiaryFixedDim = Color(0xFFFFBA20);
  static const onTertiaryFixed = Color(0xFF271900);

  // Superfícies
  static const surface = Color(0xFFF8F9FF);
  static const surfacePage = Color(0xFFF8F9FA);
  static const surfaceCard = Colors.white;
  static const surfaceContainerLow = Color(0xFFEFF4FF);
  static const surfaceContainer = Color(0xFFE6EEFF);
  static const surfaceContainerHigh = Color(0xFFDEE9FC);
  static const surfaceContainerHighest = Color(0xFFD9E3F6);
  static const inverseSurface = Color(0xFF27313F);

  // Texto e bordas
  static const onSurface = Color(0xFF121C2A);
  static const onSurfaceVariant = Color(0xFF3E4A3F);
  static const textSecondary = Color(0xFF6B7280);
  static const outline = Color(0xFF6E7A6E);
  static const outlineVariant = Color(0xFFBDCABC);
  static const borderSubtle = Color(0xFFE5E7EB);

  // Feedback
  static const statusAlert = Color(0xFFEF4444); // descontos, favoritos
  static const error = Color(0xFFBA1A1A);
  static const errorContainer = Color(0xFFFFDAD6); // fundo de erro/cancelado

  // Nomes antigos, mantidos para as telas que ainda não foram migradas.
  static const green = primary;
  static const greenLight = secondaryContainer;
  static const yellow = tertiaryFixedDim;
  static const background = surface;
  static const border = borderSubtle;
  static const textPrimary = onSurface;
}

/// Sombras discretas usadas nos cards (equivalentes ao shadow-sm/md do Tailwind).
abstract final class AppShadows {
  static const sm = [
    BoxShadow(color: Color(0x0D000000), blurRadius: 2, offset: Offset(0, 1)),
  ];
  static const md = [
    BoxShadow(
      color: Color(0x1A000000),
      blurRadius: 6,
      spreadRadius: -1,
      offset: Offset(0, 4),
    ),
  ];
}
