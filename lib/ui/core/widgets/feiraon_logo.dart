import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Marca do FeiraOn nas cores da bandeira de Feira de Santana: selo verde
/// com a sacola branca e filete vermelho + "Feira" (verde) "On" (vermelho)
/// + slogan.
class FeiraOnLogo extends StatelessWidget {
  const FeiraOnLogo({this.height = 32, this.showSlogan = true, super.key});

  /// Altura do selo; o texto acompanha.
  final double height;
  final bool showSlogan;

  @override
  Widget build(BuildContext context) {
    final nameSize = height * 0.56;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: height,
          height: height,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.flagGreen,
            borderRadius: BorderRadius.circular(height * 0.25),
          ),
          child: Stack(
            children: [
              Center(
                child: Icon(
                  Icons.local_mall,
                  color: AppColors.flagWhite,
                  size: height * 0.58,
                ),
              ),
              // Filete vermelho na base do selo, como na bandeira.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: height * 0.14,
                child: const ColoredBox(color: AppColors.flagRed),
              ),
            ],
          ),
        ),
        SizedBox(width: height * 0.2),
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
