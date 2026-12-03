import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/listings.dart';
import '../../../domain/models/review.dart';
import '../../../routing/routes.dart';
import '../../../utils/formatters.dart';
import '../../cart/view_models/cart_view_model.dart';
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
import '../../favorites/widgets/price_alert_sheet.dart';
import '../../reviews/widgets/review_section.dart';
import '../../store/view_models/store_view_model.dart';
import '../view_models/product_detail_view_model.dart';

/// Protótipo: "Detalhes do Produto — FeiraOn" (rota `/produto/:id`).
class ProductDetailScreen extends ConsumerStatefulWidget {
  const ProductDetailScreen({required this.productId, super.key});

  final String productId;

  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  // Estado só visual desta tela (foto e tamanho escolhidos).
  int _imageIndex = 0;
  String? _size;

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(productDetailProvider(widget.productId));
    const appBar = AppTopBar(
      title: 'Detalhes do Produto',
      showBack: true,
    );

    if (detail == null) {
      return const Scaffold(
        appBar: appBar,
        body: EmptyState(
          icon: Icons.search_off,
          title: 'Produto não encontrado',
          message: 'Ele pode ter sido removido pela loja.',
        ),
      );
    }

    final listing = detail.listing;
    final product = listing.product;
    final size = _size ?? listing.defaultSize;
    final isFavorite = ref.watch(
      favoritesViewModelProvider.select((f) => f.isProduct(listing.id)),
    );

    return Scaffold(
      appBar: appBar,
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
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
                if (listing.categoryLabel.isNotEmpty)
                  Flexible(
                    child: Pill(
                      label: listing.categoryLabel,
                      icon: Icons.sell_outlined,
                    ),
                  ),
                const Spacer(),
                FavoriteButton(
                  isFavorite: isFavorite,
                  size: 40,
                  inactiveColor: AppColors.onSurface,
                  background: AppColors.surfaceContainer,
                  onPressed: () => toggleFavoriteProduct(context, ref, listing),
                ),
                const SizedBox(width: AppSpacing.xs),
                CircleIconButton(
                  icon: Icons.share_outlined,
                  shadow: AppShadows.sm,
                  tooltip: 'Compartilhar',
                  onPressed: () => _share(listing),
                ),
              ],
            ),
          ),
          Padding(
            padding: AppSpacing.horizontal,
            child: _Gallery(
              listing: listing,
              selected: _imageIndex,
              onSelect: (i) => setState(() => _imageIndex = i),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (detail.store != null) ...[
            Padding(
              padding: AppSpacing.horizontal,
              child: _StoreRow(store: detail.store!),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Padding(
            padding: AppSpacing.horizontal,
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (listing.categoryLabel.isNotEmpty)
                    Text(
                      listing.categoryLabel.toUpperCase(),
                      style: AppText.labelSm.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  const SizedBox(height: 2),
                  Text(product.name, style: AppText.headlineLg),
                  const SizedBox(height: 4),
                  InkWell(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    onTap: () => context.push(
                      Routes.reviews(ReviewTarget.product.slug, listing.id),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: RatingLabel(
                        rating: listing.rating,
                        count: listing.reviewCount,
                        emptyLabel: RatingLabel.noProductReviews,
                        countSuffix: listing.reviewCount == 1
                            ? ' avaliação'
                            : ' avaliações',
                        style: AppText.labelMd.copyWith(
                          color: AppColors.onSurface,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.end,
                    spacing: AppSpacing.sm,
                    children: [
                      Text(
                        formatPrice(product.priceCents),
                        style: AppText.displayLg.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                      if (listing.hasDiscount)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            formatPrice(listing.oldPriceCents!),
                            style: AppText.bodyMd.copyWith(
                              color: AppColors.textSecondary,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      if (detail.store != null &&
                          detail.store!.store.offersDelivery)
                        Pill(
                          label: deliveryTitle(detail.store!.store),
                          icon: Icons.local_shipping_outlined,
                          style: AppText.labelMd,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                        ),
                      if (detail.store?.store.offersPickup ?? false)
                        const Pill(
                          label: 'Retirada na loja',
                          icon: Icons.store_outlined,
                          background: AppColors.surfaceContainerHigh,
                          foreground: AppColors.onSurfaceVariant,
                        ),
                    ],
                  ),
                  if (!product.inStock) ...[
                    const SizedBox(height: AppSpacing.sm),
                    const Pill(
                      label: 'Produto indisponível no momento',
                      icon: Icons.info_outline,
                      background: Color(0xFFFFDAD6),
                      foreground: AppColors.error,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  // Alerta de preço: botão grande, numa linha só dele.
                  SizedBox(
                    width: double.infinity,
                    child: PriceAlertButton(listing: listing),
                  ),
                ],
              ),
            ),
          ),
          if (listing.sizes.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Padding(
              padding: AppSpacing.horizontal,
              child: _SizePicker(
                sizes: listing.sizes,
                selected: size,
                stock: product.stock,
                onSelect: (value) => setState(() => _size = value),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: AppSpacing.horizontal,
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Descrição do Produto', style: AppText.headlineSm),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    product.description,
                    style: AppText.bodyMd.copyWith(
                      color: AppColors.onSurfaceVariant,
                      height: 1.6,
                    ),
                  ),
                  if (listing.specs.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (var i = 0; i < listing.specs.length; i++) ...[
                          if (i > 0) const SizedBox(width: AppSpacing.sm),
                          Expanded(child: _SpecTile(spec: listing.specs[i])),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: AppSpacing.horizontal,
            child: ReviewSection(
              subject: (target: ReviewTarget.product, id: listing.id),
              title: 'Avaliações do produto',
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const Padding(
            padding: AppSpacing.horizontal,
            child: _SafePurchaseCard(),
          ),
        ],
      ),
      bottomNavigationBar: _BuyBar(
        onWhatsApp: () => openWhatsApp(
          context,
          detail.store?.store.whatsapp,
          message:
              'Olá! Tenho interesse em ${listing.name} '
              '(${formatPrice(listing.priceCents)}), que vi no FeiraOn.',
        ),
        onBuy: product.inStock ? () => _buyNow(listing) : null,
      ),
    );
  }

  Future<void> _share(ProductListing listing) async {
    await Clipboard.setData(
      ClipboardData(
        text:
            '${listing.name} por ${formatPrice(listing.priceCents)} '
            'na ${listing.product.storeName} — FeiraOn',
      ),
    );
    if (mounted) showAppSnack(context, 'Link do produto copiado');
  }

  /// "Comprar agora": coloca no carrinho e abre o carrinho
  /// (o login só é pedido no checkout).
  void _buyNow(ProductListing listing) {
    final cart = ref.read(cartViewModelProvider.notifier);
    if (ref.read(cartViewModelProvider).quantityOf(listing.id) == 0) {
      cart.add(listing.product);
    }
    context.push(Routes.cart);
  }
}

class _Gallery extends StatelessWidget {
  const _Gallery({
    required this.listing,
    required this.selected,
    required this.onSelect,
  });

  final ProductListing listing;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final images = listing.product.imageUrls.isEmpty
        ? [listing.thumbUrl]
        : listing.product.imageUrls;
    final index = selected.clamp(0, images.length - 1).toInt();

    return AppCard(
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          Column(
            children: [
              // No computador a foto não passa de 420 px de altura.
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 420),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: NetImage(
                      url: images[index],
                      fit: BoxFit.contain,
                      radius: AppSpacing.radiusSm,
                    ),
                  ),
                ),
              ),
              if (images.length > 1)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < images.length; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: GestureDetector(
                            onTap: () => onSelect(i),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              width: 48,
                              height: 48,
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: i == index
                                    ? AppColors.surfaceContainerHighest
                                    : AppColors.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(
                                  AppSpacing.radiusSm,
                                ),
                                border: Border.all(
                                  color: i == index
                                      ? AppColors.primary
                                      : Colors.transparent,
                                ),
                              ),
                              child: Opacity(
                                opacity: i == index ? 1 : 0.7,
                                child: NetImage(
                                  url: images[i],
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
          Positioned(
            top: 12,
            left: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (listing.cardBadge != null)
                  Pill(
                    label: listing.cardBadge!,
                    background: AppColors.primary,
                    foreground: Colors.white,
                  ),
                if (listing.discountPercent != null) ...[
                  const SizedBox(height: 4),
                  Pill(
                    label: '-${listing.discountPercent}% OFF',
                    background: AppColors.tertiaryFixed,
                    foreground: AppColors.onTertiaryFixed,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StoreRow extends StatelessWidget {
  const _StoreRow({required this.store});

  final StoreListing store;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: () => context.push(Routes.store(store.id)),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.secondaryContainer.withValues(alpha: 0.5),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.storefront,
              color: AppColors.primary,
              size: 26,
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
                        style: AppText.headlineSm,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.check_circle,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    RatingLabel(
                      rating: store.rating,
                      count: store.reviewCount,
                      countSuffix: ' avaliações',
                      starColor: AppColors.tertiary,
                      style: AppText.bodySm.copyWith(color: AppColors.tertiary),
                    ),
                    Text(
                      '  •  ',
                      style: AppText.bodySm.copyWith(
                        color: AppColors.outlineVariant,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        store.locationLabel,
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
          const Icon(
            Icons.chevron_right,
            color: AppColors.onSurfaceVariant,
            size: 20,
          ),
        ],
      ),
    );
  }
}

class _SizePicker extends StatelessWidget {
  const _SizePicker({
    required this.sizes,
    required this.selected,
    required this.stock,
    required this.onSelect,
  });

  final List<String> sizes;
  final String? selected;
  final int stock;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Text('Tamanhos disponíveis', style: AppText.headlineSm),
              ),
              const SizedBox(width: 6),
              Text(
                '(Brasil)',
                style: AppText.bodySm.copyWith(color: AppColors.textSecondary),
              ),
              const Spacer(),
              InkWell(
                onTap: () => showComingSoon(context, 'O guia de medidas'),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.straighten,
                      size: 15,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      'Guia de medidas',
                      style: AppText.labelMd.copyWith(color: AppColors.primary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.extent(
            maxCrossAxisExtent: 56,
            mainAxisSpacing: AppSpacing.sm,
            crossAxisSpacing: AppSpacing.sm,
            childAspectRatio: 1.1,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final size in sizes)
                Material(
                  color: size == selected
                      ? AppColors.primary
                      : AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  elevation: size == selected ? 2 : 0,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    onTap: () => onSelect(size),
                    child: Center(
                      child: Text(
                        size,
                        style: AppText.headlineSm.copyWith(
                          color: size == selected
                              ? Colors.white
                              : AppColors.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (selected != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                const Icon(
                  Icons.check,
                  size: 14,
                  color: AppColors.onSecondaryContainer,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Tamanho $selected selecionado • '
                    '${stock == 1 ? '1 unidade restante' : '$stock unidades restantes'} '
                    'no estoque',
                    style: AppText.labelSm.copyWith(
                      color: AppColors.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SpecTile extends StatelessWidget {
  const _SpecTile({required this.spec});

  final ProductSpec spec;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Row(
        children: [
          Icon(appIcon(spec.icon), color: AppColors.primary, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  spec.label,
                  style: AppText.labelSm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  spec.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.labelMd,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SafePurchaseCard extends StatelessWidget {
  const _SafePurchaseCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.secondaryContainer,
            AppColors.surfaceContainer,
            AppColors.surfaceContainerHigh,
          ],
        ),
        boxShadow: AppShadows.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.shield_outlined,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Compra Segura FeiraOn',
                  style: AppText.labelLg.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  'Você paga direto ao lojista, na entrega ou na retirada, '
                  'com Pix, dinheiro ou cartão. Nada é cobrado pelo app.',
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

class _BuyBar extends StatelessWidget {
  const _BuyBar({required this.onWhatsApp, required this.onBuy});

  final VoidCallback onWhatsApp;

  /// `null` quando o produto está sem estoque.
  final VoidCallback? onBuy;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard.withValues(alpha: 0.97),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14006B35),
            blurRadius: 20,
            offset: Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.margin,
            vertical: 12,
          ),
          child: Row(
            children: [
              Expanded(
                flex: 10,
                child: PillButton(
                  label: 'WhatsApp',
                  icon: Icons.chat,
                  height: 48,
                  background: AppColors.secondaryContainer,
                  foreground: AppColors.onSecondaryContainer,
                  style: AppText.labelLg,
                  onPressed: onWhatsApp,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 14,
                child: PillButton(
                  label: onBuy == null ? 'Indisponível' : 'Comprar agora',
                  icon: Icons.shopping_bag_outlined,
                  height: 48,
                  background: onBuy == null
                      ? AppColors.outlineVariant
                      : AppColors.primaryContainer,
                  style: AppText.headlineSm,
                  shadow: AppShadows.md,
                  onPressed: onBuy,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
