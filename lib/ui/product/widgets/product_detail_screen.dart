import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/product.dart';
import '../../../routing/routes.dart';
import '../../../utils/formatters.dart';
import '../../cart/view_models/cart_view_model.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/async_value_view.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/product_card.dart';
import '../view_models/product_detail_view_model.dart';

class ProductDetailScreen extends ConsumerWidget {
  const ProductDetailScreen({required this.productId, super.key});

  final String productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = ref.watch(productDetailProvider(productId));

    return Scaffold(
      appBar: AppBar(title: const Text('Produto')),
      body: AsyncValueView(
        value: product,
        onRetry: () => ref.invalidate(productDetailProvider(productId)),
        data: (p) => p == null
            ? const EmptyState(
                icon: Icons.search_off,
                title: 'Produto não encontrado',
              )
            : _ProductDetailBody(product: p),
      ),
    );
  }
}

class _ProductDetailBody extends ConsumerStatefulWidget {
  const _ProductDetailBody({required this.product});

  final Product product;

  @override
  ConsumerState<_ProductDetailBody> createState() => _ProductDetailBodyState();
}

class _ProductDetailBodyState extends ConsumerState<_ProductDetailBody> {
  int _quantity = 1;

  void _addToCart() {
    ref
        .read(cartViewModelProvider.notifier)
        .add(widget.product, quantity: _quantity);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${widget.product.name} adicionado ao carrinho'),
        action: SnackBarAction(
          label: 'Ver carrinho',
          onPressed: () => context.go(Routes.cart),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final text = Theme.of(context).textTheme;

    return ListView(
      children: [
        AspectRatio(aspectRatio: 1.2, child: ProductImage(url: p.mainImage)),
        Padding(
          padding: AppSpacing.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.name, style: text.headlineSmall),
              const SizedBox(height: AppSpacing.xs),
              InkWell(
                onTap: () => context.push(Routes.store(p.storeId)),
                child: Text(
                  'Vendido por ${p.storeName}',
                  style: text.bodyMedium?.copyWith(
                    color: AppColors.green,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                '${formatPrice(p.priceCents)} / ${p.unit.label}',
                style: text.headlineSmall?.copyWith(
                  color: AppColors.green,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (p.description.isNotEmpty) Text(p.description),
              const SizedBox(height: AppSpacing.lg),
              if (!p.inStock)
                const Text(
                  'Sem estoque no momento',
                  style: TextStyle(color: AppColors.error),
                )
              else ...[
                Row(
                  children: [
                    IconButton.outlined(
                      icon: const Icon(Icons.remove),
                      onPressed: _quantity > 1
                          ? () => setState(() => _quantity--)
                          : null,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      child: Text('$_quantity', style: text.titleLarge),
                    ),
                    IconButton.outlined(
                      icon: const Icon(Icons.add),
                      onPressed: _quantity < p.stock
                          ? () => setState(() => _quantity++)
                          : null,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton.icon(
                  onPressed: _addToCart,
                  icon: const Icon(Icons.add_shopping_cart),
                  label: const Text('Adicionar ao carrinho'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
