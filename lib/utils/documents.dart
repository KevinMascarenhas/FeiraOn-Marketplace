/// Validação e máscara de CPF e CNPJ (numérico e alfanumérico).
///
/// Desde 31/07/2026 a Receita Federal também emite CNPJ alfanumérico: as 12
/// primeiras posições podem ter letras maiúsculas (A-Z) e as 2 últimas
/// (dígitos verificadores) continuam numéricas. O cálculo segue o módulo 11,
/// com cada caractere valendo o seu código ASCII menos 48 ('0' = 0,
/// 'A' = 17...), o que mantém o resultado dos CNPJs só com números.
library;

/// Só os números de um texto ("123.456.789-09" -> "12345678909").
String onlyDigits(String value) => value.replaceAll(RegExp(r'\D'), '');

/// Só os caracteres que contam no documento (números e letras), em
/// maiúsculas: "12.abc.345/01de-35" -> "12ABC34501DE35".
String normalizeDocument(String value) =>
    value.toUpperCase().replaceAll(RegExp(r'[^0-9A-Z]'), '');

bool isValidCpf(String value) {
  final raw = normalizeDocument(value);
  if (!RegExp(r'^\d{11}$').hasMatch(raw)) return false;
  final d = raw.split('').map(int.parse).toList();
  if (d.every((x) => x == d.first)) return false;
  int check(int length) {
    var sum = 0;
    for (var i = 0; i < length; i++) {
      sum += d[i] * (length + 1 - i);
    }
    final rest = (sum * 10) % 11;
    return rest == 10 ? 0 : rest;
  }

  return check(9) == d[9] && check(10) == d[10];
}

bool isValidCnpj(String value) {
  final raw = normalizeDocument(value);
  if (!RegExp(r'^[0-9A-Z]{12}\d{2}$').hasMatch(raw)) return false;
  if (raw.split('').every((c) => c == raw[0])) return false;
  final d = raw.codeUnits.map((c) => c - 48).toList();
  int check(List<int> weights) {
    var sum = 0;
    for (var i = 0; i < weights.length; i++) {
      sum += d[i] * weights[i];
    }
    final rest = sum % 11;
    return rest < 2 ? 0 : 11 - rest;
  }

  return check(const [5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2]) == d[12] &&
      check(const [6, 5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2]) == d[13];
}

/// Tipo do que foi digitado: até 11 números = CPF; letras ou mais de 11
/// caracteres = CNPJ. `null` = vazio.
enum DocumentKind { cpf, cnpj }

DocumentKind? detectDocumentKind(String value) {
  final raw = normalizeDocument(value);
  if (raw.isEmpty) return null;
  if (raw.length <= 11 && RegExp(r'^\d+$').hasMatch(raw)) {
    return DocumentKind.cpf;
  }
  return DocumentKind.cnpj;
}

/// `true` quando o documento já tem todos os caracteres (11 do CPF ou 14 do
/// CNPJ), mesmo que os dígitos verificadores estejam errados.
bool isDocumentComplete(String value) {
  final raw = normalizeDocument(value);
  return switch (detectDocumentKind(value)) {
    DocumentKind.cpf => raw.length == 11,
    DocumentKind.cnpj => raw.length == 14,
    null => false,
  };
}

bool isValidDocument(String value) => switch (detectDocumentKind(value)) {
  DocumentKind.cpf => isValidCpf(value),
  DocumentKind.cnpj => isValidCnpj(value),
  null => false,
};

/// Remove o que não pode estar no documento: letras só nas 12 primeiras
/// posições (CNPJ alfanumérico) e no máximo 14 caracteres.
String sanitizeDocumentInput(String value) {
  final buffer = StringBuffer();
  for (final c in normalizeDocument(value).split('')) {
    if (buffer.length >= 14) break;
    final isDigit = c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57;
    if (!isDigit && buffer.length >= 12) continue;
    buffer.write(c);
  }
  return buffer.toString();
}

/// Máscara aplicada enquanto se digita (aceita o documento incompleto):
/// "52998" -> "529.98"; "12ABC345" -> "12.ABC.345" (tem letra: é CNPJ).
String maskDocument(String value) {
  final raw = sanitizeDocumentInput(value);
  final isCpf = detectDocumentKind(raw) == DocumentKind.cpf;
  // Pontuação inserida ANTES do caractere na posição indicada.
  final separators = isCpf
      ? const {3: '.', 6: '.', 9: '-'}
      : const {2: '.', 5: '.', 8: '/', 12: '-'};
  final buffer = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    final separator = separators[i];
    if (separator != null) buffer.write(separator);
    buffer.write(raw[i]);
  }
  return buffer.toString();
}

/// "12.345.678/0001-90" ou "123.456.789-09" (só com o tamanho certo).
String formatDocument(String value) =>
    isDocumentComplete(value) ? maskDocument(value) : value;
