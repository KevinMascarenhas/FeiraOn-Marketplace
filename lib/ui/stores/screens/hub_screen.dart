import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/listings.dart';
import '../../../routing/routes.dart';
import '../../../utils/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/external_links.dart';
import '../../core/widgets/listing_actions.dart';
import '../../core/widgets/net_image.dart';
import '../../core/widgets/ui_kit.dart';
import '../../favorites/view_models/favorites_view_model.dart';
import '../view_models/hub_view_model.dart';

/// Protótipo: "Detalhes do Polo — FeiraOn" (rota `/polo/:id`).
class HubScreen extends ConsumerWidget {
  const HubScreen({required this.hubId, super.key});

  final String hubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(hubDetailProvider(hubId));
    const appBar = AppTopBar(
      title: 'Polos Comerciais',
      showBack: true,
    );

    if (detail == null) {
      return const Scaffold(
        appBar: appBar,
        body: EmptyState(
          icon: Icons.storefront_outlined,
          title: 'Polo não encontrado',
        ),
      );
    }

    final hub = detail.hub;
    final isFavorite = ref.watch(
      favoritesViewModelProvider.select((f) => f.isHub(hub.id)),
    );
    final categoryId = ref.watch(hubCategoryViewModelProvider);
    final filter = ref.read(hubCategoryViewModelProvider.notifier);

    return Scaffold(
      appBar: appBar,
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.margin,
              AppSpacing.xs,
              AppSpacing.margin,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: const BoxDecoration(
                    color: AppColors.secondaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.storefront,
                    size: 18,
                    color: AppColors.onSecondaryContainer,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    hub.badge ?? hub.segment,
                    style: AppText.labelMd.copyWith(color: AppColors.secondary),
                  ),
                ),
                CircleIconButton(
                  icon: Icons.share_outlined,
                  size: 36,
                  tooltip: 'Compartilhar polo',
                  onPressed: () => _share(context, hub),
                ),
                const SizedBox(width: AppSpacing.xs),
                FavoriteButton(
                  isFavorite: isFavorite,
                  size: 36,
                  inactiveColor: AppColors.statusAlert,
                  background: AppColors.surfaceContainer,
                  shadow: const [],
                  onPressed: () {
                    final added = ref
                        .read(favoritesViewModelProvider.notifier)
                        .toggleHub(hub.id);
                    showAppSnack(
                      context,
                      added ? 'Polo salvo nos favoritos' : 'Polo removido',
                    );
                  },
                ),
              ],
            ),
          ),
          _Hero(hub: hub),
          const SizedBox(height: AppSpacing.md),
          _InfoCard(
            hub: hub,
            openCount: detail.allStores.where((s) => s.store.isOpen).length,
          ),
          // Departamentos = categorias que as lojas do polo vendem de
          // verdade; o chip filtra a lista de lojas abaixo.
          if (detail.categories.length > 1) ...[
            const SizedBox(height: AppSpacing.lg),
            SectionHeader(
              title: 'Departamentos',
              trailing: Text(
                '${detail.categories.length} '
                '${detail.categories.length == 1 ? 'seção' : 'seções'}',
                style: AppText.labelSm.copyWith(color: AppColors.textSecondary),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            HorizontalList(
              spacing: AppSpacing.xs,
              children: [
                FilterChipButton(
                  label: 'Todas (${detail.allStores.length})',
                  icon: Icons.grid_view,
                  selected: categoryId == null,
                  onTap: () => filter.select(null),
                ),
                for (final category in detail.categories)
                  FilterChipButton(
                    label: '${category.name} (${category.storeCount})',
                    icon: appIcon(category.icon),
                    selected: categoryId == category.id,
                    onTap: () => filter.select(category.id),
                  ),
              ],
            ),
          ],
          if (detail.offers.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Padding(
              padding: AppSpacing.horizontal,
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      color: AppColors.tertiaryFixedDim,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Ofertas do ${hub.shortName}',
                      style: AppText.headlineSm,
                    ),
                  ),
                  Text(
                    'Preço do box',
                    style: AppText.labelSm.copyWith(color: AppColors.primary),
                  ),
                ],
              ),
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
                for (final offer in detail.offers)
                  _BoxOfferCard(listing: offer),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          SectionHeader(
            title: 'Boxes e Lojas do ${hub.shortName}',
            subtitle: 'Compre direto de quem vende no circuito',
          ),
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: AppSpacing.horizontal,
            child: detail.stores.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      detail.allStores.isEmpty
                          ? 'Nenhuma loja deste polo está no FeiraOn ainda.'
                          : 'Nenhuma loja do polo nesta categoria.',
                      textAlign: TextAlign.center,
                      style: AppText.bodyMd.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < detail.stores.length; i++) ...[
                        if (i > 0) const SizedBox(height: AppSpacing.sm),
                        _BoxStoreCard(store: detail.stores[i]),
                      ],
                    ],
                  ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const Padding(padding: AppSpacing.horizontal, child: _TipCard()),
        ],
      ),
      bottomNavigationBar: _MapBar(hub: hub),
    );
  }

  Future<void> _share(BuildContext context, CommercialHub hub) async {
    await Clipboard.setData(
      ClipboardData(text: '${hub.name} no FeiraOn — ${hub.address}'),
    );
    if (context.mounted) showAppSnack(context, 'Endereço do polo copiado');
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.hub});

  final CommercialHub hub;

  @override
  Widget build(BuildContext context) {
    final credit = hub.coverCredit;
    return Padding(
      padding: AppSpacing.horizontal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _heroImage(),
          if (credit != null && credit.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                credit,
                style: AppText.labelSm.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _heroImage() {
    return Container(
      height: 208,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        boxShadow: AppShadows.md,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          NetImage(url: hub.coverUrl, radius: AppSpacing.radiusMd),
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  AppColors.onSurface.withValues(alpha: 0.9),
                  AppColors.onSurface.withValues(alpha: 0.3),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          Positioned(
            top: 8,
            left: 8,
            right: 8,
            child: Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                if (hub.historyLabel != null)
                  Pill(
                  label: hub.historyLabel!,
                  icon: Icons.verified_outlined,
                  background: AppColors.primaryContainer,
                  foreground: Colors.white,
                ),
                Pill(
                  label: 'Feira de Santana • BA',
                  icon: Icons.location_on_outlined,
                  background: Colors.white.withValues(alpha: 0.9),
                  foreground: AppColors.onSurface,
                ),
              ],
            ),
          ),
          Positioned(
            left: 8,
            right: 8,
            bottom: 8,
            child: Row(
              children: [
                Flexible(
                  child: Pill(
                    label: hub.openLabel,
                    dot: true,
                    background: Colors.white.withValues(alpha: 0.95),
                    foreground: AppColors.onSurface,
                  ),
                ),
                const Spacer(),
                if (hub.historyLabel != null)
                  Pill(
                    label: hub.historyLabel!,
                    background: AppColors.tertiaryContainer.withValues(
                      alpha: 0.9,
                    ),
                    foreground: Colors.white,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.hub, required this.openCount});

  final CommercialHub hub;

  /// Lojas do polo abertas agora (dado real das lojas).
  final int openCount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: AppSpacing.horizontal,
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(hub.name, style: AppText.headlineMd),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.pin_drop_outlined,
                    size: 16,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    hub.address,
                    style: AppText.bodySm.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              hub.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: AppText.bodyMd.copyWith(color: AppColors.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              ),
              child: Row(
                children: [
                  _Stat(
                    top: Text(
                      '${hub.storeCount}',
                      style: AppText.labelLg.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    label: 'Lojas no FeiraOn',
                  ),
                  _Stat(
                    top: RatingLabel(
                      rating: hub.rating,
                      count: hub.reviewCount,
                      style: AppText.labelLg,
                    ),
                    label: 'Avaliação',
                  ),
                  _Stat(
                    top: Text(
                      '$openCount',
                      style: AppText.labelLg.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    label: 'Abertas agora',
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

class _Stat extends StatelessWidget {
  const _Stat({required this.top, required this.label});

  final Widget top;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        SizedBox(height: 22, child: Center(child: top)),
        Text(
          label,
          textAlign: TextAlign.center,
          style: AppText.labelSm.copyWith(color: AppColors.textSecondary),
        ),
      ],
    ),
  );
}

class _BoxOfferCard extends ConsumerWidget {
  const _BoxOfferCard({required this.listing});

  final ProductListing listing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final note = listing.boxNote;
    final noteColors = note == null ? null : toneColors(note.tone);
    final badge =
        listing.cardBadge ??
        (listing.discountPercent != null
            ? '-${listing.discountPercent}%'
            : null);
    final badgeGreen = listing.cardBadge == 'Top 1';

    return SizedBox(
      width: 192,
      child: AppCard(
        padding: const EdgeInsets.all(AppSpacing.sm),
        onTap: () => context.push(Routes.product(listing.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 128,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  NetImage(url: listing.thumbUrl, radius: AppSpacing.radiusSm),
                  if (badge != null)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Pill(
                        label: badge,
                        background: badgeGreen
                            ? AppColors.primaryContainer
                            : AppColors.statusAlert,
                        foreground: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    listing.product.storeName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.labelSm.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    listing.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.labelLg,
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.end,
                    spacing: 6,
                    children: [
                      Text(
                        formatPrice(listing.priceCents),
                        style: AppText.headlineSm.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (listing.hasDiscount)
                        Text(
                          formatPrice(listing.oldPriceCents!),
                          style: AppText.bodySm.copyWith(
                            color: AppColors.textSecondary,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                    ],
                  ),
                  if (note != null && noteColors != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Icon(
                          appIcon(note.icon),
                          size: 14,
                          color: noteColors.fg,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            note.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.labelSm.copyWith(
                              color: noteColors.fg,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            PillButton(
              label: 'Garantir',
              icon: Icons.add_shopping_cart,
              height: 36,
              radius: AppSpacing.radiusSm,
              background: AppColors.secondaryContainer,
              foreground: AppColors.onSecondaryContainer,
              shadow: const [],
              onPressed: () => addToCart(context, ref, listing),
            ),
          ],
        ),
      ),
    );
  }
}

class _BoxStoreCard extends StatelessWidget {
  const _BoxStoreCard({required this.store});

  final StoreListing store;

  @override
  Widget build(BuildContext context) {
    void open() => context.push(Routes.store(store.id));
    return AppCard(
      onTap: open,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NetImage(
            url: store.store.logoUrl,
            width: 64,
            height: 64,
            radius: AppSpacing.radiusMd,
            icon: Icons.storefront,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        store.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.labelLg.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    store.store.isOpen
                        ? const Pill(label: 'Aberto agora')
                        : const Pill(
                            label: 'Fechado',
                            background: AppColors.errorContainer,
                            foreground: AppColors.error,
                          ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  store.store.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.bodySm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    RatingLabel(rating: store.rating, count: store.reviewCount),
                    if (store.boxLocation != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.pin_drop_outlined,
                            size: 13,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            store.boxLocation!,
                            style: AppText.labelSm.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          store.boxNote ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.labelSm.copyWith(
                            color: AppColors.secondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Text(
                        'Ver Box',
                        style: AppText.labelSm.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right,
                        size: 14,
                        color: AppColors.primary,
                      ),
                    ],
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

class _TipCard extends StatelessWidget {
  const _TipCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        gradient: LinearGradient(
          colors: [
            AppColors.secondary.withValues(alpha: 0.15),
            AppColors.primary.withValues(alpha: 0.1),
          ],
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppColors.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.explore_outlined, color: Colors.white),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dica de Compra FeiraOn',
                  style: AppText.labelMd.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  'Fale com os boxistas pelo WhatsApp da loja ou compre pelo '
                  'app e retire no box, sem filas.',
                  style: AppText.bodySm.copyWith(
                    color: AppColors.textSecondary,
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

class _MapBar extends StatelessWidget {
  const _MapBar({required this.hub});

  final CommercialHub hub;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard.withValues(alpha: 0.97),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 20,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.margin),
          child: Row(
            children: [
              Expanded(
                child: PillButton(
                  label: 'Ver no Mapa do ${hub.shortName}',
                  icon: Icons.map_outlined,
                  height: 48,
                  style: AppText.labelLg,
                  shadow: AppShadows.md,
                  onPressed: () => openMap(context, hub.address),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              CircleIconButton(
                icon: Icons.directions_outlined,
                color: AppColors.primary,
                size: 48,
                tooltip: 'Como chegar',
                onPressed: () => openMap(context, hub.address),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
