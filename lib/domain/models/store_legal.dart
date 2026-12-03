import '../../utils/documents.dart';

/// Tipo do documento que comprova a loja.
enum StoreDocumentType {
  /// Empresa ou MEI.
  cnpj('CNPJ'),

  /// Feirante ou vendedor sem empresa aberta.
  cpf('CPF');

  const StoreDocumentType(this.label);
  final String label;

  static StoreDocumentType fromName(String? value) => values.firstWhere(
    (t) => t.name == value,
    orElse: () => StoreDocumentType.cnpj,
  );

  /// Tipo pelo que foi digitado (até 11 números = CPF; senão, CNPJ).
  static StoreDocumentType detect(String document) =>
      detectDocumentKind(document) == DocumentKind.cpf
      ? StoreDocumentType.cpf
      : StoreDocumentType.cnpj;
}

/// Dados que comprovam a loja (`stores/{id}/private/legal`).
///
/// Ficam fora do documento público da loja: só o dono e o admin leem. O
/// admin confere e liga o selo `verified` da loja direto no console.
class StoreLegal {
  const StoreLegal({required this.documentType, required this.document});

  /// A partir do campo do formulário: descobre se é CPF ou CNPJ e guarda só
  /// números e letras (CNPJ alfanumérico), sem pontuação.
  factory StoreLegal.fromInput(String input) => StoreLegal(
    documentType: StoreDocumentType.detect(input),
    document: normalizeDocument(input),
  );

  final StoreDocumentType documentType;

  /// Sem pontuação: números (CPF/CNPJ) ou números e letras maiúsculas
  /// (CNPJ alfanumérico).
  final String document;

  /// Com a máscara: "123.456.789-09" ou "12.ABC.345/01DE-35".
  String get formatted => formatDocument(document);

  bool get isValid => switch (documentType) {
    StoreDocumentType.cnpj => isValidCnpj(document),
    StoreDocumentType.cpf => isValidCpf(document),
  };

  factory StoreLegal.fromMap(Map<String, dynamic> map) => StoreLegal(
    documentType: StoreDocumentType.fromName(map['documentType'] as String?),
    document: map['document'] as String? ?? '',
  );

  Map<String, dynamic> toMap() => {
    'documentType': documentType.name,
    'document': normalizeDocument(document),
  };
}
