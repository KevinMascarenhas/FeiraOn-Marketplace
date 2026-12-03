import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'feira_stripes.dart';

/// Ajusta a largura do app no computador (web). No celular não muda nada.
///
/// - O app inteiro ([appWidth]) ocupa a tela toda, de ponta a ponta: as
///   grades ganham mais colunas e não sobram faixas vazias nas laterais.
/// - Telas de formulário e de leitura (login, carrinho, checkout, produto…)
///   usam [readingWidth] pelo router: o conteúdo fica numa coluna no centro,
///   mas o fundo e a barra superior (branca com as faixas da bandeira)
///   continuam de ponta a ponta, então a tela não fica com "buracos".
///
/// O frame do app fica em volta do Navigator (`MaterialApp.builder`), então
/// barras, diálogos, folhas e avisos também respeitam a largura.
class WideScreenFrame extends StatelessWidget {
  const WideScreenFrame({
    required this.child,
    this.maxWidth = appWidth,
    this.background = AppColors.surface,
    super.key,
  });

  /// Largura máxima do app no computador (sem limite: tela toda).
  static const appWidth = double.infinity;

  /// Largura máxima do conteúdo das telas de formulário e de leitura.
  static const readingWidth = 720.0;

  /// A partir desta largura o app usa o layout de computador (menu lateral
  /// no lugar da barra de abas).
  static const wideLayout = 840.0;

  static bool isWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= wideLayout;

  final double maxWidth;
  final Widget child;

  /// Fundo das laterais quando a tela é mais larga que [maxWidth]. Deve ser
  /// a mesma cor de fundo da tela (o `Scaffold`), para emendar sem costura.
  final Color background;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // Mesma árvore em qualquer largura: redimensionar a janela não recria
    // o Navigator.
    final width = media.size.width > maxWidth ? maxWidth : media.size.width;
    final hasSides = width < media.size.width;

    return ColoredBox(
      color: background,
      child: Stack(
        children: [
          // Continua a barra superior até as bordas da janela.
          if (hasSides)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: _TopBand(topPadding: media.padding.top),
            ),
          Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: width,
              height: double.infinity,
              // As telas que medem a tela passam a ver só a coluna.
              child: MediaQuery(
                data: media.copyWith(size: Size(width, media.size.height)),
                child: ClipRect(child: child),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Fundo branco com as faixas da bandeira, na altura da [AppTopBar].
class _TopBand extends StatelessWidget {
  const _TopBand({required this.topPadding});

  final double topPadding;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.flagWhite,
        boxShadow: [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 8,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.only(top: topPadding + 64),
        child: const FeiraStripes(),
      ),
    );
  }
}
