# Crisis Unit: Tactical Command — Revisão de Game Design, Level Design, UX e Direção Criativa (CU-006B)

| Campo | Valor |
| --- | --- |
| **Escopo** | Game Design, Level Design, Câmera/Visualização, HUD/UX, Direção Artística (Stylized Realism), Game Feel e Pipeline de Assets — CU-006B |
| **Branch e commit analisados** | `feature/cu-006b-residence` (`origin/feature/cu-006b-residence`), commit `050429d26368dcaf9ebf4b48d3eae22025f89f14` (`050429d`), baseado na CU-006A (`e2d068f`) |
| **Ambiente de validação** | macOS `26.6.2` (Apple M4, `arm64`), Godot `4.8.stable.official.6b1d9928d` (Standard), Compatibility / Metal |
| **Método** | Archive isolado (`git archive 050429d`), execução real headless (`test_residence.gd`, `test_crisis.gd`) e gráfica (`test_residence_hud.gd` `1920×1080`, `test_crisis_hud.gd` `1152×720`) + inspeção das capturas oficiais |
| **Status da aprovação** | **Aprovada conceitualmente pelo Game Director (2026-12-30):** Direção **C — Hybrid Stylized Realism**, evolução da residência, câmera, HUD contextual, negociação não bloqueante e visualização multipavimento. Detalhes visuais sujeitos a mockups e primeiros protótipos; metas de triângulos/draw calls/60 FPS sujeitas a benchmarks. |
| **Código de produção alterado** | **Nenhum** (branch de documentação e design `design/cu-006b-stylized-realism`, baseada em `050429d`) |

## Documentos da Suíte Criativa (CU-006B)

- **Level Design — Fractured Trust:** [docs/design/FRACTURED_TRUST_LEVEL_DESIGN.md](../design/FRACTURED_TRUST_LEVEL_DESIGN.md)
- **Evolução de HUD e UX:** [docs/design/HUD_EVOLUTION_PROPOSAL.md](../design/HUD_EVOLUTION_PROPOSAL.md)
- **Proposta Macro de Direção Artística:** [docs/design/ART_DIRECTION_PROPOSAL.md](../design/ART_DIRECTION_PROPOSAL.md)
- **Art Bible v0.1 (Stylized Realism — A, B e C):** [docs/design/ART_BIBLE.md](../design/ART_BIBLE.md)
- **Pipeline de Produção de Assets:** [docs/design/ASSET_PRODUCTION_PIPELINE.md](../design/ASSET_PRODUCTION_PIPELINE.md)
- **Mockups e Plantas:** [docs/mockups/cu-006b/](../mockups/cu-006b/) · [docs/mockups/art-direction/](../mockups/art-direction/)

---

## 1. Resumo Executivo — Observado vs. Proposto

### 1.1 O que foi efetivamente observado no jogo (CU-006B em `050429d`)
- **Motor e fundação sistêmica muito maduros:** A execução real de `test_residence.gd`, `test_crisis.gd`, `test_residence_hud.gd` (`1920×1080`) e `test_crisis_hud.gd` (`1152×720`) passou com **0 falhas**. O relógio global de missão (`MissionClock`), a linha externa de negociação (`Negotiation`), a percepção por pavimento (`Residence` + `TeamKnowledge`), o estado das 6 portas (`Open`/`Close`/`Inspect`) e a transferência de escada funcionam de forma limpa, determinística e sem vazar ocupantes ocultos.
- **Limitações concretas observadas na experiência atual (protótipo greybox):**
  1. **Arquitetura de "corredor de motel" em vez de residência real:** `residence.gd` reutiliza exatamente as mesmas `PARTITIONS` (`14 × 10 m`) nos dois pavimentos — um corredor sul largo dando acesso a 3 salas idênticas enfileiradas (`Garage/Dining/Lounge` embaixo; `West suite/Study/East suite` em cima). Não há área externa, garagem com portão externo, janelas nem distinção emocional entre suíte e quarto da criança; os 4 agentes já nascem **dentro** da casa (`SPAWNS`).
  2. **Câmera fixa sem rotação nem leitura entre andares:** projeção ortográfica fixa em `45°`, corte seco entre `Ground` e `Upper` sem silhueta/pista vertical de agentes no outro andar e paredes frontais artificialmente baixas (`0,28 m`) em vez de paredes reais (`2,9 m`) com ocultação dinâmica.
  3. **Empilhamento excessivo de painéis na HUD:** na cena `House`, a barra `ResidenceBar` soma-se ao Header superior e ao Timeline Dock inferior, enquanto o painel `Negotiate` (`358 × 412 px` flutuando em `(182, 73)`) cobre metade do mapa central e conflita visualmente com a barra da residência em `1152×720`.
  4. **Fluxo de interação com portas excessivamente indireto:** abrir e inspecionar `D1` exige vários cliques fragmentados entre mapa/barra superior/painel direito (`Selecionar agente → D1 → Approach → Open → Inspect`) em vez de interação contextual direta sobre a porta.
  5. **Ausência de Game Feel emocional e feedback sensorial:** sem áudio, animações de transição, variação luminosa dramática nem rastreador de objetivos diferenciando *Relato (Não confirmado)* × *Observado* × *Resolvido*.

### 1.2 Direção proposta (Propostas Futuras — não implementadas)
- **Level Design v2 (Fractured Trust):** Evoluir para terreno de `26 × 22 m` com residência contemporânea em **L** (`16 × 12 m`, pé-direito real `2,9 m`), perímetro externo completo (driveway, varanda, corredor lateral, pátio traseiro), staging externo dos agentes, 3 vetores de entrada, janelas com visão parcial e cômodos com identidade narrativa distinta (especialmente Garagem, Sala/Cozinha integrada, Escritório, Suíte Principal e Quarto da Criança).
- **Direção Artística definitiva:** **Hybrid Stylized Realism (Variação C)** dentro da diretriz de Realismo Estilizado aprovada pelo Game Director — proporções humanas realistas (`1,78 m`), geometria limpa intencionalmente simplificada, PBR seletivo e iluminação crepuscular equilibrada (quente interior × frio exterior) usando **os mesmos assets 3D nos modos RTS e FPS**.
- **Câmera e HUD:** Câmera ortográfica/perspectiva híbrida com rotação em passos de `45°` (ou órbita suave), shader de recorte dinâmico de teto/paredes a `2,4 m` no RTS e `3,0 m` completo no FPS, indicadores verticais fantasma de colegas em outro andar, interação direta contextual em portas, gaveta lateral não-bloqueante para negociação e timeline adaptativa proporcional.

---

## 2. Análise de Câmera e Visualização (Fase 3)

### 2.1 Diagnóstico observado em `050429d`
Atualmente `lab_camera.gd` usa câmera ortográfica fixa (`OFFSET = Vector3(20, 20, 20)`), zoom `0.72×` a `2.6×` e `residence_view.gd` reconstrói um pavimento por vez com paredes sul/leste fixas em `0,28 m`. Isso resolveu muito bem o protótipo da CU-006B, mas **quebra quando o jogador precisa rotacionar a casa para inspecionar batentes/coberturas**, quando o cenário ganhar paredes reais de `2,9 m` para o futuro FPS, ou quando agentes atuarem simultaneamente no térreo e no andar superior.

### 2.2 Comparativo de alternativas técnicas (Godot 4.8)

| Tema | Alternativa 1 | Alternativa 2 | Alternativa 3 (Recomendada) |
| --- | --- | --- | --- |
| **Projeção RTS** | Ortográfica pura (`0°` FOV) — atual | Perspectiva telescópica estreita (`22°–28°` FOV) | **Ortográfica no RTS padrão + transição suave para Perspectiva `65°–75°` no FPS (CU-009)**; avaliar opção de perspectiva `25°` na CU-007 por dar maior noção de profundidade em dois andares sem distorcer a grade. |
| **Rotação de câmera** | Fixa em `45°` — atual | Órbita livre `360°` por botão direito | **Rotação discreta em incrementos suaves de `45°` ou `90°` (`Q`/`E` livres ou `,`/`.` + clique do meio/Alt+arraste)**, mantendo alinhamento limpo com paredes ortogonais e evitando desorientação em trackpad. |
| **Ocultação de tetos e paredes** | Malhas pré-cortadas (`0,28 m`) — atual | Esconder paredes inteiras por distância | **Shader de recorte por altura (`cutaway_y`) + fade seletivo de paredes entre câmera e agentes visíveis** (`dithered transparency` ou `alpha_scissor` suave). Permite usar a **mesma parede de `2,9 m`** no RTS e no FPS! |
| **Visualização de 2 pavimentos** | Troca binária seca (`Ground` / `Upper`) — atual | Ambos os andares 100% visíveis empilhados (confuso) | **Andar ativo em foco + contorno sutil esmaecido (wireframe/silhueta `12%` opacidade) do andar inferior quando em `Upper` + badges verticais na escada/HUD indicando agentes e contatos conhecidos no outro andar.** |
| **Preservação de névoa/incerteza** | Cômodos fechados mostram apenas arquitetura/móveis fixos, sem NPCs — atual | Escurecer totalmente salas não exploradas (preto) | **Manter arquitetura pública visível em tom levemente dessaturado/frio ("planta conhecida") e aplicar "iluminação viva" + contatos apenas onde há linha de visão da equipe** — preserva leitura espacial sem revelar ocupantes. |

### 2.3 Transição futura RTS ↔ FPS (CU-009)
- Ao assumir controle direto de um operador (`control_state` → `MANUAL`):
  1. Desativar o plano de recorte `cutaway_y` (restaurando tetos, luminárias e paredes completas de `2,9 m` no mesmo instante).
  2. Interpolar a câmera ao longo de `0,35 s` do enquadramento isométrico para o pivô de olhos do operador (`y = 1,65 m`, FOV `70°`), ocultando apenas a cabeça/viseira local do próprio operador.
  3. Manter a percepção da equipe e o `MissionClock` rodando no mesmo relógio determinístico — ao retornar para RTS, reativar o `cutaway_y` do pavimento onde o operador estiver.

---

## 3. Análise de Game Feel e Experiência Emocional (Fase 6)

*Crisis Unit* tem uma premissa rara e poderosa: **a tensão não vem de tiroteio frenético, mas de incerteza, empatia, relógio correndo e responsabilidade por vidas humanas.** Para que o jogador *sinta* esse peso:

| Pilar de Game Feel | Estado observado (CU-006B) | Melhoria recomendada |
| --- | --- | --- |
| **Sensação de controle** | Resposta instantânea e limpa no Live Command; `Peek` contínuo por segurar `O` já é excelente taticamente. | Adicionar micro-confirmação visual no clique (anel tátil no chão + pulso sutil no agente) e feedback diferenciado entre ordem imediata (ciano crisp) e rascunho (tracejado suave). |
| **Fluidez e animações** | Corpos deslizam em blocos rígidos com giro suave (`smoothstep`) e inclinação de tronco no `Peek`. | Implementar ciclo de caminhada tática controlada (passos silenciosos vs avanço rápido), transição suave de agachar/levantar (`0,25 s`), mão apoiando no batente ao abrir/inspecionar porta e gesticulação contida durante `Talk`. |
| **Interação com portas** | Porta desaparece subitamente quando `Open` termina (`residence_view.gd:85`). | Animar abertura física da folha em dobradiça (`0° → 35°` fresta de inspeção → `95°` aberta), liberando luz e som gradualmente conforme o ângulo abre! |
| **Atmosfera sonora (P1 / CU-007+)** | Silencioso (provisório). | Camada sonora sutil e contida: chuva leve/vento noturno lá fora, zumbido baixo de geladeira/relógio dentro da casa, rangido discreto de madeira ao abrir portas, passos amortecidos, tom de linha telefônica/rádio da Mira (filtragem passa-banda realista) e silêncio tenso quando o interlocutor demora a responder. **Zero música de ação genérica** — usar cama tonal minimalista que sobe apenas com pressão narrativa. |
| **Tensão narrativa e consequências** | `Negotiation` já separa `Last impression`, `Unverified` e `Commitment`, mas em texto plano num modal grande. | Dar cadência humana à negociação: indicador sutil de "digitando / hesitando", pausas dramáticas antes de promessas críticas, registro claro no relatório pós-missão separando **o que foi prometido**, **o que foi observado** e **quem foi protegido**. |
| **Rejogabilidade** | Sementes já variam estresse/respostas de negociação, mas o layout da casa e as posições de teste são fixos. | Na CU-006D/E, variar por semente (dentro de regras narrativas plausíveis): qual quarto superior abriga a criança, estado emocional inicial do pai/esposa, porta trancada vs entreaberta e timing das ligações — mantendo a arquitetura coerente mas nunca permitindo "decorar a solução". |

---

## 4. Avaliação Quantitativa do Projeto Atual (CU-006B em `050429d`)

> Notas atribuídas ao **estado atual observado em `050429d`** (separando potencial futuro de entrega já visível).

| Dimensão | Nota (0–10) | Justificativa objetiva |
| --- | :---: | --- |
| **Level Design** | **5,0** | Valida bem portas, oclusão e 2 andares, mas a planta atual (3 salas idênticas por corredor, sem exterior, sem janelas, agentes nascendo dentro) ainda é um teste funcional e não uma residência crível. |
| **Jogabilidade** | **8,0** | O loop combinado de Live Command + Tactical Planning + Cover + Held Peek + Portas + Negociação paralela já demonstra profundidade tática genuína e diferenciada. |
| **Usabilidade** | **6,0** | Controles evoluíram muito desde CU-004R (Next Order, History, Link Picker), mas a CU-006B adicionou empilhamento excessivo de barras (`Header + ResidenceBar + Negotiation overlay`) e excesso de passos para abrir/inspecionar portas. |
| **Legibilidade espacial** | **6,5** | Em cada andar isolado a leitura é clara, mas falta rotação de câmera, transparência dinâmica de paredes, indicação visual de agentes no outro pavimento e distinção entre os cômodos do piso superior. |
| **Game Feel** | **4,5** | Ainda provisório (sem animações de locomoção/porta, sem áudio, sem transição luminosa ao abrir portas e sem impacto sensorial na negociação). |
| **Direção artística** | **5,5** | A transição para madeira/creme/teal em `residence_view.gd` foi um bom passo sobre o greybox frio, mas ainda está em caixas primitivas sem identidade consolidada de Realismo Estilizado. |
| **Acessibilidade** | **5,5** | Boa redundância texto+cor nos estados e rótulos `G`/`U`, porém sem escala de UI configurável, sem ícones de estado dedicados nos cartões, sem navegação `Tab` padrão em controles e sem validação com usuários daltônicos. |
| **Potencial de imersão** | **8,5** | A premissa madura de *Fractured Trust* combinada com incerteza real, negociação contínua e futura transição RTS→FPS tem altíssimo potencial imersivo. |
| **Viabilidade técnica** | **9,0** | Arquitetura limpa em GDScript tipado, 24 suítes determinísticas, zero dependências proprietárias, excelente desempenho base no MacBook Air M4. |
| **Potencial comercial** | **8,5** | Posicionamento original no cruzamento de *Door Kickers 2*, *Ready or Not* e *This Is the Police*, com o raro diferencial de preservação de vidas + negociação + planejamento sincronizado + futuro híbrido RTS/FPS. |

---

## 5. Backlog Consolidado de Tarefas Independentes (Primeira Missão vs. Polimento Futuro)

As recomendações aprovadas conceitualmente estão organizadas em **14 tarefas independentes**, cada uma com prioridade, etapa de implementação, dependências explícitas e critérios de aceite verificáveis — separando rigorosamente o que é necessário para entregar a **primeira missão jogável (*Fractured Trust*, CU-006C–E)** do que pertence à **passagem de arte/UX da vertical slice (CU-007)** e às **expansões futuras (CU-008–CU-011)**.

---

### Bloco A — Necessárias para a Primeira Missão (*Fractured Trust*, CU-006C → CU-006E)

| ID | Tarefa independente | Prioridade | Etapa | Dependências | Critérios de aceite verificáveis |
| --- | --- | :---: | :---: | --- | --- |
| **DES-01** | **Evolução funcional da planta *Fractured Trust* (perímetro externo + planta em L em greybox)** | **P0** | CU-006C / CU-006E | CU-006B (`050429d`) | 1) Terreno `26×22 m` com staging inicial de `A1–A4` **fora** da casa (driveway/varanda);<br>2) Garagem com acesso externo e interno, área social integrada e 3 cômodos superiores distintos (Escritório, Suíte Principal, Quarto da Criança);<br>3) Todas as 24+ suítes headless passam com determinismo preservado e zero vazamento de ocupantes ocultos. |
| **DES-02** | **Gaveta lateral não-bloqueante de Negociação (`Negotiation Drawer`)** | **P0** | CU-006D / CU-006E | CU-006A (`e2d068f`) | 1) Estado recolhido exibe mini-card compacto (status, última impressão e pulso de resposta pendente) sem cobrir o mapa nem a barra superior;<br>2) Estado expandido (`I`) ancora-se junto ao trilho esquerdo deixando o centro e o lado direito da residência visíveis em `1152×720`, `1920×1080` e `2560×1080`;<br>3) Zero sobreposição com `Contacts`, `Team` ou Timeline nos testes de viewport. |
| **DES-03** | **Interação contextual direta em Portas e Escada + remoção da segunda barra superior** | **P0** | CU-006D / CU-006E | CU-006B (`050429d`) | 1) Seletor `Ground / Upper` migrado para o Header único com badge de contagem de agentes/contatos no outro andar;<br>2) Clique em porta (`D0–D6`) ou escada abre popover local com ações compostas (`Approach & Open`, `Approach & Go Up/Down`) e ações atômicas (`Approach`, `Open`, `Close`, `Inspect`);<br>3) Atalhos de teclado preservados e zero regressão em `test_residence_hud.gd`. |
| **DES-04** | **Tracker de Objetivos da Missão (Relato × Observado × Resolvido)** | **P0** | CU-006D | CU-006A + CU-006C | 1) Pill compacto `Objectives` no Header expande lista com as 4 frentes de *Fractured Trust* (Filha, Esposa, Ferido na garagem, Desfecho da crise);<br>2) Distingue visualmente `Reported (Unverified)`, `Observed` e `Resolved` sem nunca vazar cômodo ou contagem privada antes da observação real;<br>3) Atualiza deterministicamente e limpa em `Reset`. |
| **DES-05** | **Rotação de câmera (`45°`/`90°`) e indicadores verticais multipavimento** | **P0** | CU-006E | CU-006B (`050429d`) | 1) Rotação suave por teclado/botões (`⟲` / `⟳`) e suporte amigável a trackpad sem desorientar pan `WASD` (alinhado ao ângulo atual da câmera);<br>2) Marcador discreto na escada e no seletor de andar indica agentes e contatos conhecidos no pavimento oposto;<br>3) Clique no mapa (`ground_at`/`wall_point`) mantém precisão `< 0,01 u` em todos os ângulos. |
| **DES-06** | **Variação controlada por semente na primeira missão (rejogabilidade narrativa)** | **P1** | CU-006E | DES-01 + CU-006D | 1) Semente determina de forma 100% reproduzível a alocação plausível dos ocupantes nos cômodos superiores e o estado inicial de portas selecionadas;<br>2) Replay em 4+ tamanhos de passo reproduz eventos, relatos e relatório final idênticos para cada semente testada. |

---

### Bloco B — Vertical Slice, Polimento Visual e Expansão Futura (CU-007 → CU-011)

| ID | Tarefa independente | Prioridade | Etapa | Dependências | Critérios de aceite verificáveis |
| --- | --- | :---: | :---: | --- | --- |
| **DES-07** | **Protótipo visual Hybrid Stylized Realism + benchmark inicial no M4** | **P1** | CU-007 | DES-01 + Art Bible v0.1 | 1) Primeiro cômodo-piloto (Garagem + Hall + Escada) em GLB/PBR com pé-direito `2,9 m`, trim sheet, 1 operador e 1 civil em escala `1,78 m`;<br>2) Aprovação visual do Game Director em RTS e close-up FPS;<br>3) **Benchmark medido** no MacBook Air M4 16 GB registrando tris, draw calls, VRAM e FPS reais contra as metas preliminares (`< 250k tris`, `< 180 draw calls`, `60 fps`). |
| **DES-08** | **Shader de recorte dinâmico (`cutaway_y`) + transparência seletiva + portas articuladas** | **P1** | CU-007 | DES-05 + DES-07 | 1) Paredes e tetos de `2,9 m` recortam dinamicamente no RTS (`Ground` / `Upper`) e aparecem íntegros quando o recorte é desativado;<br>2) Paredes entre câmera e agente selecionado aplicam fade sutil sem revelar NPCs ocultos;<br>3) Folhas de porta rotacionam fisicamente na dobradiça (`0° → 35° → 95°`) sincronizadas ao tempo da ordem. |
| **DES-09** | **Kit modular completo de *Fractured Trust* (arquitetura, mobiliário, janelas e iluminação crepuscular)** | **P1** | CU-007 | DES-07 + DES-08 | 1) Todos os cômodos do térreo, pavimento superior e perímetro externo substituem primitivas por módulos GLB com LOD0/LOD1/LOD2 e `LightmapGI` crepuscular;<br>2) Janelas oferecem leitura de luz e visão externa controlada conforme regra de oclusão;<br>3) Asset Manifest atualizado com procedência e licença de 100% dos arquivos. |
| **DES-10** | **Timeline proporcional adaptativa + Subgrupos `F1–F4` visíveis + Pré-visualização de cascata** | **P1** | CU-007 | DES-02 + DES-03 | 1) Timeline com régua temporal, playhead vertical, setas de dependência sob hover/inspeção, trilhos `Sync` e colapso limpo em `RUNNING` (`≥ 80%` viewport livre);<br>2) Pills `F1–F4` visíveis no painel `TEAM` e contador `Cancel (N)` com realce de cascata sob hover;<br>3) Passa em todos os testes de layout (`1152×720`, `1920×1080`, `2560×1080`). |
| **DES-11** | **Animações essenciais + camada de áudio contido + 3 playtests humanos** | **P1** | CU-007 | DES-07 + DES-09 | 1) Rig único com ciclo de caminhada (`4,0 u/s`), giro, agachar, `Peek`, abrir/inspecionar porta, `Talk` e assistência médica abstrata;<br>2) Áudio ambiental sutil (exterior/interior), foley de portas/passos e filtro de rádio na negociação (fontes originais/licenciadas em Git LFS);<br>3) Relatório de 3 playtests humanos (mouse e trackpad) com ajustes documentados. |
| **DES-12** | **Acessibilidade e escala configurável de HUD (`85%–125%`) + validação Windows/Ultrawide** | **P2** | CU-007 / CU-008 | DES-10 | 1) Escala de UI funcional (`0.85×` a `1.25×`) sem cortes ou sobreposições nas 3 resoluções;<br>2) Paleta de agentes e ícones de estado validados para protanopia/deuteranopia + largura máxima ergonômica em `2560×1080`;<br>3) Build validada em macOS e Windows. |
| **DES-13** | **Transferência híbrida RTS ↔ FPS usando a mesma geometria (`CU-009`)** | **P2** | CU-009 | DES-08 + DES-11 | 1) Transição suave RTS → FPS (`1,65 m`, FOV `70°`, `cutaway_y` desativado) para 1 operador via `ControlState.MANUAL` enquanto os demais seguem autônomos no mesmo relógio;<br>2) HUD diegética minimalista conforme [fps-perspective-mockup.png](../mockups/cu-006b/fps-perspective-mockup.png);<br>3) Retorno reconcilia posição, cobertura e fila sem quebrar determinismo. |
| **DES-14** | **Equipamentos fictícios de reconhecimento e variações climáticas (Dia/Noite)** | **P3** | CU-010 / CU-011 | DES-09 + DES-11 | 1) Modelos modulares fictícios (câmera sob porta, microdrone) seguindo a Art Bible v0.1, respeitando a fronteira privada de `TeamKnowledge`;<br>2) Suporte a presets de iluminação Diurno Nublado e Crepúsculo/Noite sobre o mesmo kit modular. |

---

## 6. Estado das Aprovações e Próximos Passos

- **Aprovado conceitualmente pelo Game Director (2026-12-30):**
  - Direção artística preferencial **C — Hybrid Stylized Realism** ([ART_BIBLE.md](../design/ART_BIBLE.md)).
  - Evolução da residência *Fractured Trust* ([FRACTURED_TRUST_LEVEL_DESIGN.md](../design/FRACTURED_TRUST_LEVEL_DESIGN.md)).
  - Evolução de câmera, HUD contextual, negociação não bloqueante e visualização multipavimento ([HUD_EVOLUTION_PROPOSAL.md](../design/HUD_EVOLUTION_PROPOSAL.md)).
  - Pipeline modular de assets com metas preliminares sujeitas a benchmarks ([ASSET_PRODUCTION_PIPELINE.md](../design/ASSET_PRODUCTION_PIPELINE.md)).
- **Pontos ainda sujeitos à aprovação futura:** detalhes visuais finos dos mockups e validação prática nos primeiros protótipos jogáveis (`DES-01` a `DES-05` na CU-006C–E e `DES-07` na CU-007).
- **Publicação:** consolidado na branch independente `design/cu-006b-stylized-realism` (baseada em `feature/cu-006b-residence` em `050429d26368dcaf9ebf4b48d3eae22025f89f14`) via Pull Request para revisão, sem alterações em código de produção ou em `main`.
