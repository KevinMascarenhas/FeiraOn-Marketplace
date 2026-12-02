import '../../utils/formatters.dart';
import 'order.dart';

/// Para quem é o aviso; define a tela que ele abre.
enum NotificationTarget {
  /// Cliente: mudança de status do pedido → "Meus pedidos".
  customer,

  /// Lojista: pedido novo ou cancelado → "Pedidos recebidos".
  seller,

  /// Cliente: um produto favoritado chegou ao preço do alerta → produto.
  priceAlert;

  static NotificationTarget fromName(String? value) => values.firstWhere(
    (t) => t.name == value,
    orElse: () => NotificationTarget.customer,
  );
}

/// Aviso dentro do app (`users/{uid}/notifications/{id}`).
///
/// Avisos de pedido são gravados logo depois de criar ou mudar um pedido,
/// por quem fez a ação, para a outra parte do pedido. Avisos de preço são
/// gravados pelo app do próprio cliente quando um favorito chega ao preço
/// do alerta (as regras do Firestore conferem os dois casos).
class AppNotification {
  const AppNotification({
    required this.title,
    required this.body,
    required this.target,
    this.orderId = '',
    this.productId = '',
    this.id = '',
    this.read = false,
    this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final String orderId;

  /// Produto do aviso de preço (vazio nos avisos de pedido).
  final String productId;
  final NotificationTarget target;
  final bool read;
  final DateTime? createdAt;

  factory AppNotification.fromMap(String id, Map<String, dynamic> map) =>
      AppNotification(
        id: id,
        title: map['title'] as String? ?? '',
        body: map['body'] as String? ?? '',
        orderId: map['orderId'] as String? ?? '',
        productId: map['productId'] as String? ?? '',
        target: NotificationTarget.fromName(map['target'] as String?),
        read: map['read'] as bool? ?? false,
        createdAt: map['createdAt'] as DateTime?,
      );

  /// Campos gravados; o `createdAt` é do servidor (repositório).
  /// As regras só aceitam `orderId` em aviso de pedido e `productId` em
  /// aviso de preço, por isso cada um só vai quando está preenchido.
  Map<String, dynamic> toMap() => {
    'title': title,
    'body': body,
    if (orderId.isNotEmpty) 'orderId': orderId,
    if (productId.isNotEmpty) 'productId': productId,
    'target': target.name,
    'read': read,
  };

  // ---------------------------------------------------------------
  // Aviso de preço (favoritos)
  // ---------------------------------------------------------------

  /// Para o cliente: o produto favoritado chegou ao preço que ele queria.
  factory AppNotification.priceDrop({
    required String productId,
    required String productName,
    required String storeName,
    required int priceCents,
    required int targetPriceCents,
  }) {
    final name = productName.length > 70
        ? '${productName.substring(0, 69)}…'
        : productName;
    final store = storeName.length > 80
        ? '${storeName.substring(0, 79)}…'
        : storeName;
    return AppNotification(
      productId: productId,
      target: NotificationTarget.priceAlert,
      title: 'Baixou o preço: $name',
      body:
          '${store.isEmpty ? 'Agora' : '$store: agora'} por '
          '${formatPrice(priceCents)}. Seu alerta era até '
          '${formatPrice(targetPriceCents)}.',
    );
  }

  // ---------------------------------------------------------------
  // Textos dos avisos de pedido
  // ---------------------------------------------------------------

  /// Para o lojista: o cliente acabou de fazer um pedido na loja.
  factory AppNotification.newOrder(String orderId, Order order) =>
      AppNotification(
        orderId: orderId,
        target: NotificationTarget.seller,
        title: 'Novo pedido ${orderNumber(orderId)}',
        body:
            '${order.customerName} pediu ${order.itemCount} '
            '${order.itemCount == 1 ? 'item' : 'itens'} '
            '(${formatPrice(order.totalCents)}, '
            '${order.deliveryType.label.toLowerCase()}).',
      );

  /// Para o lojista: o cliente cancelou antes da confirmação.
  factory AppNotification.canceledByCustomer(String orderId) =>
      AppNotification(
        orderId: orderId,
        target: NotificationTarget.seller,
        title: 'Pedido ${orderNumber(orderId)} cancelado',
        body: 'O cliente cancelou o pedido antes da confirmação.',
      );

  /// Para o lojista: o cliente confirmou que recebeu o pedido.
  factory AppNotification.deliveryConfirmed(String orderId) =>
      AppNotification(
        orderId: orderId,
        target: NotificationTarget.seller,
        title: 'Pedido ${orderNumber(orderId)} entregue',
        body: 'O cliente confirmou que recebeu o pedido.',
      );

  /// Para o cliente: a loja mudou o status do pedido.
  factory AppNotification.statusChanged(Order order, OrderStatus status) =>
      AppNotification(
        orderId: order.id,
        target: NotificationTarget.customer,
        title: 'Pedido ${orderNumber(order.id)}: ${status.label}',
        body: '${order.storeName}: ${_statusMessage(status)}',
      );

  static String _statusMessage(OrderStatus status) => switch (status) {
    OrderStatus.pending => 'seu pedido voltou para a fila de confirmação.',
    OrderStatus.confirmed => 'pedido confirmado! Já já começa o preparo.',
    OrderStatus.preparing => 'seu pedido está sendo preparado.',
    OrderStatus.readyForPickup =>
      'seu pedido está pronto para retirada. Confirme no app quando '
          'retirar.',
    OrderStatus.outForDelivery =>
      'seu pedido saiu para entrega. Confirme no app quando receber.',
    OrderStatus.delivered => 'pedido entregue. Que tal avaliar a compra?',
    OrderStatus.canceled => 'a loja cancelou o seu pedido.',
  };
}
