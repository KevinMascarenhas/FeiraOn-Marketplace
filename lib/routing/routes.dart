/// Caminhos de navegação do app (go_router).
abstract final class Routes {
  // Abas principais da barra inferior.
  static const home = '/';
  static const categories = '/categorias';
  static const stores = '/lojas';
  // Acessadas pelos atalhos na tela de Perfil.
  static const favorites = '/favoritos';
  static const orders = '/pedidos';
  static const profile = '/perfil';

  // Telas empilhadas
  static const search = '/buscar';
  static const cart = '/carrinho';
  static const login = '/login';
  static const checkout = '/checkout';
  static const productPattern = '/produto/:id';
  static const storePattern = '/loja/:id';
  static const hubPattern = '/polo/:id';

  static String product(String id) => '/produto/$id';
  static String store(String id) => '/loja/$id';
  static String hub(String id) => '/polo/$id';

  /// Busca já filtrada por categoria: `/buscar?categoria=moda`.
  static String searchCategory(String categoryId) =>
      Uri(path: search, queryParameters: {'categoria': categoryId}).toString();

  /// Rotas que exigem login. O resto do app é aberto a visitantes:
  /// o login só é pedido quando o usuário vai finalizar a compra.
  ///
  /// `/pedidos` está liberada enquanto a tela mostra os pedidos de
  /// demonstração. Quando ela passar a ler os pedidos do Firestore,
  /// volte a incluí-la aqui.
  static const protected = [checkout];

  static bool requiresAuth(String location) =>
      protected.any((path) => location.startsWith(path));
}
