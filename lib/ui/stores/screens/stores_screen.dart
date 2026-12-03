import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/providers.dart';
import '../../../domain/models/listings.dart';
import '../../../routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/listing_actions.dart';
import '../../core/widgets/net_image.dart';
import '../../core/widgets/ui_kit.dart';
import '../../favorites/view_models/favorites_view_model.dart';
import '../../search/widgets/search_filters_sheet.dart';
import '../view_models/stores_view_model.dart';

/// Protótipo: "Lojas — FeiraOn".
class StoresScreen extends ConsumerWidget {
  const StoresScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(storesViewModelProvider);
    final viewModel = ref.read(storesViewModelProvider.notifier);
    final categories = ref.watch(storeFilterCategoriesProvider);
    final hubs = ref.watch(commercialHubsProvider);
    final stores = ref.watch(visibleStoresProvider);

    return Scaffold(
      appBar: const AppTopBar(title: 'Lojas'),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.margin,
              AppSpacing.sm,
              AppSpacing.margin,
              AppSpacing.xs,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Explore Lojas Locais', style: AppText.headlineMd),
                      Text(
                        'Os melhores estabelecimentos de Feira de Santana '
                        'perto de você',
                        style: AppText.bodySm.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Pill(
                  label: 'Ao vivo',
                  dot: true,
                  background: AppColors.secondaryContainer.withValues(
                    alpha: 0.6,
                  ),
                  foreground: AppColors.onSecondaryFixedVariant,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.margin,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: SearchBox(
                    hint: 'Buscar lojas, polos ou bairros...',
                    fillColor: AppColors.surfaceContainerLow,
                    onChanged: viewModel.search,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                // Filtra a busca ao lado (lojas e polos). A ordem da lista
                // fica só no botão "Relevância" de "Lojas em destaque".
                Badge(
                  isLabelVisible: !state.filters.isEmpty,
                  label: Text('${state.filters.activeCount}'),
                  backgroundColor: AppColors.flagRed,
                  child: CircleIconButton(
                    icon: Icons.tune,
                    color: AppColors.primary,
                    background: state.filters.isEmpty
                        ? AppColors.surfaceContainerLow
                        : AppColors.secondaryContainer,
                    size: 48,
                    tooltip: 'Filtrar lojas',
                    onPressed: () => _openFilters(context, ref, state),
                  ),
                ),
              ],
            ),
          ),
          HorizontalList(
            children: [
              FilterChipButton(
                label: 'Todas',
                selected: state.categoryId == null,
                onTap: () => viewModel.selectCategory(null),
              ),
              for (final category in categories)
                FilterChipButton(
                  label: category.name,
                  selected: state.categoryId == category.id,
                  onTap: () => viewModel.selectCategory(category.id),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: AppSpacing.horizontal,
            child: Row(
              children: [
                Container(
                  width: 6,
                  height: 16,
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Polos Comerciais',
                    style: AppText.headlineSm.copyWith(
                      color: AppColors.onPrimaryFixed,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          HorizontalList(
            spacing: 12,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.margin,
              4,
              AppSpacing.margin,
              8,
            ),
            children: [for (final hub in hubs) _HubCard(hub: hub)],
          ),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: AppSpacing.horizontal,
            child: Row(
              children: [
                Text(
                  'Lojas em destaque',
                  style: AppText.headlineSm.copyWith(
                    color: AppColors.onPrimaryFixed,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '(${stores.where((s) => s.store.isOpen).length} de '
                    '${stores.length} abertas agora)',
                    style: AppText.labelSm.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                PillButton(
                  label: state.sort.label,
                  icon: Icons.swap_vert,
                  expand: false,
                  height: 32,
                  radius: AppSpacing.radiusSm,
                  background: AppColors.surfaceCard,
                  foreground: AppColors.onSurfaceVariant,
                  style: AppText.labelSm,
                  onPressed: viewModel.cycleSort,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: AppSpacing.horizontal,
            child: stores.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Column(
                      children: [
                        Text(
                          'Nenhuma loja encontrada com esses filtros.',
                          textAlign: TextAlign.center,
                          style: AppText.bodyMd.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        if (!state.filters.isEmpty)
                          TextButton(
                            onPressed: viewModel.clearFilters,
                            child: const Text('Limpar filtros'),
                          ),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < stores.length; i++) ...[
                        if (i > 0) const SizedBox(height: 14),
                        StoreCard(store: stores[i]),
                      ],
                    ],
                  ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const Padding(
            padding: AppSpacing.horizontal,
            child: _MerchantBanner(),
          ),
        ],
      ),
    );
  }

  Future<void> _openFilters(
    BuildContext context,
    WidgetRef ref,
    StoresState state,
  ) async {
    final catalog = ref.read(catalogRepositoryProvider);
    final filters = await showStoreFiltersSheet(
      context,
      filters: state.filters,
      countStores: (draft) => filterStoreList(
        catalog,
        query: state.query,
        categoryId: state.categoryId,
        filters: draft,
      ).length,
    );
    if (filters == null) return; // fechou sem aplicar
    ref.read(storesViewModelProvider.notifier).applyFilters(filters);
  }
}

class _HubCard extends StatelessWidget {
  const _HubCard({required this.hub});

  final CommercialHub hub;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 256,
      child: AppCard(
        padding: EdgeInsets.zero,
        radius: AppSpacing.radiusLg,
        onTap: () => context.push(Routes.hub(hub.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 112,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  NetImage(url: hub.coverUrl),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Color(0xB3000000),
                          Color(0x33000000),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                  if (hub.badge != null)
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Pill(
                        label: hub.badge!,
                        icon: Icons.local_fire_department,
                        background: AppColors.tertiaryFixed,
                        foreground: AppColors.onTertiaryFixed,
                      ),
                    ),
                  Positioned(
                    left: 10,
                    bottom: 8,
                    child: Pill(
                      label: '${hub.storeCount} lojas no FeiraOn',
                      radius: 6,
                      background: Colors.white.withValues(alpha: 0.9),
                      foreground: AppColors.primaryContainer,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hub.shortName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.headlineSm.copyWith(fontSize: 16),
                  ),
                  const SizedBox(height: 2),
                  _IconText(
                    icon: Icons.pin_drop_outlined,
                    iconColor: AppColors.primaryContainer,
                    text: hub.area,
                    style: AppText.bodySm.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _IconText(
                    icon: appIcon(hub.segmentIcon),
                    iconColor: AppColors.primary,
                    text: hub.segment,
                    style: AppText.labelSm.copyWith(
                      color: AppColors.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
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

class _IconText extends StatelessWidget {
  const _IconText({
    required this.icon,
    required this.iconColor,
    required this.text,
    required this.style,
  });

  final IconData icon;
  final Color iconColor;
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 14, color: iconColor),
      const SizedBox(width: 4),
      Expanded(
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style,
        ),
      ),
    ],
  );
}

/// Card de loja da lista "Lojas em destaque".
class StoreCard extends ConsumerWidget {
  const StoreCard({required this.store, super.key});

  final StoreListing store;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite = ref.watch(
      favoritesViewModelProvider.select((f) => f.isStore(store.id)),
    );
    void open() => context.push(Routes.store(store.id));

    return AppCard(
      padding: EdgeInsets.zero,
      radius: AppSpacing.radiusLg,
      onTap: open,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 8, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 64,
                  height: 64,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        NetImage(
                          url: store.store.logoUrl,
                          icon: Icons.storefront,
                        ),
                        if (store.logoBadge != null)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: ColoredBox(
                              color: store.hubId == null
                                  ? AppColors.primaryContainer
                                  : AppColors.tertiaryContainer,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 1,
                                ),
                                child: Text(
                                  store.logoBadge!,
                                  textAlign: TextAlign.center,
                                  style: AppText.labelSm.copyWith(
                                    fontSize: 9,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              store.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.headlineSm.copyWith(fontSize: 16),
                            ),
                          ),
                          if (store.store.verified) ...[
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.verified,
                              size: 16,
                              color: AppColors.primaryContainer,
                            ),
                          ],
                        ],
                      ),
                      Text(
                        store.segment,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bodySm.copyWith(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          RatingLabel(
                            rating: store.rating,
                            count: store.reviewCount,
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 13,
                                color: AppColors.primaryContainer,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                store.locationLabel,
                                style: AppText.bodySm.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                FavoriteButton(
                  isFavorite: isFavorite,
                  background: Colors.transparent,
                  shadow: const [],
                  onPressed: () => toggleFavoriteStore(context, ref, store),
                ),
              ],
            ),
          ),
          Container(
            color: AppColors.surfaceContainerLow.withValues(alpha: 0.6),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Flexible(
                  child: Pill(
                    label: store.openLabel,
                    dot: true,
                    radius: 6,
                    background: AppColors.secondaryContainer,
                    foreground: AppColors.onSecondaryFixedVariant,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                  ),
                ),
                if (store.tag != null) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Pill(
                      label: store.tag!,
                      radius: 6,
                      background: store.tagHighlighted
                          ? AppColors.primaryContainer.withValues(alpha: 0.1)
                          : AppColors.surfaceCard,
                      foreground: store.tagHighlighted
                          ? AppColors.primaryContainer
                          : AppColors.onSurface,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                PillButton(
                  label: 'Visitar',
                  icon: Icons.arrow_forward,
                  expand: false,
                  height: 30,
                  style: AppText.labelSm,
                  onPressed: open,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MerchantBanner extends ConsumerWidget {
  const _MerchantBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Quem já tem loja vai direto para o painel do lojista.
    final user = ref.watch(currentUserProvider).value;
    final hasStore = user != null && user.isSeller && user.storeId != null;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.onPrimaryFixed, AppColors.primary],
        ),
        boxShadow: AppShadows.md,
      ),
      child: Stack(
        children: [
          Positioned(
            top: 8,
            right: 12,
            child: Icon(
              Icons.storefront,
              size: 90,
              color: Colors.white.withValues(alpha: 0.15),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Pill(
                  label: 'PARA COMERCIANTES',
                  icon: Icons.campaign_outlined,
                  background: Colors.white.withValues(alpha: 0.15),
                  foreground: AppColors.tertiaryFixed,
                ),
                const SizedBox(height: 12),
                Text(
                  hasStore
                      ? 'Sua loja está no FeiraOn'
                      : 'É lojista em Feira de Santana?',
                  style: AppText.headlineSm.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  hasStore
                      ? 'Gerencie produtos, pedidos e ofertas no painel do '
                            'lojista.'
                      : 'Cadastre sua loja no FeiraOn e venda para milhares de '
                            'clientes em toda a cidade sem complicação.',
                  style: AppText.bodyMd.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                PillButton(
                  label: hasStore ? 'Ir para minha loja' : 'Cadastrar minha loja',
                  icon: hasStore
                      ? Icons.dashboard_outlined
                      : Icons.add_business_outlined,
                  height: 48,
                  radius: AppSpacing.radiusMd,
                  background: AppColors.tertiaryFixed,
                  foreground: AppColors.onTertiaryFixed,
                  style: AppText.labelLg.copyWith(fontWeight: FontWeight.w700),
                  // Visitante: o router pede login antes (rota protegida) e
                  // volta para o cadastro depois de entrar.
                  onPressed: () => context.push(
                    hasStore ? Routes.seller : Routes.sellerSignup,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
