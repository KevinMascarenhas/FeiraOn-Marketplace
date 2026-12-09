# Screens — FeiraOn

Protótipos das telas do app feitos no Stitch AI (projeto **"FeiraOn Mobile Prototype"**),
usados como referência para implementar as Views em `lib/ui/<funcionalidade>/screens/`.

As telas Flutter reproduzem o layout, as cores (tokens do design system em
`lib/ui/core/theme/`) e a fonte Plus Jakarta Sans do protótipo.

## Tela → rota → código

| Tela do Stitch | Rota | View | ViewModel |
|---|---|---|---|
| Home | `/` (aba Início) | `ui/home/screens/home_screen.dart` | `home_view_model.dart` |
| Categorias | `/categorias` (aba) | `ui/categories/screens/categories_screen.dart` | `categories_view_model.dart` |
| Lojas | `/lojas` (aba) | `ui/stores/screens/stores_screen.dart` | `stores_view_model.dart` |
| Chat — caixa de entrada única (sem protótipo) | `/chat` (aba) | `ui/chat/screens/chat_inbox_screen.dart` | `chat_view_models.dart` |
| Chat — conversa (sem protótipo) | `/conversa/:id`, `/conversa/loja/:storeId` | `ui/chat/screens/chat_screen.dart` | `chat_view_models.dart` |
| Favoritos | `/perfil/favoritos` (dentro do Perfil) | `ui/favorites/screens/favorites_screen.dart` | `favorites_view_model.dart` |
| Meus Pedidos | `/perfil/pedidos` (dentro do Perfil) | `ui/orders/screens/orders_screen.dart` | `orders_view_model.dart` |
| Perfil | `/perfil` (aba) | `ui/profile/screens/profile_screen.dart` | `profile_view_model.dart` |
| Busca e Resultados (abas Produtos / Lojas + folha "Filtros") | `/buscar?q=&categoria=&aba=lojas` | `ui/search/screens/search_screen.dart` (+ `widgets/search_filters_sheet.dart`) | `search_view_model.dart` |
| Detalhes do Produto | `/produto/:id` | `ui/product/screens/product_detail_screen.dart` | `product_detail_view_model.dart` |
| Página da Loja | `/loja/:id` | `ui/store/screens/store_screen.dart` | `store_view_model.dart` |
| Detalhes do Polo | `/polo/:id` | `ui/stores/screens/hub_screen.dart` | `hub_view_model.dart` |
| Avaliações (sem protótipo) | `/avaliacoes/:tipo/:id` (`tipo` = `produto` ou `loja`) | `ui/reviews/screens/reviews_screen.dart` | `reviews_view_model.dart` |
| Notificações (sem protótipo) | `/notificacoes` | `ui/notifications/screens/notifications_screen.dart` | `notifications_view_model.dart` |
| Carrinho (sem protótipo) | `/carrinho` | `ui/cart/screens/cart_screen.dart` | `cart_view_model.dart` |
| Login / Cadastro | `/login` | `ui/auth/screens/login_screen.dart` | `auth_view_model.dart` |
| Checkout (sem protótipo) | `/checkout` | `ui/checkout/screens/checkout_screen.dart` | `checkout_view_model.dart` |
| Editar perfil (sem protótipo) | `/perfil/editar` | `ui/profile/screens/profile_edit_screen.dart` | `profile_view_model.dart` |
| Meus endereços (sem protótipo) | `/perfil/enderecos`, `/perfil/enderecos/novo`, `/perfil/enderecos/editar` | `ui/profile/screens/addresses_screen.dart` | `addresses_view_model.dart` |
| Painel do Vendedor | `/vendedor` | `ui/seller/screens/seller_dashboard_screen.dart` | `seller_view_models.dart` |
| Cadastrar loja / Dados da loja | `/vendedor/cadastro`, `/vendedor/loja` | `ui/seller/screens/store_form_screen.dart` | `seller_view_models.dart` |
| Meus Produtos | `/vendedor/produtos` | `ui/seller/screens/seller_products_screen.dart` | `seller_view_models.dart` |
| Adicionar / Editar Produto | `/vendedor/produtos/novo`, `/vendedor/produtos/:id` | `ui/seller/screens/product_form_screen.dart` | `seller_view_models.dart` |
| Pedidos recebidos (sem protótipo) | `/vendedor/pedidos` | `ui/seller/screens/seller_orders_screen.dart` | `seller_view_models.dart` |
| Ofertas da loja (sem protótipo) | `/vendedor/ofertas`, `/vendedor/ofertas/nova`, `/vendedor/ofertas/:id` | `ui/seller/screens/seller_offers_screen.dart` | `seller_view_models.dart` |

As telas da área do lojista e do checkout seguem o design system (`ui_kit.dart` e `form_widgets.dart`), mas foram feitas sem protótipo do Stitch.

## Componentes compartilhados

`lib/ui/core/widgets/ui_kit.dart` reúne os componentes do design system: barra superior
(`AppTopBar`), cards (`AppCard`), selos (`Pill`, `DiscountBadge`), chips de filtro,
campo de busca, botões em pílula, nota/avaliação e favorito. As 5 abas (Início, Categorias, Lojas, Chat e Perfil) ficam em
`app_shell.dart` (barra inferior no celular, menu lateral no computador). A marca fica em
`feiraon_logo.dart`: `FeiraOnLogo` (símbolo + "Feira" verde e "On" vermelho) e `FeiraOnMark`
(a arte do logo, `assets/branding/feiraon_logo.png`, com cantos arredondados).

## Computador (web)

O protótipo é de celular; no computador as mesmas telas se ajustam (detalhes no ADR-10 de
`arquitetura.md`):

- o app ocupa a tela toda, sem faixas vazias nas laterais (`WideScreenFrame`);
- a partir de 840 px de largura, as abas viram um menu lateral;
- as grades de produtos passam de 2 para 4 ou 5 colunas (cards de até 220 px);
- login, carrinho, checkout, produto, avaliações, notificações, perfil, endereços e os
  formulários do lojista têm o conteúdo numa coluna de 720 px no centro, com o fundo e a
  barra superior de ponta a ponta.

## Dados das telas

As telas leem o `CatalogRepository`, montado em tempo real pelo `CatalogLoader` a partir do
Firestore (`stores`, `products`, `offers`, `categories`, `hubs`). Os campos extras de vitrine
(nota, distância, selos...) ficam nos próprios documentos e são convertidos pelo `ListingCodec`.

Nada é fixo no código: o banner da Home e a capa de Categorias vêm de `app_config/home`, e
contagens, bairros e textos de entrega são calculados a partir das lojas. Com o banco vazio as
telas mostram estados vazios. Para popular o banco, veja `tools/seed/README.md`.
