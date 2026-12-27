# Sistema de comandos
## Contrato
Order: id, actor_id/group_id, action_kind, target_id, earliest_start, duration, dependency_ids, condition, sync_group, state, failure_reason. O laboratório já possui subconjunto (id, actor, action, delay, duration, after e state). Os demais campos são evolução planejada.
Draft → Waiting → Active → Done / Failed / Cancelled. GO inicia relógio de simulação conjunto. Dependências completadas liberam ações; apenas uma ação exclusiva ativa por agente. Ordens de grupo expandem para IDs estáveis; validação evita dependências cíclicas, recursos incompatíveis e destinos indisponíveis. Pausar congela relógio e movimento. Cancelamento explícito deve resolver dependências sem deadlock. Replanejar por alteração versionada, nunca apagar progresso silenciosamente.
## Exemplo abstrato
A1 Move, A2 Observe, A3 Hold; após Move concluído, A1 Interact; todos sincronizam no mesmo GO. O HUD indica esperando / executando / concluído / impedido. Sem sequências operacionais reais.
## Próximos passos
CU-003: modelos tipados de ordem e estado, grupos, validação, testes de ciclos, atrasos, conflitos, cancelamento e falhas. CU-004: timeline por agente, edição e fila de eventos, prévia de comandos. Controle manual P1 suspende/reconcilia ordens do agente selecionado sem interromper os outros.
