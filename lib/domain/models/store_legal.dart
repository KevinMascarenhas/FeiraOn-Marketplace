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
}

/// Dados que comprovam a loja (`stores/{id}/private/legal`).
///
/// Ficam fora do documento público da loja: só o dono e o admin leem. O
/// admin confere e liga o selo `verified` da loja direto no console.
class StoreLegal {
  const StoreLegal({required this.documentType, required this.document});

  final StoreDocumentType documentType;

  /// Só os dígitos.
  final String document;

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
    'document': onlyDigits(document),
  };
}
