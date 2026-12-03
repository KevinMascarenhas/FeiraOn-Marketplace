import 'package:flutter/material.dart';

/// Imagem oficial da marca FeiraOn usada nas telas do aplicativo.
class FeiraOnLogo extends StatelessWidget {
  const FeiraOnLogo({this.height = 32, super.key});

  /// Largura e altura da imagem quadrada.
  final double height;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/branding/feiraon_icon_512.png',
    width: height,
    height: height,
    fit: BoxFit.contain,
    filterQuality: FilterQuality.high,
    semanticLabel: 'FeiraOn — Torre e Comércio Local',
  );
}
