import 'package:feiraon/data/catalog/catalog_loader.dart';
import 'package:feiraon/data/catalog/listing_codec.dart';
import 'package:feiraon/data/demo/demo_catalog.dart';
import 'package:feiraon/data/repositories/catalog_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 11, 20, 10);

  CatalogDoc store(String id, {String? hubId, List<String> cats = const []}) =>
      (
        id: id,
        data: {
          'ownerId': 'u-$id',
          'name': 'Loja $id',
          'isActive': true,
          'categoryIds': cats,
          'neighborhood': 'Centro',
          'distanceKm': 1.5,
          'hubId': ?hubId,
        },
      );

  CatalogDoc product(String id, String storeId, int price) => (
    id: id,
    data: {
      'storeId': storeId,
      'storeName': 'Loja $storeId',
      'categoryId': 'hortifruti',
      'name': 'Produto $id',
      'priceCents': price,
      'stock': 5,
      'isActive': true,
      'imageUrls': ['https://img/$id.jpg'],
    },
  );

  CatalogDoc offer(
    String id,
    String productId,
    int original,
    int price, {
    bool active = true,
    DateTime? endsAt,
  }) => (
    id: id,
    data: {
      'storeId': 's1',
      'productId': productId,
      'productName': 'Produto $productId',
      'title': 'Oferta',
      'originalPriceCents': original,
      'offerPriceCents': price,
      'categoryId': 'hortifruti',
      'startsAt': now.subtract(const Duration(days: 1)),
      'endsAt': endsAt ?? now.add(const Duration(days: 3)),
      'isActive': active,
    },
  );

  const category = (
    id: 'hortifruti',
    data: <String, dynamic>{
      'name': 'Hortifruti',
      'iconName': 'eco',
      'sortOrder': 0,
      'isActive': true,
      'storeCount': 99,
    },
  );

  group('CatalogLoader.build', () {
    test('aplica a oferta válida no preço do card e no carrinho', () {
      final catalog = CatalogLoader.build(
        stores: [store('s1')],
        products: [product('p1', 's1', 1000)],
        offers: [offer('o1', 'p1', 1000, 800)],
        categories: [category],
        hubs: const [],
        now: now,
      );

      final listing = catalog.productById('p1')!;
      expect(listing.priceCents, 800);
      expect(listing.product.priceCents, 800);
      expect(listing.oldPriceCents, 1000);
      expect(listing.discountPercent, 20);
      expect(catalog.nearbyOffers().map((p) => p.id), ['p1']);
    });

    test('ignora ofertas pausadas ou vencidas', () {
      final catalog = CatalogLoader.build(
        stores: [store('s1')],
        products: [product('p1', 's1', 1000), product('p2', 's1', 500)],
        offers: [
          offer('o1', 'p1', 1000, 800, active: false),
          offer('o2', 'p2', 500, 400, endsAt: now),
        ],
        categories: [category],
        hubs: const [],
        now: now,
      );

      expect(catalog.productById('p1')!.hasDiscount, isFalse);
      expect(catalog.productById('p2')!.priceCents, 500);
      expect(catalog.nearbyOffers(), isEmpty);
    });

    test('esconde produtos de lojas inativas e conta produtos por loja', () {
      final catalog = CatalogLoader.build(
        stores: [
          store('s1', cats: ['hortifruti']),
        ],
        products: [product('p1', 's1', 1000), product('p2', 'sumiu', 500)],
        offers: const [],
        categories: [category],
        hubs: const [],
        now: now,
      );

      expect(catalog.allProducts().map((p) => p.id), ['p1']);
      expect(catalog.storeById('s1')!.productCount, 1);
      // Contagem real substitui o número salvo na categoria.
      expect(catalog.categoryById('hortifruti')!.storeCount, 1);
      expect(catalog.productById('p1')!.categoryLabel, 'Hortifruti');
    });

    test('polo sem lista de lojas usa as lojas com o mesmo hubId', () {
      final catalog = CatalogLoader.build(
        stores: [
          store('s1', hubId: 'feiraguai'),
          store('s2'),
        ],
        products: const [],
        offers: const [],
        categories: const [],
        hubs: const [
          (id: 'feiraguai', data: <String, dynamic>{'name': 'Feiraguai'}),
        ],
        now: now,
      );

      expect(catalog.hubById('feiraguai')!.storeIds, ['s1']);
    });

    test('Firestore vazio gera catálogo vazio', () {
      final catalog = CatalogLoader.build(
        stores: const [],
        products: const [],
        offers: const [],
        categories: const [],
        hubs: const [],
      );
      expect(catalog.isEmpty, isTrue);
    });
  });

  group('ListingCodec', () {
    test('produto do protótipo sobrevive à ida e volta pelo Firestore', () {
      final original = DemoCatalog.products.first;
      final map = {
        ...original.product.toMap(),
        ...ListingCodec.productExtrasToMap(original),
      };
      final back = ListingCodec.productFromMap(original.id, map);

      expect(back.name, original.name);
      expect(back.rating, original.rating);
      expect(back.sizes, original.sizes);
      expect(back.specs.length, original.specs.length);
      expect(back.searchNote?.label, original.searchNote?.label);
      expect(back.searchNote?.tone, original.searchNote?.tone);
    });

    test('loja do protótipo sobrevive à ida e volta pelo Firestore', () {
      final original = DemoCatalog.stores.first;
      final map = {
        ...original.store.toMap(),
        ...ListingCodec.storeExtrasToMap(original),
      };
      final back = ListingCodec.storeFromMap(original.id, map);

      expect(back.name, original.name);
      expect(back.segment, original.segment);
      expect(back.distanceKm, original.distanceKm);
      expect(back.logoBadge, original.logoBadge);
    });

    test('loja cadastrada no app (sem campos de vitrine) tem padrões', () {
      final back = ListingCodec.storeFromMap('x', {
        'ownerId': 'u1',
        'name': 'Barraca da Dona Maria',
        'isOpen': false,
        'address': {
          'street': 'Av. Getúlio Vargas',
          'number': '10',
          'neighborhood': 'Centro',
        },
      });

      expect(back.initials, 'BD');
      expect(back.neighborhood, 'Centro');
      expect(back.openLabel, 'Fechado agora');
      expect(back.distanceLabel, '');
      expect(back.locationLabel, 'Centro');
    });

    test('initialsOf', () {
      expect(ListingCodec.initialsOf('Esporte & Cia'), 'EC');
      expect(ListingCodec.initialsOf('Feira'), 'FE');
      expect(ListingCodec.initialsOf('  '), '?');
    });
  });

  group('CatalogRepository', () {
    test('catálogo demo tem dados e é marcado como demo', () {
      final demo = CatalogRepository.demo();
      expect(demo.isDemo, isTrue);
      expect(demo.isEmpty, isFalse);
      expect(demo.nearbyStores(), isNotEmpty);
    });

    test('busca ignora acentos e maiúsculas', () {
      final demo = CatalogRepository.demo();
      final results = demo.searchProducts(query: 'TENIS');
      expect(results, isNotEmpty);
      expect(
        results.any((p) => p.name.toLowerCase().contains('tênis')),
        isTrue,
      );
    });
  });
}
