const _accents = {
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'í': 'i',
  'ì': 'i',
  'î': 'i',
  'ï': 'i',
  'ó': 'o',
  'ò': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ç': 'c',
  'ñ': 'n',
};

/// Minúsculas e sem acentos: "Feijão Verde" -> "feijao verde".
String normalizeText(String input) {
  final lower = input.toLowerCase().trim();
  final buffer = StringBuffer();
  for (final char in lower.split('')) {
    buffer.write(_accents[char] ?? char);
  }
  return buffer.toString();
}

/// Gera as palavras-chave de busca de um produto.
///
/// O Firestore não tem busca textual, então salvamos no documento
/// todos os prefixos (>= 2 letras) de cada palavra do nome. A busca usa
/// `where('searchKeywords', arrayContains: termo)`.
/// Ex.: "Queijo Coalho" -> [qu, que, quei, queij, queijo, co, coa, ...]
List<String> buildSearchKeywords(String name) {
  final words = normalizeText(
    name,
  ).split(RegExp(r'[^a-z0-9]+')).where((w) => w.length >= 2);
  final keywords = <String>{};
  for (final word in words) {
    for (var i = 2; i <= word.length; i++) {
      keywords.add(word.substring(0, i));
    }
  }
  return keywords.toList();
}
