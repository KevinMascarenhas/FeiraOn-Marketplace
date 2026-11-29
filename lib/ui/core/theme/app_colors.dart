import 'package:flutter/material.dart';

/// Tokens de cor do FeiraOn, a partir do protótipo no Stitch
/// (design system "Local Marketplace Modern"), com a paleta puxada para as
/// cores de Feira de Santana: fundos levemente esverdeados no lugar do branco
/// azulado e vermelho nos destaques.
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

  // Dourado (estrelas, nota e detalhes do logo)
  static const tertiary = Color(0xFF7A5600);
  static const tertiaryContainer = Color(0xFF996D00);
  static const tertiaryFixedDim = Color(0xFFFFBA20);

  // Vermelho de destaque (selos, banners e chamadas especiais)
  static const tertiaryFixed = Color(0xFFFFDADF);
  static const onTertiaryFixed = Color(0xFF7A0E22);

  // Superfícies (tons de verde-claro; os cards continuam brancos)
  static const surface = Color(0xFFEDF6EF);
  static const surfacePage = Color(0xFFE8F2EA);
  static const surfaceCard = Colors.white;
  static const surfaceContainerLow = Color(0xFFE2F0E5);
  static const surfaceContainer = Color(0xFFD6EADB);
  static const surfaceContainerHigh = Color(0xFFCBE3D1);
  static const surfaceContainerHighest = Color(0xFFBFDCC6);
  static const inverseSurface = Color(0xFF12391F);

  // Texto e bordas
  static const onSurface = Color(0xFF13241A);
  static const onSurfaceVariant = Color(0xFF3E4A3F);
  static const textSecondary = Color(0xFF6B7280);
  static const outline = Color(0xFF6E7A6E);
  static const outlineVariant = Color(0xFFBDCABC);
  static const borderSubtle = Color(0xFFD2E4D6);

  // Bandeira de Feira de Santana: faixas da barra superior e logo
  static const flagGreen = Color(0xFF009C4E);
  static const flagRed = Color(0xFFD62B35);
  static const flagWhite = Colors.white;

  // Feedback
  static const statusAlert = Color(0xFFD7263D); // descontos, favoritos
  static const error = Color(0xFFB3152A);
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
