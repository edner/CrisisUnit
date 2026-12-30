# ADR 0009 — Tempo de missão, negociação e propriedade dos estados

**CU-006A · Implementada no laboratório**

## Problema

O fim da última ordem fecha a rodada. A crise precisa continuar, inclusive no restante do mesmo quadro. Aplicar o delta completo também a uma conversa em outro nó duplicaria efeitos e permitiria que a interface avançasse durante o planejamento.

## Decisão

A sessão liga um MissionClock opcional ao CommandPlan. Apenas CommandPlan.advance consome o delta de simulação. A rodada conserva sua origem, seu elapsed e seus eventos relativos conforme a [ADR 0003](0003-command-graph.md). A primeira ordem imediata ou GO ativa a missão. GO vazio inicia o tempo sem inventar uma ordem ou rodada. O controlador mantém o modo de entrada da [ADR 0005](0005-live-command.md). Entrar em Planning pausa inclusive sem filas. Tab não retoma. Resume preserva uma rodada aberta. Rascunhos exigem GO.

1. A rodada começa com a origem global atual. O scheduler visita os instantes das ordens e verificações de 60 Hz como antes. Um passo de crise entre dois desses instantes usa a última pose confirmada e não acrescenta uma verificação de ordem.
2. O relógio publica cada índice inteiro de 100 ms uma vez. Quando o instante coincide com uma transição, a crise recebe o passo antes da amostra e da validação de execução. O movimento autônomo atualiza a percepção. O lote de ordens ainda confirma a pose e o resultado antes dos sinais externos.
3. No fim do quadro, o alvo absoluto é o instante inicial mais o delta. Avançar até esse alvo consome somente o saldo após a última ordem. Uma pausa ou Reset de ouvinte descarta o saldo. O relógio de rodada fica no último instante da rodada encerrada. Os relatos distinguem o tempo de missão do par rodada e tempo relativo.
4. Reset limpa o relógio e recria o cenário, as reservas, o conhecimento e a linha a partir da mesma semente. O sorteio ocorre na criação. Leitura, pausa, rejeição e renderização não consomem aleatoriedade.

| Dono | Estado e limite |
|---|---|
| CommandPlan e MissionClock | Filas, origem, limites temporais e pausa. A negociação não adquire uma fila nem altera o controle de agentes. O futuro controlador manual continua consultando control_state. |
| LabCrisis e NpcState | Rota de teste, estímulos recebidos e transições validadas. O NPC em Talk suspende a caminhada. Não há colisão com trajetos de agentes. |
| Negotiation | Linha externa com uma resposta pendente, compromissos, declarações e histórico de eventos. A voz do exercício não tem posição no mapa. Não há ligação implícita com um ID visual. |
| TeamKnowledge | Descobertas e último avistamento segundo a [ADR 0006](0006-observation-and-npcs.md). Receber uma declaração não chama Observe. |
| Controlador e HUD | Encaminhar intenções, manter escolha e visibilidade do painel, apresentar cópias públicas. Nenhum temporizador de cena determina resultados. |

## Consequências

Uma resposta vence no primeiro passo de crise no prazo ou depois dele. A quantização pode acrescentar menos de 100 ms. Uma interrupção explícita descarta a resposta pendente. Pausar conserva o prazo. Uma conexão posterior preserva os efeitos já publicados. Na integração da missão será necessário definir a relação entre uma voz e uma identidade observada, além de arbitrar contato local e remoto se representarem a mesma pessoa. O laboratório exercita canais distintos. O histórico dura até Reset.
