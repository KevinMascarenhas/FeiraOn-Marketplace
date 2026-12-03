import 'package:feiraon/data/repositories/media_repository.dart';
import 'package:feiraon/data/repositories/seed_repository.dart';
import 'package:feiraon/domain/models/app_config.dart';
import 'package:feiraon/domain/models/review.dart';
import 'package:feiraon/domain/models/store.dart';
import 'package:feiraon/ui/store/view_models/store_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

Review _review(int rating) => Review(
  orderId: 'o$rating',
  customerId: 'c1',
  customerName: 'Maria',
  rating: rating,
);

void main() {
  group('ReviewSummary', () {
    test('calcula média e quantidade por estrelas', () {
      final summary = ReviewSummary.of([
        _review(5),
        _review(5),
        _review(4),
        _review(1),
      ]);
      expect(summary.count, 4);
      expect(summary.average, 3.75);
      expect(summary.byStars[5], 2);
      expect(summary.byStars[3], 0);
    });

    test('sem avaliações', () {
      final summary = ReviewSummary.of(const []);
      expect(summary.count, 0);
      expect(summary.average, 0);
    });
  });

  test('HomeConfig lê o documento app_config/home', () {
    final config = HomeConfig.fromMap({
      'heroBanner': {'title': 'Compre local', 'imageUrl': 'https://x/y.jpg'},
      'supportWhatsapp': '75999990000',
    });
    expect(config.heroBanner.title, 'Compre local');
    expect(config.heroBanner.subtitle, isNull);
    expect(config.categoriesCover.imageUrl, isNull);
    expect(config.supportWhatsapp, '75999990000');
  });

  test('MediaRepository reconhece fotos enviadas pelo app', () {
    expect(MediaRepository.isMediaUrl('media:abc'), isTrue);
    expect(MediaRepository.isMediaUrl('https://x/y.jpg'), isFalse);
    expect(MediaRepository.isMediaUrl(null), isFalse);
    expect(MediaRepository.idOf('media:abc'), 'abc');
  });

  test('SeedRepository converte os marcadores de data', () {
    final now = DateTime(2026, 11, 20, 12);
    final out =
        SeedRepository.convert({
              'a': '__now__',
              'b': '__now+60d__',
              'c': ['__now-1d__', 'texto'],
              'd': {'e': 3},
            }, now)
            as Map<String, dynamic>;
    expect(out['a'], now);
    expect(out['b'], now.add(const Duration(days: 60)));
    expect((out['c'] as List).first, now.subtract(const Duration(days: 1)));
    expect((out['c'] as List).last, 'texto');
    expect((out['d'] as Map)['e'], 3);
  });

  test('SeedRepository mantém o dono atual da loja', () {
    final loja = <String, dynamic>{'ownerId': 'demo', 'name': 'King Modas'};
    SeedRepository.keepOwner(loja, 'uid-do-lojista');
    expect(loja['ownerId'], 'uid-do-lojista');

    final nova = <String, dynamic>{'ownerId': 'demo'};
    SeedRepository.keepOwner(nova, null);
    expect(nova['ownerId'], 'demo');
  });

  group('textos de entrega da loja', () {
    const base = Store(id: 's1', ownerId: 'u1', name: 'Loja');

    test('entrega grátis, paga ou só retirada', () {
      expect(deliveryTitle(base), 'Entrega grátis');
      expect(
        deliveryTitle(base.copyWith(deliveryFeeCents: 500)),
        startsWith('Entrega por'),
      );
      expect(
        deliveryTitle(base.copyWith(offersDelivery: false)),
        'Só retirada na loja',
      );
      expect(serviceModeLabel(base), 'Presencial & Delivery');
      expect(
        serviceModeLabel(base.copyWith(offersPickup: false)),
        'Só delivery',
      );
    });
  });
}
