import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/providers.dart';
import '../../../domain/models/app_config.dart';
import '../../../domain/models/listings.dart';
import '../../../routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/net_image.dart';
import '../../core/widgets/ui_kit.dart';
import '../view_models/categories_view_model.dart';

/// Protótipo: "Categorias — FeiraOn".
class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(categoriesViewModelProvider);
    final categories = ref.watch(visibleCategoriesProvider);
    final total = ref.watch(categoriesCountProvider);
    final viewModel = ref.read(categoriesViewModelProvider.notifier);

    return Scaffold(
      appBar: const AppTopBar(
        title: 'Categorias',
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        children: [
          _Header(
            onSearch: viewModel.search,
            cover: ref.watch(homeConfigProvider).value?.categoriesCover ??
                const BannerContent(),
            storeCount: ref.watch(catalogRepositoryProvider).allStores().length,
          ),
          const SizedBox(height: AppSpacing.md),
          HorizontalList(
            children: [
              for (final filter in CategoryFilter.values)
                FilterChipButton(
                  label: filter == CategoryFilter.all
                      ? '${filter.label} ($total)'
                      : filter.label,
                  selected: state.filter == filter,
                  unselectedColor: AppColors.surfaceContainer,
                  onTap: () => viewModel.selectFilter(filter),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const SectionHeader(title: 'Departamentos'),
          const SizedBox(height: 12),
          Padding(
            padding: AppSpacing.horizontal,
            child: categories.isEmpty
                ? const _EmptySearch()
                : GridView.count(
                    crossAxisCount: 3,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.92,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      for (final category in categories)
                        _CategoryCard(category: category),
                    ],
                  ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (ref.watch(catalogRepositoryProvider).hubs().isNotEmpty)
            Padding(
              padding: AppSpacing.horizontal,
              child: _HubBanner(
                hub: ref.watch(catalogRepositoryProvider).hubs().first,
              ),
            ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.onSearch,
    required this.cover,
    required this.storeCount,
  });

  /// Imagem e selo do topo (`app_config/home.categoriesCover`).
  final BannerContent cover;
  final int storeCount;

  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context) {
    const bottom = Radius.circular(AppSpacing.radiusXl);
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(bottom: bottom),
        boxShadow: AppShadows.md,
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: bottom),
        child: Stack(
          children: [
            Positioned.fill(
              child: Opacity(
                opacity: 0.25,
                child: NetImage(url: cover.imageUrl),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.primary.withValues(alpha: 0.8),
                      AppColors.primary.withValues(alpha: 0.95),
                      AppColors.primary,
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.margin,
                AppSpacing.md,
                AppSpacing.margin,
                AppSpacing.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.storefront,
                        color: AppColors.tertiaryFixed,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          cover.badge ?? 'FEIRA DE SANTANA',
                          style: AppText.labelSm.copyWith(
                            color: AppColors.tertiaryFixed,
                          ),
                        ),
                      ),
                      if (storeCount > 0)
                        Pill(
                        label: storeCount == 1
                            ? '1 loja local'
                            : '$storeCount lojas locais',
                        background: AppColors.secondaryContainer.withValues(
                          alpha: 0.3,
                        ),
                        foreground: Colors.white,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Explore por Categorias',
                    style: AppText.headlineLg.copyWith(color: Colors.white),
                  ),
                  Text(
                    'Apoie os pequenos e médios comerciantes da Princesa do '
                    'Sertão',
                    style: AppText.bodySm.copyWith(
                      color: AppColors.surfaceContainerHighest.withValues(
                        alpha: 0.9,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SearchBox(
                    hint: 'Buscar categoria ou segmento...',
                    onChanged: onSearch,
                    fillColor: AppColors.surfaceCard,
                    shadow: AppShadows.sm,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.category});

  final CategorySummary category;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg) = switch (category.tone) {
      NoteTone.primary => (
        AppColors.secondaryContainer.withValues(alpha: 0.4),
        AppColors.primary,
      ),
      NoteTone.highlight => (
        AppColors.tertiaryFixed.withValues(alpha: 0.3),
        AppColors.onTertiaryFixed,
      ),
      _ => (AppColors.surfaceContainer, AppColors.onSurfaceVariant),
    };
    return AppCard(
      radius: AppSpacing.radiusLg,
      padding: const EdgeInsets.all(12),
      // A categoria mostra lojas e produtos; abre na aba "Lojas", que é o
      // que o card anuncia ("12 lojas").
      onTap: () =>
          context.push(Routes.searchCategory(category.id, stores: true)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            ),
            child: Icon(appIcon(category.icon), size: 28, color: fg),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            category.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.headlineSm.copyWith(fontSize: 15, height: 1.2),
          ),
          const SizedBox(height: 2),
          Text(
            category.storeCountLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.labelSm.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _EmptySearch extends StatelessWidget {
  const _EmptySearch();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: AppColors.surfaceContainer,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.manage_search,
              size: 32,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Text('Nenhuma categoria encontrada', style: AppText.headlineSm),
          const SizedBox(height: 4),
          Text(
            'Tente pesquisar por palavras como roupas, comida, eletrônicos ou '
            'serviços em Feira.',
            textAlign: TextAlign.center,
            style: AppText.bodySm.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _HubBanner extends StatelessWidget {
  const _HubBanner({required this.hub});

  final CommercialHub hub;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryContainer],
        ),
        boxShadow: AppShadows.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'POLO COMERCIAL',
                  style: AppText.labelSm.copyWith(
                    color: AppColors.tertiaryFixed,
                  ),
                ),
                Text(
                  hub.shortName,
                  style: AppText.headlineSm.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  hub.area.isEmpty ? hub.segment : hub.area,
                  style: AppText.bodySm.copyWith(
                    color: AppColors.surfaceContainerHighest.withValues(
                      alpha: 0.9,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          PillButton(
            label: 'Ver Polo',
            expand: false,
            height: 36,
            radius: AppSpacing.radiusMd,
            background: AppColors.tertiaryFixed,
            foreground: AppColors.onTertiaryFixed,
            style: AppText.labelMd.copyWith(fontWeight: FontWeight.w700),
            onPressed: () => context.push(Routes.hub(hub.id)),
          ),
        ],
      ),
    );
  }
}
