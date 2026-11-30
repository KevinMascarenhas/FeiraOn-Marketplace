/// Validação de CPF e CNPJ pelos dígitos verificadores.
library;

/// Só os números de um texto ("12.345.678/0001-90" -> "12345678000190").
String onlyDigits(String value) => value.replaceAll(RegExp(r'\D'), '');

bool isValidCpf(String value) {
  final d = onlyDigits(value).split('').map(int.parse).toList();
  if (d.length != 11 || d.every((x) => x == d.first)) return false;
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
  final d = onlyDigits(value).split('').map(int.parse).toList();
  if (d.length != 14 || d.every((x) => x == d.first)) return false;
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

/// "12.345.678/0001-90" ou "123.456.789-09" (só com os dígitos certos).
String formatDocument(String value) {
  final d = onlyDigits(value);
  if (d.length == 14) {
    return '${d.substring(0, 2)}.${d.substring(2, 5)}.${d.substring(5, 8)}/'
        '${d.substring(8, 12)}-${d.substring(12)}';
  }
  if (d.length == 11) {
    return '${d.substring(0, 3)}.${d.substring(3, 6)}.${d.substring(6, 9)}-'
        '${d.substring(9)}';
  }
  return value;
}
