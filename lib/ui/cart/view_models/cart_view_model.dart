import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/cart_item.dart';
import '../../../domain/models/product.dart';

/// Estado imutável do carrinho.
class CartState {
  const CartState({this.items = const []});

  final List<CartItem> items;

  bool get isEmpty => items.isEmpty;
  int get totalItems => items.fold(0, (sum, i) => sum + i.quantity);
  int get subtotalCents => items.fold(0, (sum, i) => sum + i.subtotalCents);

  /// Itens agrupados por loja — cada grupo vira um pedido no checkout.
  Map<String, List<CartItem>> get itemsByStore {
    final groups = <String, List<CartItem>>{};
    for (final item in items) {
      groups.putIfAbsent(item.product.storeId, () => []).add(item);
    }
    return groups;
  }

  int quantityOf(String productId) => items
      .where((i) => i.product.id == productId)
      .fold(0, (sum, i) => sum + i.quantity);
}

/// ViewModel GLOBAL do carrinho (não é autoDispose: vive o app inteiro).
/// Funciona sem login — o usuário só precisa entrar no checkout.
class CartViewModel extends Notifier<CartState> {
  @override
  CartState build() => const CartState();

  void add(Product product, {int quantity = 1}) {
    final current = state.quantityOf(product.id);
    setQuantity(product, current + quantity);
  }

  /// Define a quantidade (limitada ao estoque). 0 remove o item.
  void setQuantity(Product product, int quantity) {
    final maxQuantity = product.stock < 0 ? 0 : product.stock;
    final clamped = quantity.clamp(0, maxQuantity).toInt();
    final others = state.items
        .where((i) => i.product.id != product.id)
        .toList();
    if (clamped == 0) {
      state = CartState(items: others);
      return;
    }
    final index = state.items.indexWhere((i) => i.product.id == product.id);
    final updated = CartItem(product: product, quantity: clamped);
    final items = [...state.items];
    if (index >= 0) {
      items[index] = updated;
    } else {
      items.add(updated);
    }
    state = CartState(items: items);
  }

  void remove(String productId) => state = CartState(
    items: state.items.where((i) => i.product.id != productId).toList(),
  );

  void clear() => state = const CartState();
}

final cartViewModelProvider = NotifierProvider<CartViewModel, CartState>(
  CartViewModel.new,
);
