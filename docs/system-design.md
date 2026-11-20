# System Design — FeiraOn

Visão de como as partes do FeiraOn se conectam. Imagem pronta em [`system-design.png`](system-design.png); o código-fonte do diagrama (Mermaid) está abaixo e é renderizado automaticamente no GitHub e no VS Code.

## 1. Visão geral

```mermaid
flowchart LR
    subgraph Usuarios["Usuários"]
        C["Cliente / Visitante"]
        L["Lojista"]
    end

    subgraph App["App Flutter (Android / iOS)"]
        direction TB
        V["View<br/>(Widgets)"]
        VM["ViewModel<br/>(Riverpod Notifier)"]
        R["Repository"]
        S["Service<br/>(SDK Firebase)"]
        GR["go_router<br/>(rotas + guarda de login)"]
        V <--> VM
        VM --> R
        R --> S
        GR -.-> V
    end

    subgraph Firebase["Firebase (Google Cloud)"]
        AUTH["Authentication<br/>e-mail e senha"]
        FS[("Cloud Firestore<br/>users · stores · products<br/>categories · offers · orders")]
        ST[("Cloud Storage<br/>fotos de produtos e lojas")]
        RULES{{"Security Rules"}}
        FCM["Cloud Messaging<br/>(fase 2)"]
        CF["Cloud Functions<br/>(fase 2)"]
    end

    C --> App
    L --> App
    S -- "login / cadastro" --> AUTH
    S -- "leitura em tempo real + escrita" --> RULES
    S -- "upload / download" --> ST
    RULES --> FS
    CF -. "gatilhos: estoque, notificações" .-> FS
    CF -. envia .-> FCM
    FCM -. "push: status do pedido" .-> App
```

## 2. Camadas do app (MVVM)

```mermaid
flowchart TB
    subgraph UI["ui/  — camada de apresentação"]
        W["screens/*_screen.dart<br/>View: só desenha e repassa eventos"]
        VMs["view_models/*_view_model.dart<br/>ViewModel: estado + ações"]
    end
    subgraph DATA["data/  — camada de dados"]
        REPO["repositories/<br/>regras de acesso, conversão em models, erros em pt-BR"]
        SERV["services/<br/>wrappers finos dos SDKs Firebase"]
    end
    DOMAIN["domain/models/<br/>entidades puras em Dart (sem Firebase)"]

    W -- "ref.watch (estado)" --> VMs
    W -- "ref.read(...notifier).acao()" --> VMs
    VMs --> REPO
    REPO --> SERV
    VMs -.usa.-> DOMAIN
    REPO -.cria.-> DOMAIN
```

Regra de dependência: **View → ViewModel → Repository → Service**. Nenhuma camada conhece a de cima; Views nunca chamam o Firebase direto.

## 3. Fluxo principal: compra com login opcional

```mermaid
sequenceDiagram
    actor U as Visitante
    participant V as Telas (View)
    participant Cart as CartViewModel
    participant Router as go_router
    participant Auth as Firebase Auth
    participant Repo as OrderRepository
    participant DB as Firestore

    U->>V: navega na Home, busca, abre produto
    V->>DB: lê produtos/lojas (stream em tempo real)
    U->>V: "Adicionar ao carrinho"
    V->>Cart: add(produto, qtd)
    Note over Cart: carrinho fica só no app,<br/>não precisa de login
    U->>V: "Finalizar compra"
    V->>Router: push('/checkout')
    alt não está logado
        Router-->>V: redirect /login?from=/checkout
        U->>V: entra ou cria conta
        V->>Auth: signIn / signUp
        Auth-->>Router: authStateChanges (logado)
        Router-->>V: volta para /checkout
    end
    U->>V: confirma entrega e pagamento
    V->>Repo: placeOrders(1 pedido por loja)
    Repo->>DB: batch.commit() status = pending
    DB-->>V: ok
    V->>Cart: clear()
    Note over DB: lojista vê o pedido<br/>em tempo real e atualiza o status
```

## 4. Decisões que afetam escala e custo

- **Leituras em tempo real (`snapshots`)** só nas telas que precisam (vitrine, pedidos). Telas de detalhe usam leitura única (`get`).
- **Desnormalização** (ex.: `storeName` no produto) evita leituras extras — o Firestore cobra por documento lido.
- **Paginação** com `limit()` na vitrine e na busca.
- **Imagens** servidas pelo Cloud Storage e cacheadas no aparelho (`cached_network_image`).
- **Segurança** fica nas *Security Rules* do Firestore/Storage — o app nunca é a única barreira.
- **Fase 2 (Cloud Functions):** baixar estoque quando o pedido é confirmado, enviar push de mudança de status, recalcular média de avaliações.
