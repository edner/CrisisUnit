# ADR 0008 — Cobertura contextual no laboratório

**CU-005C • Protótipo para avaliação do proprietário • 2026-12-28**

## Problema

Em `d284bbb`, ao parar na quina oeste, A1 mantinha a última direção de Move. F permitia virar, mas faltavam uma posição ancorada à parede e uma forma de observar a abertura sem trocar de célula. Para um grupo, também faltava antecipar onde cada integrante terminaria.

## Referências de interação

A [análise de Full Spectrum Warrior pela Kikizo](https://games.kikizo.com/news/200405/047.asp) descreve uma indicação de destino por integrante. O [manual de Company of Heroes](https://cdn.akamai.steamstatic.com/steam/apps/4560/manuals/COH_STEAM_MG_UK_HR_V6.pdf) diferencia a indicação de destino da indicação de cobertura já ocupada. A decisão para Crisis Unit é mostrar a prévia antes do clique e distinguir o estado de cada agente depois da chegada. Os arranjos, as poses e os sinais abaixo são convenções originais do laboratório.

## Decisão

1. Cover é explícito. Uma passagem junto à parede ou um Move normal continuam livres. Z escolhe a parede. O laboratório projeta o clique na superfície visível ou no chão próximo. A seleção de uma borda considera até 0,8 unidade e usa a origem prevista do primeiro agente para desempatar.
2. A prévia usa a geometria pública, as posições dos agentes e as reservas da fila. Nenhum NPC privado participa. O domínio revalida os destinos no clique e em cada edição, respeitando a ordem de seleção. Uma posição bloqueada ou uma parede curta demais impede a submissão inteira. O jogo nunca troca a formação silenciosamente.
3. Cada quina compatível admite um Stand e um Low na mesma célula. Em Pair, os dois primeiros compartilham essa posição. Os outros dois ficam em pontos de apoio separados. Longe da quina, Pair usa dois pontos frontais. Line distribui destinos distintos pela borda. Um agente pode entrar depois com Cover se a altura complementar estiver livre, inclusive na extremidade de uma Line. A regra também vale quando o primeiro chegou com Move e já ocupa a célula. Isso por si só não dá proteção. Um novo Move exige um destino livre.
4. Cada agente conserva a própria fila. A submissão do grupo é atômica. B permite combinar partidas, e a duração de cada rota define a chegada. Cada Cover reserva o ponto e a postura na fila. Na quina, o agente assume a altura ao alcançar a célula. A proteção depende de completar a acomodação de 0,25 s. Cancelar antes de chegar libera a reserva. Cancelar durante a acomodação mantém a posição e a altura alcançadas. Face e Hold mantêm o vínculo. Move ou novo Cover o liberam na partida.
5. O escudo indica vínculo com a parede. A consulta `protected_from` verifica se o segmento até a origem de um evento simulado encontra a parede associada. Support e o agente exposto durante a observação não recebem proteção pelo vínculo. O laboratório não tem simulação de disparos, dano ou fogo de apoio.
6. Cada integrante na extremidade pode deslocar temporariamente o ponto de observação sem mudar a célula ocupada. A sessão verifica a passagem livre do ponto e mantém o teste de oclusão até cada contato. Observe identifica na amostra final antes do retorno. Perder todas as fontes restaura o fantasma. A interrupção recolhe o agente e preserva somente a informação já adquirida. A câmera nunca revela uma pessoa.
7. A troca de postura é imediata e atômica para uma seleção livre, fora da pausa. A dupla troca as duas alturas em conjunto. Uma troca que ocupe uma altura reservada falha por inteiro. Durante a escolha de Cover, a troca afeta apenas os marcadores e o aviso de chegada. O corpo e a lista da equipe sempre exibem a postura real. O histórico conserva o resultado da chegada.
8. O desenho afasta ligeiramente as duas silhuetas ao longo da parede e identifica os rótulos por agente. O deslocamento visual também orienta a seleção. Rotas, oclusão, contato e proteção usam a coordenada lógica comum.
9. Em Live, pressionar Peek ou O em uma quina inicia Observe imediatamente. Menos de 0,25 s conta como toque e mantém a ordem de 1,2 s. Segurar mantém o agente exposto até soltar. A liberação usa a identidade das ordens originais e encerra o lote no relógio da simulação. Na pausa o retorno fica para a retomada. A identificação exige pelo menos 1,2 s de observação e visão frontal na conclusão. O planejamento conserva duração fixa e só uma ordem ocupa a fila de cada agente por vez na execução.

## Limites

O protótipo distribui destinos. A navegação entre eles mantém os obstáculos e as reservas de destino da CU-002. O modelo visual usa peças simples. A [proposta de inspeção de aberturas](../GAME_DESIGN.md#proposta-para-portas) dependerá de portas funcionais e de decisão do proprietário.
