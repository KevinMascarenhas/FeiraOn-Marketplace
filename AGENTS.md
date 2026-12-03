# AGENTS.md — FeiraOn

Instruções para agentes de IA (e novos integrantes) que forem trabalhar neste repositório.
Leia este arquivo inteiro antes de alterar qualquer código.

## Sobre o projeto

**FeiraOn** é um app mobile de marketplace do comércio local de **Feira de Santana (BA)**: feirantes e lojistas publicam produtos e ofertas, e consumidores navegam, reservam e acompanham pedidos.
Trabalho em grupo da disciplina de Desenvolvimento Mobile (faculdade).

- **Plataformas:** Android e web (celular e computador). A pasta `ios/` ainda não foi gerada (`flutter create . --platforms ios`)
- **Idioma da interface:** português (pt-BR)
- **Identidade visual:** verde e vermelho, das cores da bandeira de Feira de Santana (`AppColors.flagGreen`/`flagRed`): faixas vermelha e verde na base da barra superior (`FeiraStripes`), logo com o símbolo da caixa d'água de Feira (topo listrado verde e vermelho, `FeiraOnMark` em `ui/core/widgets/feiraon_logo.dart`; SVG e ícone em `assets/branding/`) + "Feira" verde e "On" vermelho e categorias em verde. Telas seguem o protótipo do Stitch
- **Protótipos das telas:** feitos no Stitch AI, com referência em `docs/screens.md`

## Stack

| Camada | Tecnologia |
|---|---|
| Framework | Flutter (Dart ≥ 3.8) |
| Arquitetura | MVVM |
| Estado / injeção de dependências | Riverpod (`flutter_riverpod` ^3), sem geração de código |
| Navegação | go_router |
| Back-end | Firebase: Authentication (e-mail e senha) e Cloud Firestore (região `southamerica-east1`). Sem Cloud Storage: o projeto está no plano gratuito Spark |
| UI | Material 3, Google Fonts (Plus Jakarta Sans), `cached_network_image` |
| Aparelho | `geolocator` (GPS), `image_picker` (fotos), `url_launcher` (mapa) |
| Formatação | `intl` (moeda R$ e datas em pt-BR) |

Não há API própria: o app fala direto com o Firebase, e a segurança fica nas Security Rules.

## Documentação (fonte da verdade)

- `docs/arquitetura.md`: decisões de arquitetura (ADRs), estrutura de pastas, convenções e como rodar
- `docs/entidades-e-dados.md`: modelagem do Firestore (coleções, campos, regras de negócio, índices e regras de segurança)
- `docs/system-design.md`: diagramas (visão geral, camadas MVVM e fluxo de compra), com a imagem em `docs/system-design.png`
- `docs/screens.md`: protótipos das telas, mapeamento tela → rota → pasta e como as telas ficam no computador
- `docs/design.md`: referência conceitual da identidade visual (os valores do app estão em `lib/ui/core/theme/`)

Ao mudar uma decisão de arquitetura ou o modelo de dados, **atualize o doc correspondente no mesmo commit**.

## Estrutura de pastas

```
lib/
├── main.dart                 # inicializa Firebase + ProviderScope
├── app.dart                  # MaterialApp.router, tema, locale pt-BR
├── firebase_options.dart     # gerado pelo `flutterfire configure` (não editar à mão)
├── domain/models/            # MODEL: entidades puras em Dart (sem import do Firebase)
├── data/
│   ├── catalog/              # CatalogLoader (Firestore -> vitrine) e ListingCodec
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

Funcionalidades em `lib/ui/`: `auth`, `home`, `categories`, `stores` (lojas e polos), `store`, `product`, `search`, `favorites`, `cart`, `checkout`, `orders`, `reviews`, `notifications`, `chat`, `profile` e `seller` (área do lojista: painel, produtos, pedidos, ofertas e dados da loja).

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

- **Login opcional:** o visitante navega, busca, favorita e monta o carrinho sem conta. O login só é exigido nas rotas de `Routes.protected` (`/checkout`, `/perfil/editar`, `/perfil/enderecos...`, `/vendedor/...` e `/conversa/...`). O `redirect` do go_router manda para `/login?from=<rota>` e volta depois do login. `/perfil/favoritos` e `/perfil/pedidos` ficam abertas (Pedidos mostra um convite para entrar).
- **Catálogo:** as telas leem o `CatalogRepository`, uma "foto" do catálogo que o `CatalogLoader` monta em tempo real a partir de `stores`, `products`, `offers`, `categories` e `hubs`. **Não há dado fixo no app:** banner da Home e capa de Categorias vêm de `app_config/home`; contagens, bairros, taxas e prazos são calculados dos dados. Busca e filtros rodam no app em cima dessa foto.
- **Fotos (plano Spark, sem Storage):** o app reduz a foto e grava em base64 em `media/{id}`; produtos e perfil guardam `media:<id>`, que o `NetImage` sabe abrir. Links `https://` também funcionam.
- **E-mail confirmado:** o cadastro dispara o link de confirmação do Firebase Auth. Checkout, cadastro de loja e área do lojista exigem e-mail confirmado (app e `firestore.rules`, via `request.auth.token.email_verified`).
- **Avaliações:** `stores/{id}/reviews/{orderId}`, uma por pedido entregue. A nota da loja é `ratingSum / ratingCount`, somados no mesmo batch e conferidos pelas regras.
- **Favoritos:** visitante guarda na memória; logado grava em `users/{uid}/favorites/{kind}_{id}` (`kind` = `product`, `store` ou `hub`). Ao entrar, os favoritos do visitante vão para a conta.
- **Virar lojista:** "Quero vender no FeiraOn" (Perfil) cria a loja e muda o `role` para `seller` num único batch. As regras só deixam o `role` mudar assim.
- **Carrinho** fica só no estado do app (Riverpod), não no Firestore.
- **Um pedido por loja:** no checkout o carrinho é agrupado por loja e gera N pedidos gravados num batch atômico.
- **Preços em centavos (`int`)**: R$ 12,50 = `1250`. Nunca use `double` para dinheiro. Para exibir, use `formatPrice()` de `utils/formatters.dart`.
- **Itens do pedido** guardam nome e preço do momento da compra (snapshot).
- **Busca:** o Firestore não tem busca textual. Produtos salvam `searchKeywords` (prefixos do nome, sem acento, gerados por `buildSearchKeywords`) e a busca usa `arrayContains`.
- **Ofertas** (`offers`) têm validade (`startsAt`/`endsAt`) e podem ser pausadas (`isActive`). Oferta válida substitui o preço no carrinho e no pedido. Cada produto tem no máximo uma oferta ativa.
- **Pagamento** não passa pelo app no MVP: Pix, dinheiro ou cartão, combinado na entrega ou retirada.
- **Tipos de conta:** `customer` (cliente), `seller` (lojista) e `admin`. O lojista tem `storeId` no perfil.
- Status do pedido: `pending → confirmed → preparing → outForDelivery | readyForPickup → delivered`, e `canceled` a partir de `pending` ou `confirmed`. A loja leva até `outForDelivery`/`readyForPickup`; **quem marca `delivered` é o cliente** ("Recebi o pedido" / "Já retirei" em Meus pedidos), e só então pode avaliar.
- **Loja verificada:** o selo vem do campo `verified` da loja, que só o admin liga no console do Firebase (o app nunca grava; as regras bloqueiam). Toda loja precisa de **CNPJ ou CPF** válido no cadastro, guardado em `stores/{id}/private/legal` (só o dono e o admin leem).
- **Sem números inventados:** contagem de lojas por categoria e por polo, nota (de lojas, produtos e polos) e distância são sempre calculadas dos dados reais. Campos como `storeCount`, `distanceKm` ou `rating` gravados no banco são ignorados.
- **Localização:** a loja marca a posição pelo GPS no cadastro (`latitude`/`longitude`); o usuário libera a dele em "Lojas próximas" (Início), que mostra só lojas a até 2 km. Pacote `geolocator`; a posição do usuário fica em `userPositionProvider` e o `catalogRepositoryProvider` calcula as distâncias.
- **Categorias:** "O que você vende?" no cadastro da loja é a escolha entre as categorias do banco (`categories`); a primeira escolhida vira o ramo principal (`segment`).
- **Chat cliente-loja:** `chats/{storeId}_{customerId}` (resumo da conversa) + `messages` (só texto, até 1000 caracteres). Só o cliente começa, pelo botão "Conversar" da página da loja; o lojista responde pela mesma aba Chat (lista única: conversas como cliente e da loja juntas, as da loja marcadas "Cliente da sua loja"). Feito para o plano Spark: enviar = 1 batch de 2 gravações, caixa de entrada lê só resumos (30), conversa escuta as 40 últimas mensagens, sem push nem fotos. Detalhes em `docs/entidades-e-dados.md` (3.11.2).
- **Bairros:** a lista oficial dos 50 bairros de Feira de Santana (LC 018/2004 + LC 075/2013) fica fixa em `feiraDistricts` (`domain/models/feira_districts.dart`) — é a única lista fixa do app. O cadastro da loja escolhe o bairro dela (`showDistrictPicker`, sem texto livre) e o filtro "Bairro" da busca usa a mesma lista; a comparação ignora acento e maiúsculas (`sameDistrict`). Polos (Feiraguai etc.) não são bairros.

## Convenções de código

- Código (classes, campos, coleções) em **inglês**; textos da interface e mensagens de erro em **português**.
- Arquivos em `snake_case.dart`; telas terminam em `Screen`, ViewModels em `ViewModel`.
- Imports relativos dentro de `lib/`.
- Cores e espaçamentos sempre via `AppColors`, `AppSpacing` ou `Theme.of(context)`. Nada de `Color(0x...)` solto nas telas.
- A categoria de produto se chama `ProductCategory` (o nome `Category` conflita com o Flutter).
- Datas de criação/atualização usam `FieldValue.serverTimestamp()`.
- **Telas responsivas (web no computador):** grades com `SliverGridDelegateWithMaxCrossAxisExtent` e `AppSpacing.gridTileMaxWidth`, nunca `crossAxisCount` fixo; layout de computador com `WideScreenFrame.isWide(context)`; tela nova de formulário ou de leitura entra no router envolvida em `_narrow(...)` (coluna de 720 px). Detalhes no ADR-10 de `docs/arquitetura.md`.
- **Logo:** use `FeiraOnLogo` (símbolo + nome) ou `FeiraOnMark` (só o símbolo; `color:` para a versão de uma cor). Não desenhe o logo de outro jeito nas telas.

## Comandos

```bash
flutter create . --project-name feiraon --org br.com.feiraon --platforms android,ios   # 1ª vez: gera android/ e ios/
flutter pub get
flutterfire configure          # gera lib/firebase_options.dart
dart format .
flutter analyze                # precisa passar sem erros antes de qualquer PR
flutter test
flutter run                    # Android
flutter run -d chrome          # web
```

## Git

- Branches: `main` (estável, só via PR), `develop` (integração), `feature/<card-do-trello>`, `fix/<descricao>`.
- Commits no padrão **Conventional Commits em português**: `feat:`, `fix:`, `docs:`, `refactor:`, `style:`, `test:`, `chore:`.
- Um PR por card do Trello, com o link do card na descrição e pelo menos 1 aprovação.

## Estado atual (dez/2026)

**Pronto:**
- Arquitetura, stack, documentação e estrutura MVVM
- Telas do cliente recriadas do Stitch (ver `docs/screens.md`)
- Login, cadastro e recuperação de senha (com testes)
- Catálogo lido do Firestore em tempo real (`CatalogLoader`); nenhum dado de demonstração dentro das telas
- Checkout completo: entrega ou retirada, endereço, forma de pagamento, um pedido por loja, taxa e pedido mínimo de cada loja
- Meus pedidos do Firestore, com cancelamento (enquanto pendente) e acompanhamento do status
- Área do lojista: cadastro da loja, painel, produtos (fotos pela galeria/câmera, salvas no Firestore), pedidos recebidos com mudança de status, ofertas e dados da loja
- Ofertas (`offers`): preço riscado nos cards, preço da oferta no carrinho e "Ofertas perto de você"
- Favoritos salvos no Firestore
- Notificações dentro do app (`users/{uid}/notifications`): pedido novo avisa a loja, mudança de status avisa o cliente, cancelamento avisa a loja. Sino com contador na barra superior e tela `/notificacoes` (também pelo Perfil)
- Web no computador: o app ocupa a tela toda (`WideScreenFrame`); a partir de 840 px as abas viram menu lateral, as grades ganham mais colunas e formulários/telas de leitura têm o conteúdo numa coluna de 720 px, com fundo e barra superior de ponta a ponta (`_narrow` no router)
- Logo novo (dez/2026): símbolo da caixa d'água com o topo listrado de verde e vermelho (`FeiraOnMark`), também no ícone do Android (adaptativo e monocromático), na splash do Android e nos ícones da web. Arquivos em `assets/branding/`
- Produto sem avaliação mostra "Esse produto ainda não possui avaliações" (`RatingLabel.noProductReviews`), nunca uma nota sem avaliações por trás
- Tela de avaliações com todas as avaliações, filtro de período (7 dias, 30 dias, 3 meses, 1 ano) e de nota
- Polo comercial no cadastro da loja; busca da aba Lojas acha polos; dentro do polo, chips de categoria filtram as lojas
- Pedidos: nome da loja/produto abre o item; "Comprar de novo" põe os produtos no carrinho e abre o carrinho; o lojista vê o endereço de entrega em destaque com "Abrir no mapa"
- Perfil: editar dados e foto, endereços, trocar senha, atalho para a área do lojista
- Verificação de e-mail (link do Firebase Auth) exigida para comprar e vender
- Avaliações de lojas **e produtos** (`stores/{id}/reviews`, `products/{id}/reviews`), uma por pedido entregue: seção na página do produto e na aba da loja, tela `/avaliacoes/:tipo/:id` com filtro por estrelas, e botão "Avaliar" para quem tem pedido entregue ainda sem avaliação. A nota exibida é sempre `ratingSum / ratingCount`
- Busca de produtos **e lojas** (abas "Produtos" e "Lojas" em `/buscar`); categorias abrem a busca na aba "Lojas" (`?aba=lojas`)
- Folha "Filtros" da busca: ordenação (inclusive "mais avaliados"), categoria, faixa de preço, nota mínima, quantidade de avaliações, distância, bairro, loja aberta/entrega/retirada, desconto/estoque. Lógica em funções puras (`SearchFilters`, `filterProducts`, `filterStores`) em `search_view_model.dart`. Faixa de preço em passos (`PriceScale`: até R$ 5.000+); bairro escolhido numa folha com busca
- Chat cliente-loja dentro do app: aba Chat (entre Lojas e Perfil) com selo de não lidas, caixa de entrada única (cliente e loja juntos) e conversa em `/conversa/:id`. Depois de publicar os índices, o Firebase leva alguns minutos para criá-los: até lá o chat mostra "O chat ainda está sendo preparado no servidor"; botão "Conversar" na página da loja, na página do produto e em Meus pedidos ("Falar com Lojista"). O app não usa WhatsApp em nenhum lugar (removido em dez/2026)
- Só o mapa abre fora do app (`url_launcher`)
- `firestore.rules` e `firestore.indexes.json` publicados no console (nov/2026). `storage.rules` fica pronto para quando o projeto for para o plano Blaze
- Seed em `assets/seed/seed_data.json`: Perfil > "Importar dados de demonstração" (só `role: admin`) ou `tools/seed/seed.py` (ver `tools/seed/README.md`)
- Testes de ViewModels e regras de negócio em `test/`

**Depois de atualizar o código das avaliações (nov/2026):** publique as regras novas (`firebase deploy --only firestore:rules`) e importe de novo os dados de demonstração. O seed não traz nenhuma avaliação: lojas e produtos começam com nota zerada ("Esse produto ainda não possui avaliações") e a importação apaga as avaliações antigas das lojas e produtos do seed. A nota do polo é a média das avaliações das lojas dele, calculada no app. Toda nota exibida vem de avaliações reais feitas depois de pedidos entregues.

**Para popular o Firestore:** com uma conta `admin` (campo `role` em `users/{uid}`), toque em Perfil > "Importar dados de demonstração".

**Ainda não existe (fase 2):**
- Notificações push (fora do app) e Cloud Functions (estoque automático)
- Pasta `ios/`

**Atenção:**
- O código da área do lojista, checkout, perfil, catálogo, do logo novo e do layout para computador (dez/2026) foi escrito sem rodar o Flutter. Rode `flutter pub get`, `dart format .`, `flutter analyze` e `flutter test` e corrija o que aparecer.
- Depois de mudar as regras, publique com `firebase deploy --only firestore` (ou cole o arquivo em Firestore > Regras no console).
- **Fotos:** o Cloud Storage exige o plano Blaze (com cartão). No Spark, as fotos ficam em `media/` (até ~700 KB cada). Se o projeto for para o Blaze, dá para trocar o `MediaRepository` pelo Storage e publicar `storage.rules`.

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

**Próximas features (fase 2):**
- Chamada de motoboys: a loja chama um motoboy para a entrega e o cliente acompanha o deslocamento dele no mapa em tempo real (app do motoboy grava a posição no Firestore; mapa com OpenStreetMap/`flutter_map`).

## Equipe

Kevin Mascarenhas Bastos · João Pedro Santana de Souza Vinhas · Estêvão Cunha Macedo · Pedro Henrique Oliveira Souza · João Nicolas Freitas Araujo
