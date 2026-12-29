# CU-003 — Revisão técnica independente

| Campo | Valor |
|---|---|
| Revisor | Claude Opus 5.5 (Antigravity), papel de Senior Game Engine Architect |
| Data | 2026-12-27 |
| Alvo | `develop/holiday-foundation` em `1ce3cd0` (CU-003: `703c6a1` + docs `1ce3cd0`), base CU-002 `ad89a22` |
| Ambiente | macOS, Apple M4, Godot 4.8.stable.official.6b1d9928d (standard), headless |
| Código de produção alterado | Nenhum |
| Artefatos de auditoria | [test_cu003_audit.gd](../../game/tests/audit/test_cu003_audit.gd), [probe_reentrant_clear.gd](../../game/tests/audit/probe_reentrant_clear.gd) (fora do `run_headless.sh`) |

> [!IMPORTANT]
> Durante a auditoria, o checkout local mudou para `feature/cu-004-hud-planning` (`1eef80d`, `7995819`, `3f539b6`), com a CU-004 já implementada por outro agente. Esta revisão **não avalia o código da CU-004**. Todas as evidências foram coletadas em um `git archive` limpo de `1ce3cd0`. A suíte de auditoria também foi executada contra um archive de `3f539b6`: **os nove achados continuam reproduzíveis lá** (seção 3.3).

Todas as referências de linha abaixo apontam para `1ce3cd0`.

---

## 1. Resumo executivo

A CU-003 entrega um núcleo de comandos pequeno (cerca de 450 linhas de domínio), tipado e bem separado da cena. Os contratos centrais funcionaram em todos os testes: exclusividade por agente (FIFO), joins com várias dependências, partida conjunta atômica, rejeição de ciclos, timeouts limitados, propagação de cancelamento e falha, pausa e replay determinístico do próprio scheduler. Um fuzz de 400 planos aleatórios × 4 tamanhos de frame não encontrou violação de invariante, deadlock nem divergência de trace.

As falhas comprovadas aparecem nas **fronteiras** do scheduler, ou seja, onde ele recebe estímulos externos ou notifica o exterior:

1. O mundo amostra posições só ao fim do frame, enquanto o plano verifica e falha ordens em sub-instantes dentro do frame. A posição final após uma falha em trânsito depende do tamanho do frame (**F-02, High**).
2. Uma condição definida durante `advance()` (por exemplo, por um listener de `started`) só é reavaliada na próxima fronteira, então o instante de liberação depende do frame (**F-01, High**).
3. Os sinais são emitidos no meio de uma cascata. Os listeners veem estado parcial, e um Reset chamado num handler gera `SCRIPT ERROR` (**F-05, Medium**).
4. A semântica do timeout de condição em barreiras é contraintuitiva e pode ser estendida indefinidamente (**F-03/F-04, Medium**).

Para a CU-004, o principal obstáculo estrutural é este: o plano é **imutável durante a execução, inclusive em pausa** (F-06), e as dependências implícitas da fila ficam misturadas com as explícitas (F-08). Pausa com replanejamento e edição ou reordenação na timeline exigem um modelo de edição que ainda não existe. A ADR 0003 já registra isso como trabalho futuro.

**Parecer: CONDITIONAL GO** (seção 8).

---

## 2. Avaliação da arquitetura

### 2.1 Pontos fortes (verificados)

- **Fronteira de domínio limpa.** `command_plan.gd`, `commands/*` e `agent_groups.gd` não dependem de cena, input nem pathfinding. O mundo se acopla só por dois `Callable` (`start_check`, `execution_check`) e pelos quatro sinais terminais. Não há dependências circulares de `preload`: Plan → Order/Graph/Event; Session → Plan/Map/Route/Groups; a apresentação lê Session/Plan.
- **Relógio único.** A HUD e a cena não têm timers de lógica. `command_lab._process` só repassa `delta` (`command_lab.gd:237`).
- **Sincronização como vértice colapsado.** `Graph.compile` (`command_graph.gd:11`) junta cada barreira num nó e faz a ordenação topológica. Isso detecta ciclos que só aparecem quando arestas FIFO e barreiras são combinadas. A abordagem é correta e simples.
- **Admissão atômica da barreira.** `_try_start` (`command_plan.gd:197`) roda `start_check` em todos os membros antes de publicar qualquer `ACTIVE`, e publica os sinais depois de gravar todos os estados (`:220-226`).
- **Avanço por fronteiras.** `advance` (`:160-178`) visita cada instante de delay, timeout e término dentro do frame. Por isso, o trace do scheduler isolado é independente do frame.
- **Ciclo de vida.** Tudo no domínio é `RefCounted`. O teste de auditoria confirmou que Session e Plan são liberados sem desconexão manual, apesar dos ciclos `Callable`/sinal entre eles.
- **Edições atômicas.** `add_dependency`/`synchronize` desfazem a mudança quando a compilação falha. Um Move de grupo é validado por inteiro antes de qualquer `enqueue`.
- **Compatibilidade com Godot 4.8.** O projeto usa dicionários tipados (`Dictionary[int, Array]`), lambdas e `Array[T]`. A importação e os testes passaram. Só há um warning de análise, em `--debug` (L-04).

### 2.2 Fragilidades estruturais

| Tema | Observação |
|---|---|
| Fronteira de eventos | Os sinais são síncronos e saem durante mutações (F-05). Não há fila de eventos pós-commit. |
| Estímulos externos | `set_condition` e `cancel` durante `advance` não reagendam a avaliação (F-01). O mundo não é amostrado nas fronteiras internas (F-02). |
| Modelo de leitura | `orders` e `events` são arrays públicos e mutáveis de objetos vivos. A documentação pede que sejam tratados como somente leitura, mas nada impõe isso. Os próprios testes mutam `orders[a].dependencies` diretamente (`test_command_graph.gd:79`). A HUD lê `Order` diretamente (`lab_hud.gd:161`). |
| Representação do grafo | As arestas FIFO são gravadas em `dependencies` (`command_plan.gd:77`) junto das explícitas. `Order.after` (`command_order.gd:29`) ainda existe como compatibilidade com a CU-002. |
| Erros como `String` | Os callbacks do mundo e os motivos de falha são strings livres. Isso basta para exibição, mas não serve para lógica (por exemplo, a HUD distinguir "ocupado" de "timeout"). |
| Validação dupla | `Graph.compile` devolve `[]` tanto para "inválido" quanto para "nada a compilar". Hoje isso funciona porque os chamadores garantem que há rascunhos, mas a ambiguidade é frágil. |

### 2.3 Máquina de estados de `Order`

`DRAFT → WAITING → ACTIVE → DONE`, mais `CANCELLED`/`FAILED` a partir de qualquer estado pendente. As transições estão centralizadas em `execute`, `_try_start`, `_settle` e `_abort/_finish`. Não encontrei transição ilegal (o fuzz verifica DONE sem dependência DONE, início antes do delay, ultrapassagem na fila e barreira com partidas diferentes). Faltam estados ou metadados para a CU-004: não existe "editado durante a pausa", "revisão do plano" nem distinção entre "cancelado pelo operador" e "cancelado por propagação", exceto pelo texto do motivo.

---

## 3. Resultados dos testes

### 3.1 Suítes existentes

| Execução | Resultado |
|---|---|
| `run_headless.sh` em archive limpo de `1ce3cd0` (import + 4 suítes + smoke de 10 frames) | **Passou**, exit 0, cerca de 5 s |
| Mesmo runner na cópia da árvore de trabalho, com o `project.godot` modificado localmente | **Passou** |
| Cada suíte com `--debug`, procurando warnings | 0 erros, 1 warning (L-04) |
| `run_headless.sh` no archive de `3f539b6` (CU-004, só para checar regressão) | **Passou** (5 suítes) |

### 3.2 Suíte de auditoria (`tests/audit/test_cu003_audit.gd`)

As linhas `CONTRACT` precisam passar. As linhas `FINDING` documentam comportamento observado e não reprovam a suíte.

| Verificação | Resultado |
|---|---|
| Fuzz: 400 seeds × frames de 0,25/0,5/1/2 s, de 2 a 6 agentes, até 24 ordens, deps e barreiras aleatórias, condições com timeout, cancelamentos e pausas no meio da rodada. Invariantes: exclusividade por agente, delay, deps DONE no início, sem ultrapassagem FIFO, partida conjunta, término sem deadlock, nada pendente, causa rastreável para "Blocked by" | **Passou**, 0 violações |
| Cobertura do fuzz (seed 0,25 s) | 5584 rascunhos, 2683 ativações, 2677 conclusões, 466 timeouts, 2373 cancelamentos propagados, 68 cancelamentos diretos, 281 barreiras, 93 pausas |
| Traces de eventos idênticos entre os quatro tamanhos de frame | **Passou** |
| Plano no mundo (barreira + join + Moves encadeados) idêntico com dt de 1/64, 0,25 e 10 s | **Passou** |
| Liberação de memória de Session/Plan | **Passou** |
| Plano grande (64 agentes × 16 ordens) termina | **Passou** |
| F-01 … F-09 | **9/9 reproduzidos** |
| `probe_reentrant_clear.gd` | `SCRIPT ERROR: Out of bounds get index '1'` em `command_plan.gd:265` |

### 3.3 Mesma suíte contra `3f539b6` (CU-004)

0 falhas de contrato e 9/9 achados reproduzidos. O probe de reentrância também gera o mesmo `SCRIPT ERROR`. Ou seja, a CU-004 não corrigiu nenhum dos pontos abaixo.

### 3.4 Desempenho (headless, M4, `1ce3cd0`)

| Cenário | Medida |
|---|---|
| 64 agentes × 16 ordens (1024) | enqueue 6,3 ms no total; um `add_dependency` 4,7 ms; GO 5,4 ms; `advance` médio 1,47 ms e máximo 4,9 ms por frame a 60 Hz |
| Cancelar a cabeça de uma fila de 1000 ordens | **358 ms** (O(n²) em `_abort`, `:255`) |
| Lab real: 4 agentes × 4 Moves de grupo + Observe | planejamento 0,95 ms; `advance` máximo 0,33 ms |

Na escala do vertical slice (4 agentes, dezenas de ordens), o custo é desprezível. Os gargalos só aparecem cerca de 100× acima do escopo atual (L-02).

### 3.5 O que não foi validado

- **Playthrough gráfico.** A captura em janela foi interrompida durante a sessão e não foi repetida. Não confirmo nem contesto as capturas `cu-003-sync.png`/`cu-003-cancel.png`.
- Windows, exports e playtest humano.

---

## 4. Achados

Legenda: **Comprovado** = reproduzido por teste nesta revisão. **Risco** = inferência de análise estática, sem reprodução.

### F-02 — Falha em trânsito deixa o agente numa posição que depende do frame · **High** · Comprovado

**Onde:** `lab_session.gd:134-139` (posições atualizadas só depois de `plan.advance` retornar), `command_plan.gd:186-188` (`execution_check` chamado em sub-fronteiras), `lab_session.gd:171` (`_on_stopped` não fixa a posição).

**Mecanismo:** dentro de `plan.advance(delta)`, o plano pode chegar a uma fronteira t₁ < fim do frame e chamar `execution_check`. Nesse momento, `session.positions` ainda guarda a posição do frame anterior. Se a ordem falha em t₁, a rota é apagada antes de `session.advance` atualizar a posição, e o agente fica onde estava no frame anterior, não onde estava em t₁. Pelo mesmo motivo, `_movement_problem` avalia ocupação com posições desatualizadas.

**Reprodução:** `FINDING F-02`. Um Move de A1 com um `execution_check` injetado que falha quando `elapsed ≥ 0.5`:

| dt | falha em | distância da posição esperada em t_falha |
|---|---|---|
| 0,1 s | 0,50 s | 0,40 u |
| 0,25 s | 0,50 s | 1,00 u |
| 1,0 s | 1,00 s | 3,75 u (o agente nem sai do spawn) |

Com dt = 1 s, a verificação também roda só em t = 1, porque `execution_check` é chamado apenas nas fronteiras e não continuamente.

**Impacto atual:** hoje o único gatilho real é "Destination occupied" depois de um cancelamento, e o cancelamento ocorre entre frames, com posições atualizadas. Por isso, o lab não mostra o problema. A CU-005 (NPCs e bloqueios dinâmicos), porém, vai disparar falhas em trânsito, e o estado do mundo deixará de ser reproduzível ("seeded run reproduces state" é critério de aceite da CU-005).

**Correção recomendada:** passar o tempo de simulação aos callbacks, por exemplo `execution_check.call(order, elapsed)`, e fazer o mundo derivar a posição de `route.remaining(elapsed - since)` nesse instante. Em `_on_stopped`, gravar `positions[actor]` na posição do instante da falha antes de apagar a rota. Alternativa: um hook `on_boundary(t)` que o plano chama antes de cada `_settle`.

### F-01 — Condição definida durante `advance` tem latência que depende do frame · **High** · Comprovado

**Onde:** `command_plan.gd:166-178` (o próximo instante vem só de delays, timeouts e términos) e `:197-210`.

**Mecanismo:** quando um listener de `started` ou `completed` chama `set_condition` (o caminho natural para "quando A2 chegar, libere o grupo B" na CU-005), a ordem condicionada só é reavaliada na próxima fronteira agendada ou no fim do frame. A mudança de condição não cria fronteira nem dispara um `_settle` imediato.

**Reprodução:** `FINDING F-01`. Um listener define `c=true` em t = 1,0. A ordem condicionada começa em **1,0 / 1,2 / 2,0 s** para dt de 0,25 / 0,3 / 10 s. O teste de replay existente (`test_command_graph.gd:184`) não pega isso porque não tem listeners.

**Correção recomendada:** depois de cada `_settle`, repetir enquanto houver mudança (laço até ponto fixo no mesmo `elapsed`), ou marcar um flag `_dirty` em `set_condition`/`cancel` que force outro `_settle` no instante corrente antes de avançar. Adicionar ao teste de replay um cenário com listener.

### F-05 — Sinais emitidos no meio da cascata e reentrância insegura · **Medium** · Comprovado

**Onde:** `_finish` emite dentro do laço de `_abort` (`command_plan.gd:262-265`, `:278-284`). `started` sai dentro do laço de `_settle` → `_try_start`.

**Reprodução:**
- `FINDING F-05`: dentro de `failed(root)`, o dependente ainda está `WAITING`. Ele só é cancelado depois que o handler retorna.
- `probe_reentrant_clear.gd`: chamar `plan.clear()` (que é o que o Reset faz) num handler de `failed` produz `SCRIPT ERROR: Out of bounds get index '1'` em `command_plan.gd:265`. O laço continua com IDs de ordens que já não existem.

**Impacto:** hoje a HUD só marca `_orders_changed` e o Reset vem de input, então não existe gatilho em produção. Mas uma timeline em tempo real da CU-004 que reaja a sinais (por exemplo, mostrar um diálogo, chamar `cancel`/`clear` ou ler o estado de dependentes) vai ver estado inconsistente ou travar.

**Correção recomendada:** aplicar todas as transições e só então emitir os sinais (fila local em `_abort`/`_settle`), ou emitir um único `changed(batch)` pós-commit. Bloquear ou adiar `clear()`, `execute()` e edições enquanto o plano estiver dentro de `advance`/`_abort` (flag `_busy`, com a operação adiada via `call_deferred` no adaptador).

### F-03 — Timeout por membro faz a barreira falhar mesmo com o sinal enviado a tempo · **Medium** · Comprovado (conforme documentado)

**Onde:** `command_plan.gd:205-210`. O relógio do timeout começa por membro, assim que as deps e o delay *daquele membro* ficam satisfeitos, sem considerar os pares da barreira.

**Reprodução:** `FINDING F-03`. O membro A tem condição `go` com timeout de 2 s. O par B tem delay de 4 s. O sinal é enviado em t = 3 s, antes de a barreira poder partir (t = 4 s). Ainda assim, A **falha em 2,0 s** e cancela B.

O comportamento segue o texto de `COMMAND_SYSTEM.md` ("a espera pelo sinal começa quando as dependências e o atraso da ordem já foram satisfeitos"), mas contraria a intuição de "o grupo espera o sinal". Também é inconsistente com F-04.

**Correção recomendada (decisão de design do proprietário):** iniciar o timeout quando **a barreira inteira**, exceto as condições, estiver pronta, ou expor um timeout por barreira. Registrar a decisão na ADR 0003.

### F-04 — Alternar o sinal reinicia o prazo e permite espera ilimitada · **Medium** · Comprovado

**Onde:** `command_plan.gd:203-204`. Se a condição de um membro está verdadeira e a barreira ainda não está pronta, `condition_since` volta para −1. Quando o sinal fica falso de novo, o prazo recomeça do zero.

**Reprodução:** `FINDING F-04`. Com timeout de 2 s e o sinal alternando a cada segundo, a ordem continua `WAITING` depois de 8 s, cerca de 4 s deles com o sinal falso. A garantia "Reject an unbounded conditional wait" (`test_command_graph.gd:126`) passa a valer só para sinais estáveis. Isso é um risco para condições derivadas de estado do mundo que oscilam (visibilidade, ocupação).

**Correção recomendada:** trocar o reset por um acumulado de tempo falso, ou só reiniciar o prazo quando a ordem for de fato admitida. Resolver junto com F-03.

### F-06 — Plano imutável durante a execução, inclusive em pausa · **High (prontidão CU-004)** · Comprovado (limitação documentada)

**Onde:** `enqueue` (`:68`), `add_dependency` (`:95`) e `synchronize` (`:109`) recusam qualquer mudança com `running`. `session._validate` faz o mesmo.

**Reprodução:** `FINDING F-06`. Em pausa, `enqueue`, `add_dependency` e `synchronize` são todos recusados. Só `cancel` e `set_condition` funcionam.

**Impacto:** o pilar 2 do GDD ("atualizáveis antes/durante a execução") e o gate dos dias 8–14 ("pausa e replanejamento") exigem edição em pausa. A ADR 0003 lista "versioned edits during execution" como futuro. Não é um bug, mas é a principal mudança estrutural pendente (seção 6).

### F-07 — Cancelar qualquer ordem cancela todo o restante da fila do agente · **Low** · Comprovado (decisão aprovada)

**Onde:** propagação por `dependencies`, que inclui a aresta FIFO (`:77`, `:255-260`).

**Reprodução:** `FINDING F-07`. Cancelar um Observe ativo também cancela o Hold e o Observe seguintes do mesmo agente.

A ADR 0003 justifica isso para Moves (evitar partir de uma origem desatualizada). Para ações sem deslocamento, o efeito é amplo e pode frustrar o jogador na timeline. **Preservei a decisão.** Recomendo que a CU-004 reavalie se só ordens que dependem da posição precisam herdar o cancelamento, e que qualquer mudança seja registrada em ADR.

### F-08 — Arestas implícitas (FIFO) e explícitas são indistinguíveis · **Medium** · Comprovado

**Onde:** `command_plan.gd:77-84`, `command_order.gd:18,29`.

**Reprodução:** `FINDING F-08`. A dependência `[first]` gerada pela fila é idêntica à que o operador declara.

**Impacto na CU-004:** reordenar uma lane exige reescrever arestas FIFO e explícitas sem saber a origem de cada uma. Desenhar links de dependência sem poluir a timeline com setas implícitas obriga a heurísticas (comparar o ator do pai). Remover uma ordem do meio da fila deixa a seguinte ligada a um ID terminal.

**Correção recomendada:** guardar só as dependências explícitas em `Order` e derivar a ordem da fila de `_queues` (a aresta FIFO vira implícita no `compile` e em `_dependencies_done`). Remover `after` quando os leitores da CU-002 forem migrados.

### F-09 — Move de grupo sem rota para um agente fica ambíguo para B/J · **Low** · Comprovado

**Onde:** `lab_session.gd:119-120` (pula o agente que já está no destino e devolve sucesso parcial), `command_lab.gd:171` (B/J usam `queue[-1]`).

**Reprodução:** `FINDING F-09`. A1 já está no seu pad. "Queue move" para A1+A2 é aceito, mas a última ordem de A1 continua sendo o Observe anterior. Um B ou J seguinte vincula esse Observe sem aviso. Com uma fila vazia, B/J recusam com a mensagem genérica.

**Correção recomendada:** `queue_*` deve devolver os IDs criados por agente, e o lab deve usar esses IDs em B/J ou avisar quando algum agente não recebeu ordem.

### Achados de baixa severidade (estáticos)

| ID | Severidade | Tipo | Descrição | Referência |
|---|---|---|---|---|
| L-01 | Low | Comprovado | `project.godot` está modificado localmente e sem commit (cabeçalho do editor e remoção de `window/size/viewport_width=1152`). Por enquanto é inofensivo, porque 1152 é o padrão do Godot, mas a mudança está fora de escopo e pode virar ruído em PRs. Não foi tocado. | `git diff game/project.godot` |
| L-02 | Low | Comprovado | Complexidade: `_abort` é O(afetados × ordens) (358 ms com 1000 ordens); `add_dependency`/`synchronize` recompilam o grafo inteiro; `advance` percorre todos os nós a cada fronteira. | `command_plan.gd:255`, `:101`, `:166` |
| L-03 | Low | Risco | `orders`/`events` crescem sem limite até o Reset, e o histórico é só em memória. Numa sessão longa com muitos GOs, a HUD reconstrói o texto inteiro a cada mudança (`lab_hud.gd:161`). | — |
| L-04 | Low | Comprovado | Warning do GDScript: o parâmetro `offset` sombreia `CanvasLayer.offset`. | `lab_hud.gd:200` |
| L-05 | Low | Risco | Os motivos de falha são strings em inglês concatenadas ("Blocked by #3"). Não há código estruturado para a HUD nem para a localização. | `command_plan.gd:210,265` |
| L-06 | Low | Risco | `Graph.compile` devolve `[]` para dois significados diferentes (erro ou vazio). | `command_graph.gd:23,28,46` |
| L-07 | Low | Comprovado | `start_check` re-roteia com `map.route` e exige um caminho *idêntico* ao planejado. Qualquer mudança futura de heurística ou de grade falha a ordem com "Route changed before departure", mesmo que exista uma rota válida. É conservador e correto hoje, mas rígido. | `lab_session.gd:148` |

### Itens verificados sem problema

Exclusividade por agente, ausência de deadlock (o grafo é acíclico e toda espera condicional tem prazo), determinismo do scheduler isolado (iteração estável de `Dictionary` por ordem de inserção), rollback de edições inválidas, rejeição de NaN/INF, cancelamento em pausa, finalização da rodada que limpa as condições, ausência de rota ou preview órfão após cancelamento ou falha, replanejamento a partir de posição fora da grade e a regressão da CU-002 (ocupação, grupo atômico, preview e pausa). Tudo isso foi coberto pelas suítes existentes ou pelo fuzz.

---

## 5. Riscos para funcionalidades futuras

| Futuro | Risco | Achados |
|---|---|---|
| CU-004 timeline e replanejamento | Sem edição em pausa e sem distinção entre arestas implícitas e explícitas | F-06, F-08 |
| CU-004 feedback em tempo real | Handlers veem estado parcial; Reset reentrante trava | F-05 |
| CU-005 NPCs e bloqueios dinâmicos | Estado do mundo não reproduzível; condições disparadas por eventos com latência variável | F-02, F-01 |
| CU-005 condições do mundo | Sinais oscilantes eliminam o prazo; barreiras falham cedo | F-04, F-03 |
| CU-006 relatório | Motivos e causas só em texto; sem distinguir cancelamento do operador de propagação | L-05, §2.3 |
| CU-009 controle manual | O mundo hoje só move agentes via rota do plano. Será preciso um conceito de "posse" do agente fora do scheduler | Risco, sem reprodução |

---

## 6. Prontidão para a CU-004

| Capacidade | Estado | Comentário |
|---|---|---|
| Timeline visual por agente | **Pronto** | `queue_for`, `Order.since/duration/delay/state` bastam para desenhar as lanes |
| Edição e reorganização de comandos | **Não pronto** | Falta API de remover, mover ou alterar rascunhos; arestas FIFO misturadas (F-08) |
| Subgrupos personalizáveis | **Pronto** | `AgentGroups` cumpre o necessário; o lab limita a 4 slots só na apresentação |
| Visualização de dependências | **Parcial** | Possível, mas exige filtrar arestas implícitas (F-08) |
| Pontos de sincronização | **Pronto** | `sync_id` é estável; falta API para desfazer uma barreira em rascunho |
| Feedback em tempo real | **Parcial** | Sinais e `events` existem, mas a emissão no meio da cascata (F-05) exige cuidado; motivos em texto (L-05) |
| Pausa e replanejamento | **Não pronto** | F-06 |
| Interface desacoplada da simulação | **Parcial** | Intenções → Session → Plan está bem separado, mas a HUD lê objetos `Order` mutáveis diretamente |

**Mudanças estruturais realmente necessárias** (mínimas, sem framework especulativo):

1. **Modelo de edição em pausa (F-06).** Permitir `enqueue`/`remove`/`move`/`add_dependency`/`synchronize`/`unsync` em ordens que ainda não estão `ACTIVE`, com `running && paused`, e revalidar via `Graph.compile` só sobre os pendentes. As ordens `ACTIVE` e as barreiras já liberadas continuam imutáveis. O mundo precisa revalidar a origem dos Moves editados.
2. **Separar arestas FIFO das explícitas (F-08)**, como pré-requisito de (1).
3. **Emissão pós-commit e guarda de reentrância (F-05).**
4. **Fronteira de tempo com o mundo (F-02) e re-settle após estímulo (F-01).** Não bloqueiam a HUD em si, mas precisam estar resolvidos antes da CU-005 e são baratos de corrigir agora.

Não recomendo: snapshots imutáveis completos do plano, event sourcing persistente nem trocar o `AStarGrid2D` por navmesh. Nada disso é necessário no escopo do slice.

---

## 7. Notas

| Critério | Nota | Justificativa |
|---|---|---|
| Arquitetura | **7,5** | Domínio isolado e grafo colapsado elegante; fronteiras de evento e de tempo com o mundo incompletas |
| Qualidade do código | **7,5** | Tipado, enxuto e legível, com comentários úteis; strings como erros e estado público mutável |
| Confiabilidade | **6,5** | Núcleo sólido (fuzz limpo); dois problemas de determinismo nas bordas e uma reentrância que trava |
| Testabilidade | **8,0** | Domínio testável headless, runner rigoroso e replay por frame; faltam cenários com listeners e com o mundo em sub-fronteiras |
| Escalabilidade | **6,0** | Adequada para o slice; O(n²) no cancelamento e recompilação total a cada edição |
| Manutenibilidade | **7,0** | Módulos pequenos e docs canônicas; arestas implícitas e `after` legado complicam a evolução |
| Prontidão para CU-004 | **5,5** | Leitura pronta; edição e replanejamento em pausa exigem mudança estrutural |

---

## 8. Parecer

### CONDITIONAL GO

A base da CU-003 é sólida e cumpre os critérios de aceite do backlog (atores paralelos, execução exclusiva por agente, barreiras de dependência, cancelamento e falha confiáveis no núcleo, testes). Não encontrei problema que exija reescrever o scheduler.

**Condições.** Como a CU-004 já foi implementada em `feature/cu-004-hud-planning`, estas condições se aplicam antes do merge da CU-004 em `develop/holiday-foundation`:

1. **F-05**: sinais pós-commit e guarda de reentrância. O probe precisa rodar sem `SCRIPT ERROR`.
2. **F-06 + F-08**: replanejamento de ordens pendentes em pausa (D-2) e separação entre dependências automáticas e explícitas (D-3), conforme a seção 9.
3. **F-01 + F-02**: re-settle no mesmo instante após estímulo, e tempo de simulação nos callbacks do mundo. Adicionar os cenários `FINDING F-01/F-02` como contratos no `run_headless.sh`.
4. **F-03/F-04**: implementar a semântica de timeout definida em D-1 (seção 9) e registrá-la na ADR 0003.

Para fechar as condições, os achados F-01, F-02, F-04 e F-05 de `test_cu003_audit.gd` devem passar a "not reproduced" (ou ser convertidos em `check`). As suítes existentes, o fuzz e o replay devem continuar passando.

---

## 9. Decisões de design do proprietário (2026-12-27)

O proprietário (Edner Pizarro) aprovou esta auditoria e tomou as decisões abaixo. Elas substituem as perguntas em aberto de F-03/F-04, F-06 e F-08 e passam a ser critérios para as correções. Ainda devem ser registradas em ADR (atualização da ADR 0003 ou nova ADR) quando forem implementadas.

| # | Decisão | Achados | Consequência para a implementação |
|---|---|---|---|
| D-1 | O timeout de uma barreira começa quando **todos os integrantes** estão prontos para aguardar a condição de liberação (dependências e delays satisfeitos). O relógio é **monotônico** e **não reinicia** quando a condição oscila. | F-03, F-04 | O prazo deixa de ser contado por membro: há um único instante de início por barreira, gravado uma única vez. Remover o reset de `condition_since` (`command_plan.gd:203-204`). Uma ordem sem barreira é tratada como barreira de um único integrante. Os cenários `FINDING F-03/F-04` viram contratos (sinal enviado antes da prontidão do grupo deve liberar; oscilação não pode estender o prazo). |
| D-2 | A pausa permite **replanejar ordens pendentes** (não ativas), preservando ordens concluídas, progresso realizado, histórico de eventos e relógio da simulação. Ordens ativas só podem ser **interrompidas ou canceladas explicitamente**. | F-06 | Liberar as edições de rascunhos e ordens `WAITING` quando `running && paused`, com revalidação do grafo só sobre os pendentes e revalidação da origem dos Moves pelo mundo. Ordens `ACTIVE`, terminais e barreiras já liberadas continuam imutáveis. `elapsed`, `events` e as posições não podem ser alterados pela edição. |
| D-3 | **Dependências automáticas de ordenação** (FIFO por agente) são distintas das **dependências explícitas** criadas pelo jogador. | F-08, F-07 | Representar só as explícitas em `Order` e derivar a ordenação de `_queues`, ou separar os campos. A timeline mostra apenas as explícitas como links. Reordenar uma lane não pode apagar nem criar dependências explícitas. Com a distinção, o alcance da propagação de cancelamento pela fila (F-07) fica explícito no código; a regra atual de cancelar o sufixo continua até haver nova decisão. |

## Apêndice — Como reproduzir

```sh
# Archive limpo do alvo revisado
mkdir -p /tmp/cu003 && git archive 1ce3cd0 | tar -x -C /tmp/cu003
cp -R game/tests/audit /tmp/cu003/game/tests/
cd /tmp/cu003
GODOT_BIN="/caminho/Godot.app/Contents/MacOS/Godot" sh game/tests/run_headless.sh
"$GODOT_BIN" --headless --path game --script res://tests/audit/test_cu003_audit.gd
"$GODOT_BIN" --headless --path game --script res://tests/audit/probe_reentrant_clear.gd   # espera SCRIPT ERROR
```

Saída de referência (`1ce3cd0`): `CU-003 audit: 0 contract failures, 9 findings reproduced`.
