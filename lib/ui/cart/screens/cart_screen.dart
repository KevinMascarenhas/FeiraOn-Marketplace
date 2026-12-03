import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/routes.dart';
import '../../../utils/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/product_card.dart';
import '../../core/widgets/ui_kit.dart';
import '../view_models/cart_view_model.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartViewModelProvider);
    final viewModel = ref.read(cartViewModelProvider.notifier);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: const AppTopBar(
        title: 'Carrinho',
        showBack: true,
        showCart: false,
      ),
      body: cart.isEmpty
          ? EmptyState(
              icon: Icons.shopping_cart_outlined,
              title: 'Seu carrinho está vazio',
              message: 'Explore as lojas da feira e adicione produtos.',
              actionLabel: 'Ver produtos',
              onAction: () => context.go(Routes.home),
            )
          : ListView(
              padding: AppSpacing.screenPadding,
              children: [
                for (final entry in cart.itemsByStore.entries) ...[
                  Text(
                    entry.value.first.product.storeName,
                    style: text.titleMedium?.copyWith(color: AppColors.green),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  for (final item in entry.value)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Card(
                        child: ListTile(
                          leading: SizedBox(
                            width: 56,
                            height: 56,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusSm,
                              ),
                              child: ProductImage(url: item.product.mainImage),
                            ),
                          ),
                          title: Text(item.product.name),
                          subtitle: Text(formatPrice(item.subtotalCents)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline),
                                onPressed: () => viewModel.setQuantity(
                                  item.product,
                                  item.quantity - 1,
                                ),
                              ),
                              Text('${item.quantity}'),
                              IconButton(
                                icon: const Icon(Icons.add_circle_outline),
                                onPressed: () => viewModel.add(item.product),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.md),
                ],
              ],
            ),
      bottomNavigationBar: cart.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: AppSpacing.screenPadding,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Subtotal', style: text.titleMedium),
                        Text(
                          formatPrice(cart.subtotalCents),
                          style: text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    // Rota protegida: se for visitante, o router pede login
                    // e depois volta para o checkout.
                    FilledButton(
                      onPressed: () => context.push(Routes.checkout),
                      child: const Text('Finalizar compra'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
