import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/product.dart';
import '../../../routing/routes.dart';
import '../../../utils/formatters.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({required this.product, super.key});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(Routes.product(product.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: ProductImage(url: product.mainImage)),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall,
                  ),
                  Text(
                    product.storeName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${formatPrice(product.priceCents)} / ${product.unit.label}',
                    style: text.titleSmall?.copyWith(
                      color: AppColors.green,
                      fontWeight: FontWeight.w700,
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

/// Imagem de produto com cache e placeholder.
class ProductImage extends StatelessWidget {
  const ProductImage({required this.url, this.fit = BoxFit.cover, super.key});

  final String? url;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    const placeholder = ColoredBox(
      color: AppColors.greenLight,
      child: Center(child: Icon(Icons.eco, color: AppColors.green, size: 40)),
    );
    if (url == null) return const SizedBox.expand(child: placeholder);
    return CachedNetworkImage(
      imageUrl: url!,
      fit: fit,
      width: double.infinity,
      placeholder: (_, _) => placeholder,
      errorWidget: (_, _, _) => placeholder,
    );
  }
}

/// Grade de produtos usada em Home, Busca e Loja.
class ProductGrid extends StatelessWidget {
  const ProductGrid({
    required this.products,
    this.shrinkWrap = false,
    super.key,
  });

  final List<Product> products;
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) => GridView.builder(
    padding: AppSpacing.screenPadding,
    shrinkWrap: shrinkWrap,
    physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: AppSpacing.gridTileMaxWidth,
      mainAxisSpacing: AppSpacing.md,
      crossAxisSpacing: AppSpacing.md,
      childAspectRatio: 0.68,
    ),
    itemCount: products.length,
    itemBuilder: (_, i) => ProductCard(product: products[i]),
  );
}
