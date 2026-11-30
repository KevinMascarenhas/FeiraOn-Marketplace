import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../data/providers.dart';
import '../../../data/repositories/catalog_repository.dart';
import '../../../domain/models/app_notification.dart';
import '../../../domain/models/listings.dart';
import '../../../domain/models/order.dart';
import '../../../domain/models/review.dart';
import '../../../utils/app_exception.dart';
import '../../cart/view_models/cart_view_model.dart';

// `orderNumber` mora no model; reexportado para as telas que já o usam.
export '../../../domain/models/order.dart' show orderNumber;

/// Abas de "Meus pedidos".
enum OrdersTab {
  all('Todos'),
  inProgress('Em andamento'),
  delivered('Entregues'),
  canceled('Cancelados');

  const OrdersTab(this.label);
  final String label;

  bool matches(OrderListing order) => switch (this) {
    OrdersTab.all => true,
    OrdersTab.inProgress => order.inProgress,
    OrdersTab.delivered => order.status == OrderStatus.delivered,
    OrdersTab.canceled => order.status == OrderStatus.canceled,
  };
}

class OrdersViewModel extends Notifier<OrdersTab> {
  @override
  OrdersTab build() => OrdersTab.all;

  void selectTab(OrdersTab tab) => state = tab;

  /// Avalia a loja de um pedido entregue (uma avaliação por pedido).
  /// Devolve a mensagem de erro, ou `null` se deu certo.
  Future<String?> review(
    OrderListing order, {
    required int rating,
    String comment = '',
  }) async {
    if (order.orderId.isEmpty || order.status != OrderStatus.delivered) {
      return 'Só dá para avaliar pedidos entregues.';
    }
    final user = ref.read(currentUserProvider).value;
    if (user == null) return 'Entre na sua conta para avaliar.';
    try {
      await ref
          .read(reviewRepositoryProvider)
          .submit(
            storeId: order.storeId,
            review: Review(
              orderId: order.orderId,
              customerId: user.id,
              customerName: user.name.split(' ').first,
              rating: rating,
              comment: comment,
            ),
          );
      return null;
    } on AppException catch (e) {
      return e.message;
    }
  }

  /// Cliente confirma que recebeu (entrega) ou retirou o pedido.
  /// Devolve a mensagem de erro, ou `null` se deu certo.
  Future<String?> confirmDelivery(OrderListing order) async {
    if (order.orderId.isEmpty || !order.awaitingConfirmation) {
      return 'Este pedido ainda não pode ser marcado como entregue.';
    }
    final orders = ref.read(orderRepositoryProvider);
    final notifications = ref.read(notificationRepositoryProvider);
    final ownerId = ref
        .read(catalogRepositoryProvider)
        .storeById(order.storeId)
        ?.store
        .ownerId;
    try {
      await orders.updateStatus(order.orderId, OrderStatus.delivered);
      if (ownerId != null) {
        await notifications.send(
          ownerId,
          AppNotification.deliveryConfirmed(order.orderId),
        );
      }
      return null;
    } on AppException catch (e) {
      return e.message;
    }
  }

  /// "Comprar de novo": coloca no carrinho os produtos do pedido que ainda
  /// estão à venda e em estoque. Devolve quantos produtos entraram.
  int buyAgain(OrderListing order) {
    final catalog = ref.read(catalogRepositoryProvider);
    final cart = ref.read(cartViewModelProvider.notifier);
    var added = 0;
    for (final item in order.items) {
      final listing = catalog.productById(item.productId);
      if (listing == null || !listing.product.inStock) continue;
      cart.add(listing.product, quantity: item.quantity);
      added++;
    }
    return added;
  }

  /// Cliente cancela um pedido que a loja ainda não confirmou.
  /// Devolve a mensagem de erro, ou `null` se deu certo.
  Future<String?> cancel(OrderListing order) async {
    if (order.orderId.isEmpty || order.status != OrderStatus.pending) {
      return 'Este pedido não pode mais ser cancelado.';
    }
    try {
      await ref
          .read(orderRepositoryProvider)
          .updateStatus(order.orderId, OrderStatus.canceled);
      final ownerId = ref
          .read(catalogRepositoryProvider)
          .storeById(order.storeId)
          ?.store
          .ownerId;
      if (ownerId != null) {
        await ref
            .read(notificationRepositoryProvider)
            .send(ownerId, AppNotification.canceledByCustomer(order.orderId));
      }
      return null;
    } on AppException catch (e) {
      return e.message;
    }
  }
}

final ordersViewModelProvider =
    NotifierProvider.autoDispose<OrdersViewModel, OrdersTab>(
      OrdersViewModel.new,
    );

/// Pedidos do Firestore do usuário logado (vazio para visitantes).
final customerOrdersProvider = StreamProvider.autoDispose<List<Order>>((ref) {
  final uid = ref.watch(authStateProvider.select((s) => s.value?.uid));
  if (uid == null) return Stream.value(const []);
  return ref.watch(orderRepositoryProvider).watchCustomerOrders(uid);
});

/// Todos os pedidos do usuário, no formato do card de "Meus pedidos".
final allOrdersProvider = Provider.autoDispose<List<OrderListing>>((ref) {
  final orders = ref.watch(customerOrdersProvider).value ?? const [];
  final catalog = ref.watch(catalogRepositoryProvider);
  return [for (final order in orders) orderToListing(order, catalog)];
});

/// Quantidade de pedidos em cada aba.
final ordersCountProvider = Provider.autoDispose<Map<OrdersTab, int>>((ref) {
  final orders = ref.watch(allOrdersProvider);
  return {
    for (final tab in OrdersTab.values) tab: orders.where(tab.matches).length,
  };
});

/// Pedidos da aba selecionada.
final visibleOrdersProvider = Provider.autoDispose<List<OrderListing>>((ref) {
  final tab = ref.watch(ordersViewModelProvider);
  return ref.watch(allOrdersProvider).where(tab.matches).toList();
});

/// Converte o pedido do Firestore no card de "Meus pedidos".
OrderListing orderToListing(
  Order order,
  CatalogRepository catalog, {
  DateTime? now,
}) {
  final store = catalog.storeById(order.storeId);
  final first = order.items.isEmpty ? null : order.items.first;
  final others = order.items.length - 1;
  final units = order.itemCount;
  return OrderListing(
    orderId: order.id,
    number: orderNumber(order.id),
    storeId: order.storeId,
    storeName: order.storeName,
    storeIcon: store?.icon ?? 'storefront',
    storeLocation: '${store?.neighborhood ?? 'Feira de Santana'} • FSA',
    status: order.status,
    productId: first?.productId ?? '',
    items: [
      for (final item in order.items)
        (productId: item.productId, quantity: item.quantity),
    ],
    productName: first == null
        ? 'Pedido'
        : others > 0
        ? '${first.name} + $others ${others == 1 ? 'item' : 'itens'}'
        : first.name,
    itemDetail:
        '$units ${units == 1 ? 'unidade' : 'unidades'} • '
        '${order.deliveryType.label}',
    imageUrl: first?.imageUrl ?? '',
    totalCents: order.totalCents,
    paymentLabel: order.status == OrderStatus.delivered
        ? 'Pago via ${order.paymentMethod.label}'
        : '${order.paymentMethod.label} na entrega',
    paymentConfirmed: order.status == OrderStatus.delivered,
    isPickup: order.deliveryType == DeliveryType.pickup,
    dateLabel: relativeDateLabel(order.createdAt, now: now),
    statusNote: statusNoteFor(order),
  );
}

/// "Hoje às 14:32", "Ontem às 18:15" ou "12/11 às 09:05".
String relativeDateLabel(DateTime? date, {DateTime? now}) {
  if (date == null) return 'Agora há pouco';
  final today = now ?? DateTime.now();
  final day = DateTime(date.year, date.month, date.day);
  final diff = DateTime(today.year, today.month, today.day).difference(day);
  final time = DateFormat('HH:mm').format(date);
  if (diff.inDays == 0) return 'Hoje às $time';
  if (diff.inDays == 1) return 'Ontem às $time';
  return '${DateFormat('dd/MM').format(date)} às $time';
}

/// Frase curta do status, exibida no rodapé do card.
String statusNoteFor(Order order) => switch (order.status) {
  OrderStatus.pending => 'Aguardando a loja confirmar',
  OrderStatus.confirmed => 'Pedido confirmado pela loja',
  OrderStatus.preparing => 'A loja está separando seu pedido',
  OrderStatus.readyForPickup => 'Pronto para retirar na loja',
  OrderStatus.outForDelivery => 'Saiu para entrega',
  OrderStatus.delivered =>
    order.deliveryType == DeliveryType.pickup
        ? 'Retirado com sucesso'
        : 'Recebido com sucesso',
  OrderStatus.canceled => 'Pedido cancelado',
};
