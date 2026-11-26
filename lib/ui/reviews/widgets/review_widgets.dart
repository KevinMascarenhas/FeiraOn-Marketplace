import 'package:flutter/material.dart';

import '../../../domain/models/review.dart';
import '../../../utils/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';

/// Estrelas cheias, meias e vazias para uma nota (ex.: 4.5).
class StarRow extends StatelessWidget {
  const StarRow({
    required this.rating,
    this.size = 16,
    this.color = AppColors.tertiaryFixedDim,
    super.key,
  });

  final double rating;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final full = rating.floor();
    final half = rating - full >= 0.5;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 5; i++)
          Icon(
            i < full
                ? Icons.star_rounded
                : (i == full && half
                      ? Icons.star_half_rounded
                      : Icons.star_outline_rounded),
            size: size,
            color: color,
          ),
      ],
    );
  }
}

/// Escolha da nota tocando nas estrelas.
class StarRatingInput extends StatelessWidget {
  const StarRatingInput({
    required this.value,
    required this.onChanged,
    this.size = 40,
    super.key,
  });

  /// 0 = nenhuma escolhida.
  final int value;
  final ValueChanged<int> onChanged;
  final double size;

  static const labels = ['Péssimo', 'Ruim', 'Regular', 'Bom', 'Excelente'];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var stars = 1; stars <= 5; stars++)
              Semantics(
                button: true,
                selected: stars <= value,
                label: '$stars ${stars == 1 ? 'estrela' : 'estrelas'}',
                child: InkResponse(
                  radius: size * 0.6,
                  onTap: () => onChanged(stars),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Icon(
                      stars <= value
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      size: size,
                      color: stars <= value
                          ? AppColors.tertiaryFixedDim
                          : AppColors.outlineVariant,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value == 0 ? 'Toque nas estrelas para dar sua nota' : labels[value - 1],
          style: AppText.labelMd.copyWith(
            color: value == 0 ? AppColors.textSecondary : AppColors.tertiary,
          ),
        ),
      ],
    );
  }
}

/// Nota média grande + barras com quantas avaliações tem cada nota.
class RatingSummaryView extends StatelessWidget {
  const RatingSummaryView({
    required this.average,
    required this.count,
    required this.summary,
    this.selectedStars,
    this.onSelectStars,
    super.key,
  });

  /// Média e total de todas as avaliações.
  final double average;
  final int count;

  /// Distribuição por estrelas (avaliações carregadas).
  final ReviewSummary summary;

  /// Barra destacada (filtro da tela de avaliações).
  final int? selectedStars;

  /// Torna as barras tocáveis (filtra por nota).
  final ValueChanged<int>? onSelectStars;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 96,
          child: Column(
            children: [
              Text(
                count == 0
                    ? '–'
                    : average.toStringAsFixed(1).replaceAll('.', ','),
                style: AppText.displayLg,
              ),
              StarRow(rating: average),
              const SizedBox(height: 2),
              Text(
                switch (count) {
                  0 => 'Sem avaliações',
                  1 => '1 avaliação',
                  _ => '$count avaliações',
                },
                textAlign: TextAlign.center,
                style: AppText.bodySm.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(width: 1, height: 88, color: AppColors.borderSubtle),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            children: [
              for (var stars = 5; stars >= 1; stars--)
                _DistributionBar(
                  stars: stars,
                  count: summary.countFor(stars),
                  share: summary.shareOf(stars),
                  selected: selectedStars == stars,
                  dimmed: selectedStars != null && selectedStars != stars,
                  onTap: onSelectStars == null
                      ? null
                      : () => onSelectStars!(stars),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DistributionBar extends StatelessWidget {
  const _DistributionBar({
    required this.stars,
    required this.count,
    required this.share,
    required this.selected,
    required this.dimmed,
    this.onTap,
  });

  final int stars;
  final int count;
  final double share;
  final bool selected;
  final bool dimmed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
      child: Row(
        children: [
          SizedBox(
            width: 12,
            child: Text(
              '$stars',
              style: AppText.labelSm.copyWith(
                color: selected ? AppColors.primary : AppColors.textSecondary,
              ),
            ),
          ),
          const Icon(
            Icons.star_rounded,
            size: 12,
            color: AppColors.tertiaryFixedDim,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: share,
                minHeight: 8,
                color: dimmed ? AppColors.outlineVariant : AppColors.primary,
                backgroundColor: AppColors.surfaceContainer,
              ),
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 24,
            child: Text(
              '$count',
              textAlign: TextAlign.end,
              style: AppText.bodySm.copyWith(color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return row;
    return Material(
      color: selected
          ? AppColors.secondaryContainer.withValues(alpha: 0.4)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        onTap: onTap,
        child: row,
      ),
    );
  }
}

/// Uma avaliação: autor, nota, data e comentário.
///
/// Toda avaliação vem de um pedido entregue, então todas são de compra
/// verificada.
class ReviewTile extends StatelessWidget {
  const ReviewTile({required this.review, this.isMine = false, super.key});

  final Review review;

  /// Avaliação do usuário atual (mostra "(você)").
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isMine
            ? AppColors.secondaryContainer.withValues(alpha: 0.25)
            : AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.secondaryContainer,
                child: Text(
                  review.authorInitials,
                  style: AppText.labelSm.copyWith(color: AppColors.primary),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isMine
                          ? '${review.customerName} (você)'
                          : review.customerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.labelMd,
                    ),
                    Row(
                      children: [
                        StarRow(rating: review.rating.toDouble(), size: 14),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            formatRelativeDate(review.createdAt),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.bodySm.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.verified, size: 14, color: AppColors.primary),
              const SizedBox(width: 4),
              Text(
                'Compra verificada pelo FeiraOn',
                style: AppText.labelSm.copyWith(color: AppColors.primary),
              ),
            ],
          ),
          if (review.hasComment) ...[
            const SizedBox(height: 6),
            Text(
              review.comment,
              style: AppText.bodyMd.copyWith(color: AppColors.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }
}
