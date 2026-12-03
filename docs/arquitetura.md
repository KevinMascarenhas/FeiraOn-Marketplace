# Arquitetura e Stack — FeiraOn

Documento de decisões de arquitetura do app FeiraOn (marketplace do comércio local de Feira de Santana – BA).
Relacionados: [Entidades e Dados](entidades-e-dados.md) · [System Design](system-design.md)

---

## 1. Stack

| Camada | Tecnologia | Versão (pubspec) | Para quê |
|---|---|---|---|
| Framework | **Flutter** (Dart ≥ 3.8) | stable | App Android e iOS com um só código |
| Arquitetura | **MVVM** | — | Separar tela, estado e dados |
| Estado / DI | **Riverpod** (`flutter_riverpod`) | ^3.0.0 | ViewModels (`Notifier`) e injeção de dependências |
| Navegação | **go_router** | ^16.2.0 | Rotas por URL, abas, guarda de login |
| Autenticação | **Firebase Authentication** | `firebase_auth` ^6.0.2 | Login com e-mail e senha |
| Banco de dados | **Cloud Firestore** | `cloud_firestore` ^6.0.1 | NoSQL em tempo real |
| Arquivos | **Cloud Storage** | `firebase_storage` ^13.0.1 | Fotos de produtos e lojas |
| Fase 2 | Cloud Functions, Cloud Messaging | — | Estoque automático e notificações push |
| UI | Material 3, `google_fonts` (Poppins), `cached_network_image` | — | Tema verde e amarelo |
| Formatação | `intl` | — | Moeda R$ e datas em pt-BR |
| Qualidade | `flutter_lints` + `analysis_options.yaml` | ^6.0.0 | Padronização do código |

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
**Decisão:** um único `GoRouter` (`lib/routing/app_router.dart`) exposto por provider, caminhos centralizados em `routes.dart`.

| Rota | Tela | Login? |
|---|---|---|
| `/` | Início (aba) | não |
| `/buscar` | Busca (aba) | não |
| `/carrinho` | Carrinho (aba) | não |
| `/perfil` | Perfil (aba) | não |
| `/favoritos` | Favoritos (atalho em Perfil) | não |
| `/pedidos` | Meus pedidos (atalho em Perfil) | **sim** |
| `/produto/:id` | Detalhe do produto | não |
| `/loja/:id` | Página da loja | não |
| `/login?from=` | Entrar / Criar conta | — |
| `/checkout` | Finalizar compra | **sim** |
As quatro abas principais usam `StatefulShellRoute.indexedStack` (cada aba mantém sua pilha e rolagem). Favoritos e Meus Pedidos compartilham o ramo do Perfil e são abertos pelos atalhos nessa tela.

### ADR-04 — Login opcional (só na compra)
**Decisão de produto:** o usuário navega, busca e monta o carrinho **sem conta**. O login só é pedido ao finalizar a compra.

**Como funciona:**
1. Rotas protegidas ficam em `Routes.protected` (`/checkout`, `/pedidos`).
2. O `redirect` do go_router manda o visitante para `/login?from=/checkout`.
3. O router escuta o `authStateProvider` (`refreshListenable`); quando o login acontece, ele redireciona de volta para o `from`.
4. O carrinho fica no estado do app (não no Firestore), então nada se perde no caminho.

### ADR-05 — Firebase como back-end (BaaS)
**Decisão:** não haverá API própria no MVP. O app fala direto com Firebase Auth, Firestore e Storage; a segurança fica nas **Security Rules**.

**Por quê:** sem servidor para manter, plano gratuito (Spark) suficiente para o projeto, dados em tempo real (lojista vê o pedido na hora), integração oficial com Flutter (FlutterFire).
**Trade-off:** consultas limitadas (sem busca textual nem JOIN) → resolvido com desnormalização e `searchKeywords` (ver [Entidades e Dados](entidades-e-dados.md)).

### ADR-06 — Pagamento fora do app no MVP
**Decisão:** o cliente escolhe Pix, dinheiro ou cartão, mas o pagamento é feito na entrega/retirada, combinado com o lojista. Integração com gateway (Mercado Pago etc.) fica para depois.

### ADR-07 — Um pedido por loja
O carrinho aceita produtos de várias lojas; no checkout ele é dividido e gera um pedido por loja, gravados juntos (batch atômico). Cada lojista gerencia só os seus pedidos.

### ADR-08 — Tema centralizado (design.md)
Cores, espaçamentos e fontes do `design.md` viram tokens em `lib/ui/core/theme/` (`AppColors`, `AppSpacing`, `AppTheme`). Nenhuma tela usa cor "solta" — sempre `AppColors.*` ou `Theme.of(context)`.

| Token | Cor | Uso |
|---|---|---|
| `AppColors.green` | `#1E7B3A` | Primária: app bar, botões, preços |
| `AppColors.yellow` | `#F9C80E` | Secundária: destaques, chips, badge do carrinho |
| `AppColors.background` | `#FAFAF5` | Fundo das telas |
| Fonte | Poppins | Todo o app |

> Ajustar os valores de `app_colors.dart` caso o `design.md` defina tons diferentes.

---

## 3. Estrutura de pastas

```
feiraon/
├── lib/
│   ├── main.dart                  # inicializa Firebase + ProviderScope
│   ├── app.dart                   # MaterialApp.router, tema, idioma pt-BR
│   ├── firebase_options.dart      # gerado pelo `flutterfire configure`
│   │
│   ├── domain/
│   │   └── models/                # MODEL — entidades puras (sem Firebase)
│   │       ├── app_user.dart
│   │       ├── address.dart
│   │       ├── store.dart
│   │       ├── product_category.dart
│   │       ├── product.dart
│   │       ├── cart_item.dart
│   │       └── order.dart
│   │
│   ├── data/
│   │   ├── services/              # wrappers dos SDKs Firebase
│   │   │   ├── auth_service.dart
│   │   │   ├── firestore_service.dart
│   │   │   └── storage_service.dart
│   │   ├── repositories/          # acesso a dados por entidade
│   │   │   ├── auth_repository.dart
│   │   │   ├── store_repository.dart
│   │   │   ├── product_repository.dart
│   │   │   ├── category_repository.dart
│   │   │   └── order_repository.dart
│   │   └── providers.dart         # injeção de dependências (Riverpod)
│   │
│   ├── routing/
│   │   ├── routes.dart            # caminhos e rotas protegidas
│   │   └── app_router.dart        # GoRouter + redirect de login
│   │
│   ├── ui/
│   │   ├── core/                  # compartilhado entre telas
│   │   │   ├── theme/             # app_colors, app_spacing, app_theme
│   │   │   └── widgets/           # app_shell, product_card, empty_state…
│   │   │
│   │   ├── home/                  # uma pasta por funcionalidade:
│   │   │   ├── view_models/       #   VIEWMODEL
│   │   │   └── screens/           #   VIEW (telas *_screen.dart)
│   │   ├── search/
│   │   ├── store/
│   │   ├── product/
│   │   ├── cart/
│   │   ├── checkout/
│   │   ├── auth/
│   │   ├── orders/
│   │   └── profile/
│   │
│   └── utils/                     # formatação de preço, texto, exceções
│
├── test/                          # espelha a estrutura de lib/
├── docs/                          # esta documentação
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
# 1. Gerar as pastas de plataforma (android/, ios/) — não sobrescreve lib/
flutter create . --project-name feiraon --org br.com.feiraon --platforms android,ios

# 2. Dependências
flutter pub get

# 3. Conectar ao Firebase (gera lib/firebase_options.dart)
dart pub global activate flutterfire_cli
flutterfire configure

# 4. Rodar
flutter run
```

No console do Firebase, ativar: **Authentication → E-mail/senha**, **Firestore Database** e **Storage**.
