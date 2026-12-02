# FeiraOn

Marketplace do comércio local de Feira de Santana (BA): feirantes e lojistas publicam produtos e ofertas; clientes navegam, compram e acompanham os pedidos. App Flutter, trabalho em grupo da disciplina de Desenvolvimento Mobile.

**Stack:** Flutter · MVVM · Riverpod · go_router · Firebase (Auth e Firestore, plano Spark)
**Plataformas:** Android e web (celular e computador). A pasta `ios/` ainda não foi gerada.
**Identidade:** verde e vermelho da bandeira de Feira de Santana; logo com o símbolo da caixa d'água (arquivos em `assets/branding/`).

## Documentação
- [AGENTS.md](AGENTS.md): guia rápido para quem vai mexer no código (regras, convenções, estado atual)
- [Arquitetura e stack](docs/arquitetura.md): decisões (ADRs), estrutura de pastas, Git, como rodar
- [Entidades e dados](docs/entidades-e-dados.md): modelagem do Firestore, índices e regras de segurança
- [System design](docs/system-design.md): diagramas da arquitetura e do fluxo de compra
- [Telas](docs/screens.md): protótipos do Stitch, rotas e arquivos de cada tela
- [Design](docs/design.md): referência visual inspirada na cidade (o app usa os tokens de `lib/ui/core/theme/`)
- [Seed](tools/seed/README.md): dados de demonstração

## Rodando
```bash
flutter pub get
dart pub global activate flutterfire_cli
flutterfire configure              # só se precisar gerar de novo lib/firebase_options.dart
firebase deploy --only firestore   # regras e índices
flutter run                        # Android
flutter run -d chrome              # web
```

O app não tem dados fixos: tudo vem do Firestore. Para popular o banco com os dados de demonstração, entre com uma conta `admin` e toque em Perfil > "Importar dados de demonstração" (detalhes em `tools/seed/README.md`).

## Equipe
Kevin Mascarenhas Bastos · João Pedro Santana de Souza Vinhas · Estêvão Cunha Macedo · Pedro Henrique Oliveira Souza · João Nicolas Freitas Araujo
