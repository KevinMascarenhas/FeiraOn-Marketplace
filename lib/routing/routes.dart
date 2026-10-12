/// Caminhos de navegação do app (go_router).
abstract final class Routes {
  // Abas (bottom navigation)
  static const home = '/';
  static const search = '/buscar';
  static const cart = '/carrinho';
  static const profile = '/perfil';

  // Telas empilhadas
  static const login = '/login';
  static const checkout = '/checkout';
  static const orders = '/pedidos';
  static const productPattern = '/produto/:id';
  static const storePattern = '/loja/:id';

  static String product(String id) => '/produto/$id';
  static String store(String id) => '/loja/$id';

  /// Rotas que exigem login. O resto do app é aberto a visitantes:
  /// o login só é pedido quando o usuário vai finalizar a compra.
  static const protected = [checkout, orders];

  static bool requiresAuth(String location) =>
      protected.any((path) => location.startsWith(path));
}
