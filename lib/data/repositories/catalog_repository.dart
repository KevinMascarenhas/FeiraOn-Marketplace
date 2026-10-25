import '../../domain/models/listings.dart';
import '../../utils/text_utils.dart';
import '../demo/demo_catalog.dart';

/// Vitrine do app (produtos, lojas, polos, categorias e pedidos) no
/// formato que as telas exibem.
///
/// Por enquanto lê os dados de demonstração copiados do protótipo
/// (`DemoCatalog`). Para usar o Firestore, mantenha estes métodos e troque
/// a implementação por consultas aos repositórios de produtos e lojas.
class CatalogRepository {
  const CatalogRepository();

  // --- Produtos ---
  List<ProductListing> allProducts() => DemoCatalog.products;

  ProductListing? productById(String id) =>
      _firstWhereOrNull(DemoCatalog.products, (p) => p.id == id);

  List<ProductListing> productsByIds(Iterable<String> ids) =>
      ids.map(productById).whereType<ProductListing>().toList();

  List<ProductListing> nearbyOffers() =>
      productsByIds(DemoCatalog.nearbyOfferIds);

  /// Produtos da loja, com a vitrine do protótipo primeiro.
  List<ProductListing> productsOfStore(String storeId) {
    final showcase = DemoCatalog.storeShowcaseIds[storeId];
    if (showcase != null) return productsByIds(showcase);
    return DemoCatalog.products.where((p) => p.storeId == storeId).toList();
  }

  /// Busca por nome, loja ou bairro (sem acento e sem diferenciar
  /// maiúsculas), com filtro opcional de categoria.
  List<ProductListing> searchProducts({String query = '', String? categoryId}) {
    final terms = normalizeText(
      query,
    ).split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    return DemoCatalog.products.where((listing) {
      if (categoryId != null && listing.product.categoryId != categoryId) {
        return false;
      }
      if (terms.isEmpty) return true;
      final store = storeById(listing.storeId);
      final haystack = normalizeText(
        '${listing.name} ${listing.product.storeName} '
        '${store?.neighborhood ?? ''} ${listing.categoryLabel}',
      );
      return terms.every(haystack.contains);
    }).toList();
  }

  // --- Lojas ---
  List<StoreListing> allStores() => DemoCatalog.stores;

  StoreListing? storeById(String id) =>
      _firstWhereOrNull(DemoCatalog.stores, (s) => s.id == id);

  List<StoreListing> storesByIds(Iterable<String> ids) =>
      ids.map(storeById).whereType<StoreListing>().toList();

  List<StoreListing> nearbyStores() => storesByIds(DemoCatalog.nearbyStoreIds);

  List<StoreListing> featuredStores() =>
      storesByIds(DemoCatalog.featuredStoreIds);

  // --- Polos comerciais ---
  List<CommercialHub> hubs() => DemoCatalog.hubs;

  CommercialHub? hubById(String id) =>
      _firstWhereOrNull(DemoCatalog.hubs, (h) => h.id == id);

  // --- Categorias ---
  List<CategorySummary> categories() => DemoCatalog.categories;

  CategorySummary? categoryById(String id) =>
      _firstWhereOrNull(DemoCatalog.categories, (c) => c.id == id);

  // --- Pedidos e favoritos do usuário de demonstração ---
  List<OrderListing> orders() => DemoCatalog.orders;

  Set<String> initialFavoriteProductIds() => DemoCatalog.favoriteProductIds;

  Set<String> initialFavoriteStoreIds() => DemoCatalog.favoriteStoreIds;

  static T? _firstWhereOrNull<T>(List<T> items, bool Function(T) test) {
    for (final item in items) {
      if (test(item)) return item;
    }
    return null;
  }
}
