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

/// Chips de segmento: as categorias do banco, na ordem definida.
final storeFilterCategoriesProvider =
    Provider.autoDispose<List<CategorySummary>>(
      (ref) => ref.watch(catalogRepositoryProvider).categories(),
    );

/// Polos comerciais depois da busca e do filtro de segmento.
///
/// A busca acha o polo pelo nome, área, endereço, segmento ou pelo nome de
/// uma loja dele; o segmento mostra só polos com lojas daquela categoria.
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

/// "Lojas em destaque" depois de busca, filtro e ordenação.
final visibleStoresProvider = Provider.autoDispose<List<StoreListing>>((ref) {
  final state = ref.watch(storesViewModelProvider);
  final catalog = ref.watch(catalogRepositoryProvider);
  final terms = _terms(state.query);
  final stores = catalog.featuredStores().where((s) {
    if (state.categoryId != null &&
        !s.store.categoryIds.contains(state.categoryId)) {
      return false;
    }
    if (terms.isEmpty) return true;
    // A loja também aparece quando a busca é pelo polo dela.
    final hub = s.hubId == null ? null : catalog.hubById(s.hubId!);
    final haystack = normalizeText(
      '${s.name} ${s.segment} ${s.neighborhood} ${s.store.description} '
      '${hub?.name ?? ''} ${hub?.shortName ?? ''}',
    );
    return terms.every(haystack.contains);
  }).toList();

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
