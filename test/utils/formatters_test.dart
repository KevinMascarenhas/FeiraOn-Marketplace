import 'package:feiraon/domain/models/offer.dart';
import 'package:feiraon/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseCents', () {
    test('aceita os formatos que o lojista digita', () {
      expect(parseCents('12,50'), 1250);
      expect(parseCents('12.50'), 1250);
      expect(parseCents('12'), 1200);
      expect(parseCents('12,5'), 1250);
      expect(parseCents('R\$ 1.234,56'), 123456);
      expect(parseCents('1.234'), 123400);
      expect(parseCents('0,99'), 99);
    });

    test('devolve null para texto sem número', () {
      expect(parseCents(''), isNull);
      expect(parseCents('abc'), isNull);
    });
  });

  test('centsToInput', () {
    expect(centsToInput(1250), '12,50');
    expect(centsToInput(5), '0,05');
    expect(centsToInput(0), '0,00');
  });

  group('Offer', () {
    final start = DateTime(2026, 11, 1);
    final offer = Offer(
      id: 'o1',
      storeId: 's1',
      storeName: 'Loja',
      productId: 'p1',
      productName: 'Produto',
      title: 'Oferta',
      originalPriceCents: 1000,
      offerPriceCents: 850,
      categoryId: 'moda',
      startsAt: start,
      endsAt: start.add(const Duration(days: 10)),
    );

    test('vale só dentro do período e se estiver ativa', () {
      expect(offer.isValidAt(start), isTrue);
      expect(
        offer.isValidAt(start.subtract(const Duration(seconds: 1))),
        isFalse,
      );
      expect(offer.isValidAt(start.add(const Duration(days: 10))), isFalse);
      expect(offer.copyWith(isActive: false).isValidAt(start), isFalse);
      expect(offer.copyWith(offerPriceCents: 1000).isValidAt(start), isFalse);
    });

    test('calcula o desconto', () {
      expect(offer.discountPercent, 15);
    });
  });
}
