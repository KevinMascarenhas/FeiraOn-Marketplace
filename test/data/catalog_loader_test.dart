import 'package:feiraon/data/catalog/catalog_loader.dart';
import 'package:feiraon/data/catalog/listing_codec.dart';
import 'package:feiraon/data/repositories/catalog_repository.dart';
import 'package:feiraon/domain/models/listings.dart';
import 'package:feiraon/domain/models/product.dart';
import 'package:feiraon/domain/models/store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 11, 20, 10);

  CatalogDoc store(
    String id, {
    String? hubId,
    List<String> cats = const [],
    bool featured = false,
  }) => (
        id: id,
        data: {
          'ownerId': 'u-$id',
          'name': 'Loja $id',
          'isActive': true,
          'categoryIds': cats,
          'neighborhood': 'Centro',
          'distanceKm': 1.5,
          'hubId': ?hubId,
          if (featured) 'isFeatured': true,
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

    test('contagens gravadas no banco são ignoradas (só dados reais)', () {
      final catalog = CatalogLoader.build(
        stores: [store('s1', hubId: 'feiraguai')],
        products: const [],
        offers: const [],
        categories: [category],
        hubs: const [
          (
            id: 'feiraguai',
            data: <String, dynamic>{
              'name': 'Feiraguai',
              'storeCount': 120,
              'rating': 4.8,
              'storeIds': ['s1', 'loja-que-nao-existe'],
            },
          ),
        ],
        now: now,
      );

      // Categoria sem lojas: 0, e não o 99 gravado.
      expect(catalog.categoryById('hortifruti')!.storeCount, 0);
      final hub = catalog.hubById('feiraguai')!;
      expect(hub.storeIds, ['s1']);
      expect(hub.storeCount, 1);
      expect(hub.rating, 0);
      expect(hub.reviewCount, 0);
    });

    test('Lojas em destaque mostra todas as lojas, destaques primeiro', () {
      List<String> featuredIds(List<CatalogDoc> stores) => CatalogLoader.build(
        stores: stores,
        products: const [],
        offers: const [],
        categories: const [],
        hubs: const [],
        now: now,
      ).featuredStores().map((s) => s.id).toList();

      // Loja cadastrada pelo app (sem isFeatured) não some da lista.
      final ids = featuredIds([
        store('nova'),
        store('s1', featured: true),
        store('s2'),
      ]);
      expect(ids.first, 's1');
      expect(ids, unorderedEquals(['s1', 'nova', 's2']));
      // Sem nenhuma loja em destaque, todas aparecem.
      expect(featuredIds([store('a'), store('b')]), unorderedEquals(['a', 'b']));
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
    test('produto sobrevive à ida e volta pelo Firestore', () {
      const original = ProductListing(
        product: Product(
          id: 'p1',
          storeId: 's1',
          storeName: 'Loja',
          categoryId: 'moda',
          name: 'Tênis Casual',
          priceCents: 19990,
          imageUrls: ['https://img/1.jpg'],
          stock: 3,
        ),
        thumbUrl: 'https://img/thumb.jpg',
        rating: 4.8,
        reviewCount: 12,
        sizes: ['38', '39'],
        searchNote: ListingNote(
          icon: 'bolt',
          label: 'Pronto em 45 min',
          tone: NoteTone.primary,
        ),
        specs: [ProductSpec(icon: 'layers', label: 'Couro', value: 'Sim')],
      );
      final map = {
        ...original.product.toMap(),
        ...ListingCodec.productExtrasToMap(original),
      };
      final back = ListingCodec.productFromMap(original.id, map);

      expect(back.name, original.name);
      expect(back.rating, original.rating);
      expect(back.sizes, original.sizes);
      expect(back.specs.length, 1);
      expect(back.searchNote?.label, 'Pronto em 45 min');
      expect(back.searchNote?.tone, NoteTone.primary);
    });

    test('loja sobrevive à ida e volta pelo Firestore', () {
      const original = StoreListing(
        store: Store(id: 's1', ownerId: 'u1', name: 'Esporte & Cia'),
        initials: 'EC',
        segment: 'Artigos esportivos',
        neighborhood: 'Centro',
        distanceKm: 1.2,
        logoBadge: 'OFICIAL',
      );
      final map = {
        ...original.store.toMap(),
        ...ListingCodec.storeExtrasToMap(original),
      };
      final back = ListingCodec.storeFromMap(original.id, map);

      expect(back.name, original.name);
      expect(back.segment, original.segment);
      // A distância não é gravada: vem do GPS do usuário.
      expect(back.distanceKm, 0);
      expect(back.logoBadge, original.logoBadge);
    });

    test('média da loja vem de ratingSum / ratingCount', () {
      final back = ListingCodec.storeFromMap('s1', {
        'ownerId': 'u1',
        'name': 'Loja',
        'ratingSum': 9,
        'ratingCount': 2,
        'ratingAverage': 1.0,
      });
      expect(back.rating, 4.5);
      expect(back.reviewCount, 2);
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
    test('catálogo vazio não tem dados fixos', () {
      final empty = CatalogRepository.empty();
      expect(empty.isEmpty, isTrue);
      expect(empty.nearbyStores(), isEmpty);
      expect(empty.categories(), isEmpty);
    });

    test('busca ignora acentos e maiúsculas', () {
      final catalog = CatalogLoader.build(
        stores: [store('s1')],
        products: [product('p1', 's1', 1000)],
        offers: const [],
        categories: [category],
        hubs: const [],
        now: now,
      );
      expect(catalog.searchProducts(query: 'PRODUTO P1'), hasLength(1));
      expect(catalog.searchProducts(query: 'hortifrúti'), hasLength(1));
      expect(catalog.searchProducts(query: 'nada'), isEmpty);
    });
  });
}
