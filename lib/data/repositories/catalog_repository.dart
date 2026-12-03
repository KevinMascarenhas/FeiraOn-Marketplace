import '../../domain/models/coordinates.dart';
import '../../domain/models/listings.dart';
import '../../domain/models/offer.dart';
import '../../utils/text_utils.dart';

/// Vitrine do app (produtos, lojas, polos, categorias e ofertas) no
/// formato que as telas exibem.
///
/// É uma "foto" imutável do catálogo. O `CatalogLoader` monta uma nova a
/// cada mudança no Firestore e o `catalogRepositoryProvider` entrega a
/// mais recente — por isso as telas continuam síncronas e se atualizam
/// sozinhas quando um lojista cadastra ou edita algo.
///
/// Não há dados fixos no app: tudo vem do Firestore (para popular o banco,
/// veja `tools/seed/README.md`).
class CatalogRepository {
  CatalogRepository({
    List<ProductListing> products = const [],
    List<StoreListing> stores = const [],
    List<CommercialHub> hubs = const [],
    List<CategorySummary> categories = const [],
    List<Offer> offers = const [],
    List<String>? nearbyStoreIds,
    List<String>? featuredStoreIds,
    List<String>? nearbyOfferIds,
    Map<String, List<String>> storeShowcaseIds = const {},
  }) : _products = products,
       _stores = stores,
       _hubs = hubs,
       _categories = categories,
       _offers = offers,
       _nearbyStoreIds = nearbyStoreIds,
       _featuredStoreIds = featuredStoreIds,
       _nearbyOfferIds = nearbyOfferIds,
       _storeShowcaseIds = storeShowcaseIds,
       _productById = {for (final p in products) p.id: p},
       _storeById = {for (final s in stores) s.id: s};

  /// Catálogo vazio (enquanto o Firestore carrega).
  factory CatalogRepository.empty() => CatalogRepository();

  /// Mesmo catálogo, com a distância de cada loja até [origin] (posição do
  /// usuário). Lojas sem localização ficam com distância 0 (desconhecida).
  CatalogRepository withDistancesFrom(Coordinates origin) => CatalogRepository(
    products: _products,
    stores: [
      for (final s in _stores)
        s.withDistance(s.store.location?.distanceKmTo(origin) ?? 0),
    ],
    hubs: _hubs,
    categories: _categories,
    offers: _offers,
    nearbyStoreIds: _nearbyStoreIds,
    featuredStoreIds: _featuredStoreIds,
    nearbyOfferIds: _nearbyOfferIds,
    storeShowcaseIds: _storeShowcaseIds,
  );

  final List<ProductListing> _products;
  final List<StoreListing> _stores;
  final List<CommercialHub> _hubs;
  final List<CategorySummary> _categories;
  final List<Offer> _offers;
  final List<String>? _nearbyStoreIds;
  final List<String>? _featuredStoreIds;
  final List<String>? _nearbyOfferIds;
  final Map<String, List<String>> _storeShowcaseIds;
  final Map<String, ProductListing> _productById;
  final Map<String, StoreListing> _storeById;

  bool get isEmpty => _products.isEmpty && _stores.isEmpty;

  // --- Produtos ---
  List<ProductListing> allProducts() => _products;

  ProductListing? productById(String id) => _productById[id];

  List<ProductListing> productsByIds(Iterable<String> ids) =>
      ids.map(productById).whereType<ProductListing>().toList();

  /// "Ofertas perto de você": produtos com desconto, das lojas mais
  /// próximas primeiro.
  List<ProductListing> nearbyOffers({int limit = 10}) {
    final fixed = _nearbyOfferIds;
    if (fixed != null) return productsByIds(fixed);
    final discounted = _products.where((p) => p.hasDiscount).toList()
      ..sort(
        (a, b) => _distanceOf(a.storeId).compareTo(_distanceOf(b.storeId)),
      );
    return discounted.take(limit).toList();
  }

  /// Produtos da loja, com a vitrine definida primeiro.
  List<ProductListing> productsOfStore(String storeId) {
    final showcase = _storeShowcaseIds[storeId];
    if (showcase != null) return productsByIds(showcase);
    return _products.where((p) => p.storeId == storeId).toList();
  }

  /// Busca por nome, loja, bairro ou categoria (sem acento e sem
  /// diferenciar maiúsculas), com filtro opcional de categoria.
  List<ProductListing> searchProducts({String query = '', String? categoryId}) {
    final terms = normalizeText(
      query,
    ).split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    return _products.where((listing) {
      if (categoryId != null && listing.product.categoryId != categoryId) {
        return false;
      }
      if (terms.isEmpty) return true;
      final store = storeById(listing.storeId);
      final haystack = normalizeText(
        '${listing.name} ${listing.product.storeName} '
        '${store?.neighborhood ?? ''} ${listing.categoryLabel} '
        '${categoryById(listing.product.categoryId)?.name ?? ''}',
      );
      return terms.every(haystack.contains);
    }).toList();
  }

  /// Maior preço do catálogo (limite da barra de preço dos filtros).
  int maxProductPriceCents() =>
      _products.fold(0, (max, p) => p.priceCents > max ? p.priceCents : max);

  // --- Ofertas ---

  /// Ofertas válidas agora (ativas e dentro do prazo).
  List<Offer> activeOffers() {
    final now = DateTime.now();
    return _offers.where((o) => o.isValidAt(now)).toList();
  }

  // --- Lojas ---
  List<StoreListing> allStores() => _stores;

  StoreListing? storeById(String id) => _storeById[id];

  List<StoreListing> storesByIds(Iterable<String> ids) =>
      ids.map(storeById).whereType<StoreListing>().toList();

  /// Busca de lojas por nome, segmento, bairro, descrição ou categoria
  /// (sem acento e sem diferenciar maiúsculas), com filtro opcional de
  /// categoria.
  List<StoreListing> searchStores({String query = '', String? categoryId}) {
    final terms = normalizeText(
      query,
    ).split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    return _stores.where((listing) {
      if (categoryId != null &&
          !listing.store.categoryIds.contains(categoryId)) {
        return false;
      }
      if (terms.isEmpty) return true;
      final categories = listing.store.categoryIds
          .map(categoryById)
          .whereType<CategorySummary>()
          .map((c) => c.name)
          .join(' ');
      final haystack = normalizeText(
        '${listing.name} ${listing.segment} ${listing.neighborhood} '
        '${listing.store.description} ${listing.landmark ?? ''} $categories',
      );
      return terms.every(haystack.contains);
    }).toList();
  }

  /// Bairros com lojas, em ordem alfabética (filtro de localização).
  List<String> districts() {
    final names = {
      for (final s in _stores)
        if (s.district.isNotEmpty) s.district,
    }.toList()
      ..sort((a, b) => normalizeText(a).compareTo(normalizeText(b)));
    return names;
  }

  /// "Lojas próximas" (Home): lojas a até [maxKm] do usuário, da mais
  /// perto para a mais longe. Sem a localização do usuário (distâncias
  /// desconhecidas), a lista fica vazia.
  List<StoreListing> nearbyStores({int limit = 10, double maxKm = 2}) {
    final fixed = _nearbyStoreIds;
    if (fixed != null) return storesByIds(fixed);
    final near = [
      for (final s in _stores)
        if (s.distanceKm > 0 && s.distanceKm <= maxKm) s,
    ]..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return near.take(limit).toList();
  }

  /// "Lojas em destaque" (aba Lojas): todas as lojas visíveis, com as
  /// marcadas `isFeatured` primeiro (na ordem delas) e as demais depois.
  ///
  /// O `isFeatured` só muda a ordem, nunca esconde loja: lojas cadastradas
  /// pelo app não têm o campo e precisam aparecer na lista e na busca.
  List<StoreListing> featuredStores() {
    final fixed = _featuredStoreIds;
    if (fixed == null || fixed.isEmpty) return List.of(_stores);
    final first = storesByIds(fixed);
    final firstIds = {for (final s in first) s.id};
    return [
      ...first,
      for (final s in _stores)
        if (!firstIds.contains(s.id)) s,
    ];
  }

  // --- Polos comerciais ---
  List<CommercialHub> hubs() => _hubs;

  CommercialHub? hubById(String id) {
    for (final hub in _hubs) {
      if (hub.id == id) return hub;
    }
    return null;
  }

  // --- Categorias ---
  List<CategorySummary> categories() => _categories;

  CategorySummary? categoryById(String id) {
    for (final category in _categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  double _distanceOf(String storeId) {
    final store = storeById(storeId);
    return store == null ? double.infinity : _distanceKey(store);
  }

  /// Lojas sem distância conhecida (0) vão para o fim da lista.
  static double _distanceKey(StoreListing s) =>
      s.distanceKm <= 0 ? double.infinity : s.distanceKm;
}
