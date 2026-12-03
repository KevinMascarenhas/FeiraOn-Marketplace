import 'package:feiraon/domain/models/feira_districts.dart';
import 'package:feiraon/utils/text_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('bairros de Feira de Santana', () {
    test('são os 50 bairros oficiais, sem repetição', () {
      expect(feiraDistricts, hasLength(50));
      expect(feiraDistricts.map(normalizeText).toSet(), hasLength(50));
    });

    test('estão em ordem alfabética (sem acento)', () {
      final sorted = [...feiraDistricts]
        ..sort((a, b) => normalizeText(a).compareTo(normalizeText(b)));
      expect(feiraDistricts, sorted);
    });

    test('polos comerciais não entram como bairro', () {
      expect(officialDistrict('Feiraguai'), isNull);
      expect(officialDistrict('Boulevard'), isNull);
    });

    test('compara sem acento e sem diferenciar maiúsculas', () {
      expect(sameDistrict('Caseb', 'CASEB'), isTrue);
      expect(sameDistrict(' santa monica ', 'Santa Mônica'), isTrue);
      expect(sameDistrict('Centro', 'Cidade Nova'), isFalse);
      expect(officialDistrict('olhos d\'agua'), "Olhos D'Água");
      expect(officialDistrict('sim'), 'SIM');
    });
  });
}
