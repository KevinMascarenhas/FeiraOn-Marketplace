import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Marca do FeiraOn: selo verde com a sacola + "FeiraOn" + slogan.
class FeiraOnLogo extends StatelessWidget {
  const FeiraOnLogo({this.height = 32, this.showSlogan = true, super.key});

  /// Altura do selo; o texto acompanha.
  final double height;
  final bool showSlogan;

  static const _darkGreen = Color(0xFF0B3B24);
  static const _gold = Color(0xFFF5A623);

  @override
  Widget build(BuildContext context) {
    final nameSize = height * 0.56;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: height,
          height: height,
          decoration: BoxDecoration(
            color: _darkGreen,
            borderRadius: BorderRadius.circular(height * 0.25),
          ),
          child: Icon(
            Icons.local_mall,
            color: AppColors.tertiaryFixedDim,
            size: height * 0.62,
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
                    style: TextStyle(color: _darkGreen),
                  ),
                  TextSpan(
                    text: 'On',
                    style: TextStyle(color: _gold),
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
