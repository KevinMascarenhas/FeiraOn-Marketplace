import 'package:flutter/widgets.dart';

/// Escala de espaçamento (múltiplos de 4) e raios de borda do design system.
abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;

  /// Margem lateral padrão das telas.
  static const margin = 16.0;

  static const radiusSm = 8.0;
  static const radiusMd = 12.0;
  static const radiusLg = 16.0;
  static const radiusXl = 24.0;

  /// Largura máxima de um card nas grades de produtos: 2 colunas no
  /// celular e mais colunas conforme a tela cresce (computador).
  static const gridTileMaxWidth = 220.0;

  static const screenPadding = EdgeInsets.all(md);
  static const horizontal = EdgeInsets.symmetric(horizontal: margin);
}
