import 'package:feiraon/data/catalog/listing_codec.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Nota do produto', () {
    test('sem avaliações a nota é 0, mesmo com nota antiga no documento', () {
      expect(ListingCodec.productRating({'rating': 4.8}), 0);
      expect(ListingCodec.productReviewCount({'rating': 4.8}), 0);
    });

    test('vem de ratingSum / ratingCount', () {
      expect(
        ListingCodec.productRating({'ratingSum': 19, 'ratingCount': 4}),
        4.75,
      );
    });
  });

  test('loja sem avaliações tem nota 0, mesmo com média antiga gravada', () {
    final store = ListingCodec.storeFromMap('s1', {
      'ownerId': 'u1',
      'name': 'Loja',
      'ratingAverage': 4.8,
      'ratingCount': 0,
    });
    expect(store.rating, 0);
    expect(store.reviewCount, 0);
  });
}
