import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Marca do FeiraOn nas cores da bandeira de Feira de Santana: o símbolo da
/// caixa d'água ([FeiraOnMark]) + "Feira" (verde) "On" (vermelho) + slogan.
class FeiraOnLogo extends StatelessWidget {
  const FeiraOnLogo({this.height = 32, this.showSlogan = true, super.key});

  /// Altura do símbolo; o texto acompanha.
  final double height;
  final bool showSlogan;

  @override
  Widget build(BuildContext context) {
    final nameSize = height * 0.56;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        FeiraOnMark(size: height),
        SizedBox(width: height * 0.16),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(
              const TextSpan(
                children: [
                  TextSpan(
                    text: 'Feira',
                    style: TextStyle(color: AppColors.primary),
                  ),
                  TextSpan(
                    text: 'On',
                    style: TextStyle(color: AppColors.flagRed),
                  ),
                ],
              ),
              style: AppText.headlineSm.copyWith(
                fontSize: nameSize,
                height: 1,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            if (showSlogan)
              Text(
                'O comércio local mais perto de você.',
                style: AppText.bodySm.copyWith(
                  fontSize: height * 0.16,
                  height: 1.2,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Símbolo do FeiraOn: a caixa d'água de Feira de Santana com o topo
/// listrado de verde e vermelho, como o toldo de uma barraca de feira.
///
/// Desenhado em código (sem asset) num quadrado de [size]. Com [color], sai
/// numa cor só (para usar sobre fundo verde ou vermelho). A versão em SVG
/// fica em `assets/branding/feiraon_mark.svg`.
class FeiraOnMark extends StatelessWidget {
  const FeiraOnMark({this.size = 32, this.color, super.key});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _FeiraOnMarkPainter(color)),
    );
  }
}

class _FeiraOnMarkPainter extends CustomPainter {
  const _FeiraOnMarkPainter(this.mono);

  final Color? mono;

  // O desenho usa as coordenadas do SVG (viewBox 0 0 120 120); este é o
  // quadrado que contém o símbolo, para ele ocupar todo o [size].
  static const _originX = 6.0;
  static const _originY = 6.5;
  static const _side = 108.0;

  @override
  void paint(Canvas canvas, Size size) {
    final mono = this.mono;
    final scale = size.shortestSide / _side;
    canvas
      ..save()
      ..translate(
        (size.width - _side * scale) / 2,
        (size.height - _side * scale) / 2,
      )
      ..scale(scale)
      ..translate(-_originX, -_originY);

    final green = Paint()..color = mono ?? AppColors.flagGreen;
    final red = Paint()
      ..color = mono != null ? mono.withValues(alpha: 0.55) : AppColors.flagRed;
    final dark = Paint()..color = mono ?? AppColors.primary;

    // Topo: 8 gomos alternando verde e vermelho, do aro (y 16) ao colar
    // (y 46). O 0.3 extra sobrepõe os vizinhos e evita frestas no
    // antisserrilhado.
    for (var i = 0; i < 8; i++) {
      final top = 8.0 + 13 * i;
      final bottom = 40.0 + 5 * i;
      final gomo = Path()
        ..moveTo(top, 16)
        ..lineTo(top + 13.3, 16)
        ..lineTo(bottom + 5.3, 46)
        ..lineTo(bottom, 46)
        ..close();
      canvas.drawPath(gomo, i.isEven ? green : red);
    }

    // Aro do topo e colar.
    canvas
      ..drawRRect(
        RRect.fromLTRBR(6, 10, 114, 17, const Radius.circular(3.5)),
        dark,
      )
      ..drawRRect(
        RRect.fromLTRBR(38, 44, 82, 49, const Radius.circular(2.5)),
        dark,
      );

    // Coluna com a fresta vertical (vazada).
    final coluna = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(const Rect.fromLTRB(48, 48, 72, 105))
      ..addRRect(
        RRect.fromLTRBR(58.5, 56, 61.5, 96, const Radius.circular(1.5)),
      );
    canvas
      ..drawPath(coluna, dark)
      // Base.
      ..drawRRect(
        RRect.fromLTRBR(36, 104, 84, 111, const Radius.circular(3.5)),
        dark,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_FeiraOnMarkPainter oldDelegate) =>
      oldDelegate.mono != mono;
}
