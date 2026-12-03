import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/providers.dart';
import '../../../domain/models/listings.dart';
import '../../../routing/routes.dart';
import '../../../utils/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/listing_actions.dart';
import '../../core/widgets/net_image.dart';
import '../../core/widgets/ui_kit.dart';
import '../view_models/favorites_view_model.dart';
import '../widgets/price_alert_sheet.dart';

/// Protótipo: "Favoritos — FeiraOn".
class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final screen = ref.watch(favoritesScreenViewModelProvider);
    final screenViewModel = ref.read(favoritesScreenViewModelProvider.notifier);
    final favorites = ref.watch(favoritesViewModelProvider);
    final products = ref.watch(favoriteProductsProvider);
    final stores = ref.watch(favoriteStoresProvider);
    final total = favorites.productIds.length + favorites.storeIds.length;

    return Scaffold(
      appBar: const AppTopBar(
        title: 'Favoritos',
        eyebrow: 'Feira de Santana - BA',
        showBack: true,
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.margin,
              AppSpacing.md,
              AppSpacing.margin,
              12,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: AppColors.secondaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.favorite,
                        color: AppColors.primary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Meus Favoritos', style: AppText.headlineMd),
                          Text(
                            total == 1
                                ? '1 item salvo no FeiraOn'
                                : '$total itens salvos no FeiraOn',
                            style: AppText.bodySm.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PillButton(
                      label: 'Gerenciar',
                      expand: false,
                      height: 32,
                      background: AppColors.surfaceContainerHigh,
                      foreground: AppColors.onSurfaceVariant,
                      shadow: const [],
                      onPressed: () => _confirmClear(context, ref, screen.tab),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _Tabs(
                  selected: screen.tab,
                  productCount: favorites.productIds.length,
                  storeCount: favorites.storeIds.length,
                  onSelect: screenViewModel.selectTab,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.margin,
              vertical: AppSpacing.sm,
            ),
            child: SearchBox(
              hint: 'Buscar entre seus itens salvos...',
              height: 44,
              fillColor: AppColors.surfaceCard,
              shadow: AppShadows.sm,
              onChanged: screenViewModel.search,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Padding(
            padding: AppSpacing.horizontal,
            child: screen.tab == 0
                ? _list(
                    products.map((p) => _ProductCard(listing: p)).toList(),
                    empty: 'Nenhum produto salvo ainda.',
                  )
                : _list(
                    stores.map((s) => _StoreCard(store: s)).toList(),
                    empty: 'Nenhuma loja salva ainda.',
                  ),
          ),
          const SizedBox(height: AppSpacing.md),
          const Padding(padding: AppSpacing.horizontal, child: _PrideCard()),
        ],
      ),
    );
  }

  Widget _list(List<Widget> cards, {required String empty}) {
    if (cards.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: [
            const Icon(
              Icons.favorite_border,
              size: 48,
              color: AppColors.outlineVariant,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              empty,
              style: AppText.bodyMd.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }
    return Column(
      children: [
        for (var i = 0; i < cards.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          cards[i],
        ],
      ],
    );
  }

  Future<void> _confirmClear(
    BuildContext context,
    WidgetRef ref,
    int tab,
  ) async {
    final what = tab == 0 ? 'produtos' : 'lojas';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Limpar $what favoritos?'),
        content: const Text('Você pode desfazer logo em seguida.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Limpar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final viewModel = ref.read(favoritesViewModelProvider.notifier);
    final previous = ref.read(favoritesViewModelProvider);
    if (tab == 0) {
      viewModel.clearProducts();
    } else {
      viewModel.clearStores();
    }
    showAppSnack(
      context,
      'Favoritos removidos',
      actionLabel: 'Desfazer',
      onAction: () => viewModel.restore(previous),
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({
    required this.selected,
    required this.productCount,
    required this.storeCount,
    required this.onSelect,
  });

  final int selected;
  final int productCount;
  final int storeCount;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final tabs = [
      (Icons.shopping_bag_outlined, 'Produtos ($productCount)'),
      (Icons.storefront_outlined, 'Lojas ($storeCount)'),
    ];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          for (var i = 0; i < tabs.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onSelect(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: i == selected
                        ? AppColors.primaryContainer
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: i == selected ? AppShadows.sm : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        tabs[i].$1,
                        size: 18,
                        color: i == selected
                            ? Colors.white
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        tabs[i].$2,
                        style: AppText.labelLg.copyWith(
                          color: i == selected
                              ? Colors.white
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ProductCard extends ConsumerWidget {
  const _ProductCard({required this.listing});

  final ProductListing listing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(catalogStoreProvider(listing.storeId));
    final note = listing.favoriteNote;

    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: () => context.push(Routes.product(listing.id)),
      child: Stack(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 96,
                height: 96,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    NetImage(
                      url: listing.thumbUrl,
                      radius: AppSpacing.radiusSm,
                    ),
                    if (listing.discountPercent != null)
                      Positioned(
                        top: 4,
                        left: 4,
                        child: DiscountBadge(
                          label: '-${listing.discountPercent}%',
                        ),
                      )
                    else if (listing.cardBadge != null)
                      Positioned(
                        left: 4,
                        bottom: 4,
                        child: Pill(
                          label: listing.cardBadge!,
                          background: Colors.white.withValues(alpha: 0.9),
                          foreground: AppColors.primary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: (store?.name ?? listing.product.storeName)
                                  .toUpperCase(),
                              style: AppText.labelSm.copyWith(
                                color: AppColors.primary,
                              ),
                            ),
                            if (store != null)
                              TextSpan(
                                text:
                                    '  • ${store.neighborhood.split(' • ').first}',
                                style: AppText.bodySm.copyWith(
                                  fontSize: 10,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        listing.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.headlineSm.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (listing.hasDiscount)
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: formatPrice(listing.oldPriceCents!),
                                style: AppText.bodySm.copyWith(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                              TextSpan(
                                text:
                                    '  Economize ${formatPrice(listing.savingsCents)}',
                                style: AppText.labelSm.copyWith(
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (note != null)
                        Pill(
                          label: note.label,
                          icon: appIcon(note.icon),
                          background: note.tone == NoteTone.primary
                              ? AppColors.secondaryContainer.withValues(
                                  alpha: 0.6,
                                )
                              : AppColors.surfaceContainer,
                          foreground: note.tone == NoteTone.primary
                              ? AppColors.primary
                              : AppColors.textSecondary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                        )
                      else if (listing.shortInfo != null)
                        Text(
                          listing.shortInfo!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.bodySm.copyWith(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      const SizedBox(height: 6),
                      // Alerta de preço do favorito (criar, mudar, remover).
                      PriceAlertChip(listing: listing, compact: true),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              formatPrice(listing.priceCents),
                              style: AppText.headlineSm.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          PillButton(
                            label: 'Pedir',
                            icon: Icons.add_shopping_cart,
                            expand: false,
                            height: 30,
                            background: AppColors.primary,
                            onPressed: () => addToCart(context, ref, listing),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            top: 0,
            right: 0,
            child: FavoriteButton(
              isFavorite: true,
              background: AppColors.surfaceContainerLow,
              shadow: const [],
              onPressed: () => toggleFavoriteProduct(context, ref, listing),
            ),
          ),
        ],
      ),
    );
  }
}

class _StoreCard extends ConsumerWidget {
  const _StoreCard({required this.store});

  final StoreListing store;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void open() => context.push(Routes.store(store.id));
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: open,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 96,
            child: Stack(
              fit: StackFit.expand,
              children: [
                NetImage(url: store.coverUrl ?? store.store.bannerUrl),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        AppColors.onSurface.withValues(alpha: 0.6),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap: () => toggleFavoriteStore(context, ref, store),
                    child: Pill(
                      label: 'Favoritada',
                      icon: Icons.favorite,
                      background: Colors.white.withValues(alpha: 0.9),
                      foreground: AppColors.onSurface,
                    ),
                  ),
                ),
                Positioned(
                  left: 12,
                  bottom: 8,
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceCard,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.surfaceCard,
                            width: 2,
                          ),
                          boxShadow: AppShadows.md,
                        ),
                        child: Icon(
                          appIcon(store.icon),
                          size: 20,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        store.name,
                        style: AppText.headlineSm.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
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
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        store.segment,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bodySm.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Pill(
                      label: store.reviewCount == 0
                          ? 'Nova'
                          : store.rating.toStringAsFixed(1),
                      icon: Icons.star_rounded,
                      background: AppColors.tertiaryFixed,
                      foreground: AppColors.onTertiaryFixed,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 2),
                    Flexible(
                      child: Text(
                        store.locationLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.labelMd.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Text(
                      '  •  ',
                      style: AppText.labelMd.copyWith(
                        color: AppColors.outlineVariant,
                      ),
                    ),
                    Icon(
                      Icons.circle,
                      size: 8,
                      color: store.store.isOpen
                          ? AppColors.primary
                          : AppColors.error,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      store.store.isOpen ? 'Aberto agora' : 'Fechado',
                      style: AppText.labelMd.copyWith(
                        color: store.store.isOpen
                            ? AppColors.primary
                            : AppColors.error,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 20, color: AppColors.surfaceContainer),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        store.favoritePerk ??
                            '${store.productCount} produtos cadastrados',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.labelSm.copyWith(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    PillButton(
                      label: 'Visitar loja',
                      icon: Icons.chevron_right,
                      expand: false,
                      height: 32,
                      onPressed: open,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PrideCard extends StatelessWidget {
  const _PrideCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(
          color: AppColors.secondaryContainer.withValues(alpha: 0.3),
        ),
        gradient: LinearGradient(
          colors: [
            AppColors.secondaryContainer.withValues(alpha: 0.4),
            AppColors.surfaceContainer,
            AppColors.surfaceCard,
          ],
        ),
        boxShadow: AppShadows.sm,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.verified_outlined,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Orgulho Princesa do Sertão',
                  style: AppText.labelMd.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Seus favoritos reúnem o melhor comércio de Feira de '
                  'Santana. Apoie quem é daqui!',
                  style: AppText.bodySm.copyWith(
                    color: AppColors.onSurfaceVariant,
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
