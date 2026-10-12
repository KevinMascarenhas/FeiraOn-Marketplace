/// Categoria de produto (Hortifruti, Carnes, Laticínios, Artesanato...) —
/// coleção `categories/{categoryId}`, mantida pela administração.
///
/// Chamada de `ProductCategory` (e não `Category`) para não conflitar com
/// a anotação `Category` do pacote `flutter/foundation`.
class ProductCategory {
  const ProductCategory({
    required this.id,
    required this.name,
    this.iconName,
    this.imageUrl,
    this.sortOrder = 0,
    this.isActive = true,
  });

  final String id;
  final String name;

  /// Nome de um ícone Material (ex.: "eco", "set_meal") mapeado na UI.
  final String? iconName;
  final String? imageUrl;
  final int sortOrder;
  final bool isActive;

  factory ProductCategory.fromMap(String id, Map<String, dynamic> map) =>
      ProductCategory(
        id: id,
        name: map['name'] as String? ?? '',
        iconName: map['iconName'] as String?,
        imageUrl: map['imageUrl'] as String?,
        sortOrder: (map['sortOrder'] as num?)?.toInt() ?? 0,
        isActive: map['isActive'] as bool? ?? true,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'iconName': iconName,
        'imageUrl': imageUrl,
        'sortOrder': sortOrder,
        'isActive': isActive,
      };
}
