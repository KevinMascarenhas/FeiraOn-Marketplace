# System Design — FeiraOn

Visão de como as partes do FeiraOn se conectam. Os diagramas abaixo (Mermaid) são a versão atual e são renderizados automaticamente no GitHub e no VS Code.

> A imagem [`system-design.png`](system-design.png) (e o `.svg`) é da primeira versão: ainda mostra o Cloud Storage, que não é usado no plano Spark. Vale o Mermaid abaixo.

Última revisão: dezembro de 2026.

## 1. Visão geral

```mermaid
flowchart LR
    subgraph Usuarios["Usuários"]
        C["Cliente / Visitante"]
        L["Lojista"]
    end

    subgraph App["App Flutter (Android / Web)"]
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
        FS[("Cloud Firestore<br/>users · stores · products · categories<br/>hubs · offers · orders · app_config<br/>media (fotos em base64)")]
        RULES{{"Security Rules"}}
        FCM["Cloud Messaging<br/>(fase 2)"]
        CF["Cloud Functions<br/>(fase 2)"]
    end

    C --> App
    L --> App
    S -- "login / cadastro" --> AUTH
    S -- "leitura em tempo real + escrita" --> RULES
    App -- "GPS (geolocator)" --> GPS["Localização do aparelho"]
    App -- "url_launcher" --> EXT["WhatsApp / Mapas"]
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
    Note over Router: checkout exige login<br/>e e-mail confirmado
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
    V->>DB: aviso em users/{dono da loja}/notifications
    V->>Cart: clear()
    Note over DB: lojista vê o pedido<br/>em tempo real e atualiza o status
```

## 4. Decisões que afetam escala e custo

- **Catálogo em memória:** o `CatalogLoader` escuta em tempo real `stores`, `products`, `offers`, `categories` e `hubs` e monta uma "foto" do catálogo. Busca, filtros, contagens, notas e distâncias são calculados no app, sem leituras extras a cada filtro. Funciona porque o catálogo da cidade é pequeno (centenas de produtos); se crescer muito, a vitrine terá de paginar.
- **Leituras com limite** onde a lista cresce sem fim: notificações (`limit(50)`), avaliações e busca por `searchKeywords` (`limit`).
- **Desnormalização** (ex.: `storeName` no produto, nome e preço no item do pedido) evita leituras extras: o Firestore cobra por documento lido.
- **Fotos** reduzidas pelo app e gravadas em `media/` (base64, até ~700 KB), cacheadas no aparelho (`cached_network_image`). Com o plano Blaze, passam para o Cloud Storage.
- **Segurança** fica nas *Security Rules* do Firestore: o app nunca é a única barreira (papéis, e-mail confirmado, somas das avaliações, selo `verified` só pelo console).
- **Um código, várias telas:** no computador (web) o app usa menu lateral, grades com mais colunas e coluna de leitura de 720 px nos formulários (ver ADR-10 em `arquitetura.md`).
- **Fase 2 (Cloud Functions + Cloud Messaging):** baixar estoque quando o pedido é confirmado, enviar push de mudança de status e mover as somas de avaliações para o servidor.
