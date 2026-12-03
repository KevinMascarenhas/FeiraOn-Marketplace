# FeiraOn

Marketplace mobile para aproximar consumidores e negócios locais de Feira de
Santana, Bahia. O projeto está sendo desenvolvido em Flutter como trabalho
acadêmico de Desenvolvimento Mobile.

> **Estado desta branch:** protótipo funcional de navegação e catálogo com
> dados de demonstração. A integração visual de login e checkout ainda está em
> construção. Os repositórios e modelos do Firebase servem como base para as
> próximas etapas, mas ainda não alimentam o catálogo principal.

**Tecnologias:** Flutter · Dart · Riverpod · go_router · Firebase

## Visão do produto

O FeiraOn permite explorar produtos e lojas locais, pesquisar itens, visualizar
detalhes e montar um carrinho. A arquitetura separa interface, estado e acesso a
dados para facilitar a integração futura com o Firebase.

| Área | Situação nesta branch |
|---|---|
| Navegação e telas de catálogo, lojas, produtos e categorias | Disponíveis com dados de demonstração |
| Busca e filtros do catálogo | Disponíveis sobre os dados de demonstração |
| Carrinho | Estado local do app, sem persistência no Firestore |
| Favoritos e pedidos exibidos | Dados de demonstração |
| Login e cadastro | Telas placeholder; serviços e repositório de autenticação preparados |
| Checkout | Tela placeholder; modelo e repositório de pedidos preparados |
| Firestore | Repositórios de usuários, categorias, lojas, produtos e pedidos disponíveis; integração com a vitrine pendente |
| Área do lojista, regras de segurança e testes | Próximas etapas |

## Stack e arquitetura

| Camada | Tecnologia | Responsabilidade |
|---|---|---|
| Aplicativo | Flutter / Dart | Interface Android e base multiplataforma |
| Apresentação | Widgets Flutter | Renderizar telas e encaminhar interações |
| Estado | Riverpod | Injetar dependências e manter ViewModels |
| Navegação | go_router | Rotas, abas e redirecionamento de acesso |
| Modelos | Dart | Representar usuários, produtos, lojas e pedidos |
| Dados | Repositories e Services | Isolar as fontes de dados e os SDKs |
| Backend | Firebase Auth, Cloud Firestore e Cloud Storage | SDKs e repositórios preparados; integração da interface em andamento |

O fluxo de dependências segue **View → ViewModel → Repository → Service**. A
View não acessa Firebase diretamente.

```mermaid
flowchart LR
    U["Pessoa usuária"] --> V["View<br/>tela Flutter"]
    V <-->|"estado e ações via Riverpod"| VM["ViewModel"]
    VM --> R["Repository"]
    R --> S["Service"]
    VM -. "usa" .-> M["Model de domínio"]
    R -. "converte dados em" .-> M
    S --> FB["SDK Firebase"]
    FB --> AUTH["Firebase Authentication"]
    FB --> FS[("Cloud Firestore")]
    FB --> ST[("Cloud Storage")]
```

## Dados e banco de dados

O banco previsto é o **Cloud Firestore**, orientado a documentos. O diagrama
abaixo apresenta as relações conceituais; nem todas as entidades estão
persistidas ou conectadas às telas nesta branch.

```mermaid
erDiagram
    USER ||--o{ ADDRESS : "possui"
    USER ||--o{ FAVORITE : "salva"
    USER ||--o| STORE : "administra"
    USER ||--o{ ORDER : "realiza"
    STORE ||--o{ PRODUCT : "vende"
    STORE ||--o{ ORDER : "recebe"
    CATEGORY ||--o{ PRODUCT : "classifica"
    ORDER ||--|{ ORDER_ITEM : "contém"
    PRODUCT ||--o{ ORDER_ITEM : "referenciado"

    USER {
        string uid PK
        string name
        string email
        string role
    }
    ADDRESS {
        string id PK
        string neighborhood
        string city
    }
    STORE {
        string id PK
        string ownerId FK
        string name
        bool isActive
    }
    PRODUCT {
        string id PK
        string storeId FK
        string categoryId FK
        string name
        int priceCents
        int stock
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
        int totalCents
    }
    ORDER_ITEM {
        string productId FK
        string name
        int unitPriceCents
        int quantity
    }
    FAVORITE {
        string productId FK
        string storeId FK
    }
```

### Estrutura de coleções do modelo

```text
users/{uid}
  ├── addresses/{addressId}
  └── favorites/{productId}
stores/{storeId}
products/{productId}
categories/{categoryId}
orders/{orderId}
```

- O perfil do usuário usa o mesmo `uid` do Firebase Authentication.
- Produtos ficam em uma coleção de nível raiz para permitir consultas entre
  lojas.
- Os itens do pedido são incorporados ao documento do pedido como uma cópia
  dos dados no momento da compra.
- Valores monetários são armazenados em centavos (`int`), por exemplo,
  `R$ 12,50 = 1250`.
- O carrinho é mantido em memória pelo `CartViewModel`; não é gravado no banco.
- Nesta branch, a vitrine lê `DemoCatalog`. Os repositórios Firestore estão
  preparados, mas a substituição dos dados de demonstração ainda está pendente.

### Fluxo de dados atual e integração planejada

As linhas contínuas representam o comportamento conectado nesta branch; as
tracejadas indicam componentes disponíveis ou planejados, mas ainda não
integrados ao fluxo principal da vitrine.

```mermaid
flowchart TB
    subgraph ATUAL["Fluxo conectado nesta branch"]
        UI["Telas do catálogo"] -->|"eventos"| VM["ViewModels via Riverpod"]
        VM -->|"consulta vitrine"| CR["CatalogRepository"]
        CR -->|"lê"| DEMO["DemoCatalog<br/>dados de demonstração"]
        DEMO -->|"resultados"| CR
        CR -->|"estado da tela"| VM
        VM -->|"atualiza"| UI
        UI -->|"adiciona ou altera item"| CART["CartViewModel<br/>estado em memória"]
        CART -->|"carrinho atualizado"| UI
    end

    subgraph BASE["Base de persistência disponível / integração pendente"]
        REPO["Repositories<br/>usuários, categorias, lojas,<br/>produtos e pedidos"]
        SERVICE["FirestoreService"]
        DB[("Cloud Firestore")]
        REPO -.-> SERVICE
        SERVICE -.-> DB
        AUTHREPO["AuthRepository"] -.-> AUTH["Firebase Authentication"]
        AUTHREPO -.-> SERVICE
        STORAGE["StorageService"] -.-> BUCKET[("Cloud Storage")]
    end
```

## Fluxo lógico do aplicativo

```mermaid
flowchart TD
    START([Abrir o aplicativo]) --> INIT["Inicializar Firebase"]
    INIT --> OK{"Inicialização concluída?"}
    OK -- "Não" --> ERROR["Exibir tela de erro de inicialização"]
    OK -- "Sim" --> ROUTER["ProviderScope e go_router"]
    ROUTER --> HOME["Abrir Início"]
    HOME --> CATALOG["Carregar catálogo de demonstração"]
    CATALOG --> BROWSE["Explorar, pesquisar ou filtrar"]
    BROWSE --> DETAIL["Abrir produto ou loja"]
    DETAIL --> ADD{"Adicionar produto ao carrinho?"}
    ADD -- "Não" --> BROWSE
    ADD -- "Sim" --> CART["Atualizar CartViewModel<br/>em memória"]
    CART --> MORE{"Continuar navegando?"}
    MORE -- "Sim" --> BROWSE
    MORE -- "Não" --> CHECKOUT["Abrir /checkout"]
    CHECKOUT --> AUTH{"Usuário autenticado?"}
    AUTH -- "Não" --> LOGIN["Redirecionar para /login<br/>(tela em construção)"]
    AUTH -- "Sim" --> PENDING["Checkout em construção"]
    PENDING -. "futura integração" .-> ORDER["OrderRepository<br/>gravar pedido no Firestore"]
```

> **Importante:** o fluxo de gravação do pedido no diagrama é uma etapa futura.
> Embora existam `Order`, `OrderRepository` e a proteção da rota de checkout,
> a tela atual mostra “Em construção” e ainda não chama `placeOrders`.

## Executar localmente

### Requisitos

- Flutter SDK compatível com Dart `^3.8.0`.
- Android Studio e Android SDK para executar no Android.
- Acesso a um projeto Firebase configurado para o app.

### Configuração

Na raiz do repositório:

```bash
flutter pub get
```

Se for necessário configurar ou regenerar as opções do Firebase:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

Depois, inicie o app em um dispositivo/emulador configurado:

```bash
flutter run
```

Para executar no Chrome, caso a plataforma web esteja habilitada:

```bash
flutter run -d chrome
```

Não publique credenciais privadas ou chaves de serviço no repositório. As telas
de login/checkout, as regras do Firestore e a integração do catálogo com os
dados reais ainda precisam ser concluídas antes de uso em produção.

## Estrutura do projeto

```text
lib/
├── main.dart                 # Inicialização do Firebase e ProviderScope
├── app.dart                  # MaterialApp, tema, idioma e router
├── domain/models/            # Entidades do domínio
├── data/
│   ├── demo/                 # Catálogo e imagens de demonstração
│   ├── repositories/         # Consultas e operações de dados
│   ├── services/             # Adaptadores para SDKs Firebase
│   └── providers.dart        # Injeção de dependências Riverpod
├── routing/                  # Rotas e guarda de autenticação
└── ui/                       # Telas, ViewModels e widgets
docs/                         # Arquitetura, dados e system design
```

## Documentação

- [Arquitetura e decisões técnicas](docs/arquitetura.md)
- [Entidades, coleções e segurança dos dados](docs/entidades-e-dados.md)
- [Diagramas de system design](docs/system-design.md)
- [Telas e rotas](docs/screens.md)

## Qualidade e próximos passos

O estado registrado em [`AGENTS.md`](AGENTS.md) detalha o que está pronto e o
que ainda falta. Entre as próximas etapas estão conectar o catálogo ao
Firestore, implementar as telas de login e checkout, concluir a persistência
dos pedidos e favoritos, adicionar regras de segurança e criar testes.

Comandos de verificação:

```bash
dart format .
flutter analyze
flutter test
```

> Ainda não há testes automatizados nesta branch; `flutter test` informará que
> não encontrou arquivos de teste até que eles sejam adicionados.

## Equipe

Kevin Mascarenhas Bastos · João Pedro Santana de Souza Vinhas · Estêvão Cunha
Macedo · Pedro Henrique Oliveira Souza · João Nicolas Freitas Araujo
