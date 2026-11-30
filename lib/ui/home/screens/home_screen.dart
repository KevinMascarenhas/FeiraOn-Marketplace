import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/providers.dart';
import '../../../domain/models/app_config.dart';
import '../../../domain/models/listings.dart';
import '../../../routing/routes.dart';
import '../../../utils/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/view_models/user_location_view_model.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/listing_actions.dart';
import '../../core/widgets/net_image.dart';
import '../../core/widgets/ui_kit.dart';
import '../../favorites/view_models/favorites_view_model.dart';
import '../view_models/home_view_model.dart';

/// Protótipo: "Home — FeiraOn".
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(homeViewModelProvider);

    return Scaffold(
      appBar: const AppTopBar(title: 'Início'),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        children: [
          const _LocationAndSearch(),
          if (data.banner.imageUrl != null || data.banner.title != null)
            _HeroBanner(banner: data.banner, storeCount: data.storeCount),
          const SizedBox(height: AppSpacing.md),
          SectionHeader(
            title: 'Categorias',
            actionLabel: 'Ver todas',
            onAction: () => context.go(Routes.categories),
          ),
          const SizedBox(height: AppSpacing.sm),
          _CategoryShortcuts(categories: data.categories),
          const SizedBox(height: AppSpacing.md),
          if (data.deliveryStoreCount > 0) ...[
            _DeliveryStrip(
              storeCount: data.deliveryStoreCount,
              neighborhoods: data.deliveryNeighborhoods,
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          if (data.offers.isNotEmpty) ...[
            SectionHeader(
              title: 'Ofertas perto de você',
              icon: Icons.local_fire_department,
              iconColor: AppColors.statusAlert,
              actionLabel: 'Ver mais',
              onAction: () => context.push(Routes.search),
            ),
            const SizedBox(height: AppSpacing.sm),
            HorizontalList(
              spacing: AppSpacing.md,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.margin,
                4,
                AppSpacing.margin,
                8,
              ),
              children: [
                for (final offer in data.offers) OfferCard(listing: offer),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          SectionHeader(
            title: 'Lojas próximas',
            subtitle: 'Até 2 km de você',
            icon: Icons.storefront,
            actionLabel: 'Ver mais',
            onAction: () => context.go(Routes.stores),
          ),
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: AppSpacing.horizontal,
            child: Column(
              children: [
                for (var i = 0; i < data.stores.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.sm),
                  _NearbyStoreTile(store: data.stores[i], colorIndex: i),
                ],
                if (data.stores.isEmpty)
                  data.isLoading
                      ? const Padding(
                          padding: EdgeInsets.all(AppSpacing.lg),
                          child: CircularProgressIndicator(),
                        )
                      : data.hasLocation
                      ? const EmptyState(
                          icon: Icons.storefront_outlined,
                          title: 'Nenhuma loja a até 2 km de você',
                          message:
                              'Veja todas as lojas de Feira na aba Lojas.',
                        )
                      : const _AskLocationCard(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationAndSearch extends StatelessWidget {
  const _LocationAndSearch();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.margin,
        AppSpacing.xs,
        AppSpacing.margin,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.location_on, color: AppColors.primary, size: 20),
              const SizedBox(width: AppSpacing.xs),
              Text('Feira de Santana, Bahia', style: AppText.labelMd),
              const Icon(
                Icons.keyboard_arrow_down,
                size: 18,
                color: AppColors.onSurfaceVariant,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SearchBox(
            hint: 'O que você está procurando hoje?',
            onTap: () => context.push(Routes.search),
            trailing: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              ),
              child: const Icon(Icons.tune, size: 18, color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.banner, required this.storeCount});

  final BannerContent banner;
  final int storeCount;

  /// Texto do banner; sem texto no banco, conta as lojas cadastradas.
  String? get _subtitle =>
      banner.subtitle ??
      (storeCount == 0
          ? null
          : '$storeCount ${storeCount == 1 ? 'loja cadastrada' : 'lojas e produtores'} '
                'de Feira de Santana');

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.margin,
        vertical: AppSpacing.xs,
      ),
      child: Container(
        height: 176,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          boxShadow: AppShadows.md,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            NetImage(url: banner.imageUrl, radius: AppSpacing.radiusMd),
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                gradient: const LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Color(0xD9000000),
                    Color(0x73000000),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (banner.badge != null) ...[
                    Pill(
                      label: banner.badge!,
                      icon: Icons.storefront,
                      background: AppColors.tertiaryFixed,
                      foreground: AppColors.onTertiaryFixed,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 2,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                  ],
                  if (banner.title != null)
                    Text(
                      banner.title!,
                      style: AppText.headlineMd.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  if (_subtitle != null)
                    Text(
                      _subtitle!,
                      style: AppText.bodySm.copyWith(
                        color: AppColors.secondaryFixed,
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

/// Atalhos de categoria em linha (o último é "Mais").
class _CategoryShortcuts extends StatelessWidget {
  const _CategoryShortcuts({required this.categories});

  final List<CategorySummary> categories;

  @override
  Widget build(BuildContext context) {
    return HorizontalList(
      children: [
        for (final category in categories)
          _ShortcutTile(
            label: category.name,
            icon: appIcon(category.icon),
            onTap: () => context.push(Routes.searchCategory(category.id)),
          ),
        _ShortcutTile(
          label: 'Mais',
          icon: Icons.grid_view,
          onTap: () => context.go(Routes.categories),
        ),
      ],
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  const _ShortcutTile({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      child: SizedBox(
        width: 64,
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              // Todas as categorias em verde, na identidade da marca.
              decoration: BoxDecoration(
                color: AppColors.flagGreen,
                borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                boxShadow: AppShadows.sm,
              ),
              child: Icon(icon, size: 26, color: AppColors.onPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.labelMd.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sem a localização do usuário: convite para liberar o GPS.
class _AskLocationCard extends ConsumerWidget {
  const _AskLocationCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = ref.watch(userLocationViewModelProvider);
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        children: [
          const Icon(Icons.my_location, size: 32, color: AppColors.primary),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Veja as lojas a até 2 km de você',
            textAlign: TextAlign.center,
            style: AppText.labelLg,
          ),
          const SizedBox(height: 4),
          Text(
            location.error ??
                'Usamos sua localização só para calcular a distância até '
                    'as lojas.',
            textAlign: TextAlign.center,
            style: AppText.bodySm.copyWith(
              color: location.error == null
                  ? AppColors.textSecondary
                  : AppColors.error,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          PillButton(
            label: location.isLoading
                ? 'Buscando sua localização...'
                : 'Usar minha localização',
            icon: Icons.near_me_outlined,
            onPressed: location.isLoading
                ? null
                : () => ref
                      .read(userLocationViewModelProvider.notifier)
                      .request(),
          ),
        ],
      ),
    );
  }
}

/// Faixa "lojas que entregam", calculada a partir das lojas do banco.
class _DeliveryStrip extends StatelessWidget {
  const _DeliveryStrip({required this.storeCount, required this.neighborhoods});

  final int storeCount;
  final List<String> neighborhoods;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: AppSpacing.horizontal,
      child: AppCard(
        color: AppColors.secondaryFixed.withValues(alpha: 0.5),
        padding: const EdgeInsets.all(14),
        onTap: () => context.go(Routes.stores),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.local_shipping,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    storeCount == 1
                        ? '1 loja entrega em casa'
                        : '$storeCount lojas entregam em casa',
                    style: AppText.labelMd.copyWith(
                      color: AppColors.onSecondaryFixed,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    neighborhoods.isEmpty
                        ? 'Peça pelo app e receba em Feira de Santana'
                        : 'Lojas em ${neighborhoods.join(' e ')} e outros bairros',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.bodySm.copyWith(
                      color: AppColors.onSecondaryFixedVariant,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward, color: AppColors.primary),
          ],
        ),
      ),
    );
  }
}

/// Card de oferta (carrossel "Ofertas perto de você").
class OfferCard extends ConsumerWidget {
  const OfferCard({required this.listing, super.key});

  final ProductListing listing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite = ref.watch(
      favoritesViewModelProvider.select((f) => f.isProduct(listing.id)),
    );
    final store = ref.watch(catalogStoreProvider(listing.storeId));

    return SizedBox(
      width: 176,
      child: AppCard(
        padding: EdgeInsets.zero,
        shadow: AppShadows.md,
        onTap: () => context.push(Routes.product(listing.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 144,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  NetImage(url: listing.thumbUrl),
                  if (listing.discountPercent != null)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: DiscountBadge(
                        label: '-${listing.discountPercent}%',
                      ),
                    ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: FavoriteButton(
                      isFavorite: isFavorite,
                      onPressed: () =>
                          toggleFavoriteProduct(context, ref, listing),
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
                    listing.product.storeName.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.labelSm.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    listing.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.labelLg,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (listing.hasDiscount) ...[
                        Text(
                          formatPrice(listing.oldPriceCents!),
                          style: AppText.labelSm.copyWith(
                            color: AppColors.textSecondary,
                            decoration: TextDecoration.lineThrough,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Flexible(
                        child: Text(
                          formatPrice(listing.priceCents),
                          maxLines: 1,
                          style: AppText.headlineSm.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  // Com avaliações: nota e local na mesma linha. Sem
                  // avaliações, o aviso ocupa a largura e o local vem abaixo.
                  if (listing.reviewCount == 0) ...[
                    RatingLabel(
                      rating: listing.rating,
                      count: 0,
                      emptyLabel: RatingLabel.noProductReviews,
                      style: AppText.bodySm,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      store?.locationLabel ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.bodySm.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ] else
                    Row(
                      children: [
                        RatingLabel(
                          rating: listing.rating,
                          count: listing.reviewCount,
                          style: AppText.bodySm.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            store?.locationLabel ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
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
      ),
    );
  }
}

class _NearbyStoreTile extends StatelessWidget {
  const _NearbyStoreTile({required this.store, required this.colorIndex});

  final StoreListing store;
  final int colorIndex;

  static const _palette = [
    (AppColors.secondaryContainer, AppColors.primary),
    (AppColors.tertiaryFixed, AppColors.onTertiaryFixed),
    (AppColors.surfaceContainerHigh, AppColors.primaryContainer),
  ];

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = _palette[colorIndex % _palette.length];
    void open() => context.push(Routes.store(store.id));

    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: open,
      child: Row(
        children: [
          InitialsAvatar(
            initials: store.initials,
            background: bg,
            foreground: fg,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  store.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.labelLg,
                ),
                Text(
                  store.segment,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.bodySm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    RatingLabel(
                      rating: store.rating,
                      count: store.reviewCount,
                      countSuffix: ' avaliações',
                      starColor: AppColors.tertiary,
                      style: AppText.labelSm.copyWith(
                        color: AppColors.tertiary,
                      ),
                    ),
                    Text(
                      '  •  ',
                      style: AppText.labelSm.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Flexible(
                      child: Text(
                        store.locationLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.labelSm.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          PillButton(
            label: 'Visitar',
            onPressed: open,
            expand: false,
            height: 32,
            background: AppColors.surfacePage,
            foreground: AppColors.primary,
            shadow: const [],
          ),
        ],
      ),
    );
  }
}
