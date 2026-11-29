import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Faixas vermelha e verde da bandeira de Feira de Santana, separadas por um
/// filete branco. Usadas na base da barra superior.
class FeiraStripes extends StatelessWidget {
  const FeiraStripes({super.key});

  static const stripe = 4.0;
  static const gap = 2.0;

  /// Altura total (duas faixas + filete).
  static const height = stripe * 2 + gap;

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ColoredBox(
          color: AppColors.flagRed,
          child: SizedBox(height: stripe),
        ),
        ColoredBox(
          color: AppColors.flagWhite,
          child: SizedBox(height: gap),
        ),
        ColoredBox(
          color: AppColors.flagGreen,
          child: SizedBox(height: stripe),
        ),
      ],
    );
  }
}
