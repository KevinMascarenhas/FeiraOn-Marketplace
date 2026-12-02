import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// No computador (web), mantém o app numa coluna central de até
/// [maxWidth] px, em vez de esticar tudo de ponta a ponta.
///
/// O app inteiro usa [appWidth]; telas de formulário e de leitura (login,
/// carrinho, checkout, produto…) usam [readingWidth] pelo router.
///
/// Fica em volta do Navigator (`MaterialApp.builder`), então barras,
/// diálogos, folhas e avisos também respeitam a largura. No celular não
/// muda nada.
class WideScreenFrame extends StatelessWidget {
  const WideScreenFrame({
    required this.child,
    this.maxWidth = appWidth,
    super.key,
  });

  /// Largura máxima do app no computador.
  static const appWidth = 1200.0;

  /// Largura máxima das telas de formulário e de leitura.
  static const readingWidth = 720.0;

  /// A partir desta largura o app usa o layout de computador (menu lateral
  /// no lugar da barra de abas).
  static const wideLayout = 840.0;

  static bool isWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= wideLayout;

  final double maxWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // Mesma árvore em qualquer largura: redimensionar a janela não recria
    // o Navigator.
    final width = media.size.width > maxWidth ? maxWidth : media.size.width;

    return ColoredBox(
      color: AppColors.surfaceContainer,
      child: Align(
        alignment: Alignment.topCenter,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            boxShadow: [
              BoxShadow(color: Color(0x1F000000), blurRadius: 24),
            ],
          ),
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
      ),
    );
  }
}
