import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/product.dart';
import '../../../routing/routes.dart';
import '../../../utils/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/net_image.dart';
import '../../core/widgets/ui_kit.dart';
import '../view_models/seller_view_models.dart';
import '../widgets/seller_gate.dart';

/// Meus Produtos (`/vendedor/produtos`).
class SellerProductsScreen extends ConsumerWidget {
  const SellerProductsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      appBar: const AppTopBar(title: 'Meus produtos', showBack: true),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(Routes.sellerProductNew),
        backgroundColor: AppColors.primaryContainer,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Adicionar produto'),
      ),
      body: SellerGate(
        builder: (context, store) {
          final products = ref.watch(sellerProductsProvider);
          final list = products.value ?? const <Product>[];
          if (products.isLoading && list.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'Nenhum produto cadastrado',
              message: 'Cadastre seu primeiro produto com foto e preço.',
              actionLabel: 'Adicionar produto',
              onAction: () => context.push(Routes.sellerProductNew),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) => _ProductTile(product: list[i]),
          );
        },
      ),
    );
  }
}

class _ProductTile extends ConsumerWidget {
  const _ProductTile({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paused = !product.isActive;
    return Opacity(
      opacity: paused ? 0.6 : 1,
      child: AppCard(
        onTap: () => context.push(Routes.sellerProduct(product.id)),
        child: Row(
          children: [
            NetImage(
              url: product.mainImage,
              width: 64,
              height: 64,
              radius: AppSpacing.radiusSm,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.labelLg,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${formatPrice(product.priceCents)} / ${product.unit.label}',
                    style: AppText.labelMd.copyWith(color: AppColors.primary),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (paused)
                        const Pill(
                          label: 'Pausado',
                          background: AppColors.surfaceContainerHighest,
                          foreground: AppColors.onSurfaceVariant,
                        )
                      else if (!product.inStock)
                        const Pill(
                          label: 'Sem estoque',
                          background: AppColors.errorContainer,
                          foreground: AppColors.error,
                        )
                      else
                        Pill(label: '${product.stock} em estoque'),
                    ],
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (action) => _onAction(context, ref, action),
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'edit', child: Text('Editar')),
                PopupMenuItem(
                  value: 'toggle',
                  child: Text(paused ? 'Reativar' : 'Pausar'),
                ),
                const PopupMenuItem(
                  value: 'offer',
                  child: Text('Criar oferta'),
                ),
                const PopupMenuItem(value: 'delete', child: Text('Excluir')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onAction(
    BuildContext context,
    WidgetRef ref,
    String action,
  ) async {
    final viewModel = ref.read(productFormViewModelProvider.notifier);
    switch (action) {
      case 'edit':
        context.push(Routes.sellerProduct(product.id));
      case 'offer':
        context.push(Routes.sellerOfferForProduct(product.id));
      case 'toggle':
        final error = await viewModel.setActive(product, !product.isActive);
        if (context.mounted) {
          showAppSnack(
            context,
            error ??
                (product.isActive
                    ? 'Produto pausado: não aparece mais na vitrine.'
                    : 'Produto de volta na vitrine.'),
          );
        }
      case 'delete':
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Excluir produto?'),
            content: Text(
              '"${product.name}" será removido da loja. Pedidos antigos '
              'continuam com o nome e o preço da compra.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                style: TextButton.styleFrom(foregroundColor: AppColors.error),
                child: const Text('Excluir'),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
        final error = await viewModel.delete(product);
        if (context.mounted) {
          showAppSnack(context, error ?? 'Produto excluído.');
        }
    }
  }
}
