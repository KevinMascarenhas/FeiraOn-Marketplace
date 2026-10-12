import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/store.dart';
import '../../../routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/async_value_view.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/product_card.dart';
import '../view_models/home_view_model.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedCategory = ref.watch(homeViewModelProvider);
    final categories = ref.watch(homeCategoriesProvider);
    final stores = ref.watch(homeStoresProvider);
    final products = ref.watch(homeProductsProvider);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('FeiraOn')),
      body: ListView(
        children: [
          // Categorias
          SizedBox(
            height: 56,
            child: categories.maybeWhen(
              data: (list) => ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
                itemBuilder: (_, i) => ChoiceChip(
                  label: Text(list[i].name),
                  selected: selectedCategory == list[i].id,
                  onSelected: (_) => ref
                      .read(homeViewModelProvider.notifier)
                      .selectCategory(list[i].id),
                ),
              ),
              orElse: () => const SizedBox.shrink(),
            ),
          ),

          // Lojas
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              0,
            ),
            child: Text('Lojas da feira', style: text.titleMedium),
          ),
          SizedBox(
            height: 112,
            child: stores.maybeWhen(
              data: (list) => ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: AppSpacing.screenPadding,
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
                itemBuilder: (_, i) => _StoreAvatar(store: list[i]),
              ),
              orElse: () => const SizedBox.shrink(),
            ),
          ),

          // Produtos
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Text(
              selectedCategory == null ? 'Novidades' : 'Produtos da categoria',
              style: text.titleMedium,
            ),
          ),
          AsyncValueView(
            value: products,
            onRetry: () => ref.invalidate(homeProductsProvider),
            data: (list) => list.isEmpty
                ? const EmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: 'Nenhum produto por aqui ainda',
                  )
                : ProductGrid(products: list, shrinkWrap: true),
          ),
        ],
      ),
    );
  }
}

class _StoreAvatar extends StatelessWidget {
  const _StoreAvatar({required this.store});

  final Store store;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => context.push(Routes.store(store.id)),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: SizedBox(
          width: 72,
          child: Column(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.yellowLight,
                foregroundImage:
                    store.logoUrl == null ? null : NetworkImage(store.logoUrl!),
                child: const Icon(Icons.storefront, color: AppColors.green),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                store.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      );
}
