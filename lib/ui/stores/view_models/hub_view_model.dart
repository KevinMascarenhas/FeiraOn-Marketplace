import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/listings.dart';

class HubDetail {
  const HubDetail({
    required this.hub,
    required this.offers,
    required this.allStores,
    required this.stores,
    required this.categories,
  });

  final CommercialHub hub;
  final List<ProductListing> offers;

  /// Todas as lojas do polo no FeiraOn.
  final List<StoreListing> allStores;

  /// Lojas depois do filtro de categoria.
  final List<StoreListing> stores;

  /// Categorias que as lojas do polo vendem, com a quantidade de lojas do
  /// polo em cada uma (chips de filtro).
  final List<CategorySummary> categories;
}

/// Dados do polo comercial (rota `/polo/:id`). `null` = não encontrado.
final hubDetailProvider = Provider.autoDispose.family<HubDetail?, String>((
  ref,
  hubId,
) {
  final catalog = ref.watch(catalogRepositoryProvider);
  final hub = catalog.hubById(hubId);
  if (hub == null) return null;
  final categoryId = ref.watch(hubCategoryViewModelProvider);
  final stores = catalog.storesByIds(hub.storeIds);

  final perCategory = <String, int>{};
  for (final s in stores) {
    for (final c in s.store.categoryIds) {
      perCategory.update(c, (n) => n + 1, ifAbsent: () => 1);
    }
  }
  final categories = [
    for (final c in catalog.categories())
      if (perCategory.containsKey(c.id))
        CategorySummary(
          id: c.id,
          name: c.name,
          icon: c.icon,
          storeCount: perCategory[c.id]!,
        ),
  ];

  return HubDetail(
    hub: hub,
    offers: catalog.productsByIds(hub.offerProductIds),
    allStores: stores,
    stores: categoryId == null
        ? stores
        : [
            for (final s in stores)
              if (s.store.categoryIds.contains(categoryId)) s,
          ],
    categories: categories,
  );
});

/// Categoria escolhida nas lojas do polo (`null` = "Todas").
class HubCategoryViewModel extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? categoryId) => state = categoryId;
}

final hubCategoryViewModelProvider =
    NotifierProvider.autoDispose<HubCategoryViewModel, String?>(
      HubCategoryViewModel.new,
    );
