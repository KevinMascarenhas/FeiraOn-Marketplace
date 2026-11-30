import 'package:feiraon/data/repositories/catalog_repository.dart';
import 'package:feiraon/domain/models/coordinates.dart';
import 'package:feiraon/domain/models/listings.dart';
import 'package:feiraon/domain/models/store.dart';
import 'package:feiraon/ui/reviews/view_models/reviews_view_model.dart';
import 'package:feiraon/utils/documents.dart';
import 'package:flutter_test/flutter_test.dart';

StoreListing _store(String id, {double? lat, double? lng}) => StoreListing(
  store: Store(
    id: id,
    ownerId: 'u1',
    name: 'Loja $id',
    latitude: lat,
    longitude: lng,
  ),
  initials: 'LJ',
  segment: '',
  neighborhood: 'Centro',
  distanceKm: 0,
);

void main() {
  group('CPF e CNPJ', () {
    test('confere os dígitos verificadores', () {
      expect(isValidCpf('529.982.247-25'), isTrue);
      expect(isValidCpf('529.982.247-24'), isFalse);
      expect(isValidCpf('111.111.111-11'), isFalse);
      expect(isValidCnpj('11.222.333/0001-81'), isTrue);
      expect(isValidCnpj('11.222.333/0001-82'), isFalse);
      expect(formatDocument('11222333000181'), '11.222.333/0001-81');
    });
  });

  group('Lojas próximas', () {
    // Praça da Bandeira, no Centro de Feira de Santana.
    const user = Coordinates(-12.2572, -38.9597);

    test('distância em km entre dois pontos', () {
      const nearby = Coordinates(-12.2662, -38.9597); // ~1 km ao sul
      expect(user.distanceKmTo(nearby), closeTo(1.0, 0.05));
    });

    test('só lojas a até 2 km, da mais perto à mais longe', () {
      final catalog = CatalogRepository(
        stores: [
          _store('longe', lat: -12.30, lng: -38.96), // ~4,7 km
          _store('perto', lat: -12.2580, lng: -38.9597), // ~90 m
          _store('meio', lat: -12.2700, lng: -38.9597), // ~1,4 km
          _store('sem-local'),
        ],
      ).withDistancesFrom(user);

      final near = catalog.nearbyStores(maxKm: 2);
      expect(near.map((s) => s.id), ['perto', 'meio']);
      expect(catalog.storeById('sem-local')!.distanceKm, 0);
    });

    test('sem a localização do usuário a lista fica vazia', () {
      final catalog = CatalogRepository(
        stores: [_store('perto', lat: -12.2580, lng: -38.9597)],
      );
      expect(catalog.nearbyStores(), isEmpty);
    });
  });

  test('filtro de período das avaliações', () {
    final now = DateTime(2026, 11, 29);
    expect(
      ReviewPeriod.week.includes(DateTime(2026, 11, 25), now: now),
      isTrue,
    );
    expect(
      ReviewPeriod.week.includes(DateTime(2026, 11, 10), now: now),
      isFalse,
    );
    expect(ReviewPeriod.all.includes(DateTime(2020), now: now), isTrue);
    expect(ReviewPeriod.month.includes(null, now: now), isTrue);
  });
}
