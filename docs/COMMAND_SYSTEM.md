# Sistema de comandos

## Contrato do laboratório

O laboratório mantém uma fila por agente e um relógio de simulação compartilhado. As ordens recebem IDs sequenciais a partir de zero. A linha do tempo exibe esses números a partir de um. A ordem mantém o mesmo ID até Reset, inclusive depois de concluída ou cancelada.

| API | Comportamento |
|---|---|
| `plan.enqueue(actor, action, duration, options)` | Copia as opções, inclui a última ordem pendente do agente como pré-requisito e devolve o ID. Entrada inválida devolve -1. |
| `plan.add_order(actor, action, delay, duration, after)` | Preserva a chamada do laboratório anterior com uma dependência opcional. |
| `plan.queue_for(actor)` | Retorna uma cópia dos IDs pendentes em ordem de execução. |
| `plan.add_dependency(id, prerequisite)` | Adiciona uma aresta a um rascunho, inclusive para um ID posterior. |
| `plan.remove_dependency(id, prerequisite)` | Remove uma dependência entre agentes no planejamento. Preserva as ligações da fila de cada agente. |
| `plan.can_edit_timing(id)`, `plan.edit_timing(id, delay, condition)` | Consulta a permissão e altera o atraso mínimo e a condição de um rascunho ou de uma ordem em espera durante a pausa. |
| `plan.synchronize(ids)` | Define uma partida conjunta entre ordens de agentes distintos. Cada ordem pertence a no máximo um ponto de sincronização. |
| `plan.set_condition(key, value)` | Registra um sinal booleano por nome. Pode ser definido antes do GO ou durante a rodada. O término da rodada limpa os sinais. |
| `plan.execute()`, `plan.advance(delta)`, `plan.paused` | Iniciam os rascunhos, avançam o relógio e controlam a pausa. |
| `plan.cancel(id)`, `plan.fail(id, reason)` | Encerram a ordem e resolvem dependências afetadas. |
| `plan.events` | Histórico em memória com sequência, rodada, tempo, tipo do evento, ID e motivo. Eventos gerais usam ID -1. |

O código cliente trata as ordens e os eventos como registros de leitura. Para alterar o plano, usa a API. GO valida novamente o grafo e inicia apenas os rascunhos. Durante a execução, inclusive em pausa, é possível cancelar ordens e atualizar condições. Novos comandos entram no planejamento da próxima rodada depois que a atual termina.

## Edição durante a pausa

A CU-004 permite editar o atraso em segundos desde o GO e a condição de uma ordem em `WAITING` durante a pausa. O relógio permanece congelado. Ao retomar, o plano reavalia a ordem sem alterar suas dependências ou sua rota. Trocar a condição ou adiar o início mínimo para o futuro reinicia a contagem de espera pelo sinal quando a ordem voltar a estar apta. Um ajuste de atraso já satisfeito mantém o prazo atual.

As edições geram eventos `timing` e `unlink`. O grafo e as ordens ativas permanecem protegidos. Consulte a [decisão sobre edição](decisions/0004-planning-timeline.md).

## Ordem de execução

1. `DRAFT` entra em `WAITING` no GO. A ordem aguarda todas as dependências em `DONE` e o instante mínimo `options.delay`, em segundos a partir do GO. A fila impede que uma segunda ordem do mesmo agente ultrapasse a primeira.
2. Uma `options.condition` nomeada exige sinal verdadeiro. A espera pelo sinal começa quando as dependências e o atraso da ordem já foram satisfeitos. Se continuar falso por `options.timeout` segundos de simulação, a ordem falha. O padrão é 10 s. A pausa congela o prazo e o movimento.
3. As ordens de um ponto de sincronização passam juntas para `ACTIVE` quando todas estão prontas e o mundo aceita todas as rotas. Cada uma termina conforme sua duração. Para esperar a conclusão de várias ordens, use `options.dependencies` com os IDs de todas elas.
4. Uma falha gera `FAILED` com motivo. Um cancelamento gera `CANCELLED`. Os dependentes diretos e transitivos são cancelados, inclusive ordens seguintes do mesmo agente. Antes da partida conjunta, isso abrange os demais participantes da barreira. Depois da partida, os pares independentes continuam.
5. O relógio para quando as filas esvaziam. Reset limpa ordens, eventos, condições, rotas, subgrupos e posições.

## Subgrupos e movimentação

`session.groups.define(name, actors)` salva uma seleção ordenada com IDs válidos e distintos. Use `members(name)` para obter uma cópia e `remove(name)` para excluir o grupo. Alterações de composição afetam apenas as próximas seleções. Tanto `session.queue_action(actors, action, options)` quanto `session.queue_move(actors, target, options)` aceitam essa seleção.

O primeiro agente recebe a célula indicada. Para os seguintes, o laboratório escolhe o trajeto mais rápido entre oito posições vizinhas, respeitando as posições atuais e as paradas planejadas dos demais agentes. O botão Move usa plataformas individuais. Um agente já no destino dispensa outro Move. Um pedido bloqueado mantém intacto o plano anterior do grupo.

O próximo Move parte do último destino pendente ou da posição atual. Falha ou cancelamento durante o trajeto interrompe o agente na posição alcançada. Uma nova rota inclui o trecho até o centro da célula quando o agente parou entre células. A sessão verifica a rota na partida e a disponibilidade do destino durante o movimento. Agentes ainda podem se cruzar no trajeto.

## Exemplo no laboratório

Selecione A2 e A4, pressione T e C e use Move. Pressione B para sincronizar as partidas e J para guardar os dois IDs como dependências. Selecione A1 e use Observe. Após GO, pressione G. A2 e A4 partem juntos depois do atraso mínimo. A1 observa quando os dois chegam. Os [atalhos](HUD_SPECIFICATION.md), a [decisão de navegação](decisions/0002-lab-navigation.md) e o [grafo de execução](decisions/0003-command-graph.md) detalham a implementação.
