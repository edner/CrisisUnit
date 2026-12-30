# Sistema de comandos

## CU-006D · Proteção, cancelamento e encerramento

Em House, `care_conflict` compara a equipe, os relatos e o plano candidato. Para um civil, Observe confirma identidade, Assess confirma Healthy e Talk confirma cooperação. Com os três fatos, Escort permite proteção na área segura. A ordem usa a mesma seleção de destino e revalidação física da escolta médica. A entrega Evacuate permanece exclusiva para pessoas assistidas. Cancelar a escolta dentro de uma porta preserva a posição. Close respeita a última ocupação confirmada dessa interrupção. Retome Escort para liberar a passagem.

`session.objectives()`, `mission_events()` e `mission_report()` retornam cópias. Em missão iniciada, `end_mission()` exige os essenciais resolvidos. `end_mission(true)` representa o pedido explícito de encerramento antecipado, inclusive em pausa. Pedidos durante a publicação de um lote são recusados. O encerramento cancela as filas e libera reservas pelo mecanismo normal de transições. Só Reset inicia nova execução. Ver [ADR 0012](decisions/0012-mission-outcomes.md).

## CU-006C — Assistência e evacuação

Use `session.care(actors, action, contact_id, live, options)` com um agente. `care_conflict` explica a indisponibilidade usando o relato público. Talk e as quatro ações disputam uma reserva por ID desde o rascunho. Aguarde a conclusão de cada etapa para ordenar a seguinte. Cada uma aceita fila, dependências, condição, atraso, sincronização e edição em pausa. Em execução, o agente precisa manter visão frontal, o mesmo andar e distância de até 1,25 unidade. O scheduler revalida a ordem inclusive no término.

| Ação | Duração no exercício | Efeito confirmado |
|---|---|---|
| Assess | 1 s | Registra condição e hora de missão da avaliação. Pode ser repetida. |
| Assist | 3 s | Requer avaliação Injured ou Critical. Estabiliza se ainda for possível e confirma assistência. |
| Escort | Rota a 4 unidades/s + 0,25 s | Leva o agente e o contato assistido ao centro da área acessível mais próxima no mesmo andar. O destino é fixo. Libera a rota na interrupção. |
| Evacuate | 2 s | Exige chegada confirmada e apoio disponível. Reserva uma entrega. Cancelar permite tentar de novo. |

`session.crisis.support.request(response_seconds)` exige missão em curso e aceita uma solicitação. A resposta padrão demora 5 s, arredondada ao próximo tick da missão. A ação independe das filas, da seleção e dos modificadores. A equipe continua no local após a entrega. [ADR 0011](decisions/0011-assistance-and-evacuation.md) registra a ordem dos efeitos e as restrições.

## CU-006B — Portas e escadas

Na residência, use `session.approach(actors, id, live, options)` e `session.interact(actors, action, id, live, options)` com um agente. Os índices de porta vão de 0 a 5. O valor -1 indica a escada. O destino de Approach é uma ordem Move editável. A edição precisa conservar a validade das ações posteriores.

| Ordem | Duração | Condições e efeito |
|---|---|---|
| Open ou Close | 0,8 s | Porta próxima no mesmo pavimento. A mudança só vale ao concluir. Close exige vão e rotas livres. |
| Inspect | 1,2 s | Porta aberta. Observação temporária sem deslocamento. Revalida abertura no início e durante a execução. |
| Stairs | 1,5 s | Última ordem da fila, patamar de origem alcançado, destino livre e nenhuma outra transferência pendente. |

Em Planning, enfileire Approach seguido de Open ou Stairs. Em Live, aguarde a chegada antes da interação. Após a abertura, escolha a travessia ou a inspeção. Movimentos e coberturas de grupo exigem um mesmo pavimento. As [reservas](decisions/0010-residence.md) acompanham o plano validado.

## CU-006A — Tempo de missão

A [ADR 0009](decisions/0009-mission-clock-and-negotiation.md) estende a execução sem filas. A cena chama somente `session.advance(delta)`. O plano consome o delta, mantém `plan.elapsed` relativo à rodada e avança `session.clock.elapsed` inclusive quando as ordens terminam antes do fim do quadro. O perfil autônomo e a negociação recebem índices inteiros no mesmo fluxo. O scheduler isolado continua disponível sem relógio de missão.

- `session.go()` executa rascunhos ou inicia a missão sem ordens. Uma primeira ação imediata em Ready também ativa a missão. `pause_mission()` congela a rodada e a crise. `resume_mission()` retoma se não houver rascunhos aguardando GO. Uma rodada encerrada continua encerrada.
- `session.crisis.line.contact()`, `send(approach)` e `interrupt()` devolvem a aceitação da intenção. `report()` devolve uma cópia pública. Para reconectar, use `contact()` depois de interrupção ou perda. As ações não criam ordens, não reservam agentes e não dependem da seleção.
- `Talk` continua local e ocupa a fila de um agente. O índice de reservas é publicado com as rotas após validação e liberado no término, cancelamento, falha ou remoção. `control_state` conserva o contrato de transferência de controle e consulta apenas filas pendentes.
- `session.reset()` reinicia os dois tempos, a mesma semente, a linha, o histórico e as descobertas iniciais. A geometria de teste instalada continua a mesma.

## CU-005C — Cover

`session.preview_cover(actors, point, live, alternate, low_first)` devolve os destinos, os papéis e o eventual parceiro (`joining`) ou um impedimento. `session.take_cover(actors, point, live, alternate, options, low_first)` recalcula a distribuição e submete o lote. Para um agente, `alternate` escolhe Low. Para um grupo, escolhe Line e `low_first` inverte as alturas da frente em qualquer formação. Live exige todos livres. No planejamento, tempo, dependências, B, GO e pausa seguem o contrato existente. Para mudar a parede de uma ordem pendente, remova-a e escolha a nova posição.

Na quina, a mesma célula admite uma vaga Stand e uma Low, juntas em Pair ou em ordens independentes. A validação considera ocupação e reservas por altura na prévia, no envio, nas edições e na execução. A chegada ocupa a altura antes da conclusão da ordem. Só a conclusão concede cobertura. Move continua a exigir destino livre.

Em Pair, uma mudança planejada de altura não libera a vaga. Ao atingir a distância de segurança, quem tenta entrar em uma vaga ainda ocupada recebe `Destination occupied` e para na última posição segura. Nenhuma dependência é criada. A saída só libera a altura com deslocamento efetivo. Interromper a acomodação na quina ou em parede reta mantém a postura alcançada sem conceder proteção.

`session.switch_posture(actors)` inverte as posturas de todos os agentes livres da seleção sem alterar relógio, ordens ou eventos. Com a simulação pausada, uma fila pendente na seleção, uma vaga já reservada ou apenas metade da dupla selecionada, a operação falha por inteiro. O histórico conserva a postura na conclusão da ordem. A postura atual fica em `session.low`.

A postura permanece após a conclusão. Um Move posterior encerra a cobertura na partida. Observe em uma quina compatível usa o ponto temporário de visão e retorna no fim ou no cancelamento. A [ADR 0008](decisions/0008-context-cover.md) explica proteção direcional, reservas e a diferença entre posição e observação.

### Observação contínua em Live

`session.live_action(actors, &"Observe", true)` inicia uma única ordem por integrante. Só os que já estão em uma quina compatível recebem `held`. A ordem continua ativa na própria fila até a liberação. As demais filas e a percepção continuam avançando no mesmo relógio. No planejamento e na chamada padrão de `live_action`, Observe dura 1,2 s.

`session.release_peek(pressed)` recebe as referências originais das ordens. Um toque de menos de 0,25 s de simulação preserva a duração padrão. A partir de 0,25 s, soltar encerra a exposição com a duração efetiva. O agente identifica na conclusão se observou por pelo menos 1,2 s. Uma liberação anterior preserva somente as detecções. A perda de foco encerra o gesto sem convertê-lo em toque, inclusive no instante do pressionamento. Na pausa, a conclusão aguarda a retomada. A liberação respeita a fila de solicitações durante sinais e ignora ordens já canceladas ou anteriores ao Reset.

## CU-005R — Orientação

`session.face(actors, point, live, options)` registra uma ordem Face por agente. O giro leva 0,4 s. Em Live, exige todos os agentes livres. No planejamento aceita atraso, condição, sincronização e dependências. Como Move, só começa após GO ou Resume. A ordem não interrompe um deslocamento. Move posterior volta a orientar o corpo pela rota.

O campo `face_point` mantém o ponto X/Z no histórico e nas edições. Um clique no rótulo visível registra a posição pública naquele instante. Nenhum alvo móvel fica vinculado. O ponto precisa estar dentro do mapa e a pelo menos 0,1 unidade da origem prevista de cada agente. A validação considera inclusive reordenações e mudanças das rotas anteriores. Uma falha rejeita o lote inteiro. A [ADR 0007](decisions/0007-agent-facing.md) detalha a amostragem e os limites angulares.

## CU-005 — Percepção e comunicação

A visibilidade é automática e compartilhada. `session.contacts()` devolve cópias dos relatos da equipe. O ID público começa em 1 na primeira descoberta e persiste entre rodadas. Observe exige pelo menos 1,2 s. Somente a conclusão após esse intervalo revela perfil e reação dos contatos na visão frontal do próprio agente. O inspetor mostra os IDs identificados, `Peripheral only` ou `No contacts`.

`session.communicate(actors, contact_id, live, options)` cria a ação `Communicate` de 1,2 s para um agente. A HUD usa o rótulo Talk. O alvo precisa estar na visão frontal desse agente, sem resolução nem reserva anterior. Não é necessário conhecer seu perfil. A consulta `talk_conflict` explica impedimentos. A inserção no planejamento aceita os mesmos modificadores das outras ações. Em Live a submissão exige um agente livre e não consome os modificadores.

A ordem mantém o ID público nas edições e no histórico. As filas pendentes reservam o contato uma vez. Antes da partida e durante a execução, a perda de visão frontal do agente causa `Contact unavailable`, mesmo se outro agente ainda enxergar o alvo. Remover, cancelar, falhar ou concluir libera a reserva. A interrupção preserva o progresso anterior da conversa. `Talk again` significa que a ordem terminou e que o personagem aguarda outra conversa. `Resolved` encerra a interação. Ver [estados](AI_SYSTEM.md#comunicação) e [ADR 0006](decisions/0006-observation-and-npcs.md).

## CU-004L — Comandos imediatos

O modo de interação pertence ao controlador. O plano continua responsável pelo relógio e pelas filas. O laboratório inicia em **Tactical Planning**. Entrar nesse modo pausa a rodada. Tab para **Live Command** mantém a pausa ou os rascunhos até confirmação explícita. GO ou Enter inicia os rascunhos. Resume ou Espaço retoma a rodada no mesmo instante. Ambos levam a Live. [ADR 0005](decisions/0005-live-command.md) registra a decisão e a direção para a CU-009.

| API | Contrato |
|---|---|
| `plan.control_state(actor)` | Consulta a fila sem alterar o plano. `AVAILABLE` indica agente livre, `REDIRECTABLE` um Move imediato independente, `SYNCHRONIZED` uma primeira ordem sincronizada e `COMMITTED` outra fila protegida. |
| `plan.can_dispatch()`, `plan.accepts_live(actor, action)` | Consultam a disponibilidade da rodada e da ação. Uma pausa, um lote em andamento ou rascunhos sem GO impedem a submissão. |
| `session.live_conflict(actors, action)` | Explica a primeira restrição de seleção ou de comando. A validação espacial ocorre ao escolher um destino. |
| `session.live_move(actors, target)`, `session.live_action(actors, action)` | Usam as rotas e reservas do planejamento. Move pode redirecionar outro Move livre. Observe e Hold exigem agentes livres. Retornam texto vazio no sucesso e o motivo em caso de rejeição. |
| `plan.dispatch_live(changes)` | Aceita apenas inserções simples, sem opções, uma por agente. Valida o lote e publica uma revisão. A sessão fornece os destinos dos movimentos. |

Um clique com vários agentes mantém a ordem da seleção e distribui destinos próximos, com o primeiro agente na célula escolhida. Um agente parado já no destino dispensa nova ordem. Um conflito de fila, partida ou rota rejeita o lote inteiro. Uma ação planejada fica protegida mesmo sem sincronização. Um sucessor na fila ou uma dependência explícita também protege o Move imediato. Cancelar continua sendo uma ação deliberada com as regras de propagação do grafo.

O plano compila as filas candidatas e valida todas as partidas antes de a sessão publicar as rotas. Um redirecionamento encerra o registro anterior em `CANCELLED` com o motivo `Redirected by operator`. A nova ordem recebe outro ID, `immediate = true` e o estado `ACTIVE` no mesmo instante. A rota parte da posição amostrada. Os sinais observam o lote completo. Sem rodada aberta, a primeira submissão registra `live` e inicia uma rodada em zero. Durante a execução, a submissão preserva o relógio da rodada, os prazos das barreiras e as demais rotas. Os atrasos de ordens adicionadas na pausa contam desde o início dessa rodada.

## Contrato da CU-003R

O laboratório mantém uma fila por agente e um relógio de simulação compartilhado. As ordens recebem IDs sequenciais a partir de zero. A linha do tempo exibe esses números a partir de um. A ordem mantém o mesmo ID até Reset, inclusive depois de concluída ou cancelada.

| API | Comportamento |
|---|---|
| `plan.enqueue(actor, action, duration, options)` | Copia as opções e acrescenta à fila um rascunho ou, em pausa, uma ordem em espera. Devolve o ID. Entrada inválida devolve -1. |
| `plan.add_order(actor, action, delay, duration, after)` | Preserva a chamada do laboratório anterior com uma dependência opcional. |
| `plan.queue_for(actor)` | Retorna uma cópia dos IDs pendentes em ordem de execução. |
| `plan.add_dependency(id, prerequisite)`, `plan.remove_dependency(id, prerequisite)` | Adicionam ou retiram apenas um vínculo explícito. O plano aceita IDs posteriores se o grafo final for válido. |
| `plan.apply_edits(changes)` | Aplica um lote de operações de `Plan.Edit` a rascunhos ou a ordens em espera durante a pausa. Retorna falso se o lote inteiro não puder ser confirmado. |
| `plan.edit_timing(id, delay, condition)`, `plan.move_order(id, index)`, `plan.remove_order(id)` | Alteram o atraso e a condição, mudam a posição na fila ou retiram uma ordem editável. |
| `plan.unsync(id)` | Desfaz a barreira ainda pendente da ordem indicada. |
| `session.retarget_move(id, target)` | Valida o novo destino e refaz as rotas pendentes afetadas. |
| `plan.synchronize(ids)` | Define uma partida conjunta entre ordens de agentes distintos. Cada ordem pertence a no máximo um ponto de sincronização. |
| `plan.set_condition(key, value)` | Registra um sinal booleano por nome. Pode ser definido antes do GO ou durante a rodada. O término da rodada limpa os sinais. |
| `plan.execute()`, `plan.advance(delta)`, `plan.paused` | Iniciam os rascunhos, avançam o relógio e controlam a pausa. |
| `plan.cancel(id)`, `plan.fail(id, reason)` | Encerram a ordem e resolvem dependências afetadas. |
| `plan.events` | Histórico em memória com sequência, rodada, tempo, tipo do evento, ID e motivo. Eventos gerais usam ID -1. |

O código cliente trata as ordens e os eventos como registros de leitura. Para alterar o plano, usa a API. GO valida novamente o grafo e inicia apenas os rascunhos. Durante a execução, inclusive em pausa, é possível cancelar ordens e atualizar condições. Durante a pausa, novas ordens também podem entrar na rodada atual.

## Replanejamento atômico

`order.predecessor` guarda o ID anterior na fila do agente. `order.explicit_dependencies` guarda os vínculos solicitados pelo operador, inclusive um vínculo que coincide com o anterior. A propriedade de compatibilidade `dependencies` reúne os dois tipos para leitura. Só os explícitos aparecem como links na interface. Use `plan.queue_for(actor)` para a sequência real, pois a numeração dos IDs permanece estável após uma reordenação.

Use `Plan.Edit.insert`, `move`, `remove`, `replace_action`, `timing`, `link`, `sync` e `unsync` em `apply_edits`. O índice é a posição final na fila do agente, contando a partir de zero e incluindo a ordem ativa. Para inserir no fim use -1. `link(id, parent, false)` retira um vínculo. Uma operação que alteraria a ordem ativa, criaria um ciclo, deixaria um vínculo inválido ou exigiria uma rota impossível rejeita todo o lote.

Exemplo com duas ordens em espera na mesma fila. A ordem 3 tem um vínculo explícito com a 2. O lote retira o vínculo e coloca a 3 logo após a ordem ativa. Se qualquer etapa falhar, nada muda.

```gdscript
var changes: Array[Plan.Edit.Change] = [
    Plan.Edit.link(3, 2, false),
    Plan.Edit.move(3, 1),
    Plan.Edit.timing(3, 4.0, &"release"),
]
var accepted := plan.apply_edits(changes)
```

Uma revisão aceita incrementa `plan.revision`, preserva a rodada, o relógio, os eventos anteriores e o progresso ativo. A aplicação acrescenta eventos no instante atual. Guarde IDs e consulte novamente `plan.orders[id]` após uma revisão. Os registros pendentes podem ser substituídos.

Remover uma ordem editável reconecta a fila e preserva o registro cancelado. Desfaça uma barreira e retire os vínculos explícitos que apontam para a ordem no mesmo lote ou antes da remoção. Já `cancel` e `fail` propagam a interrupção pela fila e pelos vínculos. `cause_id` identifica a origem da cascata. Para interromper uma ordem ativa, use uma dessas operações explicitamente.

## Controles da CU-004R

O inspetor usa o ID da ordem, mesmo quando o jogador seleciona outra equipe. As ações Earlier e Later consultam a fila atual. Remove exige que o operador desfaça primeiro o grupo pendente e os vínculos de ordens que dependam da escolhida. Cancel mantém a propagação de interrupções. Retarget usa `session.retarget_move` tanto pelo teclado quanto pelo mapa. A [especificação da HUD](HUD_SPECIFICATION.md) descreve os controles e a [ADR 0004](decisions/0004-planning-timeline.md) registra a decisão.

## Ordem de execução

1. `DRAFT` entra em `WAITING` no GO. A ordem aguarda todas as dependências em `DONE` e o instante mínimo `options.delay`, em segundos a partir do GO. A fila impede que uma segunda ordem do mesmo agente ultrapasse a primeira.
2. Uma `options.condition` nomeada exige sinal verdadeiro. A barreira inteira começa a esperar quando todos os integrantes satisfazem os pré-requisitos e atrasos. Cada condição usa esse mesmo instante mais seu `options.timeout`. Se o sinal estiver falso ao atingir ou ultrapassar o prazo, a ordem falha. Alternar o sinal mantém o prazo. Editar outra fila preserva a espera já armada. Uma barreira desfeita ou que perdeu a elegibilidade após uma revisão volta a aguardar a prontidão do grupo. O padrão é 10 s. A pausa congela o prazo e o movimento.
3. As ordens de um ponto de sincronização passam juntas para `ACTIVE` quando todas estão prontas e o mundo aceita todas as rotas. Cada uma termina conforme sua duração. Para esperar a conclusão de várias ordens, use `options.dependencies` com os IDs de todas elas.
4. Uma falha gera `FAILED` com motivo. Um cancelamento gera `CANCELLED`. Os dependentes diretos e transitivos são cancelados, inclusive ordens seguintes do mesmo agente. Antes da partida conjunta, isso abrange os demais participantes da barreira. Depois da partida, os pares independentes continuam.
5. O relógio relativo da rodada para quando as filas esvaziam. Em Live, a missão continua. Reset limpa ordens, eventos, condições, rotas, subgrupos e posições.

## Tempo e notificações

O plano visita os instantes exatos de atraso, vencimento e conclusão. Com verificação de execução, também consulta o mundo em intervalos de 1/60 s de simulação. A sessão amostra as posições antes de cada verificação, registra o ponto da interrupção e libera as rotas da cascata antes de emitir os sinais. Um bloqueio entre consultas é percebido na próxima verificação.

Os ouvintes recebem o lote concluído. Pedidos de condição, pausa, cancelamento e falha feitos durante a emissão entram na fila para depois do lote. Uma mudança de condição pode liberar outra ordem nesse mesmo instante. Reset tem prioridade. Execução aninhada e edição estrutural dentro dos ouvintes são recusadas. Um ouvinte de término da última ordem não pode transferir um sinal para a rodada seguinte.

## Subgrupos e movimentação

`session.groups.define(name, actors)` salva uma seleção ordenada com IDs válidos e distintos. Use `members(name)` para obter uma cópia e `remove(name)` para excluir o grupo. Alterações de composição afetam apenas as próximas seleções. Tanto `session.queue_action(actors, action, options)` quanto `session.queue_move(actors, target, options)` aceitam essa seleção.

O primeiro agente recebe a célula indicada. Para os seguintes, o laboratório escolhe o trajeto mais rápido entre oito posições vizinhas, respeitando as posições atuais e as paradas planejadas dos demais agentes. Move usa plataformas individuais. Um agente já no destino dispensa outro Move. Para cada participante, `session.last_submission` informa o ID criado ou -1 quando nenhum Move era necessário. O laboratório avisa quais agentes foram dispensados. B e J recusam a seleção até que esses agentes recebam outra ordem, evitando vincular uma ação anterior. Um pedido bloqueado mantém intacto o plano anterior do grupo.

Crie Moves pela sessão para fornecer a geometria. O próximo Move parte do último destino pendente ou da posição atual. Ao reordenar ou retirar um Move, a sessão refaz as rotas pendentes a partir da nova sequência e confere as reservas. Se houver um Move ativo, seu destino ancora o trecho seguinte. Falha ou cancelamento durante o trajeto interrompe o agente na posição alcançada. Uma nova rota inclui o trecho até o centro da célula quando o agente parou entre células. A sessão verifica a rota na partida e a disponibilidade do destino durante o movimento. Agentes ainda podem se cruzar no trajeto.

## Exemplo no laboratório

Selecione A2 e A4, pressione T e C e use Move. Pressione B para sincronizar as partidas e J para guardar os dois IDs como dependências. Selecione A1 e use Observe. Após GO, pressione G. A2 e A4 partem juntos depois do atraso mínimo. A1 observa quando os dois chegam. Os [atalhos](HUD_SPECIFICATION.md), a [decisão de navegação](decisions/0002-lab-navigation.md) e o [grafo de execução](decisions/0003-command-graph.md) detalham a implementação.
