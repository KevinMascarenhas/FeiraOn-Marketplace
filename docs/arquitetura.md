# Arquitetura e Stack — FeiraOn

Documento de decisões de arquitetura do app FeiraOn (marketplace do comércio local de Feira de Santana – BA).
Relacionados: [Entidades e Dados](entidades-e-dados.md) · [System Design](system-design.md) · [Telas](screens.md) · [Design](design.md)

Última revisão: dezembro de 2026.

---

## 1. Stack

| Camada | Tecnologia | Versão (pubspec) | Para quê |
|---|---|---|---|
| Framework | **Flutter** (Dart ≥ 3.8) | stable | Android e web com um só código (iOS previsto; a pasta `ios/` ainda não existe) |
| Arquitetura | **MVVM** | — | Separar tela, estado e dados |
| Estado / DI | **Riverpod** (`flutter_riverpod`) | ^3.0.0 | ViewModels (`Notifier`) e injeção de dependências |
| Navegação | **go_router** | ^16.2.0 | Rotas por URL, abas, guarda de login |
| Autenticação | **Firebase Authentication** | `firebase_auth` ^6.0.2 | E-mail e senha, com confirmação de e-mail |
| Banco de dados | **Cloud Firestore** | `cloud_firestore` ^6.0.1 | NoSQL em tempo real, região `southamerica-east1` (projeto `feira-on-project`) |
| Fotos | Firestore (`media/`) + `image_picker` | ^1.1.2 | Foto reduzida e gravada em base64 (o plano Spark não inclui o Cloud Storage, ver ADR-09) |
| Localização | `geolocator` | ^14.0.2 | "Lojas próximas" e posição da loja no cadastro |
| Links externos | `url_launcher` | ^6.3.1 | Mapa (abrir o endereço no app de mapas) |
| UI | Material 3, `google_fonts` (Plus Jakarta Sans), `cached_network_image` | — | Tema verde e vermelho (bandeira de Feira de Santana) |
| Formatação | `intl` | — | Moeda R$ e datas em pt-BR |
| Qualidade | `flutter_lints` + `analysis_options.yaml` | ^6.0.0 | Padronização do código |
| Fase 2 | Cloud Functions, Cloud Messaging, Cloud Storage | — | Estoque automático, notificações push e fotos no Storage (exigem o plano Blaze) |

---

## 2. Decisões de arquitetura (ADRs)

### ADR-01 — Padrão MVVM
**Decisão:** usar MVVM (Model–View–ViewModel), seguindo o [guia oficial de arquitetura do Flutter](https://docs.flutter.dev/app-architecture).

- **View** (`ui/<feature>/screens/`): widgets. Só desenham o estado e repassam eventos ("clicou em comprar"). Sem regra de negócio, sem Firebase.
- **ViewModel** (`ui/<feature>/view_models/`): guarda o estado da tela e expõe ações. Fala com repositórios.
- **Model** (`domain/models/`): entidades puras em Dart (Produto, Loja, Pedido…).
- **Repository / Service** (`data/`): acesso a dados. O *service* embrulha o SDK do Firebase; o *repository* converte em models e traduz erros para mensagens em português.

**Por quê:** é o padrão recomendado pelo time do Flutter, divide bem o trabalho entre 5 pessoas (um integrante pode fazer a View enquanto outro faz o ViewModel/Repository) e facilita testes.

### ADR-02 — Riverpod para estado e injeção de dependências
**Decisão:** cada ViewModel é um `Notifier` (ou `AsyncNotifier`) do Riverpod, exposto por um `NotifierProvider`. Services e repositórios também são providers (`lib/data/providers.dart`).

- ViewModels de tela usam `.autoDispose` (o estado some ao sair da tela).
- Estado global (carrinho, sessão) **não** usa autoDispose.
- Dados vindos do Firestore entram como `StreamProvider`/`FutureProvider` derivados do estado do ViewModel.
- Sem geração de código (`riverpod_generator`) por enquanto, para manter a curva de aprendizado baixa.

**Por quê:** seguro em tempo de compilação, não depende de `BuildContext`, permite trocar o Firebase por um fake nos testes (`overrideWithValue`) e é o mais adotado pela comunidade hoje.

**Uso na View:**
```dart
final state = ref.watch(cartViewModelProvider);            // lê e redesenha
ref.read(cartViewModelProvider.notifier).add(product);      // chama ação
```

### ADR-03 — go_router para navegação
**Decisão:** um único `GoRouter` (`lib/routing/app_router.dart`) exposto por provider, caminhos centralizados em `lib/routing/routes.dart`.

| Rota | Tela | Login? |
|---|---|---|
| `/` | Início (aba) | não |
| `/categorias` | Categorias (aba) | não |
| `/lojas` | Lojas e polos (aba) | não |
| `/chat` | Chat: conversas com as lojas e, para o lojista, da loja (aba) | não (visitante vê um convite para entrar) |
| `/perfil` | Perfil (aba) | não |
| `/perfil/favoritos` | Favoritos (dentro da aba Perfil) | não |
| `/perfil/pedidos` | Meus pedidos (dentro da aba Perfil) | não (visitante vê um convite para entrar) |
| `/buscar?q=&categoria=&aba=lojas` | Busca de produtos e lojas | não |
| `/produto/:id` | Detalhe do produto | não |
| `/loja/:id` | Página da loja | não |
| `/polo/:id` | Polo comercial | não |
| `/avaliacoes/:tipo/:id` | Avaliações (`tipo` = `produto` ou `loja`) | não |
| `/carrinho` | Carrinho | não |
| `/notificacoes` | Notificações | não (visitante vê um convite para entrar) |
| `/login?from=` | Entrar / Criar conta | — |
| `/checkout` | Finalizar compra | **sim** |
| `/conversa/:id`, `/conversa/loja/:storeId` | Conversa cliente-loja | **sim** |
| `/perfil/editar`, `/perfil/enderecos`, `/perfil/enderecos/novo`, `/perfil/enderecos/editar` | Perfil e endereços | **sim** |
| `/vendedor`, `/vendedor/cadastro`, `/vendedor/loja`, `/vendedor/produtos…`, `/vendedor/pedidos`, `/vendedor/ofertas…` | Área do lojista | **sim** |

As abas usam `StatefulShellRoute.indexedStack` (cada aba mantém sua pilha e rolagem): Início, Categorias, Lojas, Chat e Perfil. Favoritos e Pedidos são rotas filhas do Perfil, então abrem com a barra visível e o Perfil marcado. No celular elas ficam numa barra inferior; no computador, num menu lateral (ADR-10).

### ADR-04 — Login opcional (só quando precisa)
**Decisão de produto:** o usuário navega, busca, favorita e monta o carrinho **sem conta**. O login só é pedido para finalizar a compra, mexer no perfil ou usar a área do lojista.

**Como funciona:**
1. Rotas protegidas ficam em `Routes.protected` (`/checkout`, `/perfil/editar`, `/perfil/enderecos…` e `/vendedor…`).
2. O `redirect` do go_router manda o visitante para `/login?from=<rota>`.
3. O router escuta o login (`refreshListenable` + `authStateProvider`); quando ele acontece, volta para o `from`.
4. O carrinho fica no estado do app (não no Firestore), então nada se perde no caminho. Favoritos do visitante vão para a conta ao entrar.
5. Checkout, cadastro de loja e área do lojista também exigem **e-mail confirmado** (no app e nas regras, via `request.auth.token.email_verified`).

### ADR-05 — Firebase como back-end (BaaS)
**Decisão:** não há API própria no MVP. O app fala direto com Firebase Auth e Firestore; a segurança fica nas **Security Rules** (`firestore.rules`).

**Por quê:** sem servidor para manter, plano gratuito (Spark) suficiente para o projeto, dados em tempo real (lojista vê o pedido na hora), integração oficial com Flutter (FlutterFire).
**Trade-off:** consultas limitadas (sem busca textual nem JOIN) → resolvido com desnormalização, `searchKeywords` e o catálogo em memória (ADR-12). Sem Cloud Functions, o próprio app grava as notificações e as somas de avaliações, e as regras conferem.

### ADR-06 — Pagamento fora do app no MVP
**Decisão:** o cliente escolhe Pix, dinheiro ou cartão, mas o pagamento é feito na entrega/retirada, combinado com o lojista. Integração com gateway (Mercado Pago etc.) fica para depois.

### ADR-07 — Um pedido por loja
O carrinho aceita produtos de várias lojas; no checkout ele é dividido e gera um pedido por loja, gravados juntos (batch atômico). Cada lojista gerencia só os seus pedidos.

### ADR-08 — Tema centralizado (protótipo do Stitch + cores de Feira)
**Decisão:** as telas seguem o protótipo do Stitch, com a paleta puxada para o verde e o vermelho da bandeira de Feira de Santana. Cores, espaçamentos e textos viram tokens em `lib/ui/core/theme/` (`AppColors`, `AppSpacing`, `AppText`, `AppTheme`). Nenhuma tela usa cor "solta": sempre `AppColors.*` ou `Theme.of(context)`.

| Token | Cor | Uso |
|---|---|---|
| `AppColors.primary` | `#006B35` | Verde principal: botões, preços, "Feira" no logo |
| `AppColors.primaryContainer` | `#008744` | Item selecionado, destaques |
| `AppColors.flagGreen` / `flagRed` | `#009C4E` / `#D62B35` | Faixas da barra superior (`FeiraStripes`), símbolo e "On" do logo |
| `AppColors.surface` / `surfacePage` | `#EDF6EF` / `#E8F2EA` | Fundos levemente esverdeados (os cards são brancos) |
| `AppColors.tertiaryFixedDim` | `#FFBA20` | Estrelas e notas |
| `AppColors.statusAlert` | `#D7263D` | Descontos e favoritos |
| Fonte | Plus Jakarta Sans | Todo o app (`AppText`) |

O `design.md` ("Princesa do Sertão") é a referência conceitual da identidade; os valores que valem no app são os de `app_colors.dart`. A marca fica em `lib/ui/core/widgets/feiraon_logo.dart`: `FeiraOnLogo` (símbolo + "Feira" verde e "On" vermelho) e `FeiraOnMark` (a arte do logo, `assets/branding/feiraon_logo.png`, com cantos arredondados). Os ícones do Android (adaptativo) e da web e a imagem do splash foram gerados a partir dessa arte; o ícone monocromático do Android continua sendo o símbolo antigo em vetor (`assets/branding/feiraon_mark.svg`).

### ADR-09 — Fotos sem Cloud Storage (plano Spark)
**Decisão:** o Cloud Storage exige o plano Blaze (com cartão). No Spark, o app reduz a foto e grava em base64 em `media/{id}` (até ~700 KB); produtos e perfis guardam o endereço `media:<id>`, que o `NetImage` sabe abrir. Links `https://` também funcionam.
**Se o projeto for para o Blaze:** troque o `MediaRepository` pelo Storage e publique o `storage.rules`, que já está pronto.

### ADR-10 — Layout responsivo (web no computador)
**Decisão:** o mesmo código atende celular e computador, mudando o layout pela largura.

- O app ocupa a **tela toda** no computador, sem faixas vazias nas laterais (`WideScreenFrame.appWidth` sem limite; até dez/2026 era uma coluna de 1200 px). O `WideScreenFrame` fica no `builder` do `MaterialApp`.
- A partir de 840 px (`WideScreenFrame.wideLayout`, teste com `WideScreenFrame.isWide(context)`), o `AppShell` troca a barra inferior por um menu lateral (`NavigationRail`).
- **Grades** usam `SliverGridDelegateWithMaxCrossAxisExtent` com `AppSpacing.gridTileMaxWidth` (220 px): 2 colunas no celular, 4 ou 5 no computador. Não use `crossAxisCount` fixo.
- **Telas de formulário e de leitura** (login, carrinho, checkout, produto, avaliações, notificações, perfil, endereços e formulários do lojista) têm o conteúdo numa coluna de 720 px (`WideScreenFrame.readingWidth`), mas o fundo e a barra superior (branca com as faixas da bandeira) vão de ponta a ponta: o router envolve essas rotas com `_narrow(...)`, que recebe a cor de fundo da tela (`background`, padrão `AppColors.surface`; checkout e endereços usam `surfacePage`). Tela nova desse tipo: use a `AppTopBar` e envolva a rota com `_narrow`.
- Imagens com proporção fixa ganham altura máxima no computador (ex.: a galeria do produto vai até 420 px).

### ADR-11 — Notificações dentro do app (sem push no MVP)
**Decisão:** sem Cloud Functions, o próprio app grava o aviso em `users/{uid}/notifications` logo depois de mexer no pedido (pedido novo avisa a loja, mudança de status avisa o cliente, cancelamento avisa a loja). O sino da barra superior mostra os não lidos e a tela fica em `/notificacoes`. Se gravar o aviso falhar, o pedido continua valendo. Push (Cloud Messaging) fica para a fase 2.

### ADR-12 — Catálogo em memória, sem números inventados
**Decisão:** o `CatalogLoader` escuta em tempo real `stores`, `products`, `offers`, `categories` e `hubs` e monta o `CatalogRepository`, uma "foto" imutável do catálogo que todas as telas de vitrine leem. O catálogo de Feira de Santana cabe na memória (centenas de produtos), então busca, filtros e ordenação rodam no app.

- Contagens (lojas por categoria e por polo), notas (`ratingSum / ratingCount`) e distâncias são sempre **calculadas dos dados reais**; campos como `storeCount`, `distanceKm` ou `rating` gravados no banco são ignorados.
- Banner da Home e capa de Categorias vêm de `app_config/home`. Com o banco vazio, as telas mostram estados vazios.

### ADR-13 — Chat cliente-loja no Firestore, dentro do plano Spark
**Contexto:** o cliente precisava falar com a loja sem sair do app (o WhatsApp saiu do app: página da loja, página do produto, Meus pedidos e suporte) e o projeto fica no plano gratuito Spark (sem Cloud Functions e sem Storage; 50 mil leituras e 20 mil gravações por dia).

**Decisão:** uma conversa por par cliente-loja em `chats/{storeId}_{customerId}` (id fixo, sem query para achar), com o resumo (última mensagem e não lidas de cada lado) no próprio documento e as mensagens em `messages`. Enviar é 1 batch de 2 gravações; a caixa de entrada escuta só os resumos (30 conversas); a conversa escuta as 40 últimas mensagens; marcar como lida só grava quando há não lidas. Só texto, sem push: o aviso de mensagem nova é o selo da aba Chat. As regras conferem o dono da loja uma vez, na criação (`sellerId`), e depois só olham o documento da conversa. Detalhes em `docs/entidades-e-dados.md` (3.11.2).

---

## 3. Estrutura de pastas

```
FeiraOn-Marketplace/
├── lib/
│   ├── main.dart                  # inicializa Firebase + ProviderScope
│   ├── app.dart                   # MaterialApp.router, tema, idioma pt-BR, WideScreenFrame
│   ├── firebase_options.dart      # gerado pelo `flutterfire configure` (não editar à mão)
│   │
│   ├── domain/models/             # MODEL — entidades puras (sem Firebase)
│   │   ├── app_user.dart, address.dart, coordinates.dart
│   │   ├── store.dart, store_legal.dart, product.dart, product_category.dart
│   │   ├── offer.dart, cart_item.dart, order.dart, review.dart
│   │   ├── app_notification.dart, app_config.dart
│   │   └── listings.dart          # modelos de vitrine (cards, polos)
│   │
│   ├── data/
│   │   ├── catalog/               # CatalogLoader (Firestore → vitrine) e ListingCodec
│   │   ├── services/              # auth_service, firestore_service (FirestorePaths), location_service
│   │   ├── repositories/          # um por entidade: auth, user, address, store, product, category,
│   │   │                          # offer, order, review, favorites, notification, media, config,
│   │   │                          # catalog, seed
│   │   └── providers.dart         # injeção de dependências (Riverpod)
│   │
│   ├── routing/
│   │   ├── routes.dart            # caminhos e rotas protegidas
│   │   └── app_router.dart        # GoRouter, redirect de login e `_narrow` (coluna de leitura)
│   │
│   ├── ui/
│   │   ├── core/
│   │   │   ├── theme/             # app_colors, app_spacing, app_text, app_theme
│   │   │   ├── view_models/       # estado compartilhado (localização do usuário)
│   │   │   └── widgets/           # app_shell, ui_kit, feiraon_logo, wide_screen_frame,
│   │   │                          # product_card, form_widgets, net_image, feira_stripes…
│   │   ├── auth/  home/  categories/  stores/ (lojas e polos)  store/  product/
│   │   ├── search/  favorites/  cart/  checkout/  orders/  reviews/
│   │   ├── notifications/  profile/  seller/ (área do lojista)
│   │   │   └── cada uma com screens/ (VIEW), view_models/ (VIEWMODEL) e, se precisar, widgets/
│   │
│   └── utils/                     # formatters, text_utils, documents (CPF/CNPJ), app_exception
│
├── assets/
│   ├── seed/seed_data.json        # dados de demonstração
│   └── branding/                  # logo (SVG) e ícone em 512 px
├── test/                          # espelha a estrutura de lib/
├── tools/seed/                    # seed.py e instruções
├── docs/                          # esta documentação
├── android/  web/                 # plataformas (ios/ ainda não gerada)
├── firestore.rules  firestore.indexes.json  storage.rules (pronto para o plano Blaze)
├── pubspec.yaml
└── analysis_options.yaml
```

**Como criar uma nova funcionalidade** (ex.: favoritos):
1. Model em `domain/models/` (se for entidade nova).
2. Repository em `data/repositories/` + provider em `data/providers.dart`.
3. `ui/favorites/view_models/favorites_view_model.dart`.
4. `ui/favorites/screens/favorites_screen.dart` (componentes só dessa tela podem ir em `ui/favorites/widgets/`; os reutilizados ficam em `ui/core/widgets/`).
5. Rota em `routes.dart` e `app_router.dart`.

### Convenções de código
- Arquivos em `snake_case.dart`; classes em `PascalCase`; telas terminam em `Screen`, ViewModels em `ViewModel`.
- Código (classes, campos) em inglês; textos da interface em português.
- Imports relativos dentro de `lib/`.
- Rodar `dart format .` e `flutter analyze` antes de cada PR.

---

## 4. Repositório Git e fluxo de trabalho

**Branches**
- `main` — versão estável/entregável (protegida, só via Pull Request).
- `develop` — integração do time.
- `feature/<card-trello>` — ex.: `feature/tela-checkout`. Sai de `develop` e volta por PR.
- `fix/<descricao>` — correções.

**Commits** — padrão *Conventional Commits*, em português:
```
feat: adiciona tela de checkout
fix: corrige total do carrinho com várias lojas
docs: atualiza modelagem de pedidos
refactor: extrai ProductCard para ui/core
style: formata código com dart format
test: adiciona testes do CartViewModel
chore: atualiza dependências
```

**Pull Requests**
- Um PR por card do Trello; colocar o link do card na descrição.
- Pelo menos 1 aprovação de outro integrante.
- `flutter analyze` sem erros e app rodando.

---

## 5. Como rodar o projeto

```bash
# 1. Dependências
flutter pub get

# 2. Firebase (só se precisar gerar de novo lib/firebase_options.dart)
dart pub global activate flutterfire_cli
flutterfire configure

# 3. Regras e índices do Firestore
firebase deploy --only firestore

# 4. Rodar
flutter run                 # Android (aparelho ou emulador)
flutter run -d chrome       # web

# Antes de abrir um PR
dart format .
flutter analyze
flutter test
```

No console do Firebase (projeto `feira-on-project`), ativar **Authentication → E-mail/senha** e **Firestore Database** (região `southamerica-east1`). O Storage não é usado no plano Spark (ADR-09).

Para gerar a pasta do iOS quando for preciso: `flutter create . --platforms ios` (não sobrescreve `lib/`).

**Dados de demonstração:** com uma conta `admin` (campo `role` em `users/{uid}`), toque em Perfil > "Importar dados de demonstração", ou use `tools/seed/seed.py` (ver `tools/seed/README.md`).
