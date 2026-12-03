import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../data/repositories/catalog_repository.dart';
import '../../../domain/models/listings.dart';
import '../../../utils/text_utils.dart';
import '../../search/view_models/search_view_model.dart';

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
    this.filters = const SearchFilters(),
    this.sort = StoreSort.relevance,
  });

  final String query;

  /// `null` = "Todas".
  final String? categoryId;

  /// Filtros do botão de filtro ao lado da busca (nota, distância, bairro,
  /// aberta agora, entrega/retirada). Valem para a busca: lojas e polos.
  /// Categoria fica nos chips e a ordenação só no botão "Relevância".
  final SearchFilters filters;
  final StoreSort sort;

  StoresState copyWith({
    String? query,
    String? Function()? categoryId,
    SearchFilters? filters,
    StoreSort? sort,
  }) => StoresState(
    query: query ?? this.query,
    categoryId: categoryId == null ? this.categoryId : categoryId(),
    filters: filters ?? this.filters,
    sort: sort ?? this.sort,
  );
}

/// Tela "Lojas": busca, filtros, segmento e ordenação.
class StoresViewModel extends Notifier<StoresState> {
  @override
  StoresState build() => const StoresState();

  void search(String query) => state = state.copyWith(query: query);

  void selectCategory(String? categoryId) =>
      state = state.copyWith(categoryId: () => categoryId);

  /// Aplica o que foi escolhido na folha de filtros.
  void applyFilters(SearchFilters filters) =>
      state = state.copyWith(filters: filters);

  void clearFilters() =>
      state = state.copyWith(filters: const SearchFilters());

  /// Botão "Relevância" de "Lojas em destaque".
  void cycleSort() => state = state.copyWith(sort: state.sort.next);
}

final storesViewModelProvider =
    NotifierProvider.autoDispose<StoresViewModel, StoresState>(
      StoresViewModel.new,
    );

/// Chips de segmento: as categorias do banco, na ordem definida.
final storeFilterCategoriesProvider =
    Provider.autoDispose<List<CategorySummary>>(
      (ref) => ref.watch(catalogRepositoryProvider).categories(),
    );

/// Polos comerciais depois da busca, dos filtros e do segmento.
///
/// A busca acha o polo pelo nome, área, endereço, segmento ou pelo nome de
/// uma loja dele; o segmento mostra só polos com lojas daquela categoria e
/// os filtros, só polos com alguma loja que passa neles.
final commercialHubsProvider = Provider.autoDispose<List<CommercialHub>>((
  ref,
) {
  final state = ref.watch(storesViewModelProvider);
  final catalog = ref.watch(catalogRepositoryProvider);
  final terms = _terms(state.query);
  return catalog.hubs().where((hub) {
    final stores = catalog.storesByIds(hub.storeIds);
    if (state.categoryId != null &&
        !stores.any((s) => s.store.categoryIds.contains(state.categoryId))) {
      return false;
    }
    if (!state.filters.isEmpty && !stores.any(state.filters.matchesStore)) {
      return false;
    }
    if (terms.isEmpty) return true;
    final haystack = normalizeText(
      '${hub.name} ${hub.shortName} ${hub.area} ${hub.address} '
      '${hub.segment} ${stores.map((s) => s.name).join(' ')}',
    );
    return terms.every(haystack.contains);
  }).toList();
});

/// Palavras da busca, sem acento e em minúsculas.
List<String> _terms(String query) => normalizeText(
  query,
).split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();

/// "Lojas em destaque" depois de busca, filtros e ordenação.
final visibleStoresProvider = Provider.autoDispose<List<StoreListing>>((ref) {
  final state = ref.watch(storesViewModelProvider);
  final stores = filterStoreList(
    ref.watch(catalogRepositoryProvider),
    query: state.query,
    categoryId: state.categoryId,
    filters: state.filters,
  );

  switch (state.sort) {
    case StoreSort.relevance:
      break;
    case StoreSort.rating:
      stores.sort((a, b) => b.rating.compareTo(a.rating));
    case StoreSort.distance:
      // Lojas sem distância conhecida (sem localização) vão para o fim.
      double key(StoreListing s) =>
          s.distanceKm <= 0 ? double.infinity : s.distanceKm;
      stores.sort((a, b) => key(a).compareTo(key(b)));
  }
  return stores;
});

/// Lojas da aba "Lojas" que batem com a busca, o segmento e os filtros
/// (sem ordenar). Também conta o "Ver N lojas" da folha de filtros.
List<StoreListing> filterStoreList(
  CatalogRepository catalog, {
  required String query,
  required String? categoryId,
  required SearchFilters filters,
}) {
  final terms = _terms(query);
  return catalog.featuredStores().where((s) {
    if (categoryId != null && !s.store.categoryIds.contains(categoryId)) {
      return false;
    }
    if (!filters.matchesStore(s)) return false;
    if (terms.isEmpty) return true;
    // A loja também aparece quando a busca é pelo polo dela.
    final hub = s.hubId == null ? null : catalog.hubById(s.hubId!);
    final haystack = normalizeText(
      '${s.name} ${s.segment} ${s.neighborhood} ${s.store.description} '
      '${hub?.name ?? ''} ${hub?.shortName ?? ''}',
    );
    return terms.every(haystack.contains);
  }).toList();
}
