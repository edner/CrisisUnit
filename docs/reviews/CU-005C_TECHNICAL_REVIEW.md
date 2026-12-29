# CU-005 / CU-005R / CU-005C — Revisão Técnica Independente (PR #12)

| Campo | Valor |
| --- | --- |
| **Alvo revisado** | `feature/cu-005c-context-cover` (PR #12), abrangendo CU-005 (`5ac5d24`), CU-005R (`d284bbb`) e CU-005C (`3d7149015b04d3217d52efed10726c609842ad3b`) |
| **Método de isolamento** | `git archive 3d7149015b04d3217d52efed10726c609842ad3b` extraído em diretório temporário fora dos worktrees ativos |
| **Data** | 2026-12-29 |
| **Ambiente** | macOS `26.6.2` (Apple M4, `arm64`), Godot `4.8.stable.official.6b1d9928d` (Standard), GL Compatibility / Metal |
| **Código de produção alterado** | **Nenhum** (revisão estritamente somente leitura; worktrees locais preservados intactos) |
| **Parecer final** | **CONDITIONAL GO** |

---

## 1. Resumo Executivo

A trilha **CU-005 → CU-005R → CU-005C** entrega uma evolução coesa, bem tipada e arquiteturalmente disciplinada sobre o scheduler determinístico da CU-003R e o modo Live Command da CU-004L. Os três pilares centrais funcionaram de forma sólida tanto nas **19 suítes existentes** quanto na **auditoria independente** conduzida nesta revisão:

- **Isolamento de informação privada dos NPCs:** `NpcState` permanece encapsulado em `LabSession`; a apresentação e a HUD consomem apenas cópias desacopladas (`TeamKnowledge.Report`). Nenhum vazamento foi encontrado via HUD, prévias de `Cover`, validação de `Move`, `Face`, `Talk` ou fantasmas (`LAST_SEEN`).
- **Determinismo e atomicidade:** o replay determinístico passou em todas as suítes (incluindo 400 seeds × 4 passos no scheduler e um cenário misto independente com `Live + Cover + Talk + Redirect + Pause + Face + Observe` em 5 tamanhos de passo: `0.01`, `0.03`, `0.25`, `0.5` e `2.0 s`).
- **Ciclo de vida de observação contínua (`held peek`):** o controle por identidade de objeto (`Array[Order]`) protege corretamente contra troca de seleção, pausa, cancelamento prévio e reutilização de IDs após `Reset`.

Entretanto, a auditoria independente reproduziu **defeitos concretos de borda** que justificam o parecer **CONDITIONAL GO** antes do merge final / entrada na CU-006:

1. **`T-01` (HIGH — Obrigatório):** Uma ordem `Cover` em dupla (`Pair`) com `low_first = true` sobre uma quina já ocupada por `A1` em pé, combinada com atraso ou cancelamento da ordem de `A1`, permite que **`A2` conclua `Stand` sobre a mesma célula enquanto `A1` permanece `Stand`** — violando permanentemente a invariante de exclusividade de altura (`low = [false, false]`, `partner_of = [-1, -1]`) e colapsando as silhuetas visuais.
2. **`T-02` (MEDIUM — Obrigatório):** `LabSession.advance(delta)` invoca `_sample_poses(plan.elapsed)` fora dos ticks de `60 Hz` para interpolação visual, mas `_sample_pose` **muta estado de gameplay (`_corners` e `low`)** durante essa interpolação — além de tratar cancelamento durante a acomodação (`0.25 s`) de forma inconsistente entre quinas e trechos retos de parede.
3. **`T-03` (MEDIUM — Pré-CU-006):** `LabCamera.wall_point()` / `hits_block()` e `LabWorld._ready()` ainda usam a constante estática `LabMap.BLOCKS` em vez de `session.map.walls`, criando divergência entre geometria de domínio e raycast de câmera quando mapas customizados ou portas interativas (CU-006) forem introduzidos.

---

## 2. Testes Efetivamente Executados

### 2.1 Suítes existentes (Headless, archive limpo de `3d714901`)
- Executado `sh game/tests/run_headless.sh`:
  - Import completo do editor (`--editor --import --quit`): **PASS**.
  - **19/19 suítes** (`Command plan`, `Command graph` [82 comparações query/commit], `Lab session`, `Command lab`, `Planning HUD`, `HUD feedback`, `Replanning`, `CU-003 audit` [400 seeds × 4 passos, 0 violações], `Reentrant clear`, `Independent scheduler`, `Paused links`, `Live commands`, `Live HUD`, `Contacts`, `Contact HUD`, `Facing`, `Facing HUD`, `Cover`, `Cover HUD`): **0 falhas, 0 erros de script/engine**.
  - Smoke de 10 frames: **PASS**.

### 2.2 Validação gráfica real (macOS M4, Metal / GL Compatibility)
- Executadas diretamente no archive limpo com janelas gráficas reais e captura de frames:
  - `test_contact_hud.gd` (`1920×1080`): **0 falhas**, 5 capturas geradas.
  - `test_facing_hud.gd` (`1920×1080`): **0 falhas**, 4 capturas geradas.
  - `test_cover_hud.gd` (`1152×720`, `1920×1080` e `2560×1080`): **0 falhas** nas três resoluções, 21 capturas geradas.
- Inspeção visual direta dos frames renderizados (`27-cover-preview.png`, `29-corner-join.png`, `30-corner-swap.png`, `31-held-peek.png`): confirmados marcadores numerados com sublinhado em `Low`, silhuetas separadas na quina compartilhada, fantasma translúcido `C2 ?`, escudo âmbar + cartão `Held` durante peek sustentado, e identificado achado visual menor (`T-07`).

### 2.3 Auditoria independente de casos extremos (`audit_cu005c_independent.gd`)
Executada em headless contra o archive limpo de `3d714901`:
- **0 falhas de contrato** nas verificações de privacidade, cópia profunda de relatórios, rejeição genérica de `contact_id` inexistente, congelamento de fantasma sob mutação privada, `held peek` pausado + fila subsequente determinística em 5 passos, proteção pós-`Reset` e replay misto (`Live + Cover + Talk + Redirect + Pause + Face + Observe`) em 5 tamanhos de passo.
- **6 achados reproduzidos de forma determinística** (`A-01`, `A-02a`, `A-02b`, `A-03a`, `A-04`, `A-05`), classificados abaixo como `T-01` a `T-06`.

### 2.4 Limitações desta validação
- Sem playtest humano com trackpad para calibragem subjetiva do limiar `0.25 s` de tap/hold e sensação tátil de `Z` / `Shift+Z` / `O`.
- Sem validação em Windows ou exportação empacotada (CU-008).

---

## 3. Avaliação Técnica por Eixo

### 3.1 Arquitetura e separação entre domínio, apresentação e conhecimento dos NPCs
**Avaliação: Forte (8,5/10).**
- **Domínio puro sem dependência de cena:** `command_plan.gd`, `commands/*`, `world/lab_map.gd`, `world/move_route.gd`, `world/cover_layout.gd`, `world/npc_state.gd`, `world/team_knowledge.gd` e `world/lab_session.gd` são todos `RefCounted`, testáveis em headless e totalmente isolados de `Node3D`, `Camera3D` ou `Control`.
- **Fronteira de conhecimento limpa:** `LabSession` possui `_people: Array[NpcState]` e `_knowledge: TeamKnowledge`. A única porta pública para a cena/HUD é `session.contacts()`, que devolve cópias desacopladas (`Report.copy()`). A busca em `game/scripts/` confirmou **zero referências** a `NpcState`, `_people`, `stressed`, `suspect` ou `conversations` em `command_lab.gd` ou em `presentation/`.
- **Ponto de atenção:** `LabCamera` (`lab_camera.gd:55`) e `LabWorld` (`lab_world.gd:44`) ainda leem a constante estática `LabMap.BLOCKS` em vez do mapa ativo da sessão (`session.map.walls`), quebrando parcialmente o desacoplamento geométrico quando o cenário variar (`T-03`).

### 3.2 Determinismo, atomicidade, reservas de posição e exclusividade de comandos
**Avaliação: Muito boa no núcleo, com uma brecha de reserva na quina compartilhada (7,5/10).**
- **Determinismo:** `NpcState.scenario(seed)` usa `RandomNumberGenerator` local sem consumir aleatoriedade em consultas ou frames. Percepção roda exclusivamente em `_sample_world` (fronteiras do scheduler e ticks de `60 Hz`) e em `_commit_world`, nunca na interpolação de renderização. O replay misto independente em 5 passos (`0.01`, `0.03`, `0.25`, `0.5`, `2.0 s`) produziu posições, orientações, posturas e traces de eventos idênticos.
- **Atomicidade:** `apply_edits` e `dispatch_live` validam grafo, `start_check` e `_prepare_edit` antes de publicar rotas ou mutar `_queues`, mantendo rollback integral. `switch_posture` valida toda a seleção antes de inverter `low[actor]`.
- **Exclusividade e reservas:**
  - `Move` continua exigindo célula livre; `Cover` permite no máximo `1 Stand + 1 Low` na mesma quina; 3º agente e altura duplicada direta são bloqueados.
  - **Brecha comprovada (`T-01`):** o atalho `slot.partner == other and positions[other] == goal` em `preview_cover` (`:186`), `_prepare_edit` (`:470`) e `_partner_present` (`:575`) assume que o parceiro que já ocupa a quina com a mesma altura vai mudar de postura antes ou junto da chegada do segundo agente — mas **não exige partida sincronizada nem que o parceiro já tenha agachado antes da conclusão do segundo agente**. Atrasar ou cancelar o primeiro permite dois agentes em pé na mesma célula.
  - **Mutação fora de tick (`T-02`):** `_sample_poses` chamado por `advance()` muta `_corners[actor]` e `low[actor]` entre ticks de `60 Hz`.

### 3.3 Ciclo de vida de Cover e Observação Contínua (`held peek`)
**Avaliação: Sólida com dois refinamentos necessários (8,0/10).**
- **Pausa:** `release_held` aceita a liberação durante pausa (marca `order.held = false`, grava `order.duration = maxf(age, TIME_EPSILON)` e `_dirty = true`) sem avançar o relógio; a conclusão ocorre deterministicamente no `Resume`, inclusive com ordens enfileiradas na pausa atrás do peek.
- **Cancelamento:** `_finish` limpa `order.held = false` e `_commit_world` remove `_peeks[actor]` sem identificar contatos novos, restaurando fantasmas se ninguém mais enxergar.
- **Troca de seleção e arraste fora do botão:** `_key_peeks` e `_mouse_peeks` guardam referências `Array[Order]` (e `_input` captura o soltar do botão/tecla globalmente), liberando os agentes originais mesmo após trocar seleção ou arrastar para fora do botão `Peek`.
- **Perda de foco:** `get_window().focus_exited` chama `_end_peek(..., false)` (`allow_tap = false`), encerrando a exposição sem convertê-la em tap de `1.2 s`. **Detalhe encontrado (`T-04`):** se a perda de foco ocorrer exatamente em `age == 0.0`, `order.duration` vira `TIME_EPSILON` (`1e-12`), então `elapsed >= order.since + order.duration` não fecha sincronamente no mesmo instante `t = 0.0` (só no próximo `advance()`).
- **Reset:** `_reset()` limpa `_key_peeks`/`_mouse_peeks` e `_apply_release` verifica identidade de objeto (`orders[order.id] != order`), impedindo que uma referência antiga afete um ID reutilizado.
- **Inconsistência de acomodação (`T-02`):** cancelar `Cover Low` durante os `0.25 s` finais mantém `low = true` em quinas, mas perde a postura (`low = false`) em trechos retos da parede.

### 3.4 Garantia contra vazamento de informações privadas dos NPCs
**Avaliação: Excelente (9,5/10).**
- **HUD e painéis:** `ContactPanel`, `ContactMarker` e `LabOverlay` recebem exclusivamente `Array[TeamKnowledge.Report]`. Nenhum contador total de NPCs, ID interno, semente, nível de estresse bruto (`stressed`) ou estado futuro aparece antes da detecção/identificação.
- **Prévias e validação de movimento/cobertura:** NPCs são propositalmente não-colidíveis no `AStarGrid2D` e ignorados em `_plan_moves`, `preview_cover`, `take_cover` e `_prepare_edit`. Nossa auditoria moveu um NPC oculto diretamente sobre o destino de `Move` e `Cover` e alternou `stressed`, comprovando saída 100% idêntica.
- **Fantasmas (`LAST_SEEN`):** mutações privadas de posição e estado em um NPC fora de vista não alteram `position`, `seen_at`, `round_id` nem `reaction` do relatório congelado. `Talk` rejeita fantasmas e IDs não descobertos (`contact_id = 4` vs `99`) com a mesma mensagem genérica.
- **Nota para CU-006 (quando NPCs se moverem):** quando NPCs passarem a ter estado `Moving` (saída pacífica), manter o princípio de que a validação de rotas/cobertura dos agentes nunca consulte a posição privada de NPCs ocultos.

### 3.5 Integração com Live Command e Tactical Planning
**Avaliação: Muito boa (8,5/10).**
- `Tab` continua respeitando a separação modo × relógio (entrar em Planning pausa; voltar a Live nunca dispara rascunhos ou retoma pausa sem `GO`/`Resume`).
- `Cover` e `Face` respeitam `live_conflict` em Live e modificadores `_next` (`Delay`, `Gate`, `Join`) + `Sync` (`B`) em Planning; `Peek` contínuo existe apenas em Live em quina compatível, mantendo `Observe` fixo (`1.2 s`) em Planning e longe de quinas.
- **Pequenas arestas de integração na HUD:**
  - Cancelar uma ordem de reserva (`Delete`/`X`) enquanto outro agente está com o preview de `Cover` aberto deixa `overlay.cover_preview` exibindo o erro antigo até o mouse se mover (`T-05`).
  - O botão de postura (`Crouch`/`Stand up`/`Swap stances`) permanece visualmente habilitado mesmo durante `PAUSED` ou enquanto o agente executa uma ordem ativa (`T-07`), falhando apenas após o clique.

### 3.6 Preparação para CU-006, portas interativas e transferência RTS/FPS (CU-009)
**Avaliação: Bem encaminhada, com 3 pontos de preparação claros (7,5/10).**
- **CU-006 (objetivos, saída pacífica, relatório):** `NpcState` já prevê `State.COMPLIANT`/`RESOLVED` e reserva `Moving`, e `plan.events` já registra histórico determinístico. Falta apenas: (a) desacoplar `LabCamera` e `LabWorld` de `LabMap.BLOCKS` (`T-03`) para suportar cenários novos; (b) adicionar guardas de transição em `NpcState.begin()`/`complete()` para evitar mutação inválida quando NPCs tiverem IA própria de movimentação.
- **Portas interativas (`GAME_DESIGN.md#proposta-para-portas`):** o modelo atual (`LabMap.walls` + `_occluders` imutáveis em `_init`, e `map.walls.has(slot.wall)` em `LabSession`) já mostra o caminho certo, mas **portas dinâmicas que abrem/fecham durante a partida** exigirão: (1) atualizar tanto `_grid` (caminhabilidade) quanto `_occluders` (visão) dinamicamente sem reconstruir o mapa inteiro; (2) desacoplar `LabCamera.wall_point` de `LabMap.BLOCKS` (`T-03`); (3) revalidar `held peek` / `Observe` quando uma porta fechar durante a inspeção (o gancho de `execution_check` a `60 Hz` já comporta isso naturalmente!).
- **Transferência RTS/FPS (CU-009):** `CommandPlan.control_state(actor)` (`AVAILABLE`, `REDIRECTABLE`, `COMMITTED`, `SYNCHRONIZED`) e `accepts_live()` fornecem uma excelente fronteira de posse de faixa. Porém, hoje o conceito de **ocupação física** em `LabSession` pressupõe que agentes só se movem via `routes[id]` (por exemplo, `_execution_problem` pula agentes com rota ativa). Na CU-009, será necessário um estado explícito de posse manual (ex.: `ControlState.MANUAL` ou `manual_actor`) para que: (a) a movimentação direta atualize `positions`/`headings`/`_perceive()` nos mesmos ticks determinísticos; (b) `cover`/`_corners` sejam liberados ao andar manualmente; e (c) outros agentes continuem respeitando a posição em movimento do operador manual.

### 3.7 Riscos de regressão e escalabilidade
**Avaliação: Adequado para a vertical slice; atenção para sessões longas e mapas maiores (7,0/10).**
- **Custo por frame em `command_lab.gd` (`T-06`):** durante `RUNNING`, `_process` chama `_sync_units() -> _sync_contacts()` **em todo frame**, que por sua vez chama `session.contacts()` (alocando cópias de todos os `Report`), `world.show_contacts()`, `session.talk_conflict()` (varrendo **todo** o array histórico `plan.orders`) e `hud.contact_panel.display()`. Em 120 ordens redirecionadas, o custo ainda é pequeno no M4, mas cresce linearmente `O(total_orders)` por frame sem limite até `Reset`.
- **`control_state()` em `command_plan.gd:155-158`:** varre todos os `orders` históricos buscando dependentes explícitos a cada consulta de `accepts_live()` (chamado para cada botão × cada agente selecionado em `hud.refresh()`).
- **Percepção `60 Hz`:** `_knowledge.sample` executa `O(agentes × NPCs × paredes)` a cada `1/60 s` enquanto houver qualquer ordem ativa (`4 × 4 × 6 = 96` testes AABB/tick — desprezível agora, mas exigirá dirty-flag de pose/porta ou broadphase quando escalar para mapas maiores).
- **Risco de regressão estrutural:** `lab_session.gd` chegou a **695 linhas** e `command_lab.gd` a **722 linhas**, concentrando responsabilidades de rotas, cobertura, orientação, percepção, comunicação e input. Antes da CU-006/007, vale extrair módulos coesos (ex.: `cover_tracker.gd` / `aim_controller.gd`) para conter complexidade acidental.

---

## 4. Achados Classificados por Severidade

### Correções Obrigatórias (Gate do `CONDITIONAL GO`)

#### T-01 — Dupla em pé ocupando permanentemente a mesma célula de quina via `Pair Cover` atrasado/cancelado · **HIGH** · Comprovado
- **Onde:** `game/scripts/world/lab_session.gd:186` (`preview_cover`), `:470` (`_prepare_edit`), `:562-565` e `:571-579` (`_execution_problem` / `_partner_present`).
- **Evidência:** Reproduzido por `audit_cu005c_independent.gd` (`FINDING REPRO A-01`):
  `Two STANDING agents permanently occupy the same corner cell (-5.5, 1.0) (low=[false,false], partner_of=[-1,-1]) after delayed Pair Cover + cancel`.
- **Reprodução:**
  1. Leve `A1` para a quina oeste `(-5.5, 0.5)` em pé (`take_cover([0], ..., true, false)`) e aguarde concluir.
  2. Em Planning, enfileire `Pair Cover` com `[A1, A2]` e `low_first = true` (`A1 = Low`, `A2 = Stand`) na mesma quina.
  3. Adicione atraso de `5.0 s` na ordem de `A1` (`edit_timing(a1_id, 5.0, &"")`) e execute (`GO`).
  4. Avance `3.0 s`: `A2` conclui `Stand` na mesma célula enquanto `A1` ainda aguarda em pé.
  5. Cancele a ordem pendente de `A1`: ambos ficam permanentemente em pé em `(-5.5, 1.0)`, `partner_of(0) == -1`, `partner_of(1) == -1`, quebrando a separação visual de silhuetas e `switch_posture`.
- **Correção recomendada:** Em `_execution_problem` / `_partner_present`, permitir entrada na célula ocupada pelo parceiro **somente** se o parceiro já estiver na altura complementar (`_fits_occupant(slot, actor)`) ou já tiver concluído/iniciado a acomodação na altura complementar — ou impedir que `A2` conclua `Stand` enquanto `A1` continuar `Stand` (falhando a ordem com `"Destination occupied"` se o parceiro não liberou a altura até a chegada, ou exigindo sincronização/precedência quando um membro já ocupa a quina na altura conflitante).

#### T-02 — Interpolação de renderização muta estado de gameplay (`_corners`/`low`) fora de ticks de `60 Hz`, e cancelamento durante acomodação diverge entre quina e parede reta · **MEDIUM** · Comprovado
- **Onde:** `game/scripts/world/lab_session.gd:491-512` (`advance`, `_sample_poses`, `_sample_pose`).
- **Evidência:** Reproduzido por `audit_cu005c_independent.gd`:
  - `FINDING REPRO A-02a`: cancelar `Cover Low` aos `0.10 s` de acomodação mantém `low = true` na quina, mas deixa `low = false` em trecho reto da parede (`(-1.0, -4.0)`).
  - `FINDING REPRO A-02b`: `advance(0.4806)` mutou `low = true` e `_corners[0]` via interpolação de renderização antes do próximo tick de `60 Hz` (`0.4833`).
- **Reprodução:**
  1. Enfileire `Cover Low` em trecho reto (`(-1.0, -4.0)`), avance `route.duration + 0.10` e cancele → `low[0]` permanece `false` (contra ADR 0008).
  2. Enfileire `Cover Low` na quina oeste e avance até `route.duration + 0.002` (entre dois ticks de `60 Hz`) → `_corners[0]` e `low[0]` já foram alterados fora do scheduler.
- **Correção recomendada:** (1) Separar mutação de estado de simulação (`_corners[actor]` e `low[actor]`, executada apenas em `_sample_world` / `_commit_world`) da interpolação puramente visual de pose em `advance()`; (2) aplicar `low[actor] = (route.slot.role == Layout.Role.LOW)` na entrada da acomodação para **todo** `Cover` não-`Support`, não apenas `route.slot.corner`.

#### T-03 — `LabCamera` e `LabWorld` ainda usam `LabMap.BLOCKS` estático em vez do mapa ativo (`session.map.walls`) · **MEDIUM** · Comprovado
- **Onde:** `game/scripts/presentation/lab_camera.gd:55` (`wall_point`), `game/scripts/presentation/lab_world.gd:44` (`_ready`).
- **Evidência:** Reproduzido por `audit_cu005c_independent.gd` (`FINDING REPRO A-04`): com `lab.session.map = LabMap.new([])` (sem paredes), `lab.camera.hits_block(...)` ainda retorna `true` sobre os blocos antigos.
- **Reprodução:** Substitua `lab.session.map` por `LabMap.new([])` e projete um clique sobre `(-2.0, -0.25)` → `camera.hits_block()` bloqueia o clique num obstáculo inexistente.
- **Correção recomendada:** Injetar/ler `session.map.walls` em `LabCamera.wall_point()` e `LabWorld` (essencial antes da CU-006 e de portas interativas).

---

### Melhorias Recomendadas (Baixa Severidade / Pós-merge ou CU-006 / CU-007)

| Código | Severidade | Evidência / Onde | Descrição e recomendação |
| --- | :---: | --- | --- |
| **T-04** | **LOW** | Comprovado (`A-03a`) · `command_plan.gd:488` | Em `release_held` com `allow_tap = false` (perda de foco) no exato instante `age == 0.0`, `order.duration = maxf(0.0, TIME_EPSILON)` adia o término em `1e-12 s` em vez de concluir sincronamente em `t = 0.0` no `_settle()` imediato. Se `age <= TIME_EPSILON` e `tap_window == 0.0`, finalizar diretamente no `_settle()` atual (ou aceitar `elapsed + TIME_EPSILON >= order.since + order.duration`). |
| **T-05** | **LOW** | Comprovado (`A-05`) · `command_lab.gd:443-453` | Cancelar uma ordem (`Delete` ou `X`) enquanto o preview de `Cover` está aberto para outro agente mantém o erro antigo (`"Cover position reserved."`) em `overlay.cover_preview` até o próximo movimento do mouse. Chamar `_refresh_preview()` em `_refresh()` quando `_aim == Session.COVER` (ou cancelar `_aim` ao cancelar ordens). |
| **T-06** | **LOW** | Análise estática · `command_lab.gd:669-695`, `command_plan.gd:155-158` | `_sync_units() -> _sync_contacts()` roda a cada frame em `RUNNING`, copiando todos os `Report` e varrendo todos os `plan.orders` históricos via `talk_conflict()`. Em sessões longas (centenas de redirecionamentos), adicionar dirty-flag de conhecimento/ordens ou manter índice de ordens pendentes para evitar varredura linear por frame. |
| **T-07** | **LOW** | Inspeção visual (`31-held-peek.png`) · `lab_hud.gd:273` | O botão de postura (`Crouch` / `Stand up` / `Swap stances`) só fica desabilitado quando `selection.is_empty()`, permanecendo visualmente clicável durante `PAUSED` ou enquanto o agente executa ordens ativas (como `Peeking`). Alinhar `disabled` com a disponibilidade real de `switch_posture()` (fora do modo preview). |
| **T-08** | **LOW** | Análise estática · `npc_state.gd:31-48`, `lab_session.gd:86-88` | (a) `NpcState.begin()` e `complete()` não possuem guardas internas de estado (`state != RESOLVED`, `state == COMMUNICATING`), dependendo apenas de `LabSession`; (b) `LabSession.lean()` indexa `cover[actor]` sem checar `cover.has(actor)` defensivamente; (c) `lab_session.gd` (695 linhas) e `command_lab.gd` (722 linhas) devem ser modulados antes de crescerem na CU-006/007. |

---

## 5. Parecer Final

### **CONDITIONAL GO**

O conjunto **CU-005 + CU-005R + CU-005C** demonstra maturidade técnica notável: privacidade de NPCs impecável, determinismo rigoroso sob 19 suítes + replays independentes em 5 tamanhos de passo, e excelente integração entre `Live Command` e `Tactical Planning`.

**Condições para liberação do PR #12 e avanço seguro para a CU-006:**
1. **Obrigatório (antes do merge):** corrigir **`T-01`** (invariante de altura única na quina compartilhada sob `Pair Cover` atrasado/cancelado) e adicionar teste de regressão em `test_cover.gd`.
2. **Obrigatório (antes da CU-006):** corrigir **`T-02`** (não mutar `_corners`/`low` na interpolação de renderização de `advance()` + consistência de acomodação em paredes retas) e **`T-03`** (`LabCamera`/`LabWorld` lendo `session.map.walls` em vez de `LabMap.BLOCKS`), com regressões correspondentes.
3. **Opcional / pós-merge:** `T-04` a `T-08` (polimento de foco em `t = 0`, refresh do preview após cancelamento, botão de postura desabilitado quando ocupado/pausado, otimização de `_sync_contacts` e modularização gradual).
