# Créditos das fotos dos polos comerciais

As capas dos polos (`hubs/*` em `assets/seed/seed_data.json`) são fotos reais
de Feira de Santana, carregadas por link (o app não usa Cloud Storage). O
crédito de cada foto fica no campo `coverCredit` e aparece embaixo da capa na
tela do polo.

| Polo | Fonte da foto | Página de origem |
|---|---|---|
| Feiraguai | Jornal Grande Bahia | https://jornalgrandebahia.com.br/2017/04/reordenamento-deve-melhorar-o-trafego-da-regiao-do-feiraguay-em-feira-de-santana/ |
| Boulevard Shopping | Paulomedford / Wikimedia Commons | https://commons.wikimedia.org/wiki/File:Boulevard_Feira_de_Santana.JPG |
| Polo Fraga Maia | Jornal Grande Bahia | https://jornalgrandebahia.com.br/?p=837228 |
| Comércio da Marechal | Jornal Grande Bahia | https://jornalgrandebahia.com.br/2025/08/smt-de-feira-de-santana-conclui-sinalizacao-horizontal-da-rua-marechal-deodoro/ |
| Conselheiro Franco | Jorge Magalhães / Secom PMFS (via Acorda Cidade) | https://www.acordacidade.com.br/feira-de-santana/conselheiro-franco-recebe-recapeamento-asfaltico/ |
| Calçadão da Sales Barbosa | Jornal Grande Bahia | https://jornalgrandebahia.com.br/?p=838491 |
| Centro de Abastecimento | Jornal Grande Bahia | https://jornalgrandebahia.com.br/?p=482055 |
| Cidade das Compras | Jornal Grande Bahia | https://jornalgrandebahia.com.br/?p=1165115 |
| Mercado de Arte Popular | Jornal Grande Bahia | https://jornalgrandebahia.com.br/?p=1184117 |

Só a foto do Boulevard tem licença livre (Wikimedia Commons). As outras são
de veículos de imprensa e da Prefeitura, usadas aqui com crédito num trabalho
acadêmico; para publicar o app nas lojas, troque por fotos próprias ou
licenciadas.

No navegador, o `NetImage` usa `WebHtmlElementStrategy.fallback` para mostrar
fotos de sites que não liberam CORS.
