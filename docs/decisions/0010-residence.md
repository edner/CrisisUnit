# ADR 0010 — Geometria, portas e percepção por pavimento

**CU-006B · Implementada no protótipo da residência**

## Problema

Dois agentes em andares distintos podem ocupar as mesmas coordenadas. Usar a câmera para escolher o mapa da simulação permitiria enxergar pessoas ou bloquear caminhos no outro andar. Uma porta também precisa mudar a circulação e a percepção no mesmo instante, inclusive em uma rodada com ações simultâneas.

## Decisão

A cena de residência usa a mesma sessão, as mesmas filas e o mesmo relógio do laboratório. A sessão cria um objeto Residence com dois mapas, seis estados de porta, o andar de cada agente e as inspeções em andamento. A câmera mostra um pavimento por vez. Selecionar uma vista só troca a projeção e os alvos de interação disponíveis.

1. Cada mapa deriva das divisórias, móveis fixos e portas fechadas do pavimento. Uma abertura ou fechamento concluído substitui o mapa afetado. A [navegação](0002-lab-navigation.md) aplica a folga do corpo. A visão usa os volumes originais. A apresentação acompanha o mapa publicado e conserva o enquadramento.
2. A sessão valida origens, rotas e reservas de todas as filas candidatas antes de aceitar a edição. Uma porta admite uma mudança pendente. Fechar exige o vão livre de agentes e de rotas que o atravessem. Aberturas futuras não concedem passagem antecipada.
3. A escada liga dois patamares. A transferência ocupa uma fila até a conclusão e deve encerrá-la. O patamar de chegada fica reservado inclusive contra trajetos que poderiam ser interrompidos sobre ele. Pausa mantém a origem. Cancelamento libera a reserva. A conclusão muda o pavimento e encerra a cobertura anterior.
4. Inspect usa uma posição temporária de observação e uma direção interpolada em tempo de simulação. O corpo permanece no lugar. A identificação exige visão frontal na amostra final. Um fechamento simultâneo tem prioridade sobre essa amostra. A interrupção preserva apenas o conhecimento já obtido.
5. O andar do NPC é privado. [TeamKnowledge](0006-observation-and-npcs.md) considera fontes do mesmo andar e grava o pavimento no avistamento público. A ausência de fontes congela a última informação. A [linha externa](0009-mission-clock-and-negotiation.md) independe da vista, do agente escolhido e do acesso ao cômodo.

## Consequências

A planta e os móveis fixos são conhecidos desde o início. Ocupantes desconhecidos não interferem nas prévias. O custo de reconstruir um mapa pequeno e sua vista ocorre nas transições de porta. Avaliar atualizações incrementais se o cenário crescer. Rotas contínuas entre pavimentos, transferências em grupo e planos que dependam de uma porta ainda fechada exigiriam previsão de geometria e reservas temporais adicionais.
