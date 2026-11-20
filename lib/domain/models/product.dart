import '../../utils/text_utils.dart';

/// Unidade de venda do produto.
enum ProductUnit {
  unit('un'),
  kg('kg'),
  gram('g'),
  liter('L'),
  bunch('maço'),
  dozen('dz');

  const ProductUnit(this.label);
  final String label;

  static ProductUnit fromName(String? value) => ProductUnit.values.firstWhere(
    (u) => u.name == value,
    orElse: () => ProductUnit.unit,
  );
}

/// Produto à venda — coleção raiz `products/{productId}`.
///
/// Fica na raiz (e não dentro de `stores`) para permitir busca e filtro
/// por categoria entre todas as lojas. `storeName` é desnormalizado para
/// exibir o card sem ler a loja.
class Product {
  const Product({
    required this.id,
    required this.storeId,
    required this.storeName,
    required this.categoryId,
    required this.name,
    required this.priceCents,
    this.description = '',
    this.imageUrls = const [],
    this.unit = ProductUnit.unit,
    this.stock = 0,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String storeId;
  final String storeName;
  final String categoryId;
  final String name;
  final String description;

  /// Preço em centavos (R$ 12,50 = 1250).
  final int priceCents;
  final List<String> imageUrls;
  final ProductUnit unit;
  final int stock;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get inStock => stock > 0;
  String? get mainImage => imageUrls.isEmpty ? null : imageUrls.first;

  factory Product.fromMap(String id, Map<String, dynamic> map) => Product(
    id: id,
    storeId: map['storeId'] as String? ?? '',
    storeName: map['storeName'] as String? ?? '',
    categoryId: map['categoryId'] as String? ?? '',
    name: map['name'] as String? ?? '',
    description: map['description'] as String? ?? '',
    priceCents: (map['priceCents'] as num?)?.toInt() ?? 0,
    imageUrls: List<String>.from(map['imageUrls'] as List? ?? const []),
    unit: ProductUnit.fromName(map['unit'] as String?),
    stock: (map['stock'] as num?)?.toInt() ?? 0,
    isActive: map['isActive'] as bool? ?? true,
    createdAt: map['createdAt'] as DateTime?,
    updatedAt: map['updatedAt'] as DateTime?,
  );

  Product copyWith({
    String? id,
    String? storeId,
    String? storeName,
    String? categoryId,
    String? name,
    String? description,
    int? priceCents,
    List<String>? imageUrls,
    ProductUnit? unit,
    int? stock,
    bool? isActive,
  }) => Product(
    id: id ?? this.id,
    storeId: storeId ?? this.storeId,
    storeName: storeName ?? this.storeName,
    categoryId: categoryId ?? this.categoryId,
    name: name ?? this.name,
    description: description ?? this.description,
    priceCents: priceCents ?? this.priceCents,
    imageUrls: imageUrls ?? this.imageUrls,
    unit: unit ?? this.unit,
    stock: stock ?? this.stock,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );

  Map<String, dynamic> toMap() => {
    'storeId': storeId,
    'storeName': storeName,
    'categoryId': categoryId,
    'name': name,
    'description': description,
    'priceCents': priceCents,
    'imageUrls': imageUrls,
    'unit': unit.name,
    'stock': stock,
    'isActive': isActive,
    'searchKeywords': buildSearchKeywords(name),
    'createdAt': createdAt,
    'updatedAt': updatedAt,
  };
}
