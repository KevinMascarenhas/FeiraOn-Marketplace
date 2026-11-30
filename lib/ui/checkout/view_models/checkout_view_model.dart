import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../data/repositories/catalog_repository.dart';
import '../../../domain/models/address.dart';
import '../../../domain/models/app_notification.dart';
import '../../../domain/models/app_user.dart';
import '../../../domain/models/cart_item.dart';
import '../../../domain/models/order.dart';
import '../../../utils/app_exception.dart';
import '../../../utils/formatters.dart';
import '../../cart/view_models/cart_view_model.dart';
import '../../profile/view_models/addresses_view_model.dart';

/// Escolhas do cliente no checkout.
class CheckoutState {
  const CheckoutState({
    this.deliveryType = DeliveryType.delivery,
    this.paymentMethod = PaymentMethod.pix,
    this.addressId,
    this.notes = '',
    this.isSubmitting = false,
    this.errorMessage,
  });

  final DeliveryType deliveryType;
  final PaymentMethod paymentMethod;

  /// Endereço escolhido (`null` = o padrão / primeiro da lista).
  final String? addressId;
  final String notes;
  final bool isSubmitting;
  final String? errorMessage;

  static const _unset = Object();

  CheckoutState copyWith({
    DeliveryType? deliveryType,
    PaymentMethod? paymentMethod,
    Object? addressId = _unset,
    String? notes,
    bool? isSubmitting,
    Object? errorMessage = _unset,
  }) => CheckoutState(
    deliveryType: deliveryType ?? this.deliveryType,
    paymentMethod: paymentMethod ?? this.paymentMethod,
    addressId: identical(addressId, _unset)
        ? this.addressId
        : addressId as String?,
    notes: notes ?? this.notes,
    isSubmitting: isSubmitting ?? this.isSubmitting,
    errorMessage: identical(errorMessage, _unset)
        ? this.errorMessage
        : errorMessage as String?,
  );
}

/// Resumo de um pedido (uma loja) antes de confirmar.
class CheckoutGroup {
  const CheckoutGroup({
    required this.storeId,
    required this.storeName,
    required this.items,
    required this.deliveryFeeCents,
    this.problem,
  });

  final String storeId;
  final String storeName;
  final List<CartItem> items;
  final int deliveryFeeCents;

  /// Motivo que impede fechar o pedido desta loja (ex.: não entrega).
  final String? problem;

  int get subtotalCents => items.fold(0, (sum, i) => sum + i.subtotalCents);
  int get totalCents => subtotalCents + deliveryFeeCents;
}

/// Agrupa o carrinho por loja, calcula a taxa de entrega de cada uma e
/// aponta problemas (loja não entrega, não faz retirada, pedido mínimo).
List<CheckoutGroup> groupCart(
  CartState cart,
  CatalogRepository catalog,
  DeliveryType deliveryType,
) {
  return [
    for (final entry in cart.itemsByStore.entries)
      _group(entry.key, entry.value, catalog, deliveryType),
  ];
}

CheckoutGroup _group(
  String storeId,
  List<CartItem> items,
  CatalogRepository catalog,
  DeliveryType deliveryType,
) {
  final store = catalog.storeById(storeId)?.store;
  final storeName = store?.name ?? items.first.product.storeName;
  final subtotal = items.fold(0, (sum, i) => sum + i.subtotalCents);
  String? problem;
  var fee = 0;
  if (store != null) {
    if (deliveryType == DeliveryType.delivery && !store.offersDelivery) {
      problem = '$storeName não faz entregas. Escolha retirada.';
    } else if (deliveryType == DeliveryType.pickup && !store.offersPickup) {
      problem = '$storeName não aceita retirada. Escolha entrega.';
    } else if (subtotal < store.minOrderCents) {
      problem =
          'Pedido mínimo na $storeName: ${formatPrice(store.minOrderCents)}.';
    }
    if (deliveryType == DeliveryType.delivery) fee = store.deliveryFeeCents;
  }
  return CheckoutGroup(
    storeId: storeId,
    storeName: storeName,
    items: items,
    deliveryFeeCents: fee,
    problem: problem,
  );
}

/// Monta os pedidos (um por loja) que vão para o Firestore.
List<Order> buildOrders({
  required List<CheckoutGroup> groups,
  required AppUser customer,
  required DeliveryType deliveryType,
  required PaymentMethod paymentMethod,
  Address? address,
  String notes = '',
}) {
  final cleanNotes = notes.trim();
  return [
    for (final group in groups)
      Order(
        id: '',
        customerId: customer.id,
        customerName: customer.name,
        customerPhone: customer.phone,
        storeId: group.storeId,
        storeName: group.storeName,
        items: [
          for (final item in group.items)
            OrderItem(
              productId: item.product.id,
              name: item.product.name,
              unitPriceCents: item.product.priceCents,
              quantity: item.quantity,
              imageUrl: item.product.mainImage,
            ),
        ],
        deliveryType: deliveryType,
        paymentMethod: paymentMethod,
        deliveryFeeCents: group.deliveryFeeCents,
        address: deliveryType == DeliveryType.delivery ? address : null,
        notes: cleanNotes.isEmpty ? null : cleanNotes,
      ),
  ];
}

class CheckoutViewModel extends Notifier<CheckoutState> {
  @override
  CheckoutState build() => const CheckoutState();

  void setDeliveryType(DeliveryType type) =>
      state = state.copyWith(deliveryType: type, errorMessage: null);

  void setPaymentMethod(PaymentMethod method) =>
      state = state.copyWith(paymentMethod: method, errorMessage: null);

  void selectAddress(String addressId) =>
      state = state.copyWith(addressId: addressId, errorMessage: null);

  void setNotes(String notes) => state = state.copyWith(notes: notes);

  /// Grava os pedidos e esvazia o carrinho. Devolve quantos pedidos foram
  /// criados (0 = não deu certo; a mensagem fica em `errorMessage`).
  Future<int> submit() async {
    if (state.isSubmitting) return 0;
    final cart = ref.read(cartViewModelProvider);
    if (cart.isEmpty) {
      state = state.copyWith(errorMessage: 'Seu carrinho está vazio.');
      return 0;
    }
    final user = ref.read(currentUserProvider).value;
    if (user == null) {
      state = state.copyWith(
        errorMessage: 'Entre na sua conta para finalizar o pedido.',
      );
      return 0;
    }

    if (!ref.read(emailVerifiedProvider)) {
      state = state.copyWith(
        errorMessage: 'Confirme seu e-mail antes de finalizar o pedido.',
      );
      return 0;
    }

    final groups = groupCart(
      cart,
      ref.read(catalogRepositoryProvider),
      state.deliveryType,
    );
    final problem = groups
        .map((g) => g.problem)
        .whereType<String>()
        .firstOrNull;
    if (problem != null) {
      state = state.copyWith(errorMessage: problem);
      return 0;
    }

    Address? address;
    if (state.deliveryType == DeliveryType.delivery) {
      final addresses = ref.read(addressesProvider).value ?? const [];
      address = selectedAddress(addresses, state.addressId);
      if (address == null) {
        state = state.copyWith(
          errorMessage: 'Cadastre um endereço para receber a entrega.',
        );
        return 0;
      }
    }

    final orders = buildOrders(
      groups: groups,
      customer: user,
      deliveryType: state.deliveryType,
      paymentMethod: state.paymentMethod,
      address: address,
      notes: state.notes,
    );

    state = state.copyWith(isSubmitting: true, errorMessage: null);
    final keepAlive = ref.keepAlive();
    try {
      final ids = await ref.read(orderRepositoryProvider).placeOrders(orders);
      await _notifySellers(ids, orders);
      ref.read(cartViewModelProvider.notifier).clear();
      if (ref.mounted) state = state.copyWith(isSubmitting: false);
      return ids.length;
    } on AppException catch (e) {
      if (ref.mounted) {
        state = state.copyWith(isSubmitting: false, errorMessage: e.message);
      }
      return 0;
    } finally {
      keepAlive.close();
    }
  }

  /// Avisa o dono de cada loja do pedido novo (o pedido já está salvo).
  Future<void> _notifySellers(List<String> ids, List<Order> orders) async {
    final catalog = ref.read(catalogRepositoryProvider);
    final notifications = ref.read(notificationRepositoryProvider);
    for (var i = 0; i < ids.length && i < orders.length; i++) {
      final ownerId = catalog.storeById(orders[i].storeId)?.store.ownerId;
      if (ownerId == null || ownerId == orders[i].customerId) continue;
      await notifications.send(
        ownerId,
        AppNotification.newOrder(ids[i], orders[i]),
      );
    }
  }
}

/// Endereço escolhido, ou o padrão, ou o primeiro.
Address? selectedAddress(List<Address> addresses, String? addressId) {
  if (addresses.isEmpty) return null;
  for (final a in addresses) {
    if (a.id == addressId) return a;
  }
  for (final a in addresses) {
    if (a.isDefault) return a;
  }
  return addresses.first;
}

final checkoutViewModelProvider =
    NotifierProvider.autoDispose<CheckoutViewModel, CheckoutState>(
      CheckoutViewModel.new,
    );

/// Pedidos agrupados por loja para o tipo de entrega escolhido.
final checkoutGroupsProvider = Provider.autoDispose<List<CheckoutGroup>>((ref) {
  final cart = ref.watch(cartViewModelProvider);
  final catalog = ref.watch(catalogRepositoryProvider);
  final type = ref.watch(
    checkoutViewModelProvider.select((s) => s.deliveryType),
  );
  return groupCart(cart, catalog, type);
});
