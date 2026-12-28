# ADR 0008 — Cobertura contextual no laboratório

**CU-005C • Protótipo para avaliação do proprietário • 2026-12-28**

## Problema

Em `d284bbb`, ao parar na quina oeste, A1 mantinha a última direção de Move. F permitia virar, mas faltavam uma posição ancorada à parede e uma forma de observar a abertura sem trocar de célula. Para um grupo, também faltava antecipar onde cada integrante terminaria.

## Referências de interação

A [análise de Full Spectrum Warrior pela Kikizo](https://games.kikizo.com/news/200405/047.asp) descreve uma indicação de destino por integrante. O [manual de Company of Heroes](https://cdn.akamai.steamstatic.com/steam/apps/4560/manuals/COH_STEAM_MG_UK_HR_V6.pdf) diferencia a indicação de destino da indicação de cobertura já ocupada. A decisão para Crisis Unit é mostrar a prévia antes do clique e distinguir o estado de cada agente depois da chegada. Os arranjos, as poses e os sinais abaixo são convenções originais do laboratório.

## Decisão

1. Cover é explícito. Uma passagem junto à parede ou um Move normal continuam livres. Z escolhe a parede. O laboratório projeta o clique na superfície visível ou no chão próximo. A seleção de uma borda considera até 0,8 unidade e usa a origem prevista do primeiro agente para desempatar.
2. A prévia usa a geometria pública, as posições dos agentes e as reservas da fila. Nenhum NPC privado participa. O domínio revalida os destinos no clique e em cada edição, respeitando a ordem de seleção. Uma posição bloqueada ou uma parede curta demais impede a submissão inteira. O jogo nunca troca a formação silenciosamente.
3. Um agente pode escolher Stand ou Low. Pair usa duas posições na parede e até duas de apoio. Line distribui as posições pela mesma borda. Cada agente recebe uma ordem na própria fila. A transação é atômica. A partida simultânea no planejamento continua sendo uma escolha com B. Cada chegada depende da duração da rota.
4. A ordem usa a rota da CU-002 e o relógio da CU-003. A acomodação final dura 0,25 s e pode ocorrer no lugar. Só a conclusão cria a postura persistente. Face e Hold preservam a posição. Move ou novo Cover a liberam na partida. Uma parede removida invalida a rota mesmo se o chão continuar livre.
5. O escudo indica vínculo com a parede. A consulta `protected_from` verifica se o segmento até a origem de um evento simulado encontra a parede associada. Support e o agente exposto durante a observação não recebem proteção pelo vínculo. O laboratório não tem simulação de disparos, dano ou fogo de apoio.
6. A posição principal perto de uma extremidade pode deslocar temporariamente o ponto de observação sem mudar a célula ocupada. A sessão verifica a passagem livre do ponto e mantém o teste de oclusão até cada contato. Observe identifica na amostra final antes do retorno. Perder todas as fontes restaura o fantasma. A interrupção recolhe o agente e preserva somente a informação já adquirida. A câmera nunca revela uma pessoa.

## Limites

O protótipo distribui destinos. A navegação entre eles mantém os obstáculos e as reservas de destino da CU-002. O modelo visual usa peças simples. A [proposta de inspeção de aberturas](../GAME_DESIGN.md#proposta-para-portas) dependerá de portas funcionais e de decisão do proprietário.
