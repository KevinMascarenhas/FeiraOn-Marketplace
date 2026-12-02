import 'package:feiraon/domain/models/price_alert.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PriceAlert.decide', () {
    const alert = PriceAlert(productId: 'p1', targetPriceCents: 8000);

    test('não avisa enquanto o preço está acima do alvo', () {
      expect(alert.decide(9000), PriceAlertAction.none);
    });

    test('avisa quando o preço chega ao alvo ou fica abaixo', () {
      expect(alert.decide(8000), PriceAlertAction.notify);
      expect(alert.decide(7500), PriceAlertAction.notify);
    });

    test('não repete o aviso para o mesmo preço, só se cair mais', () {
      const alerted = PriceAlert(
        productId: 'p1',
        targetPriceCents: 8000,
        alertedPriceCents: 7500,
      );
      expect(alerted.decide(7500), PriceAlertAction.none);
      expect(alerted.decide(7800), PriceAlertAction.none);
      expect(alerted.decide(7000), PriceAlertAction.notify);
    });

    test('libera o alerta quando o preço volta para cima do alvo', () {
      const alerted = PriceAlert(
        productId: 'p1',
        targetPriceCents: 8000,
        alertedPriceCents: 7500,
      );
      expect(alerted.decide(9000), PriceAlertAction.reset);
    });

    test('ignora preço zerado (produto ainda carregando)', () {
      expect(alert.decide(0), PriceAlertAction.none);
    });
  });

  group('PriceAlert.fromFavorite', () {
    test('lê o alerta do favorito de produto', () {
      final alert = PriceAlert.fromFavorite({
        'kind': 'product',
        'refId': 'p1',
        'targetPriceCents': 8000,
        'alertedPriceCents': 7900,
      });
      expect(alert?.productId, 'p1');
      expect(alert?.targetPriceCents, 8000);
      expect(alert?.alertedPriceCents, 7900);
    });

    test('favorito sem alerta ou de loja não tem alerta', () {
      expect(
        PriceAlert.fromFavorite({'kind': 'product', 'refId': 'p1'}),
        isNull,
      );
      expect(
        PriceAlert.fromFavorite({
          'kind': 'store',
          'refId': 's1',
          'targetPriceCents': 8000,
        }),
        isNull,
      );
    });
  });

  group('PriceAlert.suggestions', () {
    test('sugere 5%, 10% e 20% abaixo, em reais inteiros', () {
      expect(PriceAlert.suggestions(9990), [9400, 8900, 7900]);
    });

    test('abaixo de R\$ 10 mantém os centavos', () {
      expect(PriceAlert.suggestions(500), [475, 450, 400]);
    });

    test('sem sugestões para preço muito baixo', () {
      expect(PriceAlert.suggestions(1), isEmpty);
    });
  });
}
