import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../data/repositories/catalog_repository.dart';
import '../../../domain/models/feira_districts.dart';
import '../../../domain/models/listings.dart';

/// Parâmetros com que a busca foi aberta
/// (`/buscar?q=...&categoria=...&aba=lojas`).
typedef SearchArgs = ({String query, String? categoryId, bool showStores});

/// Abas de resultado da busca.
enum SearchTab { products, stores }

enum SearchSort {
  relevance('Mais relevantes', forStores: true),
  lowestPrice('Menor preço'),
  highestPrice('Maior preço'),
  rating('Melhor avaliação', forStores: true),
  mostReviewed('Mais avaliados', forStores: true),
  nearest('Mais próximos', forStores: true);

  const SearchSort(this.label, {this.forStores = false});
  final String label;

  /// Também vale para a aba "Lojas" (preço só existe em produtos).
  final bool forStores;

  /// Opções que fazem sentido na aba.
  static List<SearchSort> optionsFor(SearchTab tab) => tab == SearchTab.stores
      ? values.where((s) => s.forStores).toList()
      : values;
}

/// Filtros do botão "Filtros" (e dos atalhos em chip).
///
/// `null` / vazio = filtro desligado. Preço, desconto e estoque valem só
/// para produtos; o resto vale para produtos (pela loja) e para lojas.
class SearchFilters {
  const SearchFilters({
    this.categoryId,
    this.minPriceCents,
    this.maxPriceCents,
    this.minRating,
    this.minReviews,
    this.maxDistanceKm,
    this.districts = const {},
    this.onlyDiscount = false,
    this.onlyInStock = false,
    this.openNow = false,
    this.delivery = false,
    this.pickup = false,
  });

  final String? categoryId;

  /// Faixa de preço em centavos.
  final int? minPriceCents;
  final int? maxPriceCents;

  /// Nota mínima (ex.: 4.0 = "4 estrelas ou mais").
  final double? minRating;

  /// Quantidade mínima de avaliações.
  final int? minReviews;

  /// Distância máxima da loja (km).
  final double? maxDistanceKm;

  /// Bairros escolhidos, da lista oficial `feiraDistricts` (vazio = todos).
  final Set<String> districts;
  final bool onlyDiscount;
  final bool onlyInStock;

  /// Só lojas abertas agora.
  final bool openNow;

  /// Só lojas que fazem entrega / permitem retirada.
  final bool delivery;
  final bool pickup;

  /// Atalhos em chip da tela de busca.
  static const quickMaxPriceCents = 25000;
  static const quickMaxDistanceKm = 5.0;
  static const quickMinRating = 4.0;

  bool get hasPriceRange => minPriceCents != null || maxPriceCents != null;

  /// Quantos grupos de filtro estão ligados (bolinha do botão "Filtros").
  int get activeCount => [
    categoryId != null,
    hasPriceRange,
    minRating != null,
    minReviews != null,
    maxDistanceKm != null,
    districts.isNotEmpty,
    onlyDiscount,
    onlyInStock,
    openNow,
    delivery,
    pickup,
  ].where((enabled) => enabled).length;

  bool get isEmpty => activeCount == 0;

  /// Filtros que usam dados da loja (distância, bairro, horário, entrega).
  bool get _usesStore =>
      maxDistanceKm != null ||
      districts.isNotEmpty ||
      openNow ||
      delivery ||
      pickup;

  /// Filtros ligados que só existem para produtos.
  bool get hasProductOnlyFilters =>
      hasPriceRange || onlyDiscount || onlyInStock;

  bool matchesStore(StoreListing store) {
    if (categoryId != null && !store.store.categoryIds.contains(categoryId)) {
      return false;
    }
    if (minRating != null && store.rating < minRating!) return false;
    if (minReviews != null && store.reviewCount < minReviews!) return false;
    return _matchesStoreLocation(store);
  }

  bool matchesProduct(ProductListing product, StoreListing? store) {
    if (categoryId != null && product.product.categoryId != categoryId) {
      return false;
    }
    if (minPriceCents != null && product.priceCents < minPriceCents!) {
      return false;
    }
    if (maxPriceCents != null && product.priceCents > maxPriceCents!) {
      return false;
    }
    if (minRating != null && product.rating < minRating!) return false;
    if (minReviews != null && product.reviewCount < minReviews!) return false;
    if (onlyDiscount && !product.hasDiscount) return false;
    if (onlyInStock && !product.product.inStock) return false;
    if (_usesStore) {
      if (store == null) return false;
      return _matchesStoreLocation(store);
    }
    return true;
  }

  bool _matchesStoreLocation(StoreListing store) {
    // Loja sem distância conhecida (0) não entra no filtro de distância.
    if (maxDistanceKm != null &&
        (store.distanceKm <= 0 || store.distanceKm > maxDistanceKm!)) {
      return false;
    }
    if (districts.isNotEmpty &&
        !districts.any((d) => sameDistrict(d, store.district))) {
      return false;
    }
    if (openNow && !store.store.isOpen) return false;
    if (delivery && !store.store.offersDelivery) return false;
    if (pickup && !store.store.offersPickup) return false;
    return true;
  }

  SearchFilters copyWith({
    String? Function()? categoryId,
    int? Function()? minPriceCents,
    int? Function()? maxPriceCents,
    double? Function()? minRating,
    int? Function()? minReviews,
    double? Function()? maxDistanceKm,
    Set<String>? districts,
    bool? onlyDiscount,
    bool? onlyInStock,
    bool? openNow,
    bool? delivery,
    bool? pickup,
  }) => SearchFilters(
    categoryId: categoryId == null ? this.categoryId : categoryId(),
    minPriceCents: minPriceCents == null ? this.minPriceCents : minPriceCents(),
    maxPriceCents: maxPriceCents == null ? this.maxPriceCents : maxPriceCents(),
    minRating: minRating == null ? this.minRating : minRating(),
    minReviews: minReviews == null ? this.minReviews : minReviews(),
    maxDistanceKm: maxDistanceKm == null ? this.maxDistanceKm : maxDistanceKm(),
    districts: districts ?? this.districts,
    onlyDiscount: onlyDiscount ?? this.onlyDiscount,
    onlyInStock: onlyInStock ?? this.onlyInStock,
    openNow: openNow ?? this.openNow,
    delivery: delivery ?? this.delivery,
    pickup: pickup ?? this.pickup,
  );
}

/// Escala da barra "Faixa de preço": passos pequenos nos valores baixos e
/// maiores conforme o preço sobe, para caber de uma camiseta a uma moto.
///
/// Passos: de R$ 10 em R$ 10 até R$ 100, de R$ 50 em R$ 50 até R$ 1.000,
/// de R$ 500 em R$ 500 até R$ 5.000 e, se algum produto custar mais, de
/// R$ 1.000 em R$ 1.000 até cobrir o mais caro. O último ponto é "sem
/// limite" (R$ 5.000,00+).
class PriceScale {
  PriceScale._(this.stopsCents);

  /// [maxProductPriceCents]: preço do produto mais caro do catálogo.
  factory PriceScale.forCatalog(int maxProductPriceCents) {
    final stops = <int>[
      for (var reais = 0; reais <= 100; reais += 10) reais * 100,
      for (var reais = 150; reais <= 1000; reais += 50) reais * 100,
      for (var reais = 1500; reais <= minTopReais; reais += 500) reais * 100,
    ];
    while (stops.last < maxProductPriceCents) {
      stops.add(stops.last + 100000); // + R$ 1.000
    }
    return PriceScale._(List.unmodifiable(stops));
  }

  /// Teto mínimo da barra, mesmo com o catálogo só de itens baratos.
  static const minTopReais = 5000;

  /// Pontos da barra, em centavos, do menor (R$ 0) ao maior.
  final List<int> stopsCents;

  int get lastIndex => stopsCents.length - 1;

  int priceAt(int index) => stopsCents[index.clamp(0, lastIndex)];

  /// Ponto da barra para o preço mínimo (`null` = sem mínimo → 0).
  int indexOfMin(int? cents) {
    if (cents == null) return 0;
    var index = 0;
    for (var i = 0; i <= lastIndex; i++) {
      if (stopsCents[i] <= cents) index = i;
    }
    return index;
  }

  /// Ponto da barra para o preço máximo (`null` = sem máximo → último).
  int indexOfMax(int? cents) {
    if (cents == null) return lastIndex;
    for (var i = 0; i <= lastIndex; i++) {
      if (stopsCents[i] >= cents) return i;
    }
    return lastIndex;
  }

  /// Preço mínimo do filtro (o primeiro ponto desliga o mínimo).
  int? minCentsAt(int index) => index <= 0 ? null : priceAt(index);

  /// Preço máximo do filtro (o último ponto desliga o máximo).
  int? maxCentsAt(int index) => index >= lastIndex ? null : priceAt(index);
}

class SearchState {
  const SearchState({
    this.query = '',
    this.filters = const SearchFilters(),
    this.sort = SearchSort.relevance,
    this.tab = SearchTab.products,
    this.grid = false,
  });

  final String query;
  final SearchFilters filters;
  final SearchSort sort;
  final SearchTab tab;

  /// Resultados de produtos em grade (true) ou lista (false).
  final bool grid;

  String? get categoryId => filters.categoryId;
  bool get hasFilters => !filters.isEmpty;

  SearchState copyWith({
    String? query,
    SearchFilters? filters,
    SearchSort? sort,
    SearchTab? tab,
    bool? grid,
  }) => SearchState(
    query: query ?? this.query,
    filters: filters ?? this.filters,
    sort: sort ?? this.sort,
    tab: tab ?? this.tab,
    grid: grid ?? this.grid,
  );
}

/// ViewModel da busca. Um por combinação de parâmetros da rota.
class SearchViewModel extends Notifier<SearchState> {
  SearchViewModel(this.args);

  final SearchArgs args;

  @override
  SearchState build() => SearchState(
    query: args.query,
    filters: SearchFilters(categoryId: args.categoryId),
    tab: args.showStores ? SearchTab.stores : SearchTab.products,
  );

  SearchFilters get _filters => state.filters;

  void updateQuery(String query) => state = state.copyWith(query: query);

  void selectTab(SearchTab tab) => state = state.copyWith(tab: tab);

  void selectCategory(String? categoryId) => state = state.copyWith(
    filters: _filters.copyWith(categoryId: () => categoryId),
  );

  /// Atalho "Até R$ 250".
  void toggleMaxPrice() {
    final active = _filters.maxPriceCents == SearchFilters.quickMaxPriceCents;
    state = state.copyWith(
      filters: _filters.copyWith(
        minPriceCents: () => null,
        maxPriceCents: () => active ? null : SearchFilters.quickMaxPriceCents,
      ),
    );
  }

  /// Atalho "< 5km".
  void toggleNearOnly() {
    final active = _filters.maxDistanceKm == SearchFilters.quickMaxDistanceKm;
    state = state.copyWith(
      filters: _filters.copyWith(
        maxDistanceKm: () => active ? null : SearchFilters.quickMaxDistanceKm,
      ),
    );
  }

  /// Atalho "4+ estrelas".
  void toggleTopRated() {
    final active = _filters.minRating == SearchFilters.quickMinRating;
    state = state.copyWith(
      filters: _filters.copyWith(
        minRating: () => active ? null : SearchFilters.quickMinRating,
      ),
    );
  }

  void setSort(SearchSort sort) => state = state.copyWith(sort: sort);

  /// Aplica o que foi escolhido na folha "Filtros".
  void apply(SearchFilters filters, SearchSort sort) =>
      state = state.copyWith(filters: filters, sort: sort);

  void setGrid(bool grid) => state = state.copyWith(grid: grid);

  void clearFilters() => state = state.copyWith(filters: const SearchFilters());
}

final searchViewModelProvider = NotifierProvider.autoDispose
    .family<SearchViewModel, SearchState, SearchArgs>(SearchViewModel.new);

/// Produtos que batem com a busca, os filtros e a ordenação.
List<ProductListing> filterProducts(
  CatalogRepository catalog, {
  required String query,
  required SearchFilters filters,
  required SearchSort sort,
}) {
  final results = catalog
      .searchProducts(query: query, categoryId: filters.categoryId)
      .where((p) => filters.matchesProduct(p, catalog.storeById(p.storeId)))
      .toList();

  double distanceOf(ProductListing p) =>
      _distanceKey(catalog.storeById(p.storeId)?.distanceKm);

  switch (sort) {
    case SearchSort.relevance:
      break;
    case SearchSort.lowestPrice:
      results.sort((a, b) => a.priceCents.compareTo(b.priceCents));
    case SearchSort.highestPrice:
      results.sort((a, b) => b.priceCents.compareTo(a.priceCents));
    case SearchSort.rating:
      results.sort(
        (a, b) => _byRating(a.rating, a.reviewCount, b.rating, b.reviewCount),
      );
    case SearchSort.mostReviewed:
      results.sort(
        (a, b) => _byReviews(a.rating, a.reviewCount, b.rating, b.reviewCount),
      );
    case SearchSort.nearest:
      results.sort((a, b) => distanceOf(a).compareTo(distanceOf(b)));
  }
  return results;
}

/// Lojas que batem com a busca, os filtros e a ordenação.
List<StoreListing> filterStores(
  CatalogRepository catalog, {
  required String query,
  required SearchFilters filters,
  required SearchSort sort,
}) {
  final results = catalog
      .searchStores(query: query, categoryId: filters.categoryId)
      .where(filters.matchesStore)
      .toList();

  switch (sort) {
    case SearchSort.rating:
      results.sort(
        (a, b) => _byRating(a.rating, a.reviewCount, b.rating, b.reviewCount),
      );
    case SearchSort.mostReviewed:
      results.sort(
        (a, b) => _byReviews(a.rating, a.reviewCount, b.rating, b.reviewCount),
      );
    case SearchSort.nearest:
      results.sort(
        (a, b) => _distanceKey(a.distanceKm).compareTo(_distanceKey(b.distanceKm)),
      );
    case SearchSort.relevance:
    case SearchSort.lowestPrice:
    case SearchSort.highestPrice:
      break; // preço não se aplica a lojas
  }
  return results;
}

/// Distância para ordenar: desconhecida (0 ou nula) vai para o fim.
double _distanceKey(double? km) =>
    km == null || km <= 0 ? double.infinity : km;

/// Maior nota primeiro; empate = mais avaliações.
int _byRating(double ra, int ca, double rb, int cb) {
  final byRating = rb.compareTo(ra);
  return byRating != 0 ? byRating : cb.compareTo(ca);
}

/// Mais avaliações primeiro; empate = maior nota.
int _byReviews(double ra, int ca, double rb, int cb) {
  final byCount = cb.compareTo(ca);
  return byCount != 0 ? byCount : rb.compareTo(ra);
}

/// Produtos encontrados para os parâmetros da rota.
final searchResultsProvider = Provider.autoDispose
    .family<List<ProductListing>, SearchArgs>((ref, args) {
      final state = ref.watch(searchViewModelProvider(args));
      return filterProducts(
        ref.watch(catalogRepositoryProvider),
        query: state.query,
        filters: state.filters,
        sort: state.sort,
      );
    });

/// Lojas encontradas para os parâmetros da rota.
final storeResultsProvider = Provider.autoDispose
    .family<List<StoreListing>, SearchArgs>((ref, args) {
      final state = ref.watch(searchViewModelProvider(args));
      return filterStores(
        ref.watch(catalogRepositoryProvider),
        query: state.query,
        filters: state.filters,
        sort: state.sort,
      );
    });
