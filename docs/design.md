---
name: Princesa do Sertão
version: 1.0.0
description: Design system inspirado em Feira de Santana (BA) — verde, vermelho e branco, com motivos da caixa d'água do Tomba, dos jacarés das lagoas, do couro do vaqueiro e dos azulejos da rodoviária.
colors:
  primary: "#1F7A3A"          # Verde Princesa
  primary-dark: "#145428"     # Verde Mata do Sertão
  primary-light: "#E6F2EA"    # Verde Orvalho
  secondary: "#C8102E"        # Vermelho Micareta
  secondary-dark: "#8F0B21"   # Vermelho Urucum
  secondary-light: "#FBE7EA"  # Rosa Festa
  surface: "#FFFFFF"          # Branco Cal
  background: "#FAF7F0"       # Branco Algodão
  on-primary: "#FFFFFF"
  on-secondary: "#FFFFFF"
  on-surface: "#1E1E1E"       # Asfalto BR-116
  muted: "#5F6368"            # Concreto do Tomba
  border: "#D9D4C7"           # Poeira da Estrada
  accent-leather: "#8B5A2B"   # Couro de Vaqueiro
  accent-earth: "#C9A27A"     # Terra Batida
  accent-lagoon: "#2F7D6D"    # Verde Lagoa (jacaré)
  accent-sun: "#E8B931"       # Papo-Amarelo
  accent-tile: "#1D4E89"      # Azul Azulejo
  success: "#1F7A3A"
  warning: "#E8B931"
  danger: "#C8102E"
  info: "#1D4E89"
typography:
  display:
    fontFamily: "Zilla Slab, Georgia, serif"
    fontWeight: 700
    fontSize: 48px
    lineHeight: 1.1
    letterSpacing: -0.01em
  h1:
    fontFamily: "Zilla Slab, Georgia, serif"
    fontWeight: 700
    fontSize: 36px
    lineHeight: 1.15
  h2:
    fontFamily: "Zilla Slab, Georgia, serif"
    fontWeight: 600
    fontSize: 28px
    lineHeight: 1.2
  h3:
    fontFamily: "Inter, system-ui, sans-serif"
    fontWeight: 600
    fontSize: 20px
    lineHeight: 1.3
  body:
    fontFamily: "Inter, system-ui, sans-serif"
    fontWeight: 400
    fontSize: 16px
    lineHeight: 1.6
  small:
    fontFamily: "Inter, system-ui, sans-serif"
    fontWeight: 400
    fontSize: 13px
    lineHeight: 1.5
  label:
    fontFamily: "Inter, system-ui, sans-serif"
    fontWeight: 600
    fontSize: 12px
    letterSpacing: 0.08em
    textTransform: uppercase
  mono:
    fontFamily: "JetBrains Mono, ui-monospace, monospace"
    fontSize: 14px
spacing:
  unit: 4px
  xs: 4px
  sm: 8px
  md: 16px
  lg: 24px
  xl: 32px
  2xl: 48px
  3xl: 64px
rounded:
  none: 0px
  sm: 4px
  md: 8px
  lg: 16px
  pill: 999px
elevation:
  flat: "none"
  raised: "0 1px 2px rgba(30,30,30,.08), 0 2px 6px rgba(30,30,30,.06)"
  floating: "0 6px 20px rgba(20,84,40,.16)"
  stamp: "3px 3px 0 #1E1E1E"   # sombra dura, estilo xilogravura/cordel
motion:
  fast: 120ms
  base: 200ms
  slow: 320ms
  easing: "cubic-bezier(.2,.7,.2,1)"
breakpoints:
  sm: 480px
  md: 768px
  lg: 1024px
  xl: 1280px
components:
  button-primary:
    background: "{colors.primary}"
    color: "{colors.on-primary}"
    rounded: "{rounded.md}"
    padding: "12px 20px"
    hover: "{colors.primary-dark}"
  button-secondary:
    background: "{colors.secondary}"
    color: "{colors.on-secondary}"
    rounded: "{rounded.md}"
    padding: "12px 20px"
    hover: "{colors.secondary-dark}"
  button-ghost:
    background: "transparent"
    color: "{colors.primary}"
    border: "1.5px solid {colors.primary}"
    rounded: "{rounded.md}"
  card:
    background: "{colors.surface}"
    border: "1px solid {colors.border}"
    rounded: "{rounded.lg}"
    padding: "{spacing.lg}"
    shadow: "{elevation.raised}"
  input:
    background: "{colors.surface}"
    border: "1.5px solid {colors.border}"
    focus-border: "{colors.primary}"
    rounded: "{rounded.md}"
    padding: "10px 14px"
  badge:
    rounded: "{rounded.pill}"
    padding: "2px 10px"
    typography: "{typography.label}"
---

# Princesa do Sertão — Design System

> **Como está no app hoje (dez/2026).** Este documento é a referência conceitual da identidade
> visual. O app segue o protótipo do Stitch com a paleta da bandeira de Feira de Santana: os
> valores que valem são os de `lib/ui/core/theme/app_colors.dart` e a fonte é Plus Jakarta Sans
> (ver ADR-08 em `arquitetura.md`). Os tokens das seções 12 e 13 abaixo **não** são os do app.
>
> Daqui o app usa: o tricolor verde, vermelho e branco (faixas da barra superior, `FeiraStripes`)
> e a caixa d'água (seção 6.1), que virou o **logo**: a arte da caixa d'água com o mural, a
> sacola de compras e o nome "FeiraOn" (desde dez/2026). Está em `assets/branding/feiraon_logo.png`,
> é exibida por `FeiraOnMark` (`lib/ui/core/widgets/feiraon_logo.dart`) e gerou os ícones do
> Android e da web. O símbolo antigo, desenhado em vetor, ficou em `assets/branding/feiraon_mark.svg`
> e ainda é a base do ícone monocromático do Android.

> Um sistema visual inspirado em **Feira de Santana**, a "Princesa do Sertão": porta de entrada do sertão baiano, maior entroncamento rodoviário do Nordeste, terra da Micareta, do couro, do vaqueiro e da feira livre.

## 1. Visão geral

**Personalidade:** acolhedora, festiva, comercial e direta. Feira é cidade de encontro e de passagem: gente chegando pela BR, negociando na feira, pulando Micareta. O design deve ser **claro para negociar** (informação objetiva, preços legíveis, ações óbvias) e **quente para festejar** (cor viva, ritmo, ilustração).

**Três pilares:**

1. **Tricolor feirense:** verde, vermelho e branco, as cores da cidade, em proporção disciplinada.
2. **Marcos geométricos:** a caixa d'água do Tomba, o jacaré da lagoa, o entroncamento das estradas, todos reduzidos a formas simples.
3. **Textura do sertão:** couro, xilogravura de cordel e azulejo como acentos, nunca como ruído.

## 2. Cores

### Tricolor principal

| Token | Hex | Nome | Uso |
|---|---|---|---|
| `primary` | `#1F7A3A` | Verde Princesa | Marca, ações principais, links, navegação ativa |
| `secondary` | `#C8102E` | Vermelho Micareta | Destaques, CTAs de festa/promoção, alertas |
| `surface` | `#FFFFFF` | Branco Cal | Cartões, modais, campos |
| `background` | `#FAF7F0` | Branco Algodão | Fundo de página (branco levemente quente) |

### Regra 60-30-10

- **60%** branco (Cal/Algodão): respiro e leitura
- **30%** verde: estrutura, cabeçalho, navegação, botões principais
- **10%** vermelho: só onde o olho *precisa* ir (CTA, preço, aviso, badge "AO VIVO")

> Verde e vermelho nunca devem disputar a mesma área com o mesmo peso. Se tudo é destaque, nada é destaque. Sempre separe os dois com branco.

### Acentos regionais (uso pontual)

| Token | Hex | Referência |
|---|---|---|
| `accent-leather` | `#8B5A2B` | Couro do vaqueiro, Mercado de Arte Popular |
| `accent-earth` | `#C9A27A` | Terra batida do sertão |
| `accent-lagoon` | `#2F7D6D` | Água das lagoas urbanas e o dorso do jacaré |
| `accent-sun` | `#E8B931` | O papo-amarelo e o sol do sertão |
| `accent-tile` | `#1D4E89` | Azulejos da rodoviária |
| `muted` | `#5F6368` | Concreto da caixa d'água do Tomba |
| `on-surface` | `#1E1E1E` | Asfalto da BR-116 |

### Acessibilidade (contraste WCAG)

- Branco sobre `primary` → **~5,4:1** ✅ AA
- Branco sobre `secondary` → **~5,9:1** ✅ AA
- `on-surface` sobre `background` → **~16:1** ✅ AAA
- ⚠️ `accent-sun` **não** carrega texto branco. Use texto `on-surface` sobre ele.
- ⚠️ Nunca comunique estado só com verde × vermelho (daltonismo). Acompanhe sempre com ícone ou texto.

### Modo escuro

| Token | Claro | Escuro |
|---|---|---|
| background | `#FAF7F0` | `#121512` |
| surface | `#FFFFFF` | `#1C211D` |
| primary | `#1F7A3A` | `#4CB56E` |
| secondary | `#C8102E` | `#F0566B` |
| on-surface | `#1E1E1E` | `#ECEAE3` |
| border | `#D9D4C7` | `#2E352F` |

## 3. Tipografia

- **Zilla Slab** (títulos): serifa grossa com cara de letreiro de feira, placa de estrada e capa de cordel.
- **Inter** (texto e interface): neutra e legível em tela pequena, pra quem está no celular no meio da feira.
- **JetBrains Mono** (códigos, preços tabulares, IDs).

Hierarquia: `display 48` → `h1 36` → `h2 28` → `h3 20` → `body 16` → `small 13` → `label 12 CAIXA ALTA`.

**Regras:**

- Preço é informação crítica: use `font-variant-numeric: tabular-nums` e peso 600+.
- Títulos curtos e diretos, como chamada de feirante: "Chegou!", "Promoção do dia", "Bora pra Micareta".
- No máximo 2 famílias por tela (Zilla + Inter).

## 4. Layout e espaçamento

- Grid base de **4px**; ritmo vertical em múltiplos de 8.
- Grid de **12 colunas** no desktop, **4 colunas** no mobile, gutter de 16/24px.
- Largura máxima de conteúdo de leitura: **720px**; de painéis: **1280px**.
- **Mobile-first**: o público acessa majoritariamente pelo celular.

### Metáfora do entroncamento

Feira é o cruzamento da BR-116, BR-324, BR-101 e BR-242. Na navegação, isso vira **um hub central claro com caminhos bem sinalizados**: home como "trevo", seções como "saídas", breadcrumbs como placas de estrada (fundo verde, texto branco, como placa rodoviária de verdade).

## 5. Formas e elevação

- Cantos `md` (8px) em botões e campos; `lg` (16px) em cartões.
- Sombras suaves (`raised`) para a interface do dia a dia.
- **Sombra `stamp`** (deslocada, dura, preta): reservada para elementos festivos e editoriais, com cara de carimbo de xilogravura. Use em banners de evento, cards de destaque e capas.

## 6. Motivos e figuras marcantes

As figuras da cidade viram **ícones, ilustrações e padrões**. Regra geral: traço de **2px**, cantos arredondados, no máximo **2 cores** por figura, estilo flat/geométrico com leve sotaque de xilogravura.

### 6.1 Caixa d'água do Tomba 🗼

Marco vertical do bairro do Tomba, referência de quem olha o horizonte da cidade.

- **Forma:** reservatório (tambor/cálice) no alto sobre fuste esguio, com base alargada.
- **Uso:** ícone de **"localização / marco / você está aqui"**, *loading* (a água sobe dentro do reservatório), indicador de progresso vertical, ilustração de cabeçalho em skyline.
- **Cores:** `muted` (concreto) + `primary` ou `accent-lagoon` como "nível da água".

```svg
<svg viewBox="0 0 48 64" width="48" height="64" fill="none" stroke="#1E1E1E" stroke-width="2" stroke-linejoin="round">
  <path d="M10 6h28l-4 16H14z" fill="#E6F2EA"/>
  <path d="M12 14h24" stroke="#1F7A3A"/>
  <path d="M20 22v30M28 22v30"/>
  <path d="M14 58h20l-6-6h-8z" fill="#D9D4C7"/>
</svg>
```

### 6.2 Jacarés das lagoas 🐊

Os jacarés das lagoas urbanas são personagens queridos da cidade.

- **Forma:** silhueta horizontal baixa, focinho alongado, dorso com "escamas" em zigue-zague, olhos acima da linha d'água.
- **Uso:** **mascote** (estados vazios, onboarding, 404 "o jacaré comeu essa página"), divisor de seção (só olhos e focinho saindo da linha d'água), padrão de escamas como textura sutil.
- **Cores:** `accent-lagoon` no corpo, `accent-sun` no papo/destaque, linha d'água em `primary-light`.
- **Tom:** simpático, nunca ameaçador. Olho redondo com brilho, "sorriso" leve.

```svg
<svg viewBox="0 0 96 32" width="96" height="32" fill="none" stroke="#1E1E1E" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
  <path d="M4 22h88" stroke="#2F7D6D" stroke-dasharray="6 4"/>
  <path d="M14 22c4-8 12-10 22-10h30c8 0 14 3 22 8l-22 2H14z" fill="#2F7D6D"/>
  <path d="M36 12l4-4 4 4 4-4 4 4 4-4 4 4" />
  <circle cx="72" cy="12" r="3" fill="#FFFFFF"/>
  <circle cx="73" cy="12" r="1" fill="#1E1E1E" stroke="none"/>
  <path d="M70 20h14" stroke="#E8B931"/>
</svg>
```

### 6.3 Couro e vaqueiro 🤠

Herança da feira de gado que deu origem à cidade.

- **Forma:** chapéu de couro (aba larga com estrela/recortes), pesponto tracejado.
- **Uso:** **borda pespontada** (`border: 2px dashed accent-leather`) em cartões de produto artesanal, selo "feito em Feira", ícone de categoria "tradição".

### 6.4 Azulejos da rodoviária 🔷

O painel de azulejos da rodoviária é um dos cartões-postais da cidade.

- **Forma:** módulo quadrado com motivo geométrico repetível.
- **Uso:** **padrão de fundo** de banners e rodapés (opacidade 6–10%), *placeholder* de imagem.
- **Cores:** `accent-tile` sobre `surface`.

### 6.5 Micareta 🎉

A micareta feirense é uma das mais tradicionais do país.

- **Forma:** confete geométrico (triângulos, círculos, losangos), serpentina em curva.
- **Uso:** celebração de ações concluídas (pedido feito, cadastro completo), banners de evento, badge "AO VIVO".
- **Cores:** o tricolor completo + `accent-sun`. Único contexto em que verde e vermelho podem aparecer lado a lado em peso parecido.

### 6.6 Feira livre e Centro de Abastecimento 🧺

- **Forma:** toldo listrado (verde/branco ou vermelho/branco), balaio, plaquinha de preço escrita à mão.
- **Uso:** cabeçalho de listagens de produtos, *tags* de preço, categorias de marketplace.

### 6.7 Outras referências possíveis

- **Catedral de Sant'Ana:** padroeira, fachada para ilustrações institucionais.
- **Maria Quitéria:** heroína da Independência ligada à região; referência para conteúdo histórico/cívico.
- **Placa rodoviária:** fundo verde com letra branca, para sinalização e breadcrumbs.
- **Mandacaru:** porta do sertão; ícone de "resistência" e de categorias rurais.

## 7. Componentes

### Botões

| Variante | Visual | Quando usar |
|---|---|---|
| Primário | Fundo verde, texto branco | Ação principal da tela (1 por tela) |
| Secundário | Fundo vermelho, texto branco | Ação de destaque/urgência: comprar, inscrever, promoção |
| Fantasma | Borda verde, fundo transparente | Ações alternativas |
| Perigo | Borda vermelha + ícone | Excluir, cancelar (sempre com confirmação) |

Altura mínima de **44px** (toque). Estados: hover escurece 1 tom, foco com anel `2px primary` + `2px offset`, desabilitado com 40% de opacidade.

### Cabeçalho

Faixa `primary` com logo em branco; abaixo, um **filete tricolor** (4px: verde | branco | vermelho) como assinatura visual da cidade.

### Cartões

- Padrão: `surface`, borda `border`, `rounded.lg`, sombra `raised`.
- Destaque/evento: borda 2px `on-surface` + sombra `stamp`.
- Artesanal: borda pespontada `accent-leather`.

### Badges

| Badge | Cor |
|---|---|
| Novo | `primary-light` / texto `primary-dark` |
| Promoção | `secondary` / texto branco |
| Ao vivo | `secondary` + ponto pulsante |
| Feito em Feira | `accent-leather` / texto branco |

### Estados vazios e erros

Sempre com o **jacaré mascote** + frase leve em linguagem local:
- Vazio: *"Tá tudo calmo na lagoa por aqui."*
- 404: *"Eita! O jacaré comeu essa página."*
- Erro de rede: *"A estrada tá engarrafada. Tente de novo."*
- Loading: caixa d'água do Tomba enchendo.

## 8. Iconografia

- Base: conjunto outline consistente (Lucide, Phosphor ou Material Symbols Rounded), traço **2px**, grade 24×24.
- Ícones autorais (caixa d'água, jacaré, chapéu de couro, toldo, mandacaru) seguem a mesma grade e espessura.
- Ícones sempre acompanhados de rótulo em ações importantes.

## 9. Voz e tom

- **Próxima e baiana, sem caricatura.** "Bora", "Massa!", "Eita" com moderação, só em microcopy leve; mensagens sérias (pagamento, erro, dados) sempre em português claro e neutro.
- Frases curtas, verbos no imperativo: "Compre", "Veja", "Chegue".
- Trate o usuário por "você".

## 10. Movimento

- Transições `200ms` com `easing` suave.
- Microinterações temáticas: água subindo (progresso), confete (sucesso), jacaré piscando (vazio).
- Respeite `prefers-reduced-motion`: troque animações por mudança de opacidade.

## 11. Faça e não faça

**✅ Faça**
- Use branco como protagonista e deixe verde e vermelho respirarem.
- Use o filete tricolor como assinatura discreta.
- Simplifique as figuras: silhueta reconhecível > detalhe realista.
- Teste contraste e leitura no sol (celular na rua, brilho alto).

**❌ Não faça**
- Fundo vermelho em áreas grandes de leitura.
- Gradiente verde→vermelho (fica "árvore de Natal").
- Usar brasão oficial ou bandeira oficial do município como logo de produto privado sem autorização.
- Jacaré agressivo, com dentes à mostra ou em contexto de medo.
- Mais de 3 motivos regionais na mesma tela.

## 12. Tokens em CSS (referência rápida)

```css
:root {
  --color-primary: #1F7A3A;
  --color-primary-dark: #145428;
  --color-primary-light: #E6F2EA;
  --color-secondary: #C8102E;
  --color-secondary-dark: #8F0B21;
  --color-secondary-light: #FBE7EA;
  --color-surface: #FFFFFF;
  --color-background: #FAF7F0;
  --color-on-surface: #1E1E1E;
  --color-muted: #5F6368;
  --color-border: #D9D4C7;
  --color-leather: #8B5A2B;
  --color-earth: #C9A27A;
  --color-lagoon: #2F7D6D;
  --color-sun: #E8B931;
  --color-tile: #1D4E89;

  --font-display: "Zilla Slab", Georgia, serif;
  --font-body: "Inter", system-ui, sans-serif;
  --font-mono: "JetBrains Mono", ui-monospace, monospace;

  --radius-sm: 4px;
  --radius-md: 8px;
  --radius-lg: 16px;
  --radius-pill: 999px;

  --shadow-raised: 0 1px 2px rgba(30,30,30,.08), 0 2px 6px rgba(30,30,30,.06);
  --shadow-floating: 0 6px 20px rgba(20,84,40,.16);
  --shadow-stamp: 3px 3px 0 #1E1E1E;

  --tricolor-stripe: linear-gradient(90deg,
    var(--color-primary) 0 33.33%,
    var(--color-surface) 33.33% 66.66%,
    var(--color-secondary) 66.66% 100%);
}
```

## 13. Tokens em Flutter (referência rápida)

```dart
import 'package:flutter/material.dart';

class FeiraColors {
  static const primary = Color(0xFF1F7A3A);
  static const primaryDark = Color(0xFF145428);
  static const primaryLight = Color(0xFFE6F2EA);
  static const secondary = Color(0xFFC8102E);
  static const secondaryDark = Color(0xFF8F0B21);
  static const surface = Color(0xFFFFFFFF);
  static const background = Color(0xFFFAF7F0);
  static const onSurface = Color(0xFF1E1E1E);
  static const muted = Color(0xFF5F6368);
  static const border = Color(0xFFD9D4C7);
  static const leather = Color(0xFF8B5A2B);
  static const lagoon = Color(0xFF2F7D6D);
  static const sun = Color(0xFFE8B931);
  static const tile = Color(0xFF1D4E89);
}

final feiraTheme = ThemeData(
  useMaterial3: true,
  colorScheme: const ColorScheme.light(
    primary: FeiraColors.primary,
    onPrimary: Colors.white,
    secondary: FeiraColors.secondary,
    onSecondary: Colors.white,
    surface: FeiraColors.surface,
    onSurface: FeiraColors.onSurface,
    error: FeiraColors.secondary,
    outline: FeiraColors.border,
  ),
  scaffoldBackgroundColor: FeiraColors.background,
);
```
