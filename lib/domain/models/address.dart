/// Endereço — usado embutido em `stores` e `orders`, e salvo em
/// `users/{uid}/addresses/{addressId}` para reutilizar no checkout.
class Address {
  const Address({
    this.id = '',
    this.label = 'Casa',
    required this.street,
    required this.number,
    required this.neighborhood,
    this.complement,
    this.reference,
    this.city = 'Feira de Santana',
    this.state = 'BA',
    this.zipCode,
    this.isDefault = false,
  });

  final String id;
  final String label;
  final String street;
  final String number;
  final String neighborhood;
  final String? complement;
  final String? reference;
  final String city;
  final String state;
  final String? zipCode;
  final bool isDefault;

  /// "Rua A, 10 - Centro"
  String get summary => '$street, $number - $neighborhood';

  /// Endereço completo em uma linha, para abrir no mapa.
  String get fullText => [
    '$street, $number',
    if (complement != null && complement!.trim().isNotEmpty) complement!,
    neighborhood,
    '$city - $state',
    if (zipCode != null && zipCode!.trim().isNotEmpty) 'CEP $zipCode',
  ].join(', ');

  factory Address.fromMap(Map<String, dynamic> map, {String id = ''}) =>
      Address(
        id: id,
        label: map['label'] as String? ?? 'Casa',
        street: map['street'] as String? ?? '',
        number: map['number'] as String? ?? '',
        neighborhood: map['neighborhood'] as String? ?? '',
        complement: map['complement'] as String?,
        reference: map['reference'] as String?,
        city: map['city'] as String? ?? 'Feira de Santana',
        state: map['state'] as String? ?? 'BA',
        zipCode: map['zipCode'] as String?,
        isDefault: map['isDefault'] as bool? ?? false,
      );

  Map<String, dynamic> toMap() => {
    'label': label,
    'street': street,
    'number': number,
    'neighborhood': neighborhood,
    'complement': complement,
    'reference': reference,
    'city': city,
    'state': state,
    'zipCode': zipCode,
    'isDefault': isDefault,
  };
}
