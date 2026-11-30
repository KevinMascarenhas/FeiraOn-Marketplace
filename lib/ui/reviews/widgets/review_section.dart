import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/providers.dart';
import '../../../domain/models/review.dart';
import '../../../routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/ui_kit.dart';
import '../view_models/reviews_view_model.dart';
import 'review_widgets.dart';
import 'write_review_sheet.dart';

/// Bloco "Avaliações" das páginas de produto e de loja: resumo das notas,
/// as avaliações mais recentes e os botões "Ver todas" e "Avaliar".
class ReviewSection extends ConsumerWidget {
  const ReviewSection({
    required this.subject,
    this.title = 'Avaliações',
    this.preview = 3,
    super.key,
  });

  final ReviewSubject subject;
  final String title;

  /// Quantas avaliações mostrar antes do "Ver todas".
  final int preview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(reviewsDataProvider(subject));
    final uid = ref.watch(authStateProvider.select((s) => s.value?.uid));
    final latest = data.reviews.take(preview).toList();
    final isStore = subject.target == ReviewTarget.store;

    return AppCard(
      radius: AppSpacing.radiusLg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Toque no título ou na nota abre todas as avaliações.
          InkWell(
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            onTap: data.reviews.isEmpty
                ? null
                : () => context.push(
                    Routes.reviews(subject.target.slug, subject.id),
                  ),
            child: Row(
              children: [
                Expanded(child: Text(title, style: AppText.headlineSm)),
                if (data.count > 0)
                  RatingLabel(rating: data.average, count: data.count),
                if (data.reviews.isNotEmpty)
                  const Icon(
                    Icons.chevron_right,
                    color: AppColors.textSecondary,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (data.isLoading)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (data.isEmpty)
            _EmptyReviews(isStore: isStore)
          else ...[
            RatingSummaryView(
              average: data.average,
              count: data.count,
              summary: data.summary,
            ),
            const Divider(height: 24, color: AppColors.borderSubtle),
            for (var i = 0; i < latest.length; i++) ...[
              if (i > 0) const SizedBox(height: AppSpacing.sm),
              ReviewTile(
                review: latest[i],
                isMine: uid != null && latest[i].customerId == uid,
              ),
            ],
          ],
          const SizedBox(height: 12),
          // Sempre que houver avaliação: a tela completa tem todas, com
          // filtros de período e nota.
          if (data.reviews.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: PillButton(
                label: 'Ver todas as avaliações',
                height: 40,
                radius: AppSpacing.radiusMd,
                background: AppColors.surfaceContainer,
                foreground: AppColors.primary,
                shadow: const [],
                onPressed: () => context.push(
                  Routes.reviews(subject.target.slug, subject.id),
                ),
              ),
            ),
          ReviewCallToAction(data: data),
        ],
      ),
    );
  }
}

/// Botão "Avaliar" (quem tem pedido entregue ainda sem avaliação) ou o
/// aviso de quem pode avaliar.
class ReviewCallToAction extends StatelessWidget {
  const ReviewCallToAction({required this.data, super.key});

  final ReviewsData data;

  @override
  Widget build(BuildContext context) {
    final isStore = data.subject.target == ReviewTarget.store;
    if (data.canReview) {
      return PillButton(
        label: isStore ? 'Avaliar a loja' : 'Avaliar este produto',
        icon: Icons.rate_review_outlined,
        height: 44,
        radius: AppSpacing.radiusMd,
        onPressed: () => showWriteReviewSheet(
          context,
          subject: data.subject,
          subjectName: data.subjectName ?? '',
        ),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.info_outline, size: 16, color: AppColors.outline),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            data.isLoggedIn
                ? 'Você pode avaliar depois de receber um pedido '
                      '${isStore ? 'desta loja' : 'com este produto'}.'
                : 'Quem compra pelo FeiraOn pode avaliar depois da entrega.',
            style: AppText.bodySm.copyWith(color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}

class _EmptyReviews extends StatelessWidget {
  const _EmptyReviews({required this.isStore});

  final bool isStore;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.star_outline_rounded,
            size: 36,
            color: AppColors.tertiaryFixedDim,
          ),
          const SizedBox(height: 6),
          Text(
            isStore
                ? 'Ainda sem avaliações'
                : 'Esse produto ainda não possui avaliações',
            textAlign: TextAlign.center,
            style: AppText.labelLg,
          ),
          const SizedBox(height: 2),
          Text(
            isStore
                ? 'Comprou nesta loja? Depois da entrega, conte como foi.'
                : 'Comprou este produto? Seja o primeiro a avaliar.',
            textAlign: TextAlign.center,
            style: AppText.bodySm.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
