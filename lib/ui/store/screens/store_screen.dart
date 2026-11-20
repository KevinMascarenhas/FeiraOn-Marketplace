import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/listings.dart';
import '../../../domain/models/review.dart';
import '../../../domain/models/store.dart';
import '../../../routing/routes.dart';
import '../../../utils/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/external_links.dart';
import '../../core/widgets/listing_actions.dart';
import '../../core/widgets/net_image.dart';
import '../../core/widgets/ui_kit.dart';
import '../../favorites/view_models/favorites_view_model.dart';
import '../../orders/view_models/orders_view_model.dart';
import '../view_models/store_view_model.dart';

/// Protótipo: "Página da Loja — FeiraOn" (rota `/loja/:id`).
class StoreScreen extends ConsumerWidget {
  const StoreScreen({required this.storeId, super.key});

  final String storeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(storeDetailProvider(storeId));
    const appBar = AppTopBar(
      title: 'Página da Loja',
      showBack: true,
    );

    if (detail == null) {
      return const Scaffold(
        appBar: appBar,
        body: EmptyState(
          icon: Icons.storefront_outlined,
          title: 'Loja não encontrada',
          message: 'Ela pode ter saído do FeiraOn.',
        ),
      );
    }

    final store = detail.store;
    final page = ref.watch(storePageViewModelProvider);
    final viewModel = ref.read(storePageViewModelProvider.notifier);
    final following = ref.watch(
      favoritesViewModelProvider.select((f) => f.isStore(store.id)),
    );

    return Scaffold(
      appBar: appBar,
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
        children: [
          _Cover(store: store),
          // O bloco de identidade sobe 24px sobre a capa (Transform), então
          // o espaço até os botões já vem dele.
          _Identity(store: store),
          Padding(
            padding: AppSpacing.horizontal,
            child: Row(
              children: [
                Expanded(
                  child: PillButton(
                    label: 'Chamar no WhatsApp',
                    icon: Icons.chat_outlined,
                    height: 48,
                    radius: AppSpacing.radiusMd,
                    style: AppText.labelLg,
                    onPressed: () => openWhatsApp(
                      context,
                      store.store.whatsapp,
                      message: 'Olá! Vi a ${store.name} no FeiraOn.',
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: PillButton(
                    label: 'Ver no mapa',
                    icon: Icons.map_outlined,
                    height: 48,
                    radius: AppSpacing.radiusMd,
                    background: AppColors.surfaceContainer,
                    foreground: AppColors.primary,
                    shadow: const [],
                    style: AppText.labelLg,
                    onPressed: () => openMap(context, storeAddressText(store)),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.margin,
              12,
              AppSpacing.margin,
              0,
            ),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              child: Row(
                children: [
                  const Icon(Icons.two_wheeler, color: AppColors.primary),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          deliveryTitle(store.store),
                          style: AppText.labelMd,
                        ),
                        Text(
                          deliverySubtitle(store.store),
                          style: AppText.bodySm.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PillButton(
                    label: following ? 'Seguindo' : 'Seguir',
                    icon: following
                        ? Icons.check
                        : Icons.person_add_alt_1_outlined,
                    expand: false,
                    height: 32,
                    style: AppText.labelSm,
                    background: following
                        ? AppColors.primaryContainer
                        : AppColors.surfaceCard,
                    foreground: following
                        ? Colors.white
                        : AppColors.onSurface,
                    // Seguir = salvar a loja nos favoritos (fica na conta).
                    onPressed: () => toggleFavoriteStore(context, ref, store),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: AppSpacing.horizontal,
            child: _Tabs(
              selected: page.tab,
              productCount: store.productCount,
              reviewCount: store.reviewCount,
              onSelect: viewModel.selectTab,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: AppSpacing.horizontal,
            child: switch (page.tab) {
              StoreTab.products => _ProductsTab(products: detail.products),
              StoreTab.about => _AboutTab(store: store),
              StoreTab.reviews => _ReviewsTab(store: store),
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          Padding(
            padding: AppSpacing.horizontal,
            child: _Location(store: store),
          ),
        ],
      ),
    );
  }
}

class _Cover extends ConsumerWidget {
  const _Cover({required this.store});

  final StoreListing store;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite = ref.watch(
      favoritesViewModelProvider.select((f) => f.isStore(store.id)),
    );
    return SizedBox(
      height: 176,
      child: Stack(
        fit: StackFit.expand,
        children: [
          NetImage(url: store.store.bannerUrl ?? store.coverUrl),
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
          Positioned(
            top: 12,
            right: AppSpacing.margin,
            child: Row(
              children: [
                FavoriteButton(
                  isFavorite: isFavorite,
                  size: 40,
                  inactiveColor: AppColors.statusAlert,
                  shadow: AppShadows.md,
                  onPressed: () => toggleFavoriteStore(context, ref, store),
                ),
                const SizedBox(width: AppSpacing.xs),
                CircleIconButton(
                  icon: Icons.share_outlined,
                  background: const Color(0xE6FFFFFF),
                  shadow: AppShadows.md,
                  tooltip: 'Compartilhar loja',
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: '${store.name} no FeiraOn'),
                    );
                    if (context.mounted) {
                      showAppSnack(context, 'Link da loja copiado');
                    }
                  },
                ),
              ],
            ),
          ),
          Positioned(
            left: AppSpacing.margin,
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(999),
                boxShadow: AppShadows.sm,
              ),
              child: Text.rich(
                TextSpan(
                  children: [
                    const WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Padding(
                        padding: EdgeInsets.only(right: 6),
                        child: CircleAvatar(
                          radius: 4,
                          backgroundColor: AppColors.primaryContainer,
                        ),
                      ),
                    ),
                    TextSpan(
                      text: store.store.isOpen ? 'Aberto agora' : 'Fechado agora',
                      style: AppText.labelSm.copyWith(
                        color: store.store.isOpen
                            ? AppColors.primary
                            : AppColors.error,
                      ),
                    ),
                    if (store.store.isOpen && store.closesAt != null)
                      TextSpan(
                        text: ' • Fecha às ${store.closesAt}',
                        style: AppText.bodySm.copyWith(
                          color: AppColors.textSecondary,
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

class _Identity extends StatelessWidget {
  const _Identity({required this.store});

  final StoreListing store;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: const Offset(0, -24),
      child: Padding(
        padding: AppSpacing.horizontal,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusLg,
                        ),
                        border: Border.all(color: AppColors.surface, width: 4),
                        boxShadow: AppShadows.md,
                      ),
                      child: Text(
                        store.initials,
                        style: AppText.headlineLg.copyWith(color: Colors.white),
                      ),
                    ),
                    Positioned(
                      right: -4,
                      bottom: -4,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: AppColors.surfaceCard,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.storefront,
                          size: 16,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Pill(
                    label: store.distanceLabel,
                    icon: Icons.near_me_outlined,
                    style: AppText.labelMd,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Flexible(
                  child: Text(
                    store.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.headlineMd,
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.verified,
                  size: 18,
                  color: AppColors.primaryContainer,
                ),
              ],
            ),
            Text(
              store.store.description,
              style: AppText.bodyMd.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 4,
              children: [
                RatingLabel(
                  rating: store.rating,
                  count: store.reviewCount,
                  countSuffix: ' avaliações',
                  style: AppText.labelMd,
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 15,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      '${store.neighborhood} • Feira de Santana',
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
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({
    required this.selected,
    required this.productCount,
    required this.reviewCount,
    required this.onSelect,
  });

  final StoreTab selected;
  final int productCount;
  final int reviewCount;
  final ValueChanged<StoreTab> onSelect;

  @override
  Widget build(BuildContext context) {
    final labels = {
      StoreTab.products: 'Produtos ($productCount)',
      StoreTab.about: 'Sobre',
      StoreTab.reviews: 'Avaliações ($reviewCount)',
    };
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Row(
        children: [
          for (final tab in StoreTab.values)
            Expanded(
              child: GestureDetector(
                onTap: () => onSelect(tab),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: tab == selected
                        ? AppColors.surfaceCard
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    boxShadow: tab == selected ? AppShadows.sm : null,
                  ),
                  child: Text(
                    labels[tab]!,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.labelMd.copyWith(
                      color: tab == selected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                      fontWeight: tab == selected
                          ? FontWeight.w700
                          : FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ProductsTab extends StatelessWidget {
  const _ProductsTab({required this.products});

  final List<ProductListing> products;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Destaques da vitrine', style: AppText.headlineSm),
            ),
            Text(
              'ESTOQUE LOCAL',
              style: AppText.labelSm.copyWith(color: AppColors.primary),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (products.isEmpty)
          Text(
            'Esta loja ainda não cadastrou produtos.',
            style: AppText.bodyMd.copyWith(color: AppColors.textSecondary),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: products.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: AppSpacing.sm,
              crossAxisSpacing: AppSpacing.sm,
              mainAxisExtent: 282,
            ),
            itemBuilder: (_, i) => _ShowcaseCard(listing: products[i]),
          ),
      ],
    );
  }
}

class _ShowcaseCard extends ConsumerWidget {
  const _ShowcaseCard({required this.listing});

  final ProductListing listing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppCard(
      radius: AppSpacing.radiusLg,
      padding: const EdgeInsets.all(10),
      onTap: () => context.push(Routes.product(listing.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 128,
            child: Stack(
              fit: StackFit.expand,
              children: [
                NetImage(url: listing.thumbUrl, radius: AppSpacing.radiusMd),
                if (listing.discountPercent != null)
                  Positioned(
                    top: 4,
                    left: 4,
                    child: DiscountBadge(label: '-${listing.discountPercent}%'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            listing.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.labelMd,
          ),
          Text(
            listing.shortInfo ?? listing.categoryLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.bodySm.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 2),
          Text(
            listing.hasDiscount ? formatPrice(listing.oldPriceCents!) : '',
            style: AppText.bodySm.copyWith(
              color: AppColors.textSecondary,
              decoration: TextDecoration.lineThrough,
            ),
          ),
          Text(
            formatPrice(listing.priceCents),
            style: AppText.headlineSm.copyWith(
              fontWeight: FontWeight.w700,
              color: listing.hasDiscount
                  ? AppColors.primary
                  : AppColors.onSurface,
            ),
          ),
          const Spacer(),
          PillButton(
            label: 'Pedir agora',
            icon: Icons.shopping_bag_outlined,
            height: 34,
            radius: AppSpacing.radiusMd,
            background: AppColors.secondaryContainer,
            foreground: AppColors.onSecondaryContainer,
            shadow: const [],
            style: AppText.labelSm,
            onPressed: () => addToCart(context, ref, listing),
          ),
        ],
      ),
    );
  }
}

class _AboutTab extends StatelessWidget {
  const _AboutTab({required this.store});

  final StoreListing store;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: AppSpacing.radiusLg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('História da Loja', style: AppText.headlineSm),
          const SizedBox(height: 12),
          Text(
            store.about,
            style: AppText.bodyMd.copyWith(
              color: AppColors.textSecondary,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 12),
          _ServiceFeatures(store: store.store),
        ],
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature({required this.icon, required this.label, this.subtitle});

  final IconData icon;
  final String label;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 22),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppText.labelMd),
                if (subtitle != null)
                  Text(
                    subtitle!,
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

class _ReviewsTab extends ConsumerWidget {
  const _ReviewsTab({required this.store});

  final StoreListing store;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviews = ref.watch(storeReviewsProvider(store.id));
    final list = reviews.value ?? const <Review>[];
    final summary = ReviewSummary.of(list);
    // Média e total vêm da loja (somam todas as avaliações); as barras e a
    // lista usam as avaliações mais recentes carregadas.
    final average = store.reviewCount > 0 ? store.rating : summary.average;
    final total = store.reviewCount > 0 ? store.reviewCount : summary.count;
    final full = average.floor();
    final half = average - full >= 0.5;

    if (reviews.isLoading && list.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (total == 0) {
      return const EmptyState(
        icon: Icons.star_outline_rounded,
        title: 'Ainda sem avaliações',
        message:
            'Quem compra nesta loja pode avaliar o pedido em "Pedidos" '
            'depois da entrega.',
      );
    }

    return AppCard(
      radius: AppSpacing.radiusLg,
      child: Column(
        children: [
          Row(
            children: [
              Column(
                children: [
                  Text(average.toStringAsFixed(1), style: AppText.displayLg),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < 5; i++)
                        Icon(
                          i < full
                              ? Icons.star_rounded
                              : (i == full && half
                                    ? Icons.star_half_rounded
                                    : Icons.star_outline_rounded),
                          size: 16,
                          color: AppColors.tertiaryFixedDim,
                        ),
                    ],
                  ),
                  Text(
                    total == 1 ? '1 opinião' : '$total opiniões',
                    style: AppText.bodySm.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 12),
              Container(width: 1, height: 88, color: AppColors.borderSubtle),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  children: [
                    for (var stars = 5; stars >= 1; stars--)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 28,
                              child: Text(
                                '$stars★',
                                style: AppText.bodySm.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: summary.count == 0
                                      ? 0
                                      : summary.byStars[stars]! / summary.count,
                                  minHeight: 8,
                                  color: AppColors.primary,
                                  backgroundColor: AppColors.surfaceContainer,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            SizedBox(
                              width: 20,
                              child: Text(
                                '${summary.byStars[stars]}',
                                textAlign: TextAlign.end,
                                style: AppText.bodySm.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 24, color: AppColors.borderSubtle),
          for (final review in list.take(10)) ...[
            _ReviewTile(review: review),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review});

  final Review review;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(review.customerName, style: AppText.labelMd),
              ),
              for (var i = 0; i < review.rating; i++)
                const Icon(
                  Icons.star_rounded,
                  size: 14,
                  color: AppColors.tertiaryFixedDim,
                ),
              const SizedBox(width: 6),
              Text(
                relativeDateLabel(review.createdAt),
                style: AppText.bodySm.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
          if (review.comment.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              '"${review.comment}"',
              style: AppText.bodySm.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Entrega / retirada da loja, a partir dos dados do cadastro.
class _ServiceFeatures extends StatelessWidget {
  const _ServiceFeatures({required this.store});

  final Store store;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _Feature(
            icon: Icons.storefront_outlined,
            label: 'Retirada',
            subtitle: store.offersPickup ? 'Grátis no balcão' : 'Não disponível',
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _Feature(
            icon: Icons.local_shipping_outlined,
            label: 'Entrega',
            subtitle: !store.offersDelivery
                ? 'Não disponível'
                : store.deliveryFeeCents == 0
                ? 'Grátis'
                : 'Taxa ${formatPrice(store.deliveryFeeCents)}',
          ),
        ),
      ],
    );
  }
}

class _Location extends StatelessWidget {
  const _Location({required this.store});

  final StoreListing store;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Localização & Atendimento',
                style: AppText.headlineSm,
              ),
            ),
            Text(
              serviceModeLabel(store.store),
              style: AppText.labelSm.copyWith(color: AppColors.primary),
            ),
          ],
        ),
        const SizedBox(height: 12),
        AppCard(
          radius: AppSpacing.radiusLg,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainer,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    child: const Icon(
                      Icons.pin_drop_outlined,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Endereço Físico', style: AppText.labelMd),
                        const SizedBox(height: 2),
                        Text(
                          storeAddressText(store),
                          style: AppText.bodyMd.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        if (store.landmark != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            store.landmark!,
                            style: AppText.bodySm.copyWith(
                              color: AppColors.primaryContainer,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Material(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  onTap: () => openMap(context, storeAddressText(store)),
                  child: SizedBox(
                    height: 144,
                    width: double.infinity,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.location_on,
                          size: 28,
                          color: AppColors.primary,
                        ),
                        Text(
                          'Abrir no mapa',
                          style: AppText.labelSm.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _ServiceFeatures(store: store.store),
            ],
          ),
        ),
      ],
    );
  }
}
