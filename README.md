# FeiraOn

Marketplace do comércio local de Feira de Santana (BA) — app Flutter.

**Stack:** Flutter · MVVM · Riverpod · go_router · Firebase (Auth e Firestore)

## Documentação
- [Arquitetura e stack](docs/arquitetura.md): decisões, estrutura de pastas, convenções Git, como rodar
- [Entidades e dados](docs/entidades-e-dados.md): modelagem do Firestore
- [System design](docs/system-design.md): diagramas ([imagem](docs/system-design.png))

## Rodando pela primeira vez
```bash
flutter create . --project-name feiraon --org br.com.feiraon --platforms android,ios
flutter pub get
dart pub global activate flutterfire_cli
flutterfire configure
firebase deploy --only firestore   # regras e índices
flutter run
```

O app não tem dados fixos: tudo vem do Firestore. Para popular o banco com os dados de demonstração, use uma conta `admin` e toque em Perfil > "Importar dados de demonstração" (detalhes em `tools/seed/README.md`).

## Equipe
Kevin Mascarenhas Bastos · João Pedro Santana de Souza Vinhas · Estêvão Cunha Macedo · Pedro Henrique Oliveira Souza · João Nicolas Freitas Araujo
