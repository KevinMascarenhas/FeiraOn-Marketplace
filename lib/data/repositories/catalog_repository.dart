import '../../domain/models/listings.dart';
import '../../domain/models/offer.dart';
import '../../utils/text_utils.dart';
import '../demo/demo_catalog.dart';

/// Vitrine do app (produtos, lojas, polos, categorias e ofertas) no
/// formato que as telas exibem.
///
/// É uma "foto" imutável do catálogo. O `CatalogLoader` monta uma nova a
/// cada mudança no Firestore e o `catalogRepositoryProvider` entrega a
/// mais recente — por isso as telas continuam síncronas e se atualizam
/// sozinhas quando um lojista cadastra ou edita algo.
///
/// Enquanto o Firestore estiver vazio, o app usa [CatalogRepository.demo]
/// (dados do protótipo do Stitch). Para popular o banco com esses mesmos
/// dados, use "Popular dados de demonstração" no Perfil (conta admin).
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
    this.isDemo = false,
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

  /// Catálogo de demonstração (protótipo do Stitch).
  factory CatalogRepository.demo() => CatalogRepository(
    products: DemoCatalog.products,
    stores: DemoCatalog.stores,
    hubs: DemoCatalog.hubs,
    categories: DemoCatalog.categories,
    nearbyStoreIds: DemoCatalog.nearbyStoreIds,
    featuredStoreIds: DemoCatalog.featuredStoreIds,
    nearbyOfferIds: DemoCatalog.nearbyOfferIds,
    storeShowcaseIds: DemoCatalog.storeShowcaseIds,
    isDemo: true,
  );

  /// Catálogo vazio (enquanto o Firestore carrega).
  factory CatalogRepository.empty() => CatalogRepository();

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

  /// `true` quando os dados são os do protótipo (Firestore vazio).
  final bool isDemo;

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

  /// "Lojas próximas" (Home): as de menor distância conhecida.
  List<StoreListing> nearbyStores({int limit = 3}) {
    final fixed = _nearbyStoreIds;
    if (fixed != null) return storesByIds(fixed);
    final sorted = [..._stores]
      ..sort((a, b) => _distanceKey(a).compareTo(_distanceKey(b)));
    return sorted.take(limit).toList();
  }

  /// "Lojas em destaque" (aba Lojas): todas as lojas visíveis.
  List<StoreListing> featuredStores() {
    final fixed = _featuredStoreIds;
    if (fixed != null) return storesByIds(fixed);
    return _stores;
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
