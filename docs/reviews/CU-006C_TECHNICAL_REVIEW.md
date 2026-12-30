# Crisis Unit: Tactical Command — Revisão Técnica Independente CU-006C

**Escopo:** CU-006C — Medical Assistance & Evacuation  
**Repositório:** `edner/CrisisUnit`  
**Pull Request:** `#17` (`feature/cu-006c-medical-evacuation`)  
**Commit revisado:** `e8ac9b6978afe63a6f34415037abbfe8fa18a052`  
**Base verificada:** `de8068ab9cf5f24c34415037abbfe8fa18a052` (`de8068a`)  
**Engine / Ambiente:** Godot `4.8.stable.official.6b1d9928d` (macOS 26.6.2, Apple M4 `arm64`, OpenGL Compatibility / Metal)  
**Branch de publicação desta revisão:** `review/cu-006c-technical-review` (worktree isolado; nenhum arquivo de produção foi alterado)

---

## 1. Parecer Final e Resumo Executivo

### Parecer: **CONDITIONAL GO**
### Nota de Arquitetura: **8,6 / 10**

A entrega **CU-006C** (`e8ac9b69`) demonstra excelente disciplina de arquitetura, determinismo sólido e separação rigorosa entre domínio privado (`Health`, `CareState`, `MedicalSupport`, `ResidenceExercise`), adaptador público (`MedicalOrders`, `TeamKnowledge`) e apresentação (`MedicalPanel`, `ContactPanel`, `ResidenceBar`, `LabOverlay`, `LabWorld`).

Todas as **29 suítes headless existentes** + **2 smoke tests de cena** passaram sem falhas, a **validação gráfica em 3 resoluções** (`1152×720`, `1920×1080`, `2560×1080` — 12 capturas) passou com 0 falhas, e uma **bateria independente de 76 verificações em casos extremos** confirmou o determinismo multi-step, os desempates exatos no tick de transição (`Injured → Critical` e `Critical → Deceased`), o isolamento de privacidade e o ciclo de vida do apoio médico.

Entretanto, a auditoria independente identificou **3 defeitos reais reproduzíveis** (2 `MEDIUM` e 1 `LOW/MEDIUM`), além de **1 caso extremo físico (`LOW`)** e **3 lacunas arquiteturais/evolutivas** relevantes para CU-006D e CU-006E:

- **Bloqueios recomendados antes do merge (correção cirúrgica, < 35 linhas):**
  1. **`CU6C-01` (MEDIUM):** `MedicalOrders.destination()` escolhe apenas o centro da zona de evacuação mais curta sem checar ocupação por outros agentes/rotas, e `care_conflict(ESCORT)` não verifica acessibilidade/ocupação da zona — habilitando o botão `Escort` na HUD apenas para falhar no clique, mesmo quando a segunda zona de evacuação está livre.
  2. **`CU6C-02` (MEDIUM):** `Talk` (`Communicate`) iniciado em um NPC que morreu privadamente (`DECEASED`, ainda não reavaliado) chama `npc.begin()`, exibindo a reação pública **`"Talking"`** no `ContactPanel` por 1,2 s antes de falhar com `"No reply"`.
- **Correção recomendável no mesmo ajuste (não crítica):**
  3. **`CU6C-03` (LOW/MEDIUM):** Reordenar em pausa (`move_order`) permite mover um `Move` para antes de um `Assess`/`Assist`/`Evacuate`, deixando uma ordem local fora de alcance válida no rascunho até falhar na execução.

Com `CU6C-01` e `CU6C-02` corrigidos, a CU-006C estará pronta para merge seguro e avanço para **CU-006D**.

---

## 2. Evidências de Execução e Validação

### 2.1 Suítes Automatizadas Existentes (Headless)
Executado em cópia limpa (`git archive e8ac9b69`) com `GODOT_BIN="$HOME/Downloads/Godot.app/Contents/MacOS/Godot" sh game/tests/run_headless.sh`:
- **Resultado:** `exit code 0` (44 s) — **29/29 suítes com 0 falhas** + importação limpa + 2 smoke tests (`command_lab.tscn` e `residence.tscn`).
- Inclui as 5 novas suítes da CU-006C: `test_health.gd`, `test_assistance.gd`, `test_evacuation.gd` (8 passos de replay), `test_medical_hud.gd` (3 resoluções) e `test_scenario.gd`.

### 2.2 Validação Gráfica (Metal / Apple M4)
Executado `test_medical_hud.gd` com janela gráfica real e `--capture-dir` em 3 resoluções:
- `1152×720`: `41-assessment.png`, `42-care-paused.png`, `43-escort.png`, `44-evacuated.png` — **0 falhas**.
- `1920×1080`: 4 capturas — **0 falhas**.
- `2560×1080`: 4 capturas — **0 falhas**.
- **Inspeção visual das capturas:**
  - `MedicalPanel` e `NegotiationPanel` não se sobrepõem nem invadem a timeline em nenhuma resolução.
  - Em `1152×720` (`42-care-paused.png`), com `EXTERNAL LINE` e `MEDICAL SUPPORT` abertos simultaneamente, ~80% do mapa fica coberto (limitação provisória documentada no ADR 0011, diferida para `DES-02`). Em `1152×720` (`41-assessment.png` / `43-escort.png`), a etiqueta `D3 Shut` na borda direita fica parcialmente sob o painel `MEDICAL SUPPORT`. Em `2560×1080`, ambos os painéis ficam inteiramente fora do diorama.
  - Em `43-escort.png`, o deslocamento visual de apresentação (`contact_point` `+Vector2(0.45, -0.45)`) separa claramente `A1` e `C1` enquanto a rota ciano aponta para a zona de evacuação em destaque.
  - Em `44-evacuated.png`, o marcador de `C1` desaparece do 3D e do overlay, `CONTACTS` mostra `Evacuated / Confirmed` com `Talk V` desabilitado, e `MEDICAL SUPPORT` mostra `Completed / Evacuation · Confirmed`.

### 2.3 Bateria Independente de Casos Extremos (76 verificações)
Script autônomo executado em `--headless` contra o commit `e8ac9b69` cobrindo 12 cenários (`T1`–`T12`) além das 29 suítes originais:
- **Resultado:** **76 verificações aprovadas, 0 falhas de script**, confirmando empiricamente todos os achados `CU6C-01` a `CU6C-06` e validando determinismo bit-a-bit em 7 tamanhos de passo (`0.007`, `1/60`, `0.03`, `0.25`, `0.5`, `2.0`, `10.0 s`) em um cenário complexo com 2 NPCs, negociação paralela, pausa, cancelamento de escolta no meio do trajeto, retomada e duas transferências consecutivas.

---

## 3. Auditoria Detalhada por Área (15 Itens)

| # | Área Auditada | Situação | Síntese Técnica |
|---|---|---|---|
| 1 | **Estados de saúde e transições terminais** | Aprovado | `Health` (`health.gd`) é conciso (38 linhas), usa prazos absolutos em ticks inteiros do `MissionClock`, protege `injure()` contra valores inválidos/reaplicação e garante terminalidade irreversível para `STABILIZED` e `DECEASED`. |
| 2 | **Determinismo dos prazos e eventos simultâneos** | Aprovado | `MissionClock` (10 Hz) e `CommandPlan` mantiveram traço idêntico em 7 passos distintos (de `0.007 s` a `10.0 s`) no teste independente `T12` com 2 NPCs, pausa, cancelamento, retentativa e negociação. |
| 3 | **Assistência no instante exato de transição de saúde** | Aprovado | Verificado em `T1a` e `T1b`: `Assist` concluindo no tick exato de `Injured → Critical` (`tick 450`) **estabiliza com sucesso** (`needs_help()` ainda é verdadeiro); concluindo no tick exato de `Critical → Deceased` (`tick 1050`), `Health.step()` vence o desempate, `Assist` falha com `"Reassess contact"` e não vaza `Deceased`. |
| 4 | **Reservas exclusivas, duplicação e conflitos** | Aprovado | `MedicalOrders.Reservations` unifica a chave `contacts[contact_id]` entre `Communicate` e as 4 ações médicas, além de reservar `transfer` para `Evacuate` único. Nenhuma duplicação de efeito foi possível. |
| 5 | **Cancelamento, interrupção, falha e retomada** | Aprovado | Cancelar `Assist`, `Escort` ou `Evacuate` em execução reverte `CareState` (`NONE` / `AT_EXIT`), libera `reservations` e devolve `MedicalSupport` de `ASSIGNED` para `AVAILABLE`. Retomar a partir da posição interrompida funciona de forma determinística. |
| 6 | **Escolta, navegação e atualização de rotas** | **Ressalva (`CU6C-01`, `CU6C-04`)** | `Residence._blocked()` impede corretamente fechar uma porta sobre uma rota de `Escort` planejada ou ativa (`T5a`/`T5b`). Porém: (a) `MedicalOrders.destination()` não desvia de zona de evacuação ocupada por outro agente (`CU6C-01`); (b) cancelar `Escort` dentro do vão da porta permite fechar a porta sobre o NPC (`CU6C-04`). |
| 7 | **Integridade da atribuição de apoio médico** | Aprovado | `MedicalSupport` (`medical_support.gd`) garante 1 despacho por missão, exige `clock.active` para solicitar/concluir, impede duplicação, permite reutilização após `Completed` (`Available`/`Completed → Assigned → Completed`) e limpa completamente no `reset()` em qualquer fase (`T6`). |
| 8 | **Múltiplos NPCs com estados independentes** | Aprovado | Cada `NpcState` possui sua própria instância `CareState` + `Health`; `LabCrisis` permite múltiplos `Walker` em pisos diferentes; duas escoltas paralelas e duas evacuações sequenciais funcionam independentemente (ressalvado `CU6C-01` quando ambos disputam a mesma zona de saída). |
| 9 | **Privacidade de estados e posições desconhecidas** | Aprovado | `TeamKnowledge.sample()` nunca escreve `condition`, `assisted`, `at_exit` ou `evacuated` passivamente; `ResidenceExercise` isola dados privados de `ResidenceLayout`; deterioração fora de visão (`LAST_SEEN` ou oculto) não vaza na HUD, `injury_report()` ou `care_conflict()` (`T8`). |
| 10 | **Interação entre saúde, comportamento e diálogo** | **Ressalva (`CU6C-02`)** | `Walker` para ao ficar `DECEASED`, `care.busy()` ou `evacuation != NONE`, e `Negotiation` opera em paralelo sem interferência. Porém, `Talk` em NPC `DECEASED` não reavaliado exibe `"Talking"` por 1,2 s antes de `"No reply"` (`CU6C-02`). |
| 11 | **Pausa, replanejamento e reset** | **Ressalva (`CU6C-03`)** | Pausa congela relógio, saúde, apoio médico, negociação e escolta; `reset()` zera todas as estruturas. Porém, `move_order` em pausa permite mover `Move` para antes de `Assist`/`Assess`, pois `MedicalOrders.reserve()` só chama `conflict()` quando `fresh == true` (`CU6C-03`). |
| 12 | **Consistência da HUD e acessibilidade** | **Ressalva (`CU6C-01`)** | `MedicalPanel` usa apenas `Report` destacado, tem atalho `K`, tooltips informativos e não colide com outros painéis. Porém, `care_conflict(ESCORT)` habilita o botão `Escort` mesmo quando não há rota livre ou a zona mais próxima está ocupada (`CU6C-01`), e o layout provisório cobre grande área do mapa em `1152×720` (ADR 0011). |
| 13 | **Geometria configurável, `map.bounds`, `DoorSpec`** | **Ressalva (`CU6C-06`)** | `LabMap.bounds`, `ResidenceLayout` e `DoorSpec` são um salto claro rumo à `DES-01` (inclusive validado com saída customizada no andar superior em `T11a`). Porém `Residence.LANDING`, etiqueta `STAIRS` e mobília por índice em `residence_view.gd` seguem hardcoded (`CU6C-06`). |
| 14 | **Escalabilidade e modularização** | **Ressalva (`CU6C-07`)** | Novos módulos de domínio são enxutos (21–149 linhas), mas `lab_session.gd` atingiu **1.008 linhas** e `command_lab.gd` **920 linhas**, aproximando-se do ponto de saturação antes de CU-006D/E (`CU6C-07`). |
| 15 | **Preparação para CU-006D e CU-006E** | **Ressalva (`CU6C-05`)** | Boa base de eventos, relatórios destacados e histórico imutável para CU-006D (objetivos/desfechos), mas a arquitetura atual bloqueia evacuação de civis saudáveis (`CU6C-05`) e escolta entre pavimentos (seções 4 e 5 abaixo). |

---

## 4. Avaliação Especial: Proteção e Evacuação de Civis Saudáveis

**Pergunta central:** *A arquitetura atual permite, no futuro, proteger e evacuar civis saudáveis sem exigir assistência médica artificial?*

**Resposta:** **Ainda não — há um acoplamento explícito em duas camadas que precisa ser desfeito antes de CU-006D/E (`CU6C-05`).**

Evidência verificada em `T9` (civil saudável na Garagem avaliado como `"Healthy"`):
1. **Domínio (`game/scripts/crisis/care_state.gd:26-27`):**
   ```gdscript
   ESCORT:
       return assistance == Assistance.CONFIRMED and evacuation == Evacuation.NONE
   ```
2. **Adaptador público (`game/scripts/world/medical_orders.gd:79-80`):**
   ```gdscript
   Care.ESCORT:
       if not item.assisted or item.at_exit:
           return "Requires assistance and a pending escort."
   ```
3. **Apresentação (`game/scripts/command_lab.gd:867` e `lab_overlay.gd:154`):**
   O deslocamento visual de escolta (`contact_point`) também testa `if item.visible and item.assisted:`, o que deixaria agente e civil saudável sobrepostos na mesma célula visual caso a escolta fosse liberada sem atualizar esse predicado.

**Evolução recomendada (limpa e sem quebra de invariantes):**
- Introduzir no domínio (`CareState`) um predicado explícito de elegibilidade para remoção/escolta:
  - `can_escort()`: `evacuation == Evacuation.NONE and (health.condition == Health.Condition.HEALTHY or assistance == Assistance.CONFIRMED)` (e, futuramente, restrição de papel/cooperação: civil não hostil ou contato `RESOLVED`, nunca `INJURED`/`CRITICAL` sem estabilização e nunca `DECEASED`).
- No adaptador público (`MedicalOrders.conflict(ESCORT)`): permitir quando `item.assessed_at >= 0` e `item.condition in ["Healthy", "Stabilized"]` (ou quando `item.role == "Civilian"` e não houver lesão pendente) e `not item.at_exit`.
- Na apresentação (`lab_overlay.gd` / `command_lab.gd`): aplicar o deslocamento visual sempre que houver contato visível compartilhando a mesma célula comprometida de um agente (`session.committed_position(actor) == item.position`), independente de `item.assisted`.
- Para transferência final (`Evacuate`), distinguir opcionalmente **handoff médico** (exige `MedicalSupport` disponível para estabilizados) de **zona segura / extração de civis saudáveis** (pode usar o mesmo perímetro de saída com ou sem consumo da equipe médica, conforme decisão de design de CU-006D).

---

## 5. Limitações da Escolta no Mesmo Pavimento e Evolução para *Fractured Trust*

Conforme documentado no **ADR 0011**, a escolta na CU-006C é intencionalmente restrita ao mesmo pavimento (`floors[1].exits == []`). Confirmado em `T10`: um civil ferido no andar superior pode ser avaliado e estabilizado, mas `Escort` é bloqueado com `"No evacuation area on this floor."`.

### Limitações técnicas concretas para *Fractured Trust* (CU-006E)
1. **Impossibilidade de evacuar vítimas do 2º pavimento:** Na missão *Fractured Trust* (`docs/missions/001_FRACTURED_TRUST.md`), vítimas e civis podem estar no pavimento superior (`Upper`), enquanto as zonas de extração ficam no térreo (`Ground`).
2. **Acoplamento de `MedicalOrders.destination()` e `LabSession._prepare_edit()` a um único `board`:** O trajeto de `Escort` é construído com `board_for(actor).route(origin, goal)` em um único `LabMap` (2D por andar), sem nó de transição vertical.
3. **Semântica da escada (`House.STAIRS`):** Hoje `STAIRS` só muda `house.levels[actor] = 1 - level` para o agente, não acompanha um `contact_id` nem verifica privacidade/exclusividade de escolta no patamar (`LANDING`).

### Proposta de Evolução (Mínima, Determinística e Compatível com CU-006E)
Em vez de introduzir pathfinding 3D acoplado (alto risco de regressão para o grafo de comandos), adotar **Escolta em Segmentos com Transição Explícita de Escada**, alinhada ao modelo determinístico atual:
1. **Mover `landing` e `stair_tag` para `ResidenceLayout`** (`CU6C-06`), suportando múltiplos pavimentos sem constantes globais.
2. **Permitir `Escort` para o patamar (`LANDING`)** quando o andar atual do contato não possuir `exits` próprios (ou permitir selecionar destino `Exit` vs `Stairs` na ação `Escort`), mantendo o estado `evacuation = ESCORTING` (ou `AT_STAIRS`).
3. **Estender `House.STAIRS` (ou adicionar `EscortStairs`)** para aceitar um `contact_id` opcional sob reserva exclusiva: ao concluir `STAIRS`, transita atomicamente `house.levels[actor]` e `npc.level` juntos para `1 - level`, preservando `npc.position = layout.landing` e atualizando `TeamKnowledge` no mesmo commit.
4. **No pavimento térreo**, o jogador encadeia o `Escort` final do patamar até a zona de saída livre e então executa `Evacuate`.
- **Vantagens:** Preserva 100% do determinismo tick-a-tick, mantém `Residence._blocked()` e reserva de patamar intactos, não requer previsão de portas fechadas em outro pavimento e escala naturalmente para o futuro modo híbrido RTS/FPS.

---

## 6. Classificação de Achados (Defeitos Reais vs. Lacunas Arquiteturais vs. Limitações ADR 0011)

### 6.1 Defeitos Reais Comprovados

#### `CU6C-01` — `Escort` falha quando a zona de saída mais próxima está ocupada e `care_conflict()` diverge de `care()`
- **Severidade:** `MEDIUM` (**Recomendado corrigir antes do merge**)
- **Arquivos:** `game/scripts/world/medical_orders.gd` (`destination`, `conflict`), `game/scripts/world/lab_session.gd` (`care`, `care_conflict`)
- **Evidência:** Testes independentes `T3a` e `T3b`:
  - `T3a`: Com `A2` parado em `(-3.0, 3.5)` (centro da zona de saída 0), `A1` na Garagem com `C1` estabilizado recebe `care_conflict(ESCORT) == ""` (botão `Escort` habilitado na HUD), mas `care(ESCORT)` retorna `"Invalid plan or blocked route."`, ignorando a zona de saída 1 `(4.5, 3.5)` totalmente livre.
  - `T3b`: Com `D1` fechada (sem rota para nenhuma saída), `care_conflict(ESCORT)` ainda retorna `""`, falhando apenas no clique com `"No route to an evacuation area."`.
- **Solução recomendada:** Passar os pontos ocupados/reservados do andar para `MedicalOrders.destination()` (avaliando células livres dentro das zonas ou escolhendo a próxima zona livre) e validar a existência de destino alcançável dentro de `care_conflict()` para que o estado do botão na HUD reflita fielmente a submissão.

#### `CU6C-02` — `Talk` em NPC `DECEASED` não reavaliado exibe `"Talking"` na HUD por 1,2 s antes de `"No reply"`
- **Severidade:** `MEDIUM` (**Recomendado corrigir antes do merge**)
- **Arquivos:** `game/scripts/world/lab_session.gd` (`_commit_world`), `game/scripts/world/npc_state.gd` (`begin`, `reaction`)
- **Evidência:** Teste independente `T2`: Após `C1` morrer privadamente em `t = 105 s` (ainda exibido como `"Injured"`), `A1` inicia `Talk`. Em `t + 0,5 s`, `s._people[0].state == Npc.State.COMMUNICATING` e `s.contacts()[0].reaction == "Talking"`. Em `t + 1,2 s`, a ordem falha com `"No reply"`.
- **Solução recomendada:** Em `_commit_world()` (ou `NpcState.begin()`), não transicionar um NPC `DECEASED` para `State.COMMUNICATING` — ou exibir status de tentativa a partir da ordem ativa do agente (ex.: `"Calling"`), sem publicar `"Talking"` vindo do NPC falecido, preservando a não-divulgação da morte até o final da ordem.

#### `CU6C-03` — Reordenação em pausa (`move_order`) permite mover `Move` para antes de ordem médica local fora de alcance
- **Severidade:** `LOW` / `MEDIUM` (Recomendado no mesmo ajuste)
- **Arquivos:** `game/scripts/world/medical_orders.gd` (`reserve`), `game/scripts/world/lab_session.gd` (`_prepare_edit`)
- **Evidência:** Teste independente `T7b`: Em pausa, enfileirar `Assist C1` e depois `Move (-4.5, 1.0)` e chamar `plan.move_order(move_id, 0)` é aceito no rascunho porque `MedicalOrders.reserve()` só executa `conflict()` quando `fresh == true`. Após `GO`, `Assist C1` falha no início com `"Contact unavailable"`.
- **Solução recomendada:** Para ordens `WAITING`/`DRAFT` de `Care.ACTIONS` já existentes (`fresh == false`), revalidar pelo menos alcance (`origin.distance_to(item.position) <= REACH`) e linha de visão no `_prepare_edit()` (sem rechecar condições privadas), rejeitando reordenações que desloquem o agente para fora de alcance.

#### `CU6C-04` — Cancelar `Escort` no vão da porta permite fechar a porta sobre o NPC visível
- **Severidade:** `LOW` (Edge case físico)
- **Arquivos:** `game/scripts/world/residence.gd` (`_blocked`)
- **Evidência:** Teste independente `T4`: Cancelar `Escort` quando `A1` está em `(-4.5, -0.2)` (dentro do retângulo de `D1`), recuar `A1` para `(-4.5, 1.0)` e chamar `Close D1` fecha a porta diretamente sobre `C1`. `C1` some da visão até `D1` reabrir (onde volta a ser recuperável se `A1` olhar para `C1`).
- **Solução recomendada:** Em CU-006D/E, bloquear `Close` quando houver contato **visível/conhecido** (via `TeamKnowledge`, sem consultar NPCs ocultos) dentro do `area` da porta, ou reposicionar o NPC escoltado para a última célula livre fora do vão ao cancelar.

### 6.2 Lacunas Arquiteturais e Dívida Técnica (Planejar para CU-006D / CU-006E)

#### `CU6C-05` — Acoplamento de `Escort` à assistência médica impede evacuar civis saudáveis
- **Severidade:** `HIGH` (para CU-006D/E; **não bloqueia** o escopo de CU-006C)
- **Arquivos:** `care_state.gd`, `medical_orders.gd`, `lab_overlay.gd`, `command_lab.gd`
- **Detalhamento:** Ver Seção 4.

#### `CU6C-06` — `Residence.LANDING`, etiqueta `STAIRS` e mobília por índice continuam hardcoded
- **Severidade:** `MEDIUM` (para `DES-01` / CU-006E)
- **Arquivos:** `residence.gd:13`, `lab_overlay.gd:173`, `residence_view.gd:50,71-80,99`
- **Evidência:** Teste independente `T11b`: um `ResidenceLayout` com `bounds = Rect2(-20, -20, 10, 10)` falha `approach(STAIRS)` porque `Residence.LANDING` está fixo em `Vector2(5, 2)`. Em `residence_view.gd`, o tipo de móvel (`_car`, `_bed`, `_cabinet`, `_sofa`) depende do índice do array `fixtures`.

#### `CU6C-07` — Crescimento de `lab_session.gd` (1.008 linhas) e `command_lab.gd` (920 linhas)
- **Severidade:** `MEDIUM` (manutenibilidade / escalabilidade)
- **Arquivos:** `game/scripts/world/lab_session.gd`, `game/scripts/command_lab.gd`
- **Recomendação:** Antes de adicionar sistema de objetivos/desfechos (CU-006D) e controles extras da vertical slice (CU-006E), extrair `CoverController` (de `lab_session.gd`) e `HudCoordinator` (de `command_lab.gd`) mantendo o mesmo padrão enxuto já aplicado com sucesso em `medical_orders.gd` (149 linhas) e `medical_panel.gd` (97 linhas).

### 6.3 Limitações Intencionais Documentadas no ADR 0011 (NÃO são defeitos)
- Escolta restrita ao mesmo pavimento (`floors[1].exits == []`).
- Uma ação local pendente por contato (sem pré-encadeamento `Assess → Assist → Escort → Evacuate` em um único rascunho).
- Uma equipe `MedicalSupport` por exercício, um único despacho, reutilizável após `Completed`.
- `MedicalPanel` e `NegotiationPanel` provisórios cobrindo parte do mapa em `1152×720` (reorganização visual diferida para `DES-02`).
- Sem previsão de aberturas futuras de portas no planejamento.
- Planta arquitetural completa `DES-01` diferida para CU-006E.

---

## 7. Checklist de Decisão para o Proprietário

1. **Para aprovar o merge do PR #17 (CU-006C):**
   - Corrigir `CU6C-01` (seleção de zona livre em `MedicalOrders.destination()` + consistência em `care_conflict(ESCORT)`).
   - Corrigir `CU6C-02` (não publicar reação pública `"Talking"` em NPC `DECEASED` durante `Talk`).
   - *(Opcional no mesmo patch)* Corrigir `CU6C-03` (revalidar alcance de ordens médicas locais em `move_order`).
   - Reexecutar `run_headless.sh` (incluindo testes de regressão para `CU6C-01` e `CU6C-02`).
2. **Para abrir CU-006D (Objetivos, Desfechos e Relatório) e CU-006E (*Fractured Trust*):**
   - Decidir a regra de evacuação de civis saudáveis (`CU6C-05`: se consomem `MedicalSupport` ou usam zona segura direta).
   - Incorporar `landing` / metadados de escada e mobília em `ResidenceLayout` (`CU6C-06`) e planejar escolta entre pavimentos (Seção 5) antes de `DES-01`.
