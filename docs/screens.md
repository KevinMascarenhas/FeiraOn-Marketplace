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
| Favoritos | `/favoritos` (atalho em Perfil) | `ui/favorites/screens/favorites_screen.dart` | `favorites_view_model.dart` |
| Meus Pedidos | `/pedidos` (atalho em Perfil) | `ui/orders/screens/orders_screen.dart` | `orders_view_model.dart` |
| Perfil | `/perfil` (aba) | `ui/profile/screens/profile_screen.dart` | `profile_view_model.dart` |
| Busca e Resultados | `/buscar?q=&categoria=` | `ui/search/screens/search_screen.dart` | `search_view_model.dart` |
| Detalhes do Produto | `/produto/:id` | `ui/product/screens/product_detail_screen.dart` | `product_detail_view_model.dart` |
| Página da Loja | `/loja/:id` | `ui/store/screens/store_screen.dart` | `store_view_model.dart` |
| Detalhes do Polo | `/polo/:id` | `ui/stores/screens/hub_screen.dart` | `hub_view_model.dart` |
| Carrinho (sem protótipo) | `/carrinho` | `ui/cart/screens/cart_screen.dart` | `cart_view_model.dart` |
| Login / Cadastro | `/login` | `ui/auth/screens/login_screen.dart` | — (a implementar) |
| Checkout | `/checkout` | `ui/checkout/screens/checkout_screen.dart` | — (a implementar) |

Ainda sem tela no app: Painel do Vendedor, Meus Produtos e Adicionar Produto (área do lojista).

## Componentes compartilhados

`lib/ui/core/widgets/ui_kit.dart` reúne os componentes do design system: barra superior
(`AppTopBar`), cards (`AppCard`), selos (`Pill`, `DiscountBadge`), chips de filtro,
campo de busca, botões em pílula, nota/avaliação e favorito. As 4 abas principais ficam
na barra inferior em `app_shell.dart`; Favoritos e Meus Pedidos são acessados pelo Perfil.
A marca fica em `feiraon_logo.dart` e usa `assets/branding/feiraon_icon_512.png`.

## Dados das telas

Enquanto o Firestore está vazio, as telas leem os dados do protótipo
(`lib/data/demo/demo_catalog.dart`) pelo `CatalogRepository`. As fotos são as do Stitch
(`demo_images.dart`) e são carregadas pela internet. Para usar dados reais, troque a
implementação do `CatalogRepository`; as Views e ViewModels não mudam.
