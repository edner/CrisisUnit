# ADR 0007 — Orientação e visão no laboratório

**CU-005R • 2026-12-28 • Direção aprovada pelo proprietário, parâmetros em avaliação**

## Contexto

Em `5ac5d24`, A2 em `(-2.5, 3.5)` perdia C1 em `(3, 2)` apesar do corredor livre. Havia 5,70 unidades entre ambos e o limite circular era 4,5. O modelo também detectava pelas costas e o visor apontava sempre para a câmera. Esta decisão substitui o alcance e a ausência de orientação da [ADR 0006](0006-observation-and-npcs.md). A memória compartilhada e o isolamento do estado privado continuam vigentes.

## Decisão

Cada agente tem um vetor unitário no plano X/Z. A orientação determina o que o agente percebe mesmo sem seleção. A sessão guarda a direção no início de cada Move ou Face. A posição e a direção são funções do tempo da ordem. A renderização interpola a pose, enquanto as descobertas ocorrem nos instantes do scheduler, inclusive durante um giro.

- Move acompanha a polilinha. Cada trecho alinha o corpo pelo giro mais curto em até 0,25 s, limitado pela duração do trecho. O último rumo permanece na chegada.
- Face é uma ordem de 0,4 s sem deslocamento. Registra um ponto do mapa. Um grupo usa o mesmo ponto e cada integrante calcula sua direção a partir da própria posição. O ponto permanece fixo mesmo se o contato sair de vista. Editar a fila revalida as origens projetadas antes de publicar o lote. Pausa congela a pose e interrupção explícita conserva a direção alcançada.
- `LabMap.sight` testa o ângulo e a interseção com blocos. No laboratório, a distância sozinha nunca oculta uma pessoa. A até 60° do eixo, a visão é frontal. Acima de 60° até 90° em cada lado, é periférica. Atrás ou com obstrução, o contato fica oculto para esse agente. A mesma posição conta como frontal. Os ângulos são parâmetros de jogo.
- `TeamKnowledge` reúne fontes frontais e periféricas. A periferia detecta e acompanha posição, preserva perfis já conhecidos e não revela novas reações. Observe e Talk exigem visão frontal própria. Perder a última fonte em qualquer faixa congela o último relato. Não existe consulta da HUD a NPCs privados.
- A frente é indicada pelo visor e por uma pequena seta projetada no chão. A mochila identifica as costas. O jogo não desenha setores de visão.

## Consequências

A equipe pode descobrir mais contatos num corredor aberto e pode perder contato ao virar sem sair do lugar. As verificações de [visão e orientação](../TESTING.md#cu-005r-agent-facing) cobrem esses casos, inclusive com passos de simulação diferentes. Um mapa externo maior poderá motivar uma avaliação de redução gradual de detalhes à distância e de especialistas de observação. Esta versão não introduz penalidades externas nem novas unidades.
