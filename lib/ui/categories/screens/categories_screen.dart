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
    final categories = ref.watch(visibleCategoriesProvider);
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
          ),
          const SizedBox(height: AppSpacing.md),
          const SectionHeader(title: 'Departamentos'),
          const SizedBox(height: 12),
          Padding(
            padding: AppSpacing.horizontal,
            child: categories.isEmpty
                ? const _EmptySearch()
                // Largura máxima por card: 3 colunas no celular e mais
                // colunas em telas largas (web), sem cards gigantes.
                : GridView(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 140,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.92,
                        ),
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      for (final category in categories)
                        _CategoryCard(category: category),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onSearch, required this.cover});

  /// Imagem de fundo do topo (`app_config/home.categoriesCover`).
  final BannerContent cover;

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
            // Ícone sempre em verde, igual aos atalhos da Home.
            decoration: BoxDecoration(
              color: AppColors.flagGreen,
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            ),
            child: Icon(
              appIcon(category.icon),
              size: 28,
              color: AppColors.onPrimary,
            ),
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
