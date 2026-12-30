# ADR 0012 — Objetivos, eventos, encerramento e avaliação

CU-006D · Implementação em revisão independente. Parâmetros de design provisórios.

## Contexto

A [memória](0006-observation-and-npcs.md), a [linha externa](0009-mission-clock-and-negotiation.md) e a [assistência](0011-assistance-and-evacuation.md) respondem a perguntas diferentes. O exercício deve aceitar decisões em ordens diferentes e manter o mesmo histórico nos passos de replay. Uma mudança oculta não pode alterar a interface, a disponibilidade de encerramento ou a numeração pública.

## Evidência e objetivos

Cada execução de House possui um MissionRun. O adaptador recebe a primeira detecção e a identificação por cópia de TeamKnowledge, as publicações da linha e do apoio e as ordens locais concluídas após a aplicação do efeito. O tempo vem do MissionClock e é gravado com precisão de microssegundo. Vale a ordem de publicação da simulação, inclusive nos empates. A linha avança antes do apoio e da condição no tick. O mundo valida a ordem depois do tick coincidente, conforme a ADR 0011. A apresentação nunca gera evidências.

MissionEvents aceita uma vez cada chave de origem na execução. Exemplos incluem `line/2`, `support/1`, `contact/1/identified`, `order/6`, `resolved` e `end`. Cada registro carrega origem, tipo, tempo, ID público do contato quando aplicável e detalhe. A sequência separada de deteriorações usa chave interna por pessoa e condição. Essa sequência não entra no histórico público, no contador de revisão ou no rastreador.

MissionObjectives usa regras em ordem de dependência. Uma regra tem ID único, categoria, prioridade (1 essencial), descrição pública, predecessores e listas de evidências alternativas para cada estado. A primeira ocorrência de cada fato persiste. Identificar e avaliar podem acontecer em qualquer ordem. O conhecimento avança de Unknown para Reported, Observed e Confirmed conforme a evidência, podendo saltar etapas. O progresso passa de Pending a In progress e termina em Resolved, Failed ou Unresolved at end. Uma falha tem precedência sobre uma conclusão simultânea na mesma aplicação. Dependência falha propaga falha. Evidência de conclusão recebida antes da dependência fica guardada. A linha resolvida guarda o ID do evento de resolução e cada objetivo terminal conserva a chave que o decidiu.

A configuração de treino usa cinco objetivos essenciais públicos. A criança começa como relato, a situação da esposa como desconhecida. Observe associa um papel a um ID público. Assess confirma a condição. A primeira avaliação de ferimento vincula o objetivo de assistência a uma pessoa e o de entrega à mesma pessoa. O exercício jogável tem um único ferido reportado. Outras pessoas continuam com registros e totais independentes. O treino admite acordo pela linha ou cooperação de um suspeito identificado no mapa como alternativas para resolução da crise. A voz permanece independente das identidades do mapa. Esses vínculos são convenções do exercício.

## Proteção e passagem

Uma pessoa saudável precisa de identidade civil observada, condição Healthy avaliada e cooperação confirmada por Talk. A escolta confirma proteção ao concluir na área segura. Nenhuma ação desse percurso solicita, atribui ou consome apoio. Para um ferido, chegada após assistência permite Evacuate com apoio disponível. Só a entrega concluída confirma evacuação. Ambas as saídas retiram o marcador e preservam o relatório. A prévia lê registros públicos, geometria e reservas. A execução confirma os estados reais, inclusive a chegada física.

Interromper Escort libera a reserva da ordem e conserva o ponto físico. Ao validar Close, um contato visível ou o último ponto público de uma escolta interrompida dentro do vão com folga impede o fechamento. A mesma proteção vale durante a execução. Uma mudança privada não libera nem cria a restrição. Reencontro atualiza o ponto e escolta concluída limpa a marca. A consequência conservadora é precisar recuperar o contato se a última posição confirmada continuar no vão.

## Encerramento e política de divulgação

O fim de uma rodada, a chegada do apoio e o acordo deixam a missão aberta. O jogador decide quando encerrar. Antes do início ou durante uma transação, o pedido é recusado. O encerramento normal exige todos os essenciais resolvidos. A confirmação explícita de End early permite encerrar com pendências ou falhas, inclusive em pausa. Isso permite continuar ajudando outras pessoas depois de uma perda. A falha é classificada no fechamento. Não há encerramento automático que possa denunciar um prazo privado.

CommandPlan bloqueia novos comandos e encerra as ordens pendentes em um lote de cancelamentos, liberando reservas antes dos sinais. Um Reset solicitado pelo ouvinte tem prioridade. O relógio final deixa de avançar. MissionRun fecha objetivos e históricos e calcula uma única avaliação. As leituras devolvem cópias profundas. O relatório dura até Reset ou saída do exercício.

O relatório lista apenas contatos descobertos, últimas confirmações e eventos públicos. Dados ausentes permanecem desconhecidos. A exceção é binária e exclusiva do encerramento. Se houve perda de vida sem nenhuma perda confirmada pela equipe, a revisão posterior informa que houve perda, sem identidade, posição, horário ou contagem. Se já existe perda confirmada, nenhum detalhe adicional é divulgado. A classificação considera a perda real mesmo sem avaliação local.

## Classificação e pesos

| Condição em ordem de precedência | Resultado | Teto |
|---|---|---|
| Perda ou falha de objetivo, crise aberta | Mission Failure | 15 |
| Perda ou falha de objetivo, crise resolvida | Adverse Outcome | 35 |
| Essenciais resolvidos com acordo externo | Peaceful Resolution | 100 |
| Essenciais resolvidos por outra via | Successful Resolution | 100 |
| Algum objetivo resolvido, assistência ou proteção | Partial Success | 65 |
| Encerramento voluntário sem esses resultados | Aborted Mission | 25 |

Os pesos configuráveis de MissionOutcome são provisórios. A soma dos pontos é normalizada pelo total de pesos, arredondada e limitada pelo teto do resultado. O tempo aparece apenas para contexto. Ferimento, violência e morte não concedem pontos.

| Dimensão | Peso | Fração aplicada |
|---|---:|---|
| Vidas | 35 | Conclusão sem perda |
| Proteção | 20 | Proporção dos objetivos de segurança concluídos. Em exercício sem esses objetivos, conclusão geral |
| Paz | 15 | Acordo externo confirmado |
| Assistência | 12 | Metade por assistência e metade por entrega |
| Objetivos | 10 | Proporção resolvida |
| Recursos | 4 | Uso do apoio com entrega confirmada |
| Informação | 4 | Proporção de objetivos com evidência confirmada |

O relatório registra os componentes, motivos e teto. Não há bônus por velocidade, repetição ou número de pedidos. Escadas com escolta, cenário narrativo, briefing, variação e playtest integral permanecem para a CU-006E.
