import '../../utils/text_utils.dart';

/// Bairros oficiais de Feira de Santana (50), em ordem alfabética.
///
/// Fontes: Lei Complementar Municipal nº 018/2004 (44 bairros, art. 3º) e
/// Lei Complementar nº 075/2013 (6 bairros novos: CIS Norte, Chaparral,
/// Mantiba, Pedra Ferrada, Registro e Vale do Jacuípe).
///
/// Usado no filtro "Bairro" da busca e no cadastro da loja, para que o
/// bairro gravado na loja bata com o filtro. Polos comerciais (Feiraguai,
/// Boulevard...) não são bairros e ficam de fora: têm filtro próprio.
const feiraDistricts = <String>[
  '35º BI',
  'Aeroporto',
  'Asa Branca',
  'Aviário',
  'Baraúna',
  'Brasília',
  'Calumbi',
  'Campo do Gado Novo',
  'Campo Limpo',
  'Capuchinhos',
  'CASEB',
  'Centro',
  'Chácara São Cosme',
  'Chaparral',
  'Cidade Nova',
  'CIS',
  'CIS Norte',
  'Conceição',
  'Cruzeiro',
  'Gabriela',
  'Jardim Acácia',
  'Jardim Cruzeiro',
  'Lagoa Grande',
  'Lagoa Salgada',
  'Limoeiro',
  'Mangabeira',
  'Mantiba',
  'Muchila',
  'Nova Esperança',
  'Novo Horizonte',
  "Olhos D'Água",
  'Pampalona',
  'Papagaio',
  'Parque Getúlio Vargas',
  'Parque Ipê',
  'Pedra do Descanso',
  'Pedra Ferrada',
  'Ponto Central',
  'Queimadinha',
  'Registro',
  'Rua Nova',
  'Santa Mônica',
  'Santo Antônio dos Prazeres',
  'São João',
  'Serraria Brasil',
  'SIM',
  'Sobradinho',
  'Subaé',
  'Tomba',
  'Vale do Jacuípe',
];

/// Mesmo bairro, sem diferença de acento ou maiúsculas
/// ("Caseb" == "CASEB", "Olhos D'agua" == "Olhos D'Água").
bool sameDistrict(String a, String b) =>
    normalizeText(a.trim()) == normalizeText(b.trim());

/// Nome oficial do bairro informado, ou `null` se não for um dos oficiais.
String? officialDistrict(String name) {
  for (final district in feiraDistricts) {
    if (sameDistrict(district, name)) return district;
  }
  return null;
}
