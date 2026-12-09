import 'package:feiraon/data/catalog/listing_codec.dart';
import 'package:feiraon/data/repositories/catalog_repository.dart';
import 'package:feiraon/domain/models/coordinates.dart';
import 'package:feiraon/domain/models/review.dart';
import 'package:feiraon/ui/search/view_models/search_view_model.dart';
import 'package:feiraon/ui/stores/view_models/stores_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

/// Catálogo pequeno montado direto dos mapas do Firestore.
CatalogRepository _catalog() {
  final stores = [
    ListingCodec.storeFromMap('king', {
      'name': 'King Modas',
      'segment': 'Vestuário masculino e feminino',
      'categoryIds': ['moda'],
      'address': {'street': 'Av. Getúlio Vargas', 'number': '1', 'neighborhood': 'Getúlio Vargas'},
      'latitude': -12.2644, // ~0,8 km do usuário
      'longitude': -38.9597,
      'ratingSum': 14,
      'ratingCount': 3,
    }),
    ListingCodec.storeFromMap('tech', {
      'name': 'Tech Cell',
      'segment': 'Acessórios de celular',
      'categoryIds': ['eletronicos'],
      'address': {'street': 'Rua A', 'number': '2', 'neighborhood': 'Kalilândia'},
      'latitude': -12.3112, // ~6 km do usuário
      'longitude': -38.9597,
      'ratingSum': 7,
      'ratingCount': 2,
    }),
    // Loja cadastrada pelo app: sem distância e sem avaliações.
    ListingCodec.storeFromMap('nova', {
      'name': 'Box da Maria',
      'categoryIds': ['moda', 'beleza'],
      'address': {'street': 'Feiraguai', 'number': '12', 'neighborhood': 'Centro'},
      'ratingCount': 0,
      'ratingSum': 0,
    }),
  ];
  final products = [
    ListingCodec.productFromMap('camisa', {
      'storeId': 'king',
      'storeName': 'King Modas',
      'categoryId': 'moda',
      'name': 'Camisa Polo',
      'priceCents': 8990,
      'stock': 3,
      'ratingSum': 9,
      'ratingCount': 2,
    }),
    ListingCodec.productFromMap('fone', {
      'storeId': 'tech',
      'storeName': 'Tech Cell',
      'categoryId': 'eletronicos',
      'name': 'Fone Bluetooth',
      'priceCents': 15990,
      'stock': 0,
      'ratingSum': 3,
      'ratingCount': 1,
    }),
    ListingCodec.productFromMap('saia', {
      'storeId': 'nova',
      'storeName': 'Box da Maria',
      'categoryId': 'moda',
      'name': 'Saia Midi',
      'priceCents': 4990,
      'stock': 5,
    }),
  ];
  // Usuário na Praça da Bandeira: a distância das lojas sai do GPS.
  return CatalogRepository(
    products: products,
    stores: stores,
  ).withDistancesFrom(const Coordinates(-12.2572, -38.9597));
}

void main() {
  final catalog = _catalog();

  List<String> productIds(SearchFilters filters, {String query = ''}) =>
      filterProducts(
        catalog,
        query: query,
        filters: filters,
        sort: SearchSort.relevance,
      ).map((p) => p.id).toList();

  List<String> storeIds(SearchFilters filters, {String query = ''}) =>
      filterStores(
        catalog,
        query: query,
        filters: filters,
        sort: SearchSort.relevance,
      ).map((s) => s.id).toList();

  group('busca de lojas', () {
    test('encontra loja pelo nome, sem acento', () {
      expect(storeIds(const SearchFilters(), query: 'king'), ['king']);
    });

    test('encontra loja pelo bairro', () {
      expect(storeIds(const SearchFilters(), query: 'kalilandia'), ['tech']);
    });

    test('filtra lojas por categoria', () {
      expect(
        storeIds(const SearchFilters(categoryId: 'moda')),
        unorderedEquals(['king', 'nova']),
      );
    });
  });

  group('filtros', () {
    test('faixa de preço', () {
      expect(
        productIds(
          const SearchFilters(minPriceCents: 5000, maxPriceCents: 10000),
        ),
        ['camisa'],
      );
    });

    test('nota mínima vale para produtos e lojas', () {
      const filters = SearchFilters(minRating: 4);
      expect(productIds(filters), ['camisa']);
      expect(storeIds(filters), ['king']);
    });

    test('distância ignora lojas sem distância conhecida', () {
      const filters = SearchFilters(maxDistanceKm: 5);
      expect(storeIds(filters), ['king']);
      expect(productIds(filters), ['camisa']);
    });

    test('bairro usa o endereço da loja', () {
      expect(
        productIds(const SearchFilters(districts: {'Centro'})),
        ['saia'],
      );
      expect(catalog.districts(), ['Centro', 'Getúlio Vargas', 'Kalilândia']);
    });

    test('só em estoque', () {
      expect(
        productIds(const SearchFilters(onlyInStock: true)),
        isNot(contains('fone')),
      );
    });

    test('conta os grupos de filtro ativos', () {
      expect(const SearchFilters().activeCount, 0);
      expect(
        const SearchFilters(
          minPriceCents: 100,
          maxPriceCents: 200,
          minRating: 4,
          openNow: true,
        ).activeCount,
        3,
      );
    });
  });

  test('ordenar por mais avaliados', () {
    final results = filterStores(
      catalog,
      query: '',
      filters: const SearchFilters(),
      sort: SearchSort.mostReviewed,
    );
    expect(results.map((s) => s.id).toList(), ['king', 'tech', 'nova']);
  });

  group('nota do produto', () {
    test('vem de ratingSum / ratingCount', () {
      final camisa = catalog.productById('camisa')!;
      expect(camisa.rating, 4.5);
      expect(camisa.reviewCount, 2);
    });

    test('produto sem avaliações fica zerado', () {
      final saia = catalog.productById('saia')!;
      expect(saia.rating, 0);
      expect(saia.reviewCount, 0);
    });

    test('ratingCount tem prioridade sobre os campos antigos', () {
      final p = ListingCodec.productFromMap('x', {
        'name': 'X',
        'priceCents': 100,
        'rating': 4.8,
        'reviewCount': 124,
        'ratingSum': 0,
        'ratingCount': 0,
      });
      expect(p.rating, 0);
      expect(p.reviewCount, 0);
    });
  });

  group('filtros da aba Lojas', () {
    List<String> ids(
      SearchFilters filters, {
      String query = '',
      String? categoryId,
    }) => filterStoreList(
      catalog,
      query: query,
      categoryId: categoryId,
      filters: filters,
    ).map((s) => s.id).toList();

    test('sem filtros mostra todas as lojas', () {
      expect(ids(const SearchFilters()), unorderedEquals(['king', 'tech', 'nova']));
    });

    test('filtro de bairro vale para a busca da aba', () {
      const centro = SearchFilters(districts: {'centro'});
      expect(ids(centro), ['nova']);
      expect(ids(centro, query: 'king'), isEmpty);
    });

    test('filtros se somam ao segmento escolhido nos chips', () {
      const nota4 = SearchFilters(minRating: 4);
      expect(ids(nota4, categoryId: 'moda'), ['king']);
      expect(ids(nota4, categoryId: 'eletronicos'), isEmpty);
    });
  });

  group('escala de preço', () {
    final scale = PriceScale.forCatalog(25000); // catálogo até R$ 250

    test('vai de R\$ 0 a pelo menos R\$ 5.000, em passos crescentes', () {
      expect(scale.stopsCents.first, 0);
      expect(scale.stopsCents.last, 500000);
      expect(scale.stopsCents, contains(1000)); // R$ 10
      expect(scale.stopsCents, contains(25000)); // atalho "Até R$ 250"
      expect(scale.stopsCents, contains(150000)); // R$ 1.500
      expect(scale.stopsCents, isNot(contains(1500))); // R$ 15 não é ponto
    });

    test('cresce até cobrir o produto mais caro', () {
      final big = PriceScale.forCatalog(1250000); // R$ 12.500
      expect(big.stopsCents.last, 1300000);
    });

    test('pontas da barra desligam o filtro', () {
      expect(scale.minCentsAt(0), isNull);
      expect(scale.maxCentsAt(scale.lastIndex), isNull);
      expect(scale.indexOfMin(null), 0);
      expect(scale.indexOfMax(null), scale.lastIndex);
    });

    test('preço do filtro volta para o ponto certo da barra', () {
      final i = scale.indexOfMax(SearchFilters.quickMaxPriceCents);
      expect(scale.maxCentsAt(i), SearchFilters.quickMaxPriceCents);
      // Fora dos pontos: mínimo arredonda para baixo, máximo para cima.
      expect(scale.priceAt(scale.indexOfMin(1234)), 1000);
      expect(scale.priceAt(scale.indexOfMax(1234)), 2000);
    });
  });

  test('ReviewTarget.fromSlug converte a rota', () {
    expect(ReviewTarget.fromSlug('produto'), ReviewTarget.product);
    expect(ReviewTarget.fromSlug('loja'), ReviewTarget.store);
    expect(ReviewTarget.fromSlug('outra'), isNull);
  });
}
