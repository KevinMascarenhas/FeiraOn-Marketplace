import 'address.dart';

/// Loja / barraca de um lojista — coleção `stores/{storeId}`.
class Store {
  const Store({
    required this.id,
    required this.ownerId,
    required this.name,
    this.description = '',
    this.logoUrl,
    this.bannerUrl,
    this.whatsapp,
    this.address,
    this.categoryIds = const [],
    this.offersDelivery = true,
    this.offersPickup = true,
    this.deliveryFeeCents = 0,
    this.minOrderCents = 0,
    this.isOpen = true,
    this.isActive = true,
    this.ratingAverage = 0,
    this.ratingCount = 0,
    this.createdAt,
  });

  final String id;
  final String ownerId;
  final String name;
  final String description;
  final String? logoUrl;
  final String? bannerUrl;
  final String? whatsapp;
  final Address? address;
  final List<String> categoryIds;
  final bool offersDelivery;
  final bool offersPickup;
  final int deliveryFeeCents;
  final int minOrderCents;

  /// Aberta agora (o lojista liga/desliga no painel).
  final bool isOpen;

  /// Aprovada e visível no app (moderação).
  final bool isActive;
  final double ratingAverage;
  final int ratingCount;
  final DateTime? createdAt;

  factory Store.fromMap(String id, Map<String, dynamic> map) => Store(
    id: id,
    ownerId: map['ownerId'] as String? ?? '',
    name: map['name'] as String? ?? '',
    description: map['description'] as String? ?? '',
    logoUrl: map['logoUrl'] as String?,
    bannerUrl: map['bannerUrl'] as String?,
    whatsapp: map['whatsapp'] as String?,
    address: map['address'] == null
        ? null
        : Address.fromMap(map['address'] as Map<String, dynamic>),
    categoryIds: List<String>.from(map['categoryIds'] as List? ?? const []),
    offersDelivery: map['offersDelivery'] as bool? ?? true,
    offersPickup: map['offersPickup'] as bool? ?? true,
    deliveryFeeCents: (map['deliveryFeeCents'] as num?)?.toInt() ?? 0,
    minOrderCents: (map['minOrderCents'] as num?)?.toInt() ?? 0,
    isOpen: map['isOpen'] as bool? ?? true,
    isActive: map['isActive'] as bool? ?? true,
    ratingAverage: _average(map),
    ratingCount: (map['ratingCount'] as num?)?.toInt() ?? 0,
    createdAt: map['createdAt'] as DateTime?,
  );

  /// A média vem de `ratingSum / ratingCount` (somados a cada avaliação);
  /// `ratingAverage` fica para documentos antigos. Sem avaliações, a nota
  /// é 0 (nada de média sem avaliação por trás).
  static double _average(Map<String, dynamic> map) {
    final count = (map['ratingCount'] as num?)?.toInt() ?? 0;
    if (count == 0) return 0;
    final sum = map['ratingSum'] as num?;
    if (sum != null && count > 0) return sum / count;
    return (map['ratingAverage'] as num?)?.toDouble() ?? 0;
  }

  Store copyWith({
    String? id,
    String? name,
    String? description,
    String? logoUrl,
    String? bannerUrl,
    String? whatsapp,
    Address? address,
    List<String>? categoryIds,
    bool? offersDelivery,
    bool? offersPickup,
    int? deliveryFeeCents,
    int? minOrderCents,
    bool? isOpen,
    bool? isActive,
  }) => Store(
    id: id ?? this.id,
    ownerId: ownerId,
    name: name ?? this.name,
    description: description ?? this.description,
    logoUrl: logoUrl ?? this.logoUrl,
    bannerUrl: bannerUrl ?? this.bannerUrl,
    whatsapp: whatsapp ?? this.whatsapp,
    address: address ?? this.address,
    categoryIds: categoryIds ?? this.categoryIds,
    offersDelivery: offersDelivery ?? this.offersDelivery,
    offersPickup: offersPickup ?? this.offersPickup,
    deliveryFeeCents: deliveryFeeCents ?? this.deliveryFeeCents,
    minOrderCents: minOrderCents ?? this.minOrderCents,
    isOpen: isOpen ?? this.isOpen,
    isActive: isActive ?? this.isActive,
    ratingAverage: ratingAverage,
    ratingCount: ratingCount,
    createdAt: createdAt,
  );

  Map<String, dynamic> toMap() => {
    'ownerId': ownerId,
    'name': name,
    'description': description,
    'logoUrl': logoUrl,
    'bannerUrl': bannerUrl,
    'whatsapp': whatsapp,
    'address': address?.toMap(),
    'categoryIds': categoryIds,
    'offersDelivery': offersDelivery,
    'offersPickup': offersPickup,
    'deliveryFeeCents': deliveryFeeCents,
    'minOrderCents': minOrderCents,
    'isOpen': isOpen,
    'isActive': isActive,
    'ratingAverage': ratingAverage,
    'ratingCount': ratingCount,
    'createdAt': createdAt,
  };
}
