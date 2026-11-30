import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/review.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/ui_kit.dart';
import '../view_models/reviews_view_model.dart';
import '../widgets/review_section.dart';
import '../widgets/review_widgets.dart';

/// Todas as avaliações de um produto ou loja
/// (rota `/avaliacoes/:tipo/:id`, ex.: `/avaliacoes/loja/king-modas`).
class ReviewsScreen extends ConsumerWidget {
  const ReviewsScreen({required this.target, required this.targetId, super.key});

  /// `null` = tipo inválido na rota.
  final ReviewTarget? target;
  final String targetId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const appBar = AppTopBar(title: 'Avaliações', showBack: true);
    final target = this.target;
    if (target == null) return const _NotFound(appBar: appBar);

    final subject = (target: target, id: targetId);
    final data = ref.watch(reviewsDataProvider(subject));
    final loading = ref.watch(catalogLoadingProvider);
    if (data.subjectName == null) {
      return loading
          ? const Scaffold(
              appBar: appBar,
              body: Center(child: CircularProgressIndicator()),
            )
          : const _NotFound(appBar: appBar);
    }

    final filter = ref.watch(reviewsFilterViewModelProvider(subject));
    final viewModel = ref.read(
      reviewsFilterViewModelProvider(subject).notifier,
    );
    final reviews = ref.watch(visibleReviewsProvider(subject));
    final uid = ref.watch(authStateProvider.select((s) => s.value?.uid));

    return Scaffold(
      appBar: appBar,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.margin,
          AppSpacing.sm,
          AppSpacing.margin,
          AppSpacing.xl,
        ),
        children: [
          Text(
            target == ReviewTarget.store ? 'LOJA' : 'PRODUTO',
            style: AppText.labelSm.copyWith(color: AppColors.textSecondary),
          ),
          Text(data.subjectName!, style: AppText.headlineMd),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            radius: AppSpacing.radiusLg,
            child: RatingSummaryView(
              average: data.average,
              count: data.count,
              summary: data.summary,
              selectedStars: filter.stars,
              onSelectStars: viewModel.selectStars,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Período', style: AppText.labelMd),
          const SizedBox(height: AppSpacing.xs),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final period in ReviewPeriod.values) ...[
                  if (period != ReviewPeriod.all)
                    const SizedBox(width: AppSpacing.sm),
                  FilterChipButton(
                    label: period.label,
                    icon: period == ReviewPeriod.all
                        ? Icons.all_inclusive
                        : Icons.calendar_today_outlined,
                    selected: filter.period == period,
                    onTap: () => viewModel.setPeriod(period),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('Nota', style: AppText.labelMd),
          const SizedBox(height: AppSpacing.xs),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChipButton(
                  label: 'Todas',
                  selected: filter.stars == null && !filter.withComment,
                  onTap: viewModel.showAll,
                ),
                for (var stars = 5; stars >= 1; stars--) ...[
                  const SizedBox(width: AppSpacing.sm),
                  FilterChipButton(
                    label: '$stars',
                    icon: Icons.star_rounded,
                    count: data.summary.countFor(stars),
                    selected: filter.stars == stars,
                    onTap: () => viewModel.selectStars(stars),
                  ),
                ],
                const SizedBox(width: AppSpacing.sm),
                FilterChipButton(
                  label: 'Com comentário',
                  icon: Icons.chat_bubble_outline,
                  selected: filter.withComment,
                  onTap: viewModel.toggleWithComment,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  switch (reviews.length) {
                    0 => 'Nenhuma avaliação',
                    1 => '1 avaliação',
                    _ => '${reviews.length} avaliações',
                  },
                  style: AppText.labelLg,
                ),
              ),
              PopupMenuButton<ReviewSort>(
                initialValue: filter.sort,
                onSelected: viewModel.setSort,
                itemBuilder: (context) => [
                  for (final sort in ReviewSort.values)
                    PopupMenuItem(value: sort, child: Text(sort.label)),
                ],
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.swap_vert,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        filter.sort.label,
                        style: AppText.labelMd.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (data.isLoading)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (reviews.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Text(
                data.reviews.isEmpty
                    ? 'Ainda não há avaliações por aqui.'
                    : 'Nenhuma avaliação com esse filtro.',
                textAlign: TextAlign.center,
                style: AppText.bodyMd.copyWith(color: AppColors.textSecondary),
              ),
            )
          else
            for (var i = 0; i < reviews.length; i++) ...[
              if (i > 0) const SizedBox(height: AppSpacing.sm),
              ReviewTile(
                review: reviews[i],
                isMine: uid != null && reviews[i].customerId == uid,
              ),
            ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.margin,
            AppSpacing.sm,
            AppSpacing.margin,
            AppSpacing.sm,
          ),
          child: ReviewCallToAction(data: data),
        ),
      ),
    );
  }
}

class _NotFound extends StatelessWidget {
  const _NotFound({required this.appBar});

  final AppTopBar appBar;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: appBar,
    body: const EmptyState(
      icon: Icons.rate_review_outlined,
      title: 'Avaliações não encontradas',
      message: 'O produto ou a loja pode ter saído do FeiraOn.',
    ),
  );
}
