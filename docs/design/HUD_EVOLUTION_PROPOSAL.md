# Crisis Unit: Tactical Command — Proposta de Evolução da HUD e UX (CU-006B → Vertical Slice)

| Campo | Valor |
| --- | --- |
| **Base observada** | `feature/cu-006b-residence` (`050429d`), `lab_hud.gd`, `residence_bar.gd`, `negotiation_panel.gd`, `contact_panel.gd`, `order_timeline.gd` |
| **Status** | **Aprovada conceitualmente pelo Game Director (2026-12-30)** (HUD contextual, negociação não bloqueante e visualização multipavimento; detalhes sujeitos a protótipos e playtest) |
| **Princípio inviolável** | **Não remover nenhuma funcionalidade existente** (Live Command, Tactical Planning, Tab, Timeline, Sync, Gate, Retarget, Cover, Peek, Face, Contacts, Doors, Stairs, Negotiate). |
| **Mockup visual** | ![Proposta de Evolução da HUD sobre Fractured Trust](../mockups/cu-006b/hud-evolution-mockup.png) |

---

## 1. Diagnóstico Crítico da HUD Atual (Observado em `050429d`)

A HUD avançou significativamente desde a CU-004R (agora possui badge colorido de fase, chips visíveis de `Next Order`, separador `HISTORY`, `Link Picker` com motivos e `Contacts` desacoplado). Contudo, ao acumular **CU-006A (Negociação)** e **CU-006B (Residência de 2 pisos + Portas + Escada)**, surgiram quatro gargalos claros de sobrecarga cognitiva e espaço:

1. **Empilhamento vertical excessivo na cena `House`:** em `1152×720` (`cu-006b-inspection.png`), somam-se Header (`60 px`) + `ResidenceBar` (`~44 px`) + `Timeline Dock` (`222 px`) = **`326 px` (`45,3%` da altura)** ocupados por interface fixa antes mesmo de abrir a Negociação.
2. **Sobreposição intrusiva do painel `Negotiate`:** em `32-crisis-paused.png`, o modal flutuante de negociação (`358 × 412 px` em `(182, 73)`) bloqueia grande parte do mapa central e colide visualmente com a `ResidenceBar` quando aberto na residência.
3. **Interação indireta e fragmentada com portas e escadas:** para abrir e inspecionar `D1`, o olhar e o cursor do jogador viajam entre 4 regiões distintas da tela (`Roster` à esquerda → `D1` no mapa ou topo → `Approach` / `Open` / `Inspect` na barra superior → `GO` no canto superior direito → progresso no dock inferior).
4. **Visibilidade insuficiente entre pavimentos e objetivos ausentes:** o único aviso de que `A4` está no piso superior é a letra minúscula `·U` no botão do roster (`[x] A4·U Idle`), e ainda não há espaço arquitetado para o **Tracker de Objetivos** (CU-006D) sem colidir com painéis existentes.

---

## 2. Arquitetura Proposta da HUD — "Restrained Tactical Glass"

![Mockup da HUD Evoluída — Crisis Unit](../mockups/cu-006b/hud-evolution-mockup.png)

### 2.1 Distribuição das regiões (meta: `≥ 74%` de viewport livre em Planning/Paused e `≥ 82%` em Live)

| Região | O que contém | Mudança-chave em relação à CU-006B |
| --- | --- | --- |
| **Barra Superior Única (`44–48 px`)** | `CRISIS UNIT · FRACTURED TRUST` · `Mission 02:14` · Modo `[Tab] LIVE / PLAN` · Pill de Fase (`▶ RUNNING` / `⏸ PAUSED`) · **Seletor de Piso integrado (`[G] Ground` / `[U] Upper` com contador de agentes/contatos por andar)** · **Pill de Objetivos (`Objectives 1/4 ▾`)** · `GO` / `Pause` / `Reset`. | **Elimina a segunda barra horizontal (`ResidenceBar`)!** Controles de porta/escada vão para interação contextual direta no mapa (mantendo atalhos de teclado e fallback discreto). |
| **Trilho Esquerdo Modular (`172–188 px`)** | 1) **Team Roster (`A1–A4`)** com barra lateral colorida por agente, badge de pavimento (`G`/`U`), ícone de postura/cobertura e barra compacta de subgrupos **`F1–F4`**.<br>2) **Contacts (`N`)** com badge de andar e botão `Talk [V]`.<br>3) **Aba / Gaveta de Negociação (`[I]`)** ancorada na borda esquerda (expande para o lado apenas sob demanda, mantendo a linha audível/visível num mini-card compacto com status + última impressão quando recolhida!). | **Acaba com o modal bloqueando o centro da residência** e traz subgrupos `F1–F4` para visibilidade direta sem tooltip escondido. |
| **Mapa Central (Interação Contextual Direta)** | Clique esquerdo/direito sobre o marcador de uma porta (`D1..D6`) ou escada (`STAIRS`) abre um **popover compacto ancorado ao objeto**:<br>• Porta fechada: `[Approach & Open]` (composto!) · `[Approach]` · `[Open]`<br>• Porta aberta: `[Inspect]` · `[Close]`<br>• Escada: `[Approach & Go Up/Down]` · `[Approach]`<br>Inclui marcadores verticais discretos na escada mostrando quem está no outro andar. | Reduz de **5–6 cliques espalhados** para **1–2 cliques locais** no objeto de interesse, mantendo `Approach`, `Open`, `Close`, `Inspect` e `Stairs` 100% disponíveis individualmente para sincronização fina no planejamento! |
| **Painel Direito Contextual (`164 px`, recolhível em Live)** | Em **Planning/Paused:** Câmera (`− + ⟲ ⟳ Home`), Ações (`Move M`, `Observe O`, `Hold H`, `Face F`, `Cover Z`, `Pair/Line Y`, `Posture ⇧Z`), `Sync B` / `Release G` e chips `Next Order (T / C / J)`.<br>Em **Live Running:** opcionalmente reduzido a tira slim de ações rápidas (`Pause`, `Peek`, `Release G`, `Stop X`, rotação de câmera), expandível com um clique. | Preserva 100% dos controles e acrescenta botões visíveis de **rotação de câmera (`⟲ / ⟳`)**, liberando espaço em telas `1152×720` e MacBook Air. |
| **Dock Inferior Adaptativo (Timeline)** | Em **Planning / Paused (`~220–240 px`):** Timeline proporcional (Gantt com régua de tempo, playhead vertical âmbar/ciano, conectores Bézier sob hover/inspeção, trilhos `Sync`, filtro `"Hide History"`, Inspetor à direita com contador de cascata `Cancel (N)`).<br>Em **Live Running (`~96–112 px`, expansível com `Tab` ou clique):** Faixa limpa de progresso ativo por agente + contagem regressiva de `Gate G` / `Held Peek`. | Devolve a dimensão temporal ao planejamento sem sufocar a residência durante a execução ao vivo. |

---

## 3. Fluxos Críticos de UX Aprimorados

### 3.1 Negociação paralela sem cegar o mapa (`Negotiation Drawer`)
- **Estado recolhido (padrão durante ação):** mini-card de `52 px` abaixo de `Contacts` exibindo `MIRA · Connected` (ou pulso âmbar `Reply received!`), botão rápido `[I] Open` e última impressão (`Steady · receptive`). O jogador acompanha o ritmo da ligação **sem perder um pixel do mapa**.
- **Estado expandido (`I`):** desliza suavemente junto ao trilho esquerdo (largura `310 px`, translucidez controlada), deixando o centro e a direita da casa visíveis — e **nunca** cobre a barra superior nem o seletor de pavimento.

### 3.2 Objetivos da Missão sem vazar informação privada (CU-006D)
- Clicar no pill **`Objectives 1/4 ▾`** no cabeçalho abre um dropdown limpo (ou pinável em ultrawide) distinguindo explicitamente três colunas visuais:
  - `◇ Reported (Unverified)`: ex. *"Child reportedly confined upstairs"* / *"Injured man called from garage"*.
  - `◉ Observed`: ex. *"C1 located in Garage · Medical support requested"*.
  - `✓ Secured / Resolved`: ex. *"Civilian assisted and safe"*.
- A regra de ouro da ADR 0006 é mantida: **nenhum objetivo exibe contagem oculta de NPCs ou aponta qual cômodo tem alguém antes de observação real.**

### 3.3 Ergonomia para Mouse, Trackpad (MacBook Air) e Ultrawide
- **Trackpad macOS:**
  - Gestos de pinça (zoom) e dois dedos (pan) ou `WASD` + botões discretos de rotação `⟲`/`⟳` (evitando exigir botão do meio do mouse).
  - Ação composta no popover de porta (`Approach & Open`) evita sequência repetitiva de cliques no trackpad, gerando internamente exatamente as duas ordens sequenciais já validadas pelo domínio (`Move` + `Open`).
- **Acessibilidade e Legibilidade:**
  - Ícones dedicados de estado em todos os cartões da timeline (`◇` Draft, `◷` Waiting, `▶` Active, `✓` Done, `✕` Cancelled, `!` Failed) além de cor e texto.
  - Cores de identificação dos 4 agentes (`A1–A4`) unificadas entre roster, borda das faixas da timeline e rotas no mapa, validadas para protanopia/deuteranopia.
  - Escala de interface configurável (`85% / 100% / 115% / 125%`) e **margem máxima ergonômica (`max-width: 1920 px` centralizado para painéis laterais)** em monitores `2560×1080` ultrawide para reduzir viagem excessiva de ponteiro.

---

## 4. Mapa de Compatibilidade Funcional (Nenhuma Perda)

| Funcionalidade existente (CU-002 a CU-006B) | Onde vive na HUD evoluída |
| --- | --- |
| Seleção individual/múltipla (`1–4`, Shift, caixa) + Subgrupos (`F1–F4`) | Trilho Esquerdo (`Team Roster` + pills `F1–F4` finalmente visíveis) |
| Live Command × Tactical Planning (`Tab`) | Pill central no Header (mesma semântica estrita da ADR 0005) |
| Timeline, Links (`L`), `Sync` (`B`), `Gate` (`C`/`G`), `Delay` (`T`), `Join` (`J`), `Retarget` (`P`), `Earlier`/`Later`, `Remove`/`Cancel` | Dock Inferior Adaptativo + Inspetor + chips `Next Order` no Painel Direito |
| `Cover` (`Z`), `Pair/Line` (`Y`), `Posture` (`Shift+Z`), `Held Peek` (`O`), `Face` (`F`) | Painel Direito + feedback diegético no mapa |
| `Contacts` (`N`), `Talk` (`V`) | Card `Contacts` no Trilho Esquerdo (com tag `G`/`U`) |
| `Ground`/`Upper` (`PgDn`/`PgUp`), Portas (`D1–D6`), `Approach`, `Open`, `Close`, `Inspect`, `Stairs` | Seletor de Piso no Header + Popover Contextual no Mapa (+ atalhos de teclado preservados) |
| `Negotiate` (`I`), `MissionClock` | Mini-card/Gaveta Esquerda + Relógio de Missão no Header |
