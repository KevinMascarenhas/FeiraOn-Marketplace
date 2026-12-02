import '../../domain/models/listings.dart';
import '../../domain/models/offer.dart';
import '../../domain/models/product.dart';
import '../../domain/models/store.dart';
import '../../utils/text_utils.dart';

/// Converte os documentos do Firestore nos modelos de vitrine
/// (`ProductListing`, `StoreListing`, `CommercialHub`, `CategorySummary`)
/// e vice-versa (usado pelo seed de dados de demonstração).
///
/// Os campos extras de vitrine (nota, distância, selos...) ficam no mesmo
/// documento da entidade. Todos são opcionais: um produto cadastrado pelo
/// lojista no app só tem os campos do `Product` e mesmo assim aparece.
abstract final class ListingCodec {
  // ---------------------------------------------------------------------
  // Produtos
  // ---------------------------------------------------------------------

  /// Monta o card do produto. Se houver [offer] válida, o preço do card
  /// (e do carrinho) passa a ser o da oferta e o preço normal vira o
  /// "de R$ ..." riscado.
  static ProductListing productFromMap(
    String id,
    Map<String, dynamic> map, {
    Offer? offer,
    String categoryLabel = '',
  }) {
    var product = Product.fromMap(id, map);
    int? oldPrice;
    if (offer != null) {
      oldPrice = offer.originalPriceCents;
      product = product.copyWith(priceCents: offer.offerPriceCents);
    }
    return ProductListing(
      product: product,
      thumbUrl: map['thumbUrl'] as String? ?? product.mainImage ?? '',
      oldPriceCents: oldPrice,
      rating: productRating(map),
      reviewCount: productReviewCount(map),
      categoryLabel: map['categoryLabel'] as String? ?? categoryLabel,
      shortInfo: map['shortInfo'] as String?,
      cardBadge:
          map['cardBadge'] as String? ?? (offer != null ? 'Oferta' : null),
      searchNote: _noteFromMap(map['searchNote']),
      boxNote: _noteFromMap(map['boxNote']),
      favoriteNote: _noteFromMap(map['favoriteNote']),
      sizes: List<String>.from(map['sizes'] as List? ?? const []),
      defaultSize: map['defaultSize'] as String?,
      specs: [
        for (final spec in map['specs'] as List? ?? const [])
          if (spec is Map)
            ProductSpec(
              icon: spec['icon'] as String? ?? 'info',
              label: spec['label'] as String? ?? '',
              value: spec['value'] as String? ?? '',
            ),
      ],
    );
  }

  /// Nota do produto: `ratingSum / ratingCount`, somados a cada avaliação
  /// (`products/{id}/reviews`). `rating`/`reviewCount` só valem para
  /// documentos antigos; uma nota sem nenhuma avaliação por trás vira 0
  /// (a tela mostra "Esse produto ainda não possui avaliações").
  static double productRating(Map<String, dynamic> map) {
    final count = (map['ratingCount'] as num?)?.toInt();
    if (count != null) {
      final sum = (map['ratingSum'] as num?)?.toDouble() ?? 0;
      return count > 0 ? sum / count : 0;
    }
    final legacyCount = (map['reviewCount'] as num?)?.toInt() ?? 0;
    if (legacyCount == 0) return 0;
    return (map['rating'] as num?)?.toDouble() ?? 0;
  }

  static int productReviewCount(Map<String, dynamic> map) =>
      (map['ratingCount'] as num?)?.toInt() ??
      (map['reviewCount'] as num?)?.toInt() ??
      0;

  /// Campos de vitrine do produto (o seed junta com `Product.toMap()`).
  static Map<String, dynamic> productExtrasToMap(ProductListing listing) => {
    'thumbUrl': listing.thumbUrl,
    'rating': listing.rating,
    'reviewCount': listing.reviewCount,
    'categoryLabel': listing.categoryLabel,
    'shortInfo': listing.shortInfo,
    'cardBadge': listing.cardBadge,
    'searchNote': _noteToMap(listing.searchNote),
    'boxNote': _noteToMap(listing.boxNote),
    'favoriteNote': _noteToMap(listing.favoriteNote),
    'sizes': listing.sizes,
    'defaultSize': listing.defaultSize,
    'specs': [
      for (final spec in listing.specs)
        {'icon': spec.icon, 'label': spec.label, 'value': spec.value},
    ],
  };

  // ---------------------------------------------------------------------
  // Lojas
  // ---------------------------------------------------------------------

  static StoreListing storeFromMap(
    String id,
    Map<String, dynamic> map, {
    int? productCount,
  }) {
    final store = Store.fromMap(id, map);
    return StoreListing(
      store: store,
      initials: map['initials'] as String? ?? initialsOf(store.name),
      segment: map['segment'] as String? ?? store.description,
      neighborhood:
          map['neighborhood'] as String? ??
          store.address?.neighborhood ??
          'Feira de Santana',
      // A distância nunca vem do banco: é calculada pelo GPS do usuário
      // (`CatalogRepository.withDistancesFrom`).
      distanceKm: 0,
      rating: store.ratingAverage,
      reviewCount: store.ratingCount,
      openLabel:
          map['openLabel'] as String? ??
          (store.isOpen ? 'Aberto agora' : 'Fechado agora'),
      closesAt: map['closesAt'] as String?,
      tag: map['tag'] as String?,
      tagHighlighted: map['tagHighlighted'] as bool? ?? false,
      logoBadge: map['logoBadge'] as String?,
      productCount: productCount ?? (map['productCount'] as num?)?.toInt() ?? 0,
      favoritePerk: map['favoritePerk'] as String?,
      icon: map['icon'] as String? ?? 'storefront',
      coverUrl: map['coverUrl'] as String? ?? store.bannerUrl,
      landmark: map['landmark'] as String?,
      about: map['about'] as String? ?? store.description,
      hubId: store.hubId,
      boxLocation: map['boxLocation'] as String?,
      boxNote: map['boxNote'] as String?,
    );
  }

  static Map<String, dynamic> storeExtrasToMap(
    StoreListing listing, {
    bool isFeatured = false,
    int sortOrder = 0,
  }) => {
    'initials': listing.initials,
    'segment': listing.segment,
    'neighborhood': listing.neighborhood,
    'distanceKm': listing.distanceKm,
    'openLabel': listing.openLabel,
    'closesAt': listing.closesAt,
    'tag': listing.tag,
    'tagHighlighted': listing.tagHighlighted,
    'logoBadge': listing.logoBadge,
    'productCount': listing.productCount,
    'favoritePerk': listing.favoritePerk,
    'icon': listing.icon,
    'coverUrl': listing.coverUrl,
    'landmark': listing.landmark,
    'about': listing.about,
    'hubId': listing.hubId,
    'boxLocation': listing.boxLocation,
    'boxNote': listing.boxNote,
    'isFeatured': isFeatured,
    'sortOrder': sortOrder,
  };

  // ---------------------------------------------------------------------
  // Polos comerciais (`hubs/{hubId}`)
  // ---------------------------------------------------------------------

  static CommercialHub hubFromMap(String id, Map<String, dynamic> map) =>
      CommercialHub(
        id: id,
        name: map['name'] as String? ?? '',
        shortName: map['shortName'] as String? ?? map['name'] as String? ?? '',
        area: map['area'] as String? ?? '',
        coverUrl: map['coverUrl'] as String? ?? '',
        coverCredit: map['coverCredit'] as String?,
        storeCount: (map['storeCount'] as num?)?.toInt() ?? 0,
        segment: map['segment'] as String? ?? '',
        segmentIcon: map['segmentIcon'] as String? ?? 'storefront',
        address: map['address'] as String? ?? '',
        description: map['description'] as String? ?? '',
        rating: (map['rating'] as num?)?.toDouble() ?? 0,
        reviewCount: (map['reviewCount'] as num?)?.toInt() ?? 0,
        badge: map['badge'] as String?,
        openLabel: map['openLabel'] as String? ?? 'Aberto hoje',
        historyLabel: map['historyLabel'] as String?,
        departments: [
          for (final d in map['departments'] as List? ?? const [])
            if (d is Map)
              HubDepartment(
                label: d['label'] as String? ?? '',
                icon: d['icon'] as String? ?? 'storefront',
              ),
        ],
        offerProductIds: List<String>.from(
          map['offerProductIds'] as List? ?? const [],
        ),
        storeIds: List<String>.from(map['storeIds'] as List? ?? const []),
      );

  static Map<String, dynamic> hubToMap(
    CommercialHub hub, {
    int sortOrder = 0,
  }) => {
    'name': hub.name,
    'shortName': hub.shortName,
    'area': hub.area,
    'coverUrl': hub.coverUrl,
    'coverCredit': hub.coverCredit,
    'storeCount': hub.storeCount,
    'segment': hub.segment,
    'segmentIcon': hub.segmentIcon,
    'address': hub.address,
    'description': hub.description,
    'rating': hub.rating,
    'reviewCount': hub.reviewCount,
    'badge': hub.badge,
    'openLabel': hub.openLabel,
    'historyLabel': hub.historyLabel,
    'departments': [
      for (final d in hub.departments) {'label': d.label, 'icon': d.icon},
    ],
    'offerProductIds': hub.offerProductIds,
    'storeIds': hub.storeIds,
    'sortOrder': sortOrder,
  };

  // ---------------------------------------------------------------------
  // Categorias (`categories/{categoryId}`)
  // ---------------------------------------------------------------------

  static CategorySummary categoryFromMap(
    String id,
    Map<String, dynamic> map, {
    int? storeCount,
  }) => CategorySummary(
    id: id,
    name: map['name'] as String? ?? '',
    icon: map['iconName'] as String? ?? 'category',
    storeCount: storeCount ?? (map['storeCount'] as num?)?.toInt() ?? 0,
    tone: _toneFromName(map['tone'] as String?) ?? NoteTone.primary,
    isPopular: map['isPopular'] as bool? ?? false,
    fastDelivery: map['fastDelivery'] as bool? ?? false,
    hasDeals: map['hasDeals'] as bool? ?? false,
  );

  static Map<String, dynamic> categoryToMap(
    CategorySummary category, {
    int sortOrder = 0,
  }) => {
    'name': category.name,
    'iconName': category.icon,
    'sortOrder': sortOrder,
    'isActive': true,
    'storeCount': category.storeCount,
    'tone': category.tone.name,
    'isPopular': category.isPopular,
    'fastDelivery': category.fastDelivery,
    'hasDeals': category.hasDeals,
  };

  // ---------------------------------------------------------------------
  // Auxiliares
  // ---------------------------------------------------------------------

  /// "Esporte & Cia" -> "EC"; "Feira" -> "FE".
  static String initialsOf(String name) {
    final words = normalizeText(name)
        .toUpperCase()
        .split(RegExp(r'[^A-Z0-9]+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return '?';
    if (words.length == 1) {
      final w = words.first;
      return w.length >= 2 ? w.substring(0, 2) : w;
    }
    return '${words[0][0]}${words[1][0]}';
  }

  static ListingNote? _noteFromMap(Object? value) {
    if (value is! Map) return null;
    final label = value['label'] as String?;
    if (label == null || label.isEmpty) return null;
    return ListingNote(
      icon: value['icon'] as String? ?? 'info',
      label: label,
      trailing: value['trailing'] as String?,
      tone: _toneFromName(value['tone'] as String?) ?? NoteTone.neutral,
    );
  }

  static Map<String, dynamic>? _noteToMap(ListingNote? note) => note == null
      ? null
      : {
          'icon': note.icon,
          'label': note.label,
          'trailing': note.trailing,
          'tone': note.tone.name,
        };

  static NoteTone? _toneFromName(String? name) {
    for (final tone in NoteTone.values) {
      if (tone.name == name) return tone;
    }
    return null;
  }
}
