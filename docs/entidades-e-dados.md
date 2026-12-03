# Entidades e Dados — FeiraOn

Modelagem de dados do FeiraOn no **Cloud Firestore** (banco NoSQL orientado a documentos).
Os models em Dart ficam em `lib/domain/models/`.

> **Convenção:** nomes de coleções e campos em inglês (`camelCase`), textos exibidos ao usuário em português.
> Preços são guardados em **centavos (`int`)** — `R$ 12,50` = `1250` — para evitar erros de arredondamento.

---

## 1. Visão geral (diagrama ER)

```mermaid
erDiagram
    USER ||--o{ ADDRESS : "tem"
    USER ||--o{ FAVORITE : "favorita"
    USER ||--o| STORE : "administra (lojista)"
    USER ||--o{ ORDER : "faz (cliente)"
    STORE ||--o{ PRODUCT : "vende"
    STORE ||--o{ ORDER : "recebe"
    STORE ||--o{ OFFER : "publica"
    PRODUCT ||--o{ OFFER : "em promoção"
    CATEGORY ||--o{ PRODUCT : "classifica"
    ORDER ||--|{ ORDER_ITEM : "contém (embutido)"
    PRODUCT ||--o{ ORDER_ITEM : "referenciado por"
    HUB ||--o{ STORE : "reúne (polo comercial)"
    STORE ||--o| STORE_LEGAL : "private/legal (CNPJ ou CPF)"
    STORE ||--o{ REVIEW : "recebe"
    PRODUCT ||--o{ REVIEW : "recebe"
    ORDER ||--o{ REVIEW : "origina (id = orderId)"
    USER ||--o{ NOTIFICATION : "recebe"
    USER ||--o{ MEDIA : "envia fotos"

    USER {
        string id PK "uid do Firebase Auth"
        string name
        string email
        string phone
        string role "customer | seller | admin"
        string storeId FK "só lojista"
    }
    STORE {
        string id PK
        string ownerId FK
        string name
        bool isOpen
        bool isActive
        bool verified "só pelo console"
        string hubId FK
        double latitude
        double longitude
        int ratingSum
        int ratingCount
        int deliveryFeeCents
    }
    PRODUCT {
        string id PK
        string storeId FK
        string categoryId FK
        string name
        int priceCents
        int stock
        string unit
    }
    CATEGORY {
        string id PK
        string name
        int sortOrder
    }
    ORDER {
        string id PK
        string customerId FK
        string storeId FK
        string status
        string deliveryType
        int totalCents
    }
    OFFER {
        string id PK
        string storeId FK
        string productId FK
        int originalPriceCents
        int offerPriceCents
        timestamp endsAt
    }
    HUB {
        string id PK
        string name
        int sortOrder
    }
    STORE_LEGAL {
        string documentType "cnpj | cpf"
        string document
    }
    REVIEW {
        string id PK "orderId"
        string customerId FK
        int rating "1 a 5"
        string comment
        timestamp createdAt
    }
    NOTIFICATION {
        string id PK
        string orderId FK
        string target "customer | seller"
        bool read
        timestamp createdAt
    }
    MEDIA {
        string id PK
        string ownerId FK
        string data "base64"
    }
    ORDER_ITEM {
        string productId FK
        string name
        int unitPriceCents
        int quantity
    }
```

---

## 2. Estrutura de coleções

```
users/{uid}
 ├── addresses/{addressId}      (subcoleção)
 ├── favorites/{kind}_{refId}   (subcoleção)
 └── notifications/{id}         (subcoleção — avisos dentro do app)
stores/{storeId}
 └── reviews/{orderId}         (subcoleção — avaliações da loja)
products/{productId}
 └── reviews/{orderId}         (subcoleção — avaliações do produto)
categories/{categoryId}
hubs/{hubId}
offers/{offerId}
media/{mediaId}
app_config/home
orders/{orderId}
chats/{storeId}_{customerId}
 └── messages/{messageId}      (subcoleção — mensagens do chat)
```

**Por que `products` fica na raiz e não dentro de `stores`?**
Para buscar e filtrar produtos de **todas** as lojas ao mesmo tempo (vitrine da Home, busca, filtro por categoria) com uma única query.

---

## 3. Entidades

### 3.1 Usuário — `users/{uid}` · `AppUser`
O id do documento é o mesmo `uid` do Firebase Authentication. O documento só existe para quem criou conta (visitantes não têm registro).

| Campo | Tipo | Obrigatório | Descrição |
|---|---|---|---|
| `name` | string | sim | Nome completo |
| `email` | string | sim | E-mail de login |
| `phone` | string | não | WhatsApp para contato sobre o pedido |
| `photoUrl` | string | não | Avatar: `media:<id>` (foto enviada pelo app) ou link https |
| `role` | string | sim | `customer` (padrão), `seller` ou `admin` |
| `storeId` | string | não | Loja que o lojista administra |
| `createdAt` | timestamp | sim | Data de cadastro (servidor) |

### 3.2 Endereço — `users/{uid}/addresses/{id}` · `Address`
Também é **embutido** (cópia) em `stores.address` e `orders.address`.

| Campo | Tipo | Obrigatório | Descrição |
|---|---|---|---|
| `label` | string | sim | "Casa", "Trabalho"… |
| `street` | string | sim | Rua |
| `number` | string | sim | Número (string: aceita "S/N") |
| `neighborhood` | string | sim | Bairro |
| `complement` | string | não | Apto, bloco… |
| `reference` | string | não | Ponto de referência |
| `city` | string | sim | Padrão `Feira de Santana` |
| `state` | string | sim | Padrão `BA` |
| `zipCode` | string | não | CEP |
| `isDefault` | bool | sim | Endereço principal |

### 3.3 Loja — `stores/{storeId}` · `Store`

| Campo | Tipo | Obrigatório | Descrição |
|---|---|---|---|
| `ownerId` | string | sim | `uid` do lojista dono |
| `name` | string | sim | Nome da loja/barraca |
| `description` | string | não | Sobre a loja |
| `logoUrl` / `bannerUrl` | string | não | Imagens (`media:<id>` ou link https) |
| `whatsapp` | string | não | Contato |
| `address` | map (Address) | não | Localização da loja/barraca |
| `categoryIds` | array\<string\> | sim | Categorias em que atua |
| `offersDelivery` | bool | sim | Faz entrega |
| `offersPickup` | bool | sim | Permite retirada |
| `deliveryFeeCents` | int | sim | Taxa de entrega fixa |
| `minOrderCents` | int | sim | Pedido mínimo (0 = sem mínimo) |
| `isOpen` | bool | sim | Aberta agora (o lojista liga/desliga) |
| `isActive` | bool | sim | Aprovada e visível no app |
| `verified` | bool | sim | Selo de loja verificada. **Só o admin muda, no console**, depois de conferir o documento; nasce `false` |
| `latitude` / `longitude` | number | não | Posição da loja (GPS no cadastro), para "Lojas próximas" |
| `hubId` | string | não | Polo comercial (`hubs/{id}`) escolhido no cadastro |
| `segment` | string | sim | Ramo principal (nomes das categorias escolhidas em "O que você vende?") |
| `ratingSum` / `ratingCount` | number / int | sim | Soma e total das avaliações (ver 3.10). Sem avaliações a nota é 0 (`ratingAverage` antigo é ignorado) |
| `createdAt` | timestamp | sim | |

**Documento da loja — `stores/{storeId}/private/legal` · `StoreLegal`** (privado: só o dono e o admin leem)

| Campo | Tipo | Descrição |
|---|---|---|
| `documentType` | string | `cnpj` (empresa/MEI) ou `cpf` (vendedor sem empresa) |
| `document` | string | Sem pontuação. CPF: 11 números. CNPJ: 14 caracteres, os 12 primeiros podem ter letras maiúsculas (CNPJ alfanumérico, emitido desde 31/07/2026) e os 2 últimos são números. Dígitos verificadores conferidos no app (módulo 11, cada caractere vale o código ASCII − 48) |
| `updatedAt` | timestamp | |

Gravado no mesmo batch que cria a loja: as regras não deixam criar loja sem ele.

No formulário há um campo único "CPF ou CNPJ": o tipo é descoberto pelo conteúdo (até 11 números = CPF; letra ou mais de 11 caracteres = CNPJ) e a máscara é aplicada enquanto se digita (`DocumentInputFormatter`, em `lib/utils/document_input_formatter.dart`).

> Distância e contagens (lojas por categoria/polo, nota do polo) **não** são campos: o app calcula dos dados. `distanceKm`, `storeCount` e `rating` antigos no banco são ignorados.

### 3.4 Categoria — `categories/{categoryId}` · `ProductCategory`
Mantidas pela administração. Ex.: Hortifruti, Carnes e Peixes, Laticínios, Grãos e Farinhas, Doces e Quitutes, Artesanato, Roupas e Acessórios.

| Campo | Tipo | Obrigatório | Descrição |
|---|---|---|---|
| `name` | string | sim | Nome exibido |
| `iconName` | string | não | Ícone Material (ex.: `eco`) |
| `imageUrl` | string | não | Imagem da categoria |
| `sortOrder` | int | sim | Ordem de exibição |
| `isActive` | bool | sim | Visível no app |

> No código a classe chama `ProductCategory` (e não `Category`) para não conflitar com uma classe interna do Flutter.

### 3.5 Produto — `products/{productId}` · `Product`

| Campo | Tipo | Obrigatório | Descrição |
|---|---|---|---|
| `storeId` | string | sim | Loja que vende |
| `storeName` | string | sim | **Desnormalizado** — exibe o card sem ler a loja |
| `categoryId` | string | sim | Categoria |
| `name` | string | sim | Nome |
| `description` | string | não | Descrição |
| `priceCents` | int | sim | Preço em centavos |
| `unit` | string | sim | `unit`, `kg`, `gram`, `liter`, `bunch` (maço), `dozen` |
| `stock` | int | sim | Quantidade disponível |
| `imageUrls` | array\<string\> | não | Fotos (a 1ª é a principal) |
| `isActive` | bool | sim | Visível na vitrine |
| `searchKeywords` | array\<string\> | sim | Prefixos do nome para busca (gerado pelo app) |
| `createdAt` / `updatedAt` | timestamp | sim | |

**Busca:** o Firestore não tem busca textual. Ao salvar, o app gera todos os prefixos (≥ 2 letras, sem acento) de cada palavra do nome: "Queijo Coalho" → `qu, que, quei, queij, queijo, co, coa…`. A busca usa `arrayContains`. Se precisarmos de busca mais avançada no futuro: Algolia/Typesense via extensão do Firebase.

### 3.6 Oferta — `offers/{offerId}` · `Offer`
Promoção com prazo de validade publicada pelo lojista para um produto. Aparece na tela "Ofertas da cidade". Fica na raiz para listar as ofertas de todas as lojas numa única query.

| Campo | Tipo | Obrigatório | Descrição |
|---|---|---|---|
| `storeId` / `storeName` | string | sim | Loja (nome desnormalizado) |
| `productId` | string | sim | Produto em oferta |
| `productName` | string | sim | Desnormalizado para o card |
| `imageUrl` | string | não | Foto principal do produto |
| `title` | string | sim | Ex.: "Queima de estoque", "Leve 3 pague 2" |
| `description` | string | não | Detalhes/condições |
| `originalPriceCents` | int | sim | Preço normal |
| `offerPriceCents` | int | sim | Preço da oferta (menor que o original) |
| `categoryId` | string | sim | Para filtrar ofertas por categoria |
| `startsAt` | timestamp | sim | Início da validade |
| `endsAt` | timestamp | sim | Fim da validade |
| `isActive` | bool | sim | O lojista pode pausar a oferta |
| `createdAt` | timestamp | sim | |

**Regras de negócio:**
- A oferta só aparece no app se `isActive == true` e `endsAt` ainda não passou.
- Ao adicionar ao carrinho um produto com oferta válida, vale o `offerPriceCents`. Esse preço é o que vai para o `unitPriceCents` do item do pedido.
- Um produto tem no máximo uma oferta ativa por vez.
- O percentual de desconto é calculado na tela: `1 - offerPriceCents / originalPriceCents`.

### 3.7 Carrinho — *somente no app* · `CartItem`
Não é salvo no Firestore. Fica no estado do Riverpod (`CartViewModel`), o que permite montar o carrinho **sem login**. O carrinho pode ter produtos de várias lojas.

| Campo | Tipo | Descrição |
|---|---|---|
| `product` | Product | Produto |
| `quantity` | int | Limitada ao `stock` |

### 3.8 Pedido — `orders/{orderId}` · `Order`
**Um pedido é sempre de uma única loja.** No checkout, o carrinho é agrupado por loja e gera um pedido por loja (gravados juntos em um *batch* atômico).

| Campo | Tipo | Obrigatório | Descrição |
|---|---|---|---|
| `customerId` | string | sim | `uid` do cliente |
| `customerName` / `customerPhone` | string | sim / não | Cópia para o lojista |
| `storeId` / `storeName` | string | sim | Loja |
| `items` | array\<OrderItem\> | sim | Itens (embutidos) |
| `deliveryType` | string | sim | `delivery` ou `pickup` |
| `paymentMethod` | string | sim | `pix`, `cash`, `card` (pago na entrega/retirada) |
| `address` | map (Address) | se entrega | Cópia do endereço |
| `notes` | string | não | Observações do cliente |
| `subtotalCents` | int | sim | Soma dos itens |
| `deliveryFeeCents` | int | sim | Taxa da loja (0 se retirada) |
| `totalCents` | int | sim | Subtotal + taxa |
| `status` | string | sim | Ver ciclo abaixo |
| `createdAt` / `updatedAt` | timestamp | sim | |

**OrderItem (embutido)** — uma "foto" do produto no momento da compra; se o lojista mudar o preço depois, o pedido não muda.

| Campo | Tipo | Descrição |
|---|---|---|
| `productId` | string | Referência ao produto |
| `name` | string | Nome na hora da compra |
| `unitPriceCents` | int | Preço na hora da compra |
| `quantity` | int | Quantidade |
| `imageUrl` | string | Foto principal |

**Ciclo de vida do pedido (`status`):**

```mermaid
stateDiagram-v2
    [*] --> pending : cliente finaliza
    pending --> confirmed : lojista aceita
    pending --> canceled : lojista recusa / cliente cancela
    confirmed --> preparing
    preparing --> outForDelivery : entrega
    preparing --> readyForPickup : retirada
    outForDelivery --> delivered
    readyForPickup --> delivered
    confirmed --> canceled
    delivered --> [*]
    canceled --> [*]
```

### 3.9 Favorito — `users/{uid}/favorites/{kind}_{refId}`
Documento com `kind` (`product`, `store` ou `hub`), `refId` (id do item), `productId` (só para produtos) e `createdAt`. O id do documento junta os dois (ex.: `product_air-force-1`), então favoritar de novo não duplica.

**Alerta de preço** (só produtos, opcional): `targetPriceCents` (avisar quando o preço for menor ou igual) e `alertedPriceCents` (preço do último aviso). Criado na folha "Avise-me quando o preço cair" (botão grande na página do produto ou selo no card de Favoritos); criar o alerta favorita o produto e desfavoritar apaga o alerta. Sem Cloud Functions, quem confere é o app do cliente (`PriceAlertWatcher`): a cada mudança do catálogo ou dos alertas, compara o preço atual com o alvo (`PriceAlert.decide`) e, numa transação, grava `alertedPriceCents` e o aviso no sino. Não repete o aviso para o mesmo preço; avisa de novo se cair mais, e se o preço voltar para cima do alvo o alerta é liberado. O aviso chega com o app aberto ou na próxima vez que o cliente abrir (não há push com o app fechado).

### 3.9.1 Polo comercial — `hubs/{hubId}`
Polos como Feiraguai e Boulevard, mantidos pela administração. Campos de exibição: `name`, `shortName`, `area`, `address`, `coverUrl`, `coverCredit` (crédito da foto, ver `docs/creditos-imagens.md`), `segment`, `segmentIcon`, `description`, `rating`, `badge`, `openLabel`, `departments` (lista de `{label, icon}`), `offerProductIds`, `storeIds` e `sortOrder`. Se `storeIds` estiver vazio, o app usa as lojas com `hubId` igual ao do polo.

### 3.9.2 Campos de vitrine
Lojas e produtos podem ter campos extras usados só para exibir os cards do protótipo (todos opcionais, convertidos pelo `ListingCodec`):
- **Loja:** `segment`, `initials`, `neighborhood`, `distanceKm`, `openLabel`, `tag`, `logoBadge`, `icon`, `coverUrl`, `about`, `hubId`, `boxLocation`, `isFeatured`, `sortOrder`. O `isFeatured` só coloca a loja no topo de "Lojas em destaque" (aba Lojas, ordenação "Relevância"); lojas sem o campo continuam na lista e na busca.
- **Produto:** `thumbUrl`, `ratingSum`/`ratingCount` (somados pelas avaliações; `rating`/`reviewCount` só em documentos antigos), `categoryLabel`, `shortInfo`, `cardBadge`, `searchNote`, `boxNote`, `favoriteNote`, `sizes`, `defaultSize`, `specs`, `sortOrder`.

### 3.10 Avaliação — `stores/{storeId}/reviews/{orderId}` e `products/{productId}/reviews/{orderId}` · `Review`
`customerId`, `customerName`, `rating` (1–5), `comment` (até 500 caracteres), `createdAt`. O id é o do pedido: uma avaliação por pedido (da loja e de cada produto dele), e só de pedidos `delivered` do próprio cliente. No mesmo batch o documento avaliado (loja ou produto) recebe `ratingSum += rating`, `ratingCount += 1` e `lastReviewId`; as regras conferem a soma. A nota exibida é `ratingSum / ratingCount`, em todo o app.

- O lojista não cria nem altera `ratingSum`, `ratingCount`, `lastReviewId`, `rating` ou `reviewCount` dos próprios produtos (regras).
- A avaliação de produto confere que o pedido é da loja do produto. As regras não conseguem conferir se o produto estava nos itens do pedido; o app só oferece "Avaliar" para produtos que estavam no pedido entregue.
- Avaliações não são editadas depois de enviadas (`update: false`).
- O seed (`assets/seed/seed_data.json`) não traz avaliações: lojas e produtos começam com `ratingSum`/`ratingCount` zerados, e a importação (app ou `tools/seed/seed.py`) apaga as avaliações antigas desses documentos. A nota do polo não é gravada: é a média das avaliações das lojas dele.

### 3.11 Fotos — `media/{mediaId}`
`ownerId`, `contentType`, `data` (base64 da imagem já reduzida pelo app, até ~700 KB) e `createdAt`. Existe porque o plano Spark não inclui o Cloud Storage. Produtos e perfis guardam o endereço `media:<id>`.

### 3.11.1 Notificação — `users/{uid}/notifications/{id}` · `AppNotification`
`title`, `body`, `orderId` (aviso de pedido) ou `productId` (aviso de preço), `target` (`customer` abre "Meus pedidos"; `seller` abre "Pedidos recebidos"; `priceAlert` abre o produto), `read` e `createdAt` (servidor). Sem Cloud Functions: o próprio app grava o aviso logo depois de mexer no pedido, para a outra parte dele:
- checkout → dono de cada loja ("Novo pedido #ABC123");
- lojista muda o status → cliente ("Pedido #ABC123: Saiu para entrega");
- cliente cancela → dono da loja;
- favorito chega ao preço do alerta → o próprio cliente ("Baixou o preço: ...", ver 3.9).

O aviso é um extra: se falhar, o pedido continua valendo (`NotificationRepository.send` não lança erro). O sino da barra superior mostra os não lidos; a tela fica em `/notificacoes`.

### 3.11.2 Chat cliente-loja — `chats/{storeId}_{customerId}` e `chats/{id}/messages/{id}` · `Chat`, `ChatMessage`
Uma conversa por par cliente-loja, com id fixo (`Chat.idFor`): abrir o chat pela página da loja sempre cai na mesma conversa, sem query.

- **Conversa** (`chats/{id}`): `storeId`, `storeName`, `storeLogoUrl`, `sellerId` (dono da loja, conferido nas regras na criação), `customerId`, `customerName`, `customerPhotoUrl`, `lastMessage` (até 120 caracteres, numa linha), `lastSenderId`, `lastMessageAt` (servidor), `customerUnread` e `storeUnread` (não lidas de cada lado).
- **Mensagem** (`chats/{id}/messages/{id}`): `senderId`, `text` (1 a 1000 caracteres) e `createdAt` (servidor). Só texto. Não é editada nem apagada.

Só o cliente começa a conversa (botão "Conversar" na página da loja); a conversa é criada junto com a primeira mensagem. O dono da loja responde pela mesma aba Chat: a caixa de entrada é uma lista só, com as conversas como cliente e as da loja (marcadas "Cliente da sua loja"), da mais recente para a mais antiga.

**Dentro do plano gratuito (Spark):** sem Cloud Functions e sem Storage, tudo pelo app e pelas regras:
- enviar = 1 batch com 2 gravações (mensagem + resumo da conversa, com `FieldValue.increment` nas não lidas do outro lado);
- a caixa de entrada lê só os resumos (30 conversas mais recentes de cada lado), nunca as mensagens;
- a conversa aberta escuta só as 40 últimas mensagens ("Ver mensagens anteriores" carrega mais 40);
- marcar como lida só grava quando há não lidas;
- as regras reconhecem o cliente pelo fim do id e o lojista pelo `sellerId` do documento, sem ler a loja a cada mensagem;
- sem fotos nas mensagens (base64 por mensagem gastaria a cota de 1 GiB) e sem push (exigiria Cloud Functions/Blaze). O aviso de mensagem nova é o selo de não lidas na aba Chat.

### 3.12 Conteúdo do app — `app_config/home`
`heroBanner` (`badge`, `title`, `subtitle`, `imageUrl`), `categoriesCover` (`imageUrl`, fundo do topo de Categorias; o `badge` não é mais exibido) e `supportWhatsapp`. Editado pelo admin no console; substitui os textos e imagens que eram fixos no código.

---

## 4. Decisões de modelagem

| Decisão | Motivo |
|---|---|
| Preço em centavos (`int`) | `double` gera erro de arredondamento em dinheiro |
| `products` na raiz | Busca/filtro entre todas as lojas |
| Desnormalizar `storeName` no produto e dados do cliente/loja no pedido | NoSQL: ler um documento só para exibir a tela; menos leituras = menos custo |
| Itens embutidos no pedido | Pedido é imutável depois de feito e sempre lido inteiro |
| Um pedido por loja | Cada lojista gerencia só os seus pedidos; status independente |
| Carrinho local | Login não é obrigatório para navegar e montar o carrinho |
| `createdAt` via `FieldValue.serverTimestamp()` | Hora do servidor, não do celular |

---

## 5. Índices compostos necessários

| Coleção | Campos | Usado em |
|---|---|---|
| `products` | `isActive` ↑, `createdAt` ↓ | Vitrine (Home) |
| `products` | `isActive` ↑, `categoryId` ↑, `createdAt` ↓ | Filtro por categoria |
| `products` | `isActive` ↑, `storeId` ↑, `name` ↑ | Página da loja |
| `stores` | `isActive` ↑, `name` ↑ | Lista de lojas |
| `categories` | `isActive` ↑, `sortOrder` ↑ | Chips de categoria |
| `offers` | `isActive` ↑, `endsAt` ↑ | Ofertas da cidade |
| `offers` | `storeId` ↑, `endsAt` ↓ | Ofertas da loja (painel do lojista) |
| `orders` | `customerId` ↑, `createdAt` ↓ | Meus pedidos |
| `orders` | `storeId` ↑, `createdAt` ↓ | Painel do lojista |
| `chats` | `customerId` ↑, `lastMessageAt` ↓ | Chat: conversas do cliente |
| `chats` | `sellerId` ↑, `lastMessageAt` ↓ | Chat: conversas da loja |

> O próprio Firestore mostra no console um link para criar o índice quando uma query precisar dele.

---

## 6. Regras de segurança (resumo)

Implementadas em `firestore.rules` e `storage.rules` (raiz do projeto).

| Coleção | Leitura | Escrita |
|---|---|---|
| `users/{uid}` (+ subcoleções) | só o próprio usuário | só o próprio usuário (o `role` só muda de `customer` para `seller`, junto com a criação da própria loja) |
| `users/{uid}/notifications` | só o próprio usuário | criar: só a outra parte de um pedido (dono da loja → cliente, cliente → dono da loja) ou o próprio usuário no aviso de preço (produto nos favoritos dele, com preço atual ≤ `targetPriceCents`), com `read: false` e `createdAt` do servidor; o dono só muda `read` ou apaga |
| `categories` / `hubs` | pública | só `admin` |
| `stores` | pública | só o dono (`ownerId`) ou `admin`; o dono não altera nota nem `isActive` |
| `products` | pública | só o dono da loja (`storeId`) |
| `offers` | pública | só o dono da loja (`storeId`); `offerPriceCents < originalPriceCents` |
| `orders` | cliente do pedido ou dono da loja | criar: cliente logado (`customerId == auth.uid`, status `pending`); atualizar status: dono da loja (menos `delivered`); cliente: cancelar enquanto `pending` e marcar `delivered` a partir de `outForDelivery`/`readyForPickup` |
| `chats/{id}` (+ `messages`) | só o cliente e o dono da loja da conversa | criar: só o cliente, com o id `{storeId}_{uid}`, `sellerId` igual ao dono da loja e nunca com a própria loja; atualizar: participantes, só o resumo (última mensagem e não lidas); mensagens: participantes, só texto de 1 a 1000 caracteres, `senderId` = quem envia e hora do servidor; ninguém edita nem apaga |
| `stores/{id}/private/legal` | dono da loja ou `admin` | dono/admin; `cnpj` com 14 caracteres (letras A-Z só nos 12 primeiros) ou `cpf` com 11 números. O campo `verified` da loja só o `admin` muda |
