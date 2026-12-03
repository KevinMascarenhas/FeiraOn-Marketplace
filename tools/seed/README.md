# Seed do Firestore

Os dados de demonstração do FeiraOn (lojas, produtos, ofertas, categorias,
polos e o conteúdo da Home em `app_config/home`) ficam em
`assets/seed/seed_data.json`. O seed não traz avaliações: lojas e produtos
começam sem nota, e a importação apaga as avaliações antigas deles. Cada loja
do seed tem o seu CNPJ em `stores/{id}/private/legal` (números fictícios, só
com os dígitos verificadores válidos). O app não mostra nada desse arquivo
diretamente: as telas leem só o Firestore.

Há dois jeitos de gravar o seed no banco:

## 1. Pelo app (conta admin)

Perfil > **Importar dados de demonstração**. O botão só aparece para quem tem
`role: admin` em `users/{uid}` (mude no console do Firebase, em Firestore).

## 2. Pelo Cloud Shell / terminal com gcloud

```bash
python3 tools/seed/seed.py --project feira-on-project
# opcional: torna um usuário admin
python3 tools/seed/seed.py --project feira-on-project --admin-email voce@email.com
```

Precisa ser dono ou editor do projeto no Google Cloud.

## Editar os dados

`seed_data.json` é um mapa `caminho/do/documento -> campos`. Datas usam
`"__now__"`, `"__now-1d__"` ou `"__now+60d__"` (relativas ao momento da
importação). Rodar de novo sobrescreve os mesmos documentos.
