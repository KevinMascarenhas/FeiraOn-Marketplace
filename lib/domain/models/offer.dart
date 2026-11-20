/// Oferta com prazo de validade publicada pelo lojista para um produto —
/// coleção `offers/{offerId}` (ver docs/entidades-e-dados.md, seção 3.6).
class Offer {
  const Offer({
    required this.id,
    required this.storeId,
    required this.storeName,
    required this.productId,
    required this.productName,
    required this.title,
    required this.originalPriceCents,
    required this.offerPriceCents,
    required this.categoryId,
    required this.startsAt,
    required this.endsAt,
    this.imageUrl,
    this.description = '',
    this.isActive = true,
    this.createdAt,
  });

  final String id;
  final String storeId;
  final String storeName;
  final String productId;
  final String productName;
  final String? imageUrl;

  /// Ex.: "Queima de estoque", "Leve 3 pague 2".
  final String title;
  final String description;
  final int originalPriceCents;
  final int offerPriceCents;
  final String categoryId;
  final DateTime startsAt;
  final DateTime endsAt;

  /// O lojista pode pausar a oferta.
  final bool isActive;
  final DateTime? createdAt;

  /// A oferta só vale se está ativa e dentro do período.
  bool isValidAt(DateTime now) =>
      isActive &&
      !now.isBefore(startsAt) &&
      now.isBefore(endsAt) &&
      offerPriceCents < originalPriceCents;

  /// Desconto em % (ex.: 15 para "-15%").
  int get discountPercent => originalPriceCents <= 0
      ? 0
      : ((1 - offerPriceCents / originalPriceCents) * 100).round();

  factory Offer.fromMap(String id, Map<String, dynamic> map) => Offer(
    id: id,
    storeId: map['storeId'] as String? ?? '',
    storeName: map['storeName'] as String? ?? '',
    productId: map['productId'] as String? ?? '',
    productName: map['productName'] as String? ?? '',
    imageUrl: map['imageUrl'] as String?,
    title: map['title'] as String? ?? '',
    description: map['description'] as String? ?? '',
    originalPriceCents: (map['originalPriceCents'] as num?)?.toInt() ?? 0,
    offerPriceCents: (map['offerPriceCents'] as num?)?.toInt() ?? 0,
    categoryId: map['categoryId'] as String? ?? '',
    startsAt: map['startsAt'] as DateTime? ?? DateTime(2000),
    endsAt: map['endsAt'] as DateTime? ?? DateTime(2000),
    isActive: map['isActive'] as bool? ?? true,
    createdAt: map['createdAt'] as DateTime?,
  );

  Map<String, dynamic> toMap() => {
    'storeId': storeId,
    'storeName': storeName,
    'productId': productId,
    'productName': productName,
    'imageUrl': imageUrl,
    'title': title,
    'description': description,
    'originalPriceCents': originalPriceCents,
    'offerPriceCents': offerPriceCents,
    'categoryId': categoryId,
    'startsAt': startsAt,
    'endsAt': endsAt,
    'isActive': isActive,
    'createdAt': createdAt,
  };

  Offer copyWith({
    String? title,
    String? description,
    int? originalPriceCents,
    int? offerPriceCents,
    DateTime? startsAt,
    DateTime? endsAt,
    bool? isActive,
  }) => Offer(
    id: id,
    storeId: storeId,
    storeName: storeName,
    productId: productId,
    productName: productName,
    imageUrl: imageUrl,
    title: title ?? this.title,
    description: description ?? this.description,
    originalPriceCents: originalPriceCents ?? this.originalPriceCents,
    offerPriceCents: offerPriceCents ?? this.offerPriceCents,
    categoryId: categoryId,
    startsAt: startsAt ?? this.startsAt,
    endsAt: endsAt ?? this.endsAt,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt,
  );
}
