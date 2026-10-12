import 'product.dart';

/// Item do carrinho. O carrinho vive só no app (estado Riverpod) e não é
/// salvo no Firestore — assim o usuário pode montar o carrinho sem login.
class CartItem {
  const CartItem({required this.product, required this.quantity});

  final Product product;
  final int quantity;

  int get subtotalCents => product.priceCents * quantity;

  CartItem copyWith({int? quantity}) =>
      CartItem(product: product, quantity: quantity ?? this.quantity);
}
