import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/listings.dart';

/// Parâmetros com que a busca foi aberta (`/buscar?q=...&categoria=...`).
typedef SearchArgs = ({String query, String? categoryId});

enum SearchSort {
  relevance('Mais relevantes'),
  lowestPrice('Menor preço'),
  rating('Melhor avaliação');

  const SearchSort(this.label);
  final String label;

  SearchSort get next =>
      SearchSort.values[(index + 1) % SearchSort.values.length];
}

class SearchState {
  const SearchState({
    this.query = '',
    this.categoryId,
    this.underMaxPrice = false,
    this.nearOnly = false,
    this.sort = SearchSort.relevance,
    this.grid = false,
  });

  final String query;
  final String? categoryId;

  /// Filtro "Até R$ 250".
  final bool underMaxPrice;

  /// Filtro "< 5km".
  final bool nearOnly;
  final SearchSort sort;

  /// Resultados em grade (true) ou lista (false).
  final bool grid;

  static const maxPriceCents = 25000;
  static const nearKm = 5.0;

  bool get hasFilters => categoryId != null || underMaxPrice || nearOnly;

  SearchState copyWith({
    String? query,
    String? Function()? categoryId,
    bool? underMaxPrice,
    bool? nearOnly,
    SearchSort? sort,
    bool? grid,
  }) => SearchState(
    query: query ?? this.query,
    categoryId: categoryId == null ? this.categoryId : categoryId(),
    underMaxPrice: underMaxPrice ?? this.underMaxPrice,
    nearOnly: nearOnly ?? this.nearOnly,
    sort: sort ?? this.sort,
    grid: grid ?? this.grid,
  );
}

/// ViewModel da busca. Um por combinação de parâmetros da rota.
class SearchViewModel extends Notifier<SearchState> {
  SearchViewModel(this.args);

  final SearchArgs args;

  @override
  SearchState build() =>
      SearchState(query: args.query, categoryId: args.categoryId);

  void updateQuery(String query) => state = state.copyWith(query: query);

  void selectCategory(String? categoryId) =>
      state = state.copyWith(categoryId: () => categoryId);

  void toggleMaxPrice() =>
      state = state.copyWith(underMaxPrice: !state.underMaxPrice);

  void toggleNearOnly() => state = state.copyWith(nearOnly: !state.nearOnly);

  void cycleSort() => state = state.copyWith(sort: state.sort.next);

  void setGrid(bool grid) => state = state.copyWith(grid: grid);

  void clearFilters() => state = state.copyWith(
    categoryId: () => null,
    underMaxPrice: false,
    nearOnly: false,
  );
}

final searchViewModelProvider = NotifierProvider.autoDispose
    .family<SearchViewModel, SearchState, SearchArgs>(SearchViewModel.new);

/// Resultados da busca para os parâmetros da rota.
final searchResultsProvider = Provider.autoDispose
    .family<List<ProductListing>, SearchArgs>((ref, args) {
      final state = ref.watch(searchViewModelProvider(args));
      final catalog = ref.watch(catalogRepositoryProvider);

      final results = catalog
          .searchProducts(query: state.query, categoryId: state.categoryId)
          .where((p) {
            if (state.underMaxPrice &&
                p.priceCents > SearchState.maxPriceCents) {
              return false;
            }
            if (state.nearOnly) {
              final store = catalog.storeById(p.storeId);
              if (store == null || store.distanceKm > SearchState.nearKm) {
                return false;
              }
            }
            return true;
          })
          .toList();

      switch (state.sort) {
        case SearchSort.relevance:
          break;
        case SearchSort.lowestPrice:
          results.sort((a, b) => a.priceCents.compareTo(b.priceCents));
        case SearchSort.rating:
          results.sort((a, b) => b.rating.compareTo(a.rating));
      }
      return results;
    });
