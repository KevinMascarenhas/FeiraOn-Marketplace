import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/listings.dart';
import '../../../domain/models/order.dart';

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
}

final ordersViewModelProvider =
    NotifierProvider.autoDispose<OrdersViewModel, OrdersTab>(
      OrdersViewModel.new,
    );

/// Todos os pedidos do usuário.
///
/// Por enquanto são os pedidos de demonstração do protótipo; com login,
/// troque por `orderRepositoryProvider` (pedidos do Firestore).
final allOrdersProvider = Provider.autoDispose<List<OrderListing>>(
  (ref) => ref.watch(catalogRepositoryProvider).orders(),
);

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
