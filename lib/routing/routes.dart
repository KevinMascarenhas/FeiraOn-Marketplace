/// Caminhos de navegação do app (go_router).
abstract final class Routes {
  // Abas (barra inferior)
  static const home = '/';
  static const categories = '/categorias';
  static const stores = '/lojas';
  static const favorites = '/favoritos';
  static const orders = '/pedidos';
  static const profile = '/perfil';

  // Telas empilhadas
  static const search = '/buscar';
  static const cart = '/carrinho';
  static const notifications = '/notificacoes';
  static const login = '/login';
  static const checkout = '/checkout';
  static const productPattern = '/produto/:id';
  static const storePattern = '/loja/:id';
  static const hubPattern = '/polo/:id';

  static String product(String id) => '/produto/$id';
  static String store(String id) => '/loja/$id';
  static String hub(String id) => '/polo/$id';

  /// Busca já filtrada por categoria: `/buscar?categoria=moda`.
  /// Com [stores] abre direto na aba "Lojas" (`&aba=lojas`).
  static String searchCategory(String categoryId, {bool stores = false}) =>
      Uri(
        path: search,
        queryParameters: {'categoria': categoryId, if (stores) 'aba': 'lojas'},
      ).toString();

  /// Avaliações de um produto ou loja: `/avaliacoes/produto/air-force-1`.
  /// [targetSlug] é `ReviewTarget.slug` ("produto" ou "loja").
  static const reviewsPattern = '/avaliacoes/:tipo/:id';
  static String reviews(String targetSlug, String id) =>
      '/avaliacoes/$targetSlug/$id';

  // Perfil (exigem login)
  static const profileEdit = '/perfil/editar';
  static const addresses = '/perfil/enderecos';
  static const addressNew = '/perfil/enderecos/novo';

  /// Edição: o endereço vai em `extra`.
  static const addressEdit = '/perfil/enderecos/editar';

  // Área do lojista (exigem login; as telas checam se o usuário é lojista)
  static const seller = '/vendedor';
  static const sellerSignup = '/vendedor/cadastro';
  static const sellerStore = '/vendedor/loja';
  static const sellerProducts = '/vendedor/produtos';
  static const sellerProductNew = '/vendedor/produtos/novo';
  static const sellerProductPattern = '/vendedor/produtos/:id';
  static const sellerOrders = '/vendedor/pedidos';
  static const sellerOffers = '/vendedor/ofertas';
  static const sellerOfferNew = '/vendedor/ofertas/nova';
  static const sellerOfferPattern = '/vendedor/ofertas/:id';

  static String sellerProduct(String id) => '/vendedor/produtos/$id';
  static String sellerOffer(String id) => '/vendedor/ofertas/$id';

  /// Nova oferta já com o produto escolhido.
  static String sellerOfferForProduct(String productId) => Uri(
    path: sellerOfferNew,
    queryParameters: {'produto': productId},
  ).toString();

  /// Rotas que exigem login. O resto do app é aberto a visitantes:
  /// o login só é pedido quando o usuário vai finalizar a compra, editar
  /// o perfil ou usar a área do lojista.
  ///
  /// `/pedidos` (aba) fica aberta: para visitantes a tela mostra um
  /// convite para entrar, em vez de redirecionar ao trocar de aba.
  static const protected = [checkout, '/perfil/', seller];

  static bool requiresAuth(String location) =>
      protected.any((path) => location.startsWith(path));
}
