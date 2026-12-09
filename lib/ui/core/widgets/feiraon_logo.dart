import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Marca do FeiraOn: o logo da caixa d'água ([FeiraOnMark]) + "Feira"
/// (verde) "On" (vermelho) + slogan.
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

/// Símbolo do FeiraOn: a arte da caixa d'água de Feira de Santana
/// (`assets/branding/feiraon_logo.png`, a mesma do ícone do app), num
/// quadrado de [size] com os cantos arredondados.
class FeiraOnMark extends StatelessWidget {
  const FeiraOnMark({this.size = 32, super.key});

  static const asset = 'assets/branding/feiraon_logo.png';

  final double size;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.22),
      child: Image.asset(
        asset,
        width: size,
        height: size,
        fit: BoxFit.cover,
        // A arte tem 1024 px; decodifica só no tamanho exibido.
        cacheWidth: (size * dpr).ceil(),
        filterQuality: FilterQuality.medium,
        semanticLabel: 'FeiraOn',
      ),
    );
  }
}
