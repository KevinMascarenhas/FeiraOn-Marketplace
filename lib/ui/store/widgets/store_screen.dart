import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/async_value_view.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/product_card.dart';
import '../view_models/store_view_model.dart';

class StoreScreen extends ConsumerWidget {
  const StoreScreen({required this.storeId, super.key});

  final String storeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(storeProvider(storeId));
    final products = ref.watch(storeProductsProvider(storeId));

    return Scaffold(
      appBar: AppBar(title: Text(store.value?.name ?? 'Loja')),
      body: AsyncValueView(
        value: store,
        data: (s) => s == null
            ? const EmptyState(icon: Icons.store, title: 'Loja não encontrada')
            : ListView(
                children: [
                  _StoreHeader(store: s),
                  AsyncValueView(
                    value: products,
                    data: (list) => list.isEmpty
                        ? const EmptyState(
                            icon: Icons.inventory_2_outlined,
                            title: 'Esta loja ainda não tem produtos',
                          )
                        : ProductGrid(products: list, shrinkWrap: true),
                  ),
                ],
              ),
      ),
    );
  }
}

class _StoreHeader extends StatelessWidget {
  const _StoreHeader({required this.store});

  final Store store;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      color: AppColors.greenLight,
      padding: AppSpacing.screenPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              Chip(
                label: Text(store.isOpen ? 'Aberta agora' : 'Fechada'),
                backgroundColor:
                    store.isOpen ? AppColors.yellow : AppColors.border,
              ),
              if (store.offersDelivery) const Chip(label: Text('Entrega')),
              if (store.offersPickup) const Chip(label: Text('Retirada')),
            ],
          ),
          if (store.description.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(store.description, style: text.bodyMedium),
          ],
          if (store.address != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              store.address!.summary,
              style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}
