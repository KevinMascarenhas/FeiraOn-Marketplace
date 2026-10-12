import 'address.dart';

/// Ciclo de vida do pedido (ver docs/entidades-e-dados.md).
enum OrderStatus {
  pending('Aguardando confirmação'),
  confirmed('Confirmado'),
  preparing('Em preparo'),
  readyForPickup('Pronto para retirada'),
  outForDelivery('Saiu para entrega'),
  delivered('Entregue'),
  canceled('Cancelado');

  const OrderStatus(this.label);
  final String label;

  bool get isFinished => this == delivered || this == canceled;

  static OrderStatus fromName(String? value) => OrderStatus.values.firstWhere(
        (s) => s.name == value,
        orElse: () => OrderStatus.pending,
      );
}

enum DeliveryType {
  delivery('Entrega'),
  pickup('Retirada na loja');

  const DeliveryType(this.label);
  final String label;

  static DeliveryType fromName(String? value) => DeliveryType.values
      .firstWhere((d) => d.name == value, orElse: () => DeliveryType.delivery);
}

/// No MVP o pagamento é combinado/feito na entrega ou retirada
/// (sem gateway de pagamento dentro do app).
enum PaymentMethod {
  pix('Pix'),
  cash('Dinheiro'),
  card('Cartão na entrega');

  const PaymentMethod(this.label);
  final String label;

  static PaymentMethod fromName(String? value) => PaymentMethod.values
      .firstWhere((p) => p.name == value, orElse: () => PaymentMethod.pix);
}

/// Item do pedido — "foto" do produto no momento da compra
/// (nome e preço não mudam se o lojista editar o produto depois).
class OrderItem {
  const OrderItem({
    required this.productId,
    required this.name,
    required this.unitPriceCents,
    required this.quantity,
    this.imageUrl,
  });

  final String productId;
  final String name;
  final int unitPriceCents;
  final int quantity;
  final String? imageUrl;

  int get subtotalCents => unitPriceCents * quantity;

  factory OrderItem.fromMap(Map<String, dynamic> map) => OrderItem(
        productId: map['productId'] as String? ?? '',
        name: map['name'] as String? ?? '',
        unitPriceCents: (map['unitPriceCents'] as num?)?.toInt() ?? 0,
        quantity: (map['quantity'] as num?)?.toInt() ?? 0,
        imageUrl: map['imageUrl'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'productId': productId,
        'name': name,
        'unitPriceCents': unitPriceCents,
        'quantity': quantity,
        'imageUrl': imageUrl,
      };
}

/// Pedido — coleção `orders/{orderId}`. Sempre de UMA loja: um carrinho
/// com produtos de 3 lojas gera 3 pedidos no checkout.
class Order {
  const Order({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.storeId,
    required this.storeName,
    required this.items,
    required this.deliveryType,
    required this.paymentMethod,
    this.customerPhone,
    this.deliveryFeeCents = 0,
    this.address,
    this.notes,
    this.status = OrderStatus.pending,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String customerId;
  final String customerName;
  final String? customerPhone;
  final String storeId;
  final String storeName;
  final List<OrderItem> items;
  final DeliveryType deliveryType;
  final PaymentMethod paymentMethod;
  final int deliveryFeeCents;

  /// Obrigatório quando [deliveryType] é entrega.
  final Address? address;
  final String? notes;
  final OrderStatus status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  int get subtotalCents =>
      items.fold(0, (sum, item) => sum + item.subtotalCents);
  int get totalCents => subtotalCents + deliveryFeeCents;
  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  factory Order.fromMap(String id, Map<String, dynamic> map) => Order(
        id: id,
        customerId: map['customerId'] as String? ?? '',
        customerName: map['customerName'] as String? ?? '',
        customerPhone: map['customerPhone'] as String?,
        storeId: map['storeId'] as String? ?? '',
        storeName: map['storeName'] as String? ?? '',
        items: (map['items'] as List? ?? const [])
            .map((e) => OrderItem.fromMap(e as Map<String, dynamic>))
            .toList(),
        deliveryType: DeliveryType.fromName(map['deliveryType'] as String?),
        paymentMethod: PaymentMethod.fromName(map['paymentMethod'] as String?),
        deliveryFeeCents: (map['deliveryFeeCents'] as num?)?.toInt() ?? 0,
        address: map['address'] == null
            ? null
            : Address.fromMap(map['address'] as Map<String, dynamic>),
        notes: map['notes'] as String?,
        status: OrderStatus.fromName(map['status'] as String?),
        createdAt: map['createdAt'] as DateTime?,
        updatedAt: map['updatedAt'] as DateTime?,
      );

  Map<String, dynamic> toMap() => {
        'customerId': customerId,
        'customerName': customerName,
        'customerPhone': customerPhone,
        'storeId': storeId,
        'storeName': storeName,
        'items': items.map((i) => i.toMap()).toList(),
        'deliveryType': deliveryType.name,
        'paymentMethod': paymentMethod.name,
        'deliveryFeeCents': deliveryFeeCents,
        'subtotalCents': subtotalCents,
        'totalCents': totalCents,
        'address': address?.toMap(),
        'notes': notes,
        'status': status.name,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
      };
}
