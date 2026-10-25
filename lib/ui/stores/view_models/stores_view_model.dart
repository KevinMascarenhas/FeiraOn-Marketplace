import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/listings.dart';
import '../../../utils/text_utils.dart';

enum StoreSort {
  relevance('Relevância'),
  rating('Avaliação'),
  distance('Distância');

  const StoreSort(this.label);
  final String label;

  StoreSort get next => StoreSort.values[(index + 1) % StoreSort.values.length];
}

class StoresState {
  const StoresState({
    this.query = '',
    this.categoryId,
    this.sort = StoreSort.relevance,
  });

  final String query;

  /// `null` = "Todas".
  final String? categoryId;
  final StoreSort sort;
}

/// Tela "Lojas": busca, filtro por segmento e ordenação.
class StoresViewModel extends Notifier<StoresState> {
  @override
  StoresState build() => const StoresState();

  void search(String query) => state = StoresState(
    query: query,
    categoryId: state.categoryId,
    sort: state.sort,
  );

  void selectCategory(String? categoryId) => state = StoresState(
    query: state.query,
    categoryId: categoryId,
    sort: state.sort,
  );

  void cycleSort() => state = StoresState(
    query: state.query,
    categoryId: state.categoryId,
    sort: state.sort.next,
  );
}

final storesViewModelProvider =
    NotifierProvider.autoDispose<StoresViewModel, StoresState>(
      StoresViewModel.new,
    );

/// Chips de segmento (ordem do protótipo).
const storeFilterCategoryIds = [
  'moda',
  'eletronicos',
  'alimentacao',
  'beleza',
  'casa',
  'servicos',
  'esportes',
];

final storeFilterCategoriesProvider =
    Provider.autoDispose<List<CategorySummary>>((ref) {
      final catalog = ref.watch(catalogRepositoryProvider);
      return [
        for (final id in storeFilterCategoryIds) ?catalog.categoryById(id),
      ];
    });

final commercialHubsProvider = Provider.autoDispose<List<CommercialHub>>(
  (ref) => ref.watch(catalogRepositoryProvider).hubs(),
);

/// "Lojas em destaque" depois de busca, filtro e ordenação.
final visibleStoresProvider = Provider.autoDispose<List<StoreListing>>((ref) {
  final state = ref.watch(storesViewModelProvider);
  final query = normalizeText(state.query);
  final stores = ref.watch(catalogRepositoryProvider).featuredStores().where((
    s,
  ) {
    if (state.categoryId != null &&
        !s.store.categoryIds.contains(state.categoryId)) {
      return false;
    }
    if (query.isEmpty) return true;
    return normalizeText(
      '${s.name} ${s.segment} ${s.neighborhood}',
    ).contains(query);
  }).toList();

  switch (state.sort) {
    case StoreSort.relevance:
      break;
    case StoreSort.rating:
      stores.sort((a, b) => b.rating.compareTo(a.rating));
    case StoreSort.distance:
      stores.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
  }
  return stores;
});
