/// Caminhos de navegação do app (go_router).
abstract final class Routes {
  // Abas (barra inferior)
  static const home = '/';
  static const categories = '/categorias';
  static const stores = '/lojas';
  static const chat = '/chat';
  static const profile = '/perfil';

  // Dentro da aba Perfil (rotas filhas, abertas a visitantes)
  static const favoritesSegment = 'favoritos';
  static const ordersSegment = 'pedidos';
  static const favorites = '$profile/$favoritesSegment';
  static const orders = '$profile/$ordersSegment';

  // Telas empilhadas
  static const search = '/buscar';
  static const cart = '/carrinho';
  static const notifications = '/notificacoes';
  static const login = '/login';
  static const checkout = '/checkout';
  static const productPattern = '/produto/:id';
  static const storePattern = '/loja/:id';
  static const hubPattern = '/polo/:id';

  // Chat cliente-loja (exigem login). "loja" antes de ":id".
  static const conversation = '/conversa';
  static const chatWithStorePattern = '/conversa/loja/:storeId';
  static const chatPattern = '/conversa/:id';

  /// Conversa do usuário logado com a loja (abre pela página da loja e
  /// cria a conversa na primeira mensagem).
  static String chatWithStore(String storeId) => '/conversa/loja/$storeId';

  /// Conversa já existente (caixa de entrada).
  static String chatConversation(String chatId) => '/conversa/$chatId';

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
  /// o perfil, mexer nos endereços ou usar a área do lojista.
  ///
  /// `/perfil/favoritos` e `/perfil/pedidos` ficam abertas: o visitante
  /// favorita sem conta, e em Pedidos a tela mostra um convite para entrar.
  /// A aba `/chat` também (convite para entrar); a conversa (`/conversa`)
  /// exige login.
  static const protected = [
    checkout,
    profileEdit,
    addresses,
    seller,
    conversation,
  ];

  static bool requiresAuth(String location) =>
      protected.any((path) => location.startsWith(path));
}
