import 'order.dart';
import 'product.dart';
import 'store.dart';

/// Modelos de vitrine: juntam a entidade do Firestore (Product, Store...)
/// com as informações que as telas do protótipo exibem (avaliação,
/// distância, selos, preço anterior...).
///
/// Ícones são guardados pelo nome do Material Symbol (ex.: "storefront")
/// e convertidos na UI por `appIcon()` — o domínio não importa Flutter.

/// Tom de cor de um selo / nota, convertido em cores na UI.
enum NoteTone { primary, secondary, neutral, highlight }

/// Linha curta com ícone (ex.: "Pronto em 45 min" | "Retirada no Centro").
class ListingNote {
  const ListingNote({
    required this.icon,
    required this.label,
    this.trailing,
    this.tone = NoteTone.neutral,
  });

  final String icon;
  final String label;
  final String? trailing;
  final NoteTone tone;
}

/// Característica do produto exibida em bloco (ex.: Cabedal: Couro Legítimo).
class ProductSpec {
  const ProductSpec({
    required this.icon,
    required this.label,
    required this.value,
  });

  final String icon;
  final String label;
  final String value;
}

class ProductListing {
  const ProductListing({
    required this.product,
    required this.thumbUrl,
    this.oldPriceCents,
    this.rating = 0,
    this.reviewCount = 0,
    this.categoryLabel = '',
    this.shortInfo,
    this.cardBadge,
    this.searchNote,
    this.boxNote,
    this.favoriteNote,
    this.sizes = const [],
    this.defaultSize,
    this.specs = const [],
  });

  final Product product;

  /// Foto usada nos cards (a galeria completa fica em `product.imageUrls`).
  final String thumbUrl;
  final int? oldPriceCents;
  final double rating;
  final int reviewCount;

  /// Ex.: "Calçados Masculinos e Unissex".
  final String categoryLabel;

  /// Linha de apoio nos cards (ex.: "Tamanhos: 38 ao 43").
  final String? shortInfo;

  /// Selo do card (ex.: "Novo", "Top 1", "Oferta Box").
  final String? cardBadge;

  /// Rodapé do card na busca (ex.: "Pronto em 45 min" | "Retirada no Centro").
  final ListingNote? searchNote;

  /// Nota do card nas ofertas do polo (ex.: "Pronta Entrega no Box").
  final ListingNote? boxNote;

  /// Selo do card em Favoritos (ex.: "Disponível para retirada").
  final ListingNote? favoriteNote;
  final List<String> sizes;
  final String? defaultSize;
  final List<ProductSpec> specs;

  String get id => product.id;
  String get name => product.name;
  String get storeId => product.storeId;
  int get priceCents => product.priceCents;

  bool get hasDiscount =>
      oldPriceCents != null && oldPriceCents! > product.priceCents;

  /// Desconto em % (ex.: 15 para "-15%").
  int? get discountPercent => hasDiscount
      ? ((1 - product.priceCents / oldPriceCents!) * 100).round()
      : null;

  int get savingsCents => hasDiscount ? oldPriceCents! - product.priceCents : 0;
}

class StoreListing {
  const StoreListing({
    required this.store,
    required this.initials,
    required this.segment,
    required this.neighborhood,
    required this.distanceKm,
    this.rating = 0,
    this.reviewCount = 0,
    this.openLabel = 'Aberto agora',
    this.closesAt,
    this.tag,
    this.tagHighlighted = false,
    this.logoBadge,
    this.productCount = 0,
    this.favoritePerk,
    this.icon = 'storefront',
    this.coverUrl,
    this.landmark,
    this.about = '',
    this.hubId,
    this.boxLocation,
    this.boxNote,
  });

  final Store store;

  /// Sigla exibida quando não há logo (ex.: "EC").
  final String initials;

  /// Segmento (ex.: "Artigos esportivos e calçados").
  final String segment;
  final String neighborhood;
  final double distanceKm;
  final double rating;
  final int reviewCount;

  /// Ex.: "Aberto até às 19h".
  final String openLabel;

  /// Ex.: "19:00".
  final String? closesAt;

  /// Selo extra do card de Lojas (ex.: "Entrega Hoje").
  final String? tag;
  final bool tagHighlighted;

  /// Faixa sobre o logo (ex.: "OFICIAL", "BOX 42").
  final String? logoBadge;
  final int productCount;

  /// Rodapé do card em Favoritos (ex.: "Cupom de 10% no 1º pedido").
  final String? favoritePerk;

  /// Ícone usado no avatar da loja em Favoritos e Pedidos.
  final String icon;

  /// Capa usada no card de Favoritos.
  final String? coverUrl;
  final String? landmark;
  final String about;

  /// Polo comercial (ex.: Feiraguai) e posição do box dentro dele.
  final String? hubId;
  final String? boxLocation;
  final String? boxNote;

  String get id => store.id;
  String get name => store.name;

  /// Cópia com a distância até o usuário (calculada pelo GPS).
  StoreListing withDistance(double km) => StoreListing(
    store: store,
    initials: initials,
    segment: segment,
    neighborhood: neighborhood,
    distanceKm: km,
    rating: rating,
    reviewCount: reviewCount,
    openLabel: openLabel,
    closesAt: closesAt,
    tag: tag,
    tagHighlighted: tagHighlighted,
    logoBadge: logoBadge,
    productCount: productCount,
    favoritePerk: favoritePerk,
    icon: icon,
    coverUrl: coverUrl,
    landmark: landmark,
    about: about,
    hubId: hubId,
    boxLocation: boxLocation,
    boxNote: boxNote,
  );

  /// "1,2 km" ou "800m".
  /// Vazio quando a distância não é conhecida (sem a localização do
  /// usuário ou da loja).
  String get distanceLabel => distanceKm <= 0
      ? ''
      : distanceKm < 1
      ? '${(distanceKm * 1000).round()}m'
      : '${distanceKm.toStringAsFixed(1).replaceAll('.', ',')} km';

  /// "Centro • 1,2 km" (ou só "Centro" sem distância).
  String get locationLabel =>
      distanceLabel.isEmpty ? neighborhood : '$neighborhood • $distanceLabel';

  /// Bairro "limpo" para o filtro de localização (sem o ponto de
  /// referência: "Centro • Praça da Bandeira" -> "Centro").
  String get district {
    final fromAddress = store.address?.neighborhood.trim() ?? '';
    if (fromAddress.isNotEmpty) return fromAddress;
    return neighborhood.split('•').first.trim();
  }
}

/// Departamento de um polo comercial (chip com ícone).
class HubDepartment {
  const HubDepartment({required this.label, required this.icon});

  final String label;
  final String icon;
}

/// Polo comercial (Feiraguai, Boulevard, Centro...).
class CommercialHub {
  const CommercialHub({
    required this.id,
    required this.name,
    required this.shortName,
    required this.area,
    required this.coverUrl,
    required this.storeCount,
    required this.segment,
    required this.segmentIcon,
    this.coverCredit,
    this.address = '',
    this.description = '',
    this.rating = 0,
    this.reviewCount = 0,
    this.badge,
    this.openLabel = 'Aberto hoje',
    this.historyLabel,
    this.departments = const [],
    this.offerProductIds = const [],
    this.storeIds = const [],
  });

  final String id;

  /// "Polo Comercial Feiraguai".
  final String name;

  /// "Feiraguai".
  final String shortName;

  /// "Praça da Bandeira • Centro".
  final String area;
  final String coverUrl;

  /// Crédito da foto de capa (ex.: "Foto: Jornal Grande Bahia").
  final String? coverCredit;
  final int storeCount;

  /// "Box, Moda & Eletrônicos".
  final String segment;
  final String segmentIcon;
  final String address;
  final String description;

  /// Nota do polo: média das avaliações das lojas dele (calculada no
  /// `CatalogLoader`), com [reviewCount] avaliações no total.
  final double rating;
  final int reviewCount;

  /// Ex.: "Mais visitado".
  final String? badge;
  final String openLabel;
  final String? historyLabel;
  final List<HubDepartment> departments;
  final List<String> offerProductIds;
  final List<String> storeIds;
}

/// Categoria com contagem de lojas (tela Categorias e atalhos da Home).
class CategorySummary {
  const CategorySummary({
    required this.id,
    required this.name,
    required this.icon,
    required this.storeCount,
    this.tone = NoteTone.primary,
    this.isPopular = false,
    this.fastDelivery = false,
    this.hasDeals = false,
  });

  final String id;
  final String name;
  final String icon;
  final int storeCount;
  final NoteTone tone;
  final bool isPopular;
  final bool fastDelivery;
  final bool hasDeals;

  /// "1 loja" / "12 lojas" / "Nenhuma loja ainda".
  String get storeCountLabel => switch (storeCount) {
    0 => 'Nenhuma loja ainda',
    1 => '1 loja',
    _ => '$storeCount lojas',
  };
}

/// Pedido como aparece em "Meus pedidos".
class OrderListing {
  const OrderListing({
    this.orderId = '',
    required this.number,
    required this.storeId,
    required this.storeName,
    required this.storeIcon,
    required this.storeLocation,
    required this.status,
    required this.productId,
    required this.productName,
    required this.itemDetail,
    required this.imageUrl,
    required this.totalCents,
    required this.paymentLabel,
    required this.dateLabel,
    required this.statusNote,
    this.paymentConfirmed = false,
    this.isPickup = false,
    this.items = const [],
  });

  /// Produtos e quantidades do pedido ("Comprar de novo").
  final List<({String productId, int quantity})> items;

  /// Retirada na loja (true) ou entrega (false).
  final bool isPickup;

  /// Id do documento em `orders` (vazio nos pedidos de demonstração).
  final String orderId;

  /// "#001234".
  final String number;
  final String storeId;
  final String storeName;
  final String storeIcon;

  /// "Centro • Feira de Santana".
  final String storeLocation;
  final OrderStatus status;
  final String productId;
  final String productName;

  /// "Tamanho 40 • 1 unidade".
  final String itemDetail;
  final String imageUrl;
  final int totalCents;

  /// "Pix aprovado" / "Pago via Cartão".
  final String paymentLabel;
  final bool paymentConfirmed;

  /// "Hoje às 14:32".
  final String dateLabel;

  /// "Entrega motoboy até 16:30" / "Recebido com sucesso".
  final String statusNote;

  bool get inProgress => !status.isFinished;

  /// A loja já entregou/separou e falta o cliente confirmar.
  bool get awaitingConfirmation =>
      status == OrderStatus.outForDelivery ||
      status == OrderStatus.readyForPickup;
}
