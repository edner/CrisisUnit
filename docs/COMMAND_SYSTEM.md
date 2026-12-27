# Sistema de comandos
## Contrato
Order: id, actor_id/group_id, action_kind, target_id, earliest_start, duration, dependency_ids, condition, sync_group, state, failure_reason. O laboratório já possui subconjunto (id, actor, action, delay, duration, after e state). Os demais campos são evolução planejada.
Draft → Waiting → Active → Done / Failed / Cancelled. GO inicia relógio de simulação conjunto. Dependências completadas liberam ações; apenas uma ação exclusiva ativa por agente. Ordens de grupo expandem para IDs estáveis; validação evita dependências cíclicas, recursos incompatíveis e destinos indisponíveis. Pausar congela relógio e movimento. Cancelamento explícito deve resolver dependências sem deadlock. Replanejar por alteração versionada, nunca apagar progresso silenciosamente.
## Exemplo abstrato
A1 Move, A2 Observe, A3 Hold; após Move concluído, A1 Interact; todos sincronizam no mesmo GO. O HUD indica esperando / executando / concluído / impedido. Sem sequências operacionais reais.
## Próximos passos
CU-003: modelos tipados de ordem e estado, grupos, validação, testes de ciclos, atrasos, conflitos, cancelamento e falhas. CU-004: timeline por agente, edição e fila de eventos, prévia de comandos. Controle manual P1 suspende/reconcilia ordens do agente selecionado sem interromper os outros.

## CU-002 — Movimento no laboratório

O clique no piso cria ordens Move em rascunho. O primeiro agente selecionado recebe a célula indicada. Na ordem de seleção, os demais escolhem o menor tempo de percurso entre as oito posições vizinhas a um intervalo de uma unidade, respeitando destinos já reservados. O botão Queue move usa as plataformas individuais. Se faltar uma rota, o HUD indica o bloqueio e o grupo inteiro mantém o plano anterior. Um agente que já está no destino planejado dispensa outro Move.

Cada agente reserva sua posição atual e os destinos de todos os seus Moves pendentes. Isso impede que outro agente planeje uma chegada onde o primeiro ainda pode estar parado, mesmo quando ambos estão selecionados. Depois que a rodada termina, os pontos desocupados ficam disponíveis para o próximo GO. Agentes ainda podem se cruzar ao longo das rotas.

Cada ordem depende da última do mesmo agente. O próximo Move começa no destino planejado anterior, inclusive quando há Observe ou Hold entre os dois. GO inicia apenas os rascunhos e preserva as ordens concluídas. Durante execução e pausa a fila fica bloqueada para edição. Reset limpa histórico, rotas e posições. Consulte a [decisão de navegação](decisions/0002-lab-navigation.md) para a relação entre distância, tempo e chegada.
