# CU-006A / CU-006B / PR #15 — Revisão Técnica Independente Consolidada

| Campo | Valor |
| --- | --- |
| **PR #13 — CU-006A** | `feature/cu-006a-crisis-simulation` · commit `e2d068f90d134762fac6b7c9f6daa645f2714a33` (`e2d068f`) |
| **PR #14 — CU-006B** | `feature/cu-006b-residence` · commit `050429d26368dcaf9ebf4b48d3eae22025f89f14` (`050429d`) |
| **PR #15 — Design & Art Bible** | `design/cu-006b-stylized-realism` · commit `77ea13959454026655267d409f4d6c7f5cca4071` (`77ea139`) |
| **Base de desenvolvimento** | `develop/holiday-foundation` · commit `4faec8563a206222a208c7bff3530a9998de5880` (`4faec85`) |
| **Ancestralidade verificada** | Linear estrita: `4faec85` → `e2d068f` (PR #13) → `050429d` (PR #14) → `77ea139` (PR #15) |
| **Worktree de revisão** | `/Users/ednerpizarro/CrisisUnit-CU006B-Review` · branch independente `review/cu-006b-technical-review` |
| **Ambiente de validação** | macOS `26.6.2` (Apple M4, `arm64`), Godot `4.8.stable.official.6b1d9928d` (Standard), GL Compatibility / Metal |
| **Código de produção alterado** | **Nenhum** (revisão e testes executados em `git archive` limpo; zero merges ou alterações em `main`) |
| **Nota de arquitetura** | **8,2 / 10** |
| **Parecer final** | **CONDITIONAL GO** |

---

## 1. Resumo Executivo

A pilha **CU-006A (PR #13) + CU-006B (PR #14)** amplia o núcleo tático de *Crisis Unit: Tactical Command* com relógio global de missão (`MissionClock`), linha externa de negociação (`Negotiation`), caminhada autônoma de NPC (`LabCrisis`), residência de dois pavimentos (`Residence`), seis portas interativas (`Open`/`Close`/`Inspect`) e transferência entre andares (`Stairs`) — mantendo intactos o determinismo do scheduler, o modo híbrido `Live Command` / `Tactical Planning` e a fronteira estrita entre estado privado dos NPCs e conhecimento público da equipe.

Todas as **24 suítes headless existentes** passaram em um `git archive` limpo de `050429d`, assim como os testes gráficos reais de `test_residence_hud.gd` (`1152×720` e `1920×1080`) e `test_crisis_hud.gd` (`1152×720`), e nossa auditoria independente confirmou **0 falhas de contrato** em privacidade multipavimento, continuidade de negociação sob pausa/movimento e replay determinístico de 2 andares em 5 tamanhos de passo (`0.016`, `0.03`, `0.25`, `0.5`, `2.0 s`).

Contudo, a auditoria independente reproduziu **4 defeitos concretos** (`R-01` a `R-04`), sendo **3 correções enxutas obrigatórias na CU-006BR antes do merge final da CU-006B** (ou logo após integrar o PR #13):
1. **`R-01` (HIGH — HUD overlap comprovado):** na cena `House`, abrir o painel `Negotiate` (`I`) **sobrepõe diretamente a `ResidenceBar`** em `1152×720` (`268,5 × 29,0 px` de interseção) e em `1920×1080` (`204,5 × 29,0 px`), cobrindo os botões `Ground`, `Upper` e `D1 · Garage`.
2. **`R-02` (MEDIUM — Bug de domínio comprovado):** `_tick_crisis()` em `lab_session.gd:143` fixa `house.boards[1]` em vez de `house.boards[walker.level]` — quando um NPC móvel opera no térreo (`level 0`, indispensável na CU-006C), ele colide contra móveis fantasmas do piso superior e trava em piso aberto.
3. **`R-03` (MEDIUM — Inconsistência de domínio comprovada):** `session.face()` não valida `_split(actors)` (ao contrário de `_plan_moves` e `preview_cover`), aceitando girar agentes em andares diferentes para o mesmo ponto X/Z via API de domínio.

Quanto ao **PR #15 (`77ea139` — Design e Art Bible)**, trata-se de um PR **100% documental** (16 arquivos novos sob `docs/`, zero alterações em `game/`), sem conflitos com PR #13 ou PR #14. As propostas **DES-01 a DES-06** são **arquiteturalmente compatíveis** com o motor atual, exigindo apenas desacoplamentos graduais e bem delimitados (detalhados na Seção 5).

---

## 2. Testes Efetivamente Executados

### 2.1 Suítes existentes (Headless, `git archive 050429d`)
- Executado `sh game/tests/run_headless.sh`:
  - Import completo do editor (`--editor --import --quit`): **PASS**.
  - **24/24 suítes** (`Command plan`, `Command graph`, `Lab session`, `Command lab`, `Planning HUD`, `HUD feedback`, `Replanning`, `CU-003 audit` [400 seeds × 4 passos, 0 violações], `Reentrant clear`, `Independent scheduler`, `Paused links`, `Live commands`, `Live HUD`, `Contacts`, `Contact HUD`, `Facing`, `Facing HUD`, `Cover`, `Cover HUD`, `Cover reliability` [70 replays], `Crisis` [16 seeds × 6 passos = 96 replays], `Crisis HUD`, `Residence`, `Residence HUD`): **0 falhas, 0 erros**.
  - Smoke de 10 frames em ambas as cenas (`command_lab.tscn` e `residence.tscn`): **PASS**.

### 2.2 Validação gráfica real (macOS M4, Metal / GL Compatibility)
- `test_residence_hud.gd` (`1152×720` e `1920×1080`): **0 falhas**, 8 frames renderizados (`36-residence` a `39-study`).
- `test_crisis_hud.gd` (`1152×720`): **0 falhas**, 4 frames renderizados (`32-crisis-paused` a `35-crisis-memory`).

### 2.3 Auditoria independente de casos extremos (`audit_cu006b_independent.gd`)
Executada em headless contra o `git archive` limpo de `050429d`:
- **0 falhas de contrato** em: coexistência de dois agentes no mesmo X/Z em andares diferentes; bloqueio de `Close D1` quando um agente parou dentro do vão `(-4.5, 0.0)`; privacidade com 0 contatos atrás de portas fechadas nos dois andares (inclusive com o walker movendo-se atrás de `D5` fechada); identificação isolada por pavimento via `Inspect`; continuidade da negociação durante movimentação, escada e pausa/retomada; e replay determinístico completo de 2 andares (`Doors + Inspect + Stairs + Walker + Negotiation`) em 5 tamanhos de passo (`0.016`, `0.03`, `0.25`, `0.5`, `2.0 s`).
- **4 achados reproduzidos de forma determinística:** `B-01` (`R-03`), `B-02` (`R-04`), `B-04` (`R-01`) e `B-05` (`R-02`).
- **Micro-benchmark medido:** `20× Residence._board()` (reconstrução completa do `AStarGrid2D` + oclusores em transição de porta) = **`5,80 ms` total (`0,290 ms/transição`)** no M4.

---

## 3. Auditoria Técnica Consolidada (CU-006A + CU-006B)

### 3.1 Arquitetura de mapas multipavimento
- `world/residence.gd` centraliza os dois `LabMap` (`boards[0]` térreo, `boards[1]` superior), os 6 estados `_open[0..5]`, `levels[0..3]` dos agentes e `inspecting: Dictionary[int, Order]`, sem qualquer referência a cena, câmera ou HUD.
- Dois agentes em andares distintos podem ocupar o mesmo `(x, z)` sem colisão (comprovado em `audit_01`: `A4(U)` em `(-4, 2)` diretamente acima de `A1(G)` em `(-4, 2)`).
- **Limitação estrutural atual:** `Residence` pressupõe exatamente 2 andares (`LEVELS = ["Ground", "Upper"]`, `1 - level`, 3 portas por andar indexadas por `level * 3 + index`, único `LANDING = Vector2(5, 2)`). Para a planta em L da *Fractured Trust* (`DES-01`, 7+ portas, acessos externos e geometrias distintas por andar), `Residence` precisará migrar de fórmulas fixas (`CENTERS`, `id % 3`, `y < 0`) para descritores de abertura orientados a dados (`DoorSpec { id, level, rect, approach_a, approach_b, ... }`).

### 3.2 Navegação entre andares (`STAIRS`)
- `STAIRS` ocupa uma fila por `1,5 s`, deve ser a última ordem da fila do agente (`key != draft.queues[actor].back()`), permite no máximo uma transferência pendente por vez (`transfer >= 0`), e reserva o patamar de chegada contra agentes estacionados **e** contra segmentos de rotas que apenas cruzem `LANDING` no andar oposto (`Geometry2D.get_closest_point_to_segment`).
- Pausa congela a transferência; cancelamento libera a reserva; conclusão troca `levels[actor]`, limpa `cover`/`_corners` e, se o agente estiver selecionado sozinho, acompanha automaticamente a vista (`_on_order_changed`).
- **Trade-off consciente (ADR 0010):** não existe pathfinding contínuo multipavimento nem transferência em grupo — o jogador planeja o trajeto pós-escada após a chegada. Adequado para a CU-006B, mas vale considerar ação composta `Approach & Go Up/Down` (`DES-03`) na CU-006D/E.

### 3.3 Estados e interações das portas e atualização dinâmica de rotas
- `Open` (`0,8 s`), `Close` (`0,8 s`) e `Inspect` (`1,2 s`) são ordens de primeira classe no `CommandPlan`, herdando atraso, gate, sincronização, pausa e cancelamento.
- Fechar uma porta exige vão livre de agentes (`_positions`) e de segmentos de `routes` no mesmo andar (`_blocked`). Nossa auditoria confirmou que um agente cancelado exatamente sobre `(-4.5, 0.0)` bloqueia `Close D1`.
- Em conclusão simultânea de `Close` e `Inspect` no mesmo instante, `_commit_world` dá prioridade ao fechamento (`inspection.result = "Door closed"`), impedindo identificação indevida.
- **Achado menor (`R-04` / `B-02`):** quando `A2` conclui `Close D1` (`0,8 s`) enquanto `A1` ainda está no meio de um `Inspect D1` ativo (`1,2 s`), `house.inspecting` é limpo imediatamente em `t = 0,800 s` (sem vazamento visual), mas a ordem `Inspect` de `A1` só falha no próximo tick de `60 Hz` (`t = 0,8167 s`), deixando um intervalo de `16,7 ms` em estado `ACTIVE` pós-fechamento.
- **Custo de atualização dinâmica:** reconstruir `_board(level)` custa apenas `0,29 ms` na planta `14 × 10 m`. Em uma planta `26 × 22 m` (`DES-01`, ~`4×` mais células), custará ~`1,2 ms` por transição de porta — ainda aceitável, porém atualizar apenas as células da porta no `AStarGrid2D` e no `_occluders` será trivial e evitará realocar toda a grade na CU-007.

### 3.4 Colisões, bloqueios e seleção em diferentes pavimentos
- Na HUD (`command_lab.gd`), `_select(actor, false)` troca automaticamente o pavimento exibido para o do agente; `Shift+clique` ou `Cmd+A` permite seleção mista, e `_on_view()` bloqueia `Move`, `Cover`, `Face` e ações da `ResidenceBar` com feedback claro (`"Select agents on the displayed floor."`).
- `overlay.pick()`, `enclosed()`, `pick_contact()` e `pick_feature()` filtram rigorosamente por `overlay.level`, impedindo clicar em agentes ou contatos do outro pavimento.
- **Falha de simetria na API de domínio (`R-03` / `B-01`):** `session.face(actors, point, live)` não chama `_split(actors)`, aceitando girar agentes de andares distintos para a mesma coordenada X/Z se invocado fora da trava da HUD.

### 3.5 Visibilidade, oclusão, memória de contatos e privacidade
- `TeamKnowledge.sample()` filtra `house.levels[actor] != npc.level` e consulta `house.boards[npc.level].sight(...)`, gravando `level` no `Report` público.
- `Inspect` desloca temporariamente `eyes[actor]` e `facing[actor]` via `house.inspect_view()` sem mover `_positions[actor]`, identificando contatos frontais na conclusão e retornando para a posição protegida em seguida (congelando fantasmas se ninguém mais enxergar).
- Confirmado empiricamente: `0` contatos publicados atrás de portas fechadas nos dois andares, mesmo com o walker autônomo caminhando no piso superior; `Inspect D1` revela exclusivamente o ocupante do térreo.

### 3.6 Integração Live Command, Tactical Planning, Pausa e Continuidade da Negociação
- **CU-006A (`MissionClock` + `Negotiation`):** arquitetura muito bem resolvida. `CommandPlan.advance()` continua sendo o único consumidor de `delta`, intercalando ticks inteiros de `10 Hz` da missão entre as fronteiras de `60 Hz` das ordens e encaminhando o saldo final do quadro após o encerramento de uma rodada.
- `GO` sem ordens ativa `MissionClock` sem fabricar rodada falsa; `Tab` para Planning congela ambos os relógios; `Resume` retoma no mesmo instante; a negociação (`Negotiation`) corre sem adquirir fila nem alterar `control_state`, sobrevivendo a movimentações, portas e transferências de escada em paralelo (comprovado em `audit_04`).
- **Defeito crítico de HUD (`R-01` / `B-04`):** em `residence.tscn`, `NegotiationPanel` fixo em `(182, 73)` (`358 × 412 px`) colide diretamente com `ResidenceBar` (`offset_top = 64`) em `1152×720` e `1920×1080`, bloqueando os controles de pavimento e portas enquanto o jogador negocia — quebrando justamente a promessa de negociação paralela à movimentação na residência.
- **Defeito de crise multipavimento (`R-02` / `B-05`):** `_tick_crisis()` em `lab_session.gd:143` consulta `house.boards[1]` fixo em vez de `house.boards[_walker.level]`, travando qualquer NPC móvel que opere no térreo contra obstáculos do piso superior.

### 3.7 Determinismo, Desempenho e Escalabilidade
- **Determinismo:** excelente. Tanto o fuzz de 400 seeds quanto os 96 replays da crise e nosso replay independente de 2 andares (`audit_06`) produziram resultados idênticos em todos os passos testados.
- **Desempenho:** excelente resolução do antigo `T-06` na CU-006A (`_talk_orders` reduziu `talk_conflict` de `59,4 µs` para `3,5 µs` com 400 ordens; `control_state` caiu de `38,9 µs` para `0,6 µs`).
- **Risco de manutenibilidade (`R-06`):** `lab_session.gd` chegou a **929 linhas** e `command_lab.gd` a **879 linhas**, acumulando rotas, cobertura, orientação, percepção, comunicação, crise e residência. Extrair submódulos (`cover_state.gd`, `residence_controller.gd`) antes da CU-006C/D reduzirá drasticamente o risco de regressões cruzadas.

### 3.8 Preparação para CU-006C (Resgate e Assistência Médica) e Futuro Híbrido RTS/FPS (CU-009)
- **Prontidão para CU-006C:**
  - `NpcState` já possui estados limpos (`UNAWARE`, `CONCERNED`, `COMMUNICATING`, `COMPLIANT`, `RESOLVED`, `MOVING`, `LISTENING`, `RESTING`) e guardas de transição (`T-08` resolvido na CU-006A).
  - Para assistência médica e resgate/evacuação na CU-006C, será necessário: (1) corrigir `R-02` (`boards[npc.level]`) e generalizar `LabCrisis` de um único `_walker` para uma lista de NPCs com rotas/objetivos individuais; (2) adicionar ação de domínio de assistência/estabilização (semelhante a `Talk`, com reserva exclusiva de contato, revalidação de proximidade/pavimento e interrupção segura); (3) definir se NPCs em evacuação atravessam portas abertas e se bloqueiam `Close` (sem vazar NPCs ocultos).
- **Viabilidade do futuro híbrido RTS/FPS (CU-009):**
  - A separação `CommandPlan.control_state(actor)` + `MissionClock` + `LabSession` sem dependência de câmera é uma **base muito sólida** para o modo híbrido.
  - Pontos arquiteturais que precisarão evoluir na CU-007/CU-009: (1) `residence_view.gd` hoje reconstrói apenas 1 pavimento por vez com paredes baixas (`0,28 m` / `0,85 m`) — para FPS com a mesma geometria (`DES-08`), os dois andares deverão coexistir na árvore 3D com `y = 0` e `y = 3,1 m` usando recorte por shader (`cutaway_y`) em vez de `set_map()` destrutivo; (2) `LabSession` precisará de posse `ControlState.MANUAL` atualizando `_positions`/`_headings`/`levels` nos mesmos ticks determinísticos; (3) `LabCamera` precisará suportar rotação (`DES-05`) sem acoplar `WASD` ao ângulo fixo `-PI / 4`.

---

## 4. Compatibilidade Arquitetural das Propostas do PR #15 (`DES-01` a `DES-06`)

Avaliação técnica da compatibilidade das 6 propostas prioritárias do PR #15 (`77ea139`) com o motor atual (sem implementar nenhuma delas):

| Proposta | Compatibilidade | Impacto arquitetural no código atual (`050429d`) | Riscos / Pré-requisitos técnicos |
| --- | :---: | --- | --- |
| **DES-01** — Planta *Fractured Trust* `26×22 m` em L + staging externo | **Compatível (requer refatoração localizada em `Residence`)** | `LabMap.FLOOR` hoje é constante `Rect2(-7, -5, 14, 10)` usada em `lab_map.gd`, `lab_camera.gd`, `command_lab.gd` (`_target_key`) e `lab_session.gd` (`_valid_face`). `Residence` assume 3 portas simétricas por andar em `z = 0`. | Transformar `FLOOR` em propriedade de instância `map.bounds` e migrar `Residence` para descritores de portas (`DoorSpec`) + `spawns` por cenário. Custo de `AStarGrid2D` em `26×22` sobe de `52×40` para `52×44`... corrigindo: de `28×20` (`560` células) para `52×44` (`2.288` células, ~`4×`), ainda leve (~`1,2 ms`/rebuild). |
| **DES-02** — Gaveta lateral não-bloqueante de Negociação | **100% Compatível (resolve `R-01`!)** | Restrito à camada `presentation/` (`negotiation_panel.gd`, `lab_hud.gd`). Zero impacto no domínio `Negotiation` ou `MissionClock`. | Apenas recalibrar testes de viewport (`test_crisis_hud.gd`) para a nova âncora lateral e validar não-sobreposição com `Contacts` e `Team` em `1152×720`. |
| **DES-03** — Interação contextual em Portas/Escada + remoção da `ResidenceBar` | **Compatível** | Restrito a `presentation/` e `command_lab.gd`. Ações compostas (`Approach & Open`) traduzem-se em duas chamadas já existentes (`Move` + `Open`) no mesmo lote `apply_edits` (Planning) ou sequência encadeada. | Em **Live Command**, `dispatch_live` hoje aceita apenas 1 inserção simples por agente (`command_plan.gd:173`). Para `Approach & Open` em Live, ou encadeia via fila de planejamento imediata ou executa em 2 etapas; decidir contrato antes de implementar. |
| **DES-04** — Tracker de Objetivos (`Reported × Observed × Resolved`) | **100% Compatível** | Novo módulo de domínio puro (`crisis/mission_objectives.gd`) lendo exclusivamente `TeamKnowledge.Report` + eventos públicos de `Negotiation` + ações de CU-006C. Zero acoplamento a `NpcState` privado. | Garantir por teste automatizado que nenhum objetivo revele contagem oculta ou quarto antes de observação real (mesma disciplina da ADR 0006). |
| **DES-05** — Rotação de câmera (`45°`/`90°`) + indicadores verticais | **Compatível** | `lab_camera.gd` troca `OFFSET = Vector3(20, 20, 20)` fixo por yaw configurável e substitui `rotated(-PI / 4.0)` no pan pelo eixo projetado da `basis` atual da câmera. `lab_overlay.gd` já projeta tudo via `unproject_position`. | Atenção ao `_target_key` (setas no `Retarget`) e aos testes de clique em tela (`test_command_lab`, `test_cover_hud`) que assumem ângulo inicial de `45°` — manter `45°` como yaw padrão de `home()`. |
| **DES-06** — Variação controlada por semente na primeira missão | **100% Compatível** | Estende o padrão já existente de `NpcState.scenario(seed_value)` com RNG local na criação, sem consumo por quadro. | Exige `DoorSpec` configurável por semente (porta fechada vs entreaberta) e manter determinismo validado em múltiplos passos de simulação. |

> **Art Bible v0.1 (`Hybrid Stylized Realism`):** plenamente compatível com Godot 4.8 e MacBook Air M4; as metas de triângulos/draw calls/60 FPS estão corretamente marcadas como preliminares sujeitas a benchmark na CU-007. A transição de `residence_view.gd` para malhas `2,9 m` com shader `cutaway_y` (`DES-08`) não bloqueia em nada a CU-006C–E.

---

## 5. Classificação dos Achados por Severidade

### Obrigatórios antes do merge da CU-006B (Escopo mínimo da CU-006BR)

| Código | Severidade | Evidência / Local | Descrição e correção recomendada |
| --- | :---: | --- | --- |
| **R-01** | **HIGH** | Reproduzido (`B-04`) · `negotiation_panel.gd:26`, `residence_bar.gd:17` | Em `residence.tscn`, `NegotiationPanel` em `(182, 73)` sobrepõe `ResidenceBar` em `1152×720` (`268,5 × 29 px`) e `1920×1080` (`204,5 × 29 px`), ocultando `Ground`, `Upper` e `D1`. **Correção mínima CU-006BR:** reposicionar `NegotiationPanel` abaixo da `ResidenceBar` quando `residential == true` (ou ancorá-lo sem interseção) e adicionar assert de não-sobreposição em `test_residence_hud.gd` nas 3 resoluções (evolução completa para gaveta lateral fica em `DES-02`). |
| **R-02** | **MEDIUM** | Reproduzido (`B-05`) · `lab_session.gd:143` | `_tick_crisis()` passa `house.boards[1]` fixo para `crisis.step()`, ignorando `_walker.level`. Um NPC andando no térreo (`level 0`) colide contra móveis do piso superior (`(-4.5, -2.7)` antes da cama da West Suite). **Correção:** usar `house.boards[crisis.level()]` (ou passar `house.boards[_walker.level]` via `LabCrisis`) e adicionar teste de regressão em `test_residence.gd`. |
| **R-03** | **MEDIUM** | Reproduzido (`B-01`) · `lab_session.gd:389-400` | `session.face(actors, point, live)` não verifica `_split(actors)`, aceitando seleção dividida entre térreo e superior via domínio (ao contrário de `Move` e `Cover`). **Correção:** adicionar `if _split(actors): return "Select agents on one floor."` em `face()` + teste unitário em `test_residence.gd`. |

### Melhorias pós-merge / CU-006C–E / CU-007 (Não bloqueiam o merge)

| Código | Severidade | Evidência / Local | Descrição e recomendação |
| --- | :---: | --- | --- |
| **R-04** | **LOW** | Reproduzido (`B-02`) · `lab_session.gd:855-905`, `command_plan.gd:445` | Quando `Close` termina no meio de um `Inspect` ativo em outro agente (`0,8 s` vs `1,2 s`), `house.inspecting` é limpo na hora, mas a ordem `Inspect` só falha `1/60 s` depois (`0,8167 s`). Opcionalmente marcar `_dirty = true` ou abortar inspeções invalidadas no mesmo instante do fechamento. |
| **R-05** | **LOW** | Análise estática · `residence.gd:16-38`, `lab_map.gd:3` | `LabMap.FLOOR` constante e portas indexadas por `level * 3 + index` acoplam `Residence` ao layout simétrico `14 × 10 m`. Migrar para `map.bounds` e `DoorSpec` orientados a dados ao iniciar `DES-01` / CU-006C. |
| **R-06** | **LOW** | Análise estática · `lab_session.gd` (929 linhas), `command_lab.gd` (879 linhas) | Crescimento acelerado dos dois arquivos centrais eleva risco de regressão cruzada. Extrair submódulos (`cover_state.gd` / `residence_controller.gd`) de forma incremental antes da CU-006D. |
| **R-07** | **LOW** | Análise estática · `residence.gd:95,123` | Não é possível planejar `Approach → Open → Inspect` (ou `Open → Move`) num único plano antes do `GO`, nem transferir grupos pela escada (limitações documentadas na ADR 0010). Avaliar suporte composto em `DES-03` / CU-007. |
| **R-08** | **LOW** | Análise estática · `residence.gd:173` | `_board()` reconstrói o `AStarGrid2D` inteiro a cada transição de porta (`0,29 ms` hoje). Para a planta `26×22 m` (`DES-01`), preferir atualização incremental das células da porta quando escalar. |

---

## 6. Avaliação Quantitativa da Arquitetura (0 a 10)

| Critério | Nota | Justificativa |
| --- | :---: | --- |
| **Separação Domínio × Apresentação × Privacidade** | **9,0** | Zero vazamento de NPCs privados através de pisos, portas, prévias ou negociação; `MissionClock`, `Negotiation` e `Residence` puros em `RefCounted`. |
| **Determinismo e Confiabilidade** | **9,0** | 24 suítes + 400 seeds + 96 replays da crise + replay independente multipavimento em 5 passos sem nenhuma divergência. |
| **Arquitetura Multipavimento e Portas** | **7,5** | Excelente isolamento por andar e reservas de vão/patamar; penalizada por `R-02` (`boards[1]` fixo), `R-03` (`face` sem `_split`) e layout hardcoded `14×10` / 3 portas por andar. |
| **Integração Live / Planning / Negociação** | **8,0** | Excelente sincronia entre `MissionClock` e `CommandPlan`; penalizada pelo overlap visual `NegotiationPanel × ResidenceBar` (`R-01`). |
| **Escalabilidade e Manutenibilidade** | **7,5** | `T-06` muito bem resolvido na CU-006A; `lab_session.gd` (929 L) e `command_lab.gd` (879 L) pedem modularização incremental. |
| **Prontidão para CU-006C, DES-01..06 e RTS/FPS** | **8,0** | Fronteiras (`ControlState`, `TeamKnowledge`, `MissionClock`) prontas; pede apenas `DoorSpec` + `map.bounds` para `DES-01` e `boards[level]` para NPCs móveis na CU-006C. |
| **Nota Geral de Arquitetura** | **8,2 / 10** | Base técnica madura, previsível e pronta para sustentar a vertical slice após os ajustes cirúrgicos da CU-006BR. |

---

## 7. Ordem Segura de Integração dos PRs e Escopo Mínimo da CU-006BR

Como os três PRs formam uma cadeia linear limpa (`4faec85 → e2d068f → 050429d → 77ea139`) e o PR #15 contém apenas documentação/mockups sem tocar em `game/`, a sequência mais segura e livre de conflitos é:

1. **Passo 1 — Integrar PR #13 (CU-006A, `e2d068f`) em `develop/holiday-foundation`:**
   - **Parecer para PR #13 isolado: GO.** Nenhum defeito bloqueante encontrado no escopo da CU-006A; `T-06` e `T-08` foram resolvidos com métricas reais e 22/22 suítes limpas.
2. **Passo 2 — Aplicar o escopo mínimo da CU-006BR sobre `feature/cu-006b-residence` (PR #14) antes de integrar em `develop/holiday-foundation`:**
   - Corrigir **`R-01`** (eliminar sobreposição `NegotiationPanel × ResidenceBar` em `1152×720` e `1920×1080` + assert de layout em `test_residence_hud.gd`).
   - Corrigir **`R-02`** (`_tick_crisis` usando `house.boards[walker.level]` + teste de walker no térreo em `test_residence.gd`).
   - Corrigir **`R-03`** (`session.face()` validando `_split(actors)` + teste unitário em `test_residence.gd`).
   - Reexecutar `run_headless.sh` (24 suítes) e `run_hud_review.sh` (27 execuções gráficas) e revalidar base do PR #14 contra `develop/holiday-foundation`.
3. **Passo 3 — Integrar PR #14 (CU-006B + CU-006BR) em `develop/holiday-foundation`.**
4. **Passo 4 — Integrar PR #15 (Design & Art Bible, `77ea139`) em `develop/holiday-foundation`:**
   - Como toca apenas 16 arquivos novos em `docs/design/`, `docs/mockups/` e `docs/reviews/`, integra sem conflitos de código (apenas atualizar base para `develop/holiday-foundation` após o Passo 3).
5. **Passo 5 — Iniciar CU-006C** (resgate e assistência médica + refatoração de `map.bounds` / `DoorSpec` se `DES-01` entrar junto) já sobre a base consolidada e com zero dívida crítica de HUD ou multipavimento.

---

## 8. Parecer Final

### **CONDITIONAL GO**

- **PR #13 (CU-006A):** **GO** para integração imediata em `develop/holiday-foundation`.
- **PR #14 (CU-006B):** **CONDITIONAL GO** — liberar merge após o pacote cirúrgico **CU-006BR** (`R-01`, `R-02` e `R-03`, estimativa < 0,5 dia).
- **PR #15 (Design & Art Bible):** **GO** como documentação de referência após o merge de #13 e #14, com compatibilidade arquitetural validada para `DES-01` a `DES-06`.
