# AGENTS.md — FeiraOn

Instruções para agentes de IA (e novos integrantes) que forem trabalhar neste repositório.
Leia este arquivo inteiro antes de alterar qualquer código.

## Sobre o projeto

**FeiraOn** é um app mobile de marketplace do comércio local de **Feira de Santana (BA)**: feirantes e lojistas publicam produtos e ofertas, e consumidores navegam, reservam e acompanham pedidos.
Trabalho em grupo da disciplina de Desenvolvimento Mobile (faculdade).

- **Plataformas:** Android e iOS
- **Idioma da interface:** português (pt-BR)
- **Identidade visual:** verde e amarelo (design system definido no `design.md`)
- **Protótipos das telas:** feitos no Stitch AI, com referência em `docs/screens.md`

## Stack

| Camada | Tecnologia |
|---|---|
| Framework | Flutter (Dart ≥ 3.8) |
| Arquitetura | MVVM |
| Estado / injeção de dependências | Riverpod (`flutter_riverpod` ^3), sem geração de código |
| Navegação | go_router |
| Back-end | Firebase: Authentication (e-mail e senha), Cloud Firestore, Cloud Storage |
| UI | Material 3, Google Fonts (Plus Jakarta Sans), `cached_network_image` |
| Formatação | `intl` (moeda R$ e datas em pt-BR) |

Não há API própria: o app fala direto com o Firebase, e a segurança fica nas Security Rules.

## Documentação (fonte da verdade)

- `docs/arquitetura.md`: decisões de arquitetura (ADRs), estrutura de pastas, convenções e como rodar
- `docs/entidades-e-dados.md`: modelagem do Firestore (coleções, campos, regras de negócio, índices e regras de segurança)
- `docs/system-design.md`: diagramas (visão geral, camadas MVVM e fluxo de compra), com a imagem em `docs/system-design.png`
- `docs/screens.md`: protótipos das telas e mapeamento tela → rota → pasta

Ao mudar uma decisão de arquitetura ou o modelo de dados, **atualize o doc correspondente no mesmo commit**.

## Estrutura de pastas

```
lib/
├── main.dart                 # inicializa Firebase + ProviderScope
├── app.dart                  # MaterialApp.router, tema, locale pt-BR
├── firebase_options.dart     # gerado pelo `flutterfire configure` (não editar à mão)
├── domain/models/            # MODEL: entidades puras em Dart (sem import do Firebase)
├── data/
│   ├── services/             # wrappers finos dos SDKs Firebase
│   ├── repositories/         # acesso a dados por entidade → retorna models
│   └── providers.dart        # injeção de dependências (Riverpod)
├── routing/
│   ├── routes.dart           # caminhos e lista de rotas protegidas
│   └── app_router.dart       # GoRouter + redirect de login
├── ui/
│   ├── core/theme/           # AppColors, AppSpacing, AppTheme
│   ├── core/widgets/         # componentes reutilizados (ProductCard, AppShell, EmptyState…)
│   └── <funcionalidade>/
│       ├── screens/          # VIEW: *_screen.dart
│       ├── view_models/      # VIEWMODEL: *_view_model.dart
│       └── widgets/          # (opcional) componentes usados só nessa funcionalidade
└── utils/                    # formatters, text_utils, AppException
test/                         # espelha a estrutura de lib/
docs/                         # documentação
```

Funcionalidades em `lib/ui/`: `auth`, `home`, `categories`, `stores` (lojas e polos), `store`, `product`, `search`, `favorites`, `cart`, `checkout`, `orders`, `profile`.
Ainda não existem pastas para: área do lojista (`seller`) e ofertas (`offers`).

## Regras de arquitetura (MVVM)

Fluxo de dependência: **View → ViewModel → Repository → Service → Firebase**. Nunca no sentido inverso.

1. **Views** (`screens/`) só desenham o estado e repassam eventos. Sem regra de negócio e sem chamada ao Firebase.
   - Leitura de estado: `ref.watch(xViewModelProvider)`
   - Ações: `ref.read(xViewModelProvider.notifier).acao()`
2. **ViewModels** são `Notifier`/`AsyncNotifier` do Riverpod com estado imutável (`copyWith`).
   - Use `NotifierProvider.autoDispose` para estado de tela.
   - Estado global (carrinho, sessão) **não** usa autoDispose.
   - Dados do Firestore entram como `StreamProvider`/`FutureProvider` derivados, no mesmo arquivo do ViewModel.
3. **Repositories** convertem documentos em models e traduzem exceções do Firebase em `AppException`, com mensagem em pt-BR pronta para exibir.
4. **Models** (`domain/models/`) não importam nada do Firebase. Conversão de `Timestamp` para `DateTime` acontece em `FirestoreService.normalize`.
5. Todo novo service ou repositório ganha um provider em `lib/data/providers.dart`.
6. Nomes de coleções ficam só em `FirestorePaths` (`lib/data/services/firestore_service.dart`). Não escreva strings de coleção soltas.

## Regras de negócio importantes

- **Login opcional:** o visitante navega, busca e monta o carrinho sem conta. O login só é exigido nas rotas de `Routes.protected` (hoje só `/checkout`; `/pedidos` volta a ser protegida quando a tela ler os pedidos do Firestore). O `redirect` do go_router manda para `/login?from=<rota>` e volta depois do login.
- **Carrinho** fica só no estado do app (Riverpod), não no Firestore.
- **Um pedido por loja:** no checkout o carrinho é agrupado por loja e gera N pedidos gravados num batch atômico.
- **Preços em centavos (`int`)**: R$ 12,50 = `1250`. Nunca use `double` para dinheiro. Para exibir, use `formatPrice()` de `utils/formatters.dart`.
- **Itens do pedido** guardam nome e preço do momento da compra (snapshot).
- **Busca:** o Firestore não tem busca textual. Produtos salvam `searchKeywords` (prefixos do nome, sem acento, gerados por `buildSearchKeywords`) e a busca usa `arrayContains`.
- **Ofertas** (`offers`) têm validade (`startsAt`/`endsAt`) e podem ser pausadas (`isActive`). Oferta válida substitui o preço no carrinho e no pedido. Cada produto tem no máximo uma oferta ativa.
- **Pagamento** não passa pelo app no MVP: Pix, dinheiro ou cartão, combinado na entrega ou retirada.
- **Tipos de conta:** `customer` (cliente), `seller` (lojista) e `admin`. O lojista tem `storeId` no perfil.
- Status do pedido: `pending → confirmed → preparing → outForDelivery | readyForPickup → delivered`, e `canceled` a partir de `pending` ou `confirmed`.

## Convenções de código

- Código (classes, campos, coleções) em **inglês**; textos da interface e mensagens de erro em **português**.
- Arquivos em `snake_case.dart`; telas terminam em `Screen`, ViewModels em `ViewModel`.
- Imports relativos dentro de `lib/`.
- Cores e espaçamentos sempre via `AppColors`, `AppSpacing` ou `Theme.of(context)`. Nada de `Color(0x...)` solto nas telas.
- A categoria de produto se chama `ProductCategory` (o nome `Category` conflita com o Flutter).
- Datas de criação/atualização usam `FieldValue.serverTimestamp()`.

## Comandos

```bash
flutter create . --project-name feiraon --org br.com.feiraon --platforms android,ios   # 1ª vez: gera android/ e ios/
flutter pub get
flutterfire configure          # gera lib/firebase_options.dart
dart format .
flutter analyze                # precisa passar sem erros antes de qualquer PR
flutter test
flutter run
```

## Git

- Branches: `main` (estável, só via PR), `develop` (integração), `feature/<card-do-trello>`, `fix/<descricao>`.
- Commits no padrão **Conventional Commits em português**: `feat:`, `fix:`, `docs:`, `refactor:`, `style:`, `test:`, `chore:`.
- Um PR por card do Trello, com o link do card na descrição e pelo menos 1 aprovação.

## Estado atual (out/2026)

**Pronto:**
- Arquitetura, stack e documentação
- Estrutura de pastas MVVM
- Models de todas as entidades, exceto `Offer` (modelada só no doc)
- Services e repositórios: auth, stores, products, categories, orders
- Providers de injeção de dependências
- Router com 4 abas principais (`StatefulShellRoute`); Favoritos e Meus Pedidos ficam no ramo do Perfil
- Tema e componentes iguais ao protótipo do Stitch (tokens em `lib/ui/core/theme/`, componentes em `lib/ui/core/widgets/ui_kit.dart`)
- Telas recriadas a partir do Stitch: Home, Categorias, Lojas, Detalhes do Polo, Página da Loja, Detalhes do Produto, Busca, Favoritos, Meus Pedidos e Perfil (ver `docs/screens.md`)
- `CartViewModel` e `FavoritesViewModel` (globais)
- Firebase configurado pelo `flutterfire configure` (projeto `feira-on-project`)

**Dados de demonstração:** as telas leem `lib/data/demo/demo_catalog.dart` via `CatalogRepository`. Trocar para o Firestore é o próximo passo.

**Placeholders ("Em construção"):** login e checkout.

**Ainda não existe:**
- Model, repositório e telas de ofertas
- Área do lojista (o Stitch tem Painel do Vendedor, Meus Produtos e Adicionar Produto)
- Persistência de favoritos no Firestore
- `firestore.rules` e `firestore.indexes.json`
- Testes
- Pasta `ios/`

**Atenção:**
- O código foi escrito sem rodar o Flutter. Rode `flutter analyze` antes de construir em cima.
- As telas do Stitch também foram escritas sem rodar o Flutter: rode `dart format .` e `flutter analyze` e corrija o que aparecer.
- Fotos do protótipo vêm da internet (`demo_images.dart`); sem conexão aparece o placeholder.

## Backlog (Trello: "App Feira Marketplace - Kanban")

1. Setup do projeto e infraestrutura Firebase
2. Implementação das telas a partir dos protótipos
3. Navegação e componentes base
4. Autenticação e cadastro de usuários
5. Home e categorias
6. Busca e filtros
7. Produto e loja
8. Carrinho, reserva e pedidos
9. Área do lojista
10. Ofertas e favoritos
11. Perfil do consumidor
12. Testes, validação e entrega

## Equipe

Kevin Mascarenhas Bastos · João Pedro Santana de Souza Vinhas · Estêvão Cunha Macedo · Pedro Henrique Oliveira Souza · João Nicolas Freitas Araujo
