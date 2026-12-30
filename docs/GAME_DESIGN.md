# Game design — Crisis Unit: Tactical Command

## CU-006D · Preservar vidas no exercício House

O treino tem quatro frentes. Proteger a criança, esclarecer a situação da esposa, atender e evacuar a pessoa ferida e resolver a crise. Assistência e entrega têm objetivos independentes. As posições são de teste. O jogador pode conversar enquanto outros agentes se deslocam. Receber uma promessa não garante a segurança de ninguém. Confirmar saúde, identidade e cooperação permite proteger uma pessoa sem consumir o apoio destinado a um ferido.

O jogador pode prosseguir mesmo depois de uma perda. **Complete mission** exige todos os objetivos essenciais. **End early** pede confirmação e preserva o que ficou pendente. A [ADR 0012](decisions/0012-mission-outcomes.md) documenta os seis desfechos, a política de divulgação e os pesos provisórios. O relógio contextualiza as consequências e não concede bônus de velocidade.

## Visão
IP original de estratégia tática em tempo real com câmera 3D ortográfica. Comandar uma crise, não acumular eliminações. Inspirado no gênero de jogos táticos clássicos sem copiar marca, interface, missões, personagens, níveis, música ou arte. O README e os mockups são referências conceituais, não compromisso de escopo.
## Pilares
1. Informação incompleta e decisões com consequências.
2. Comandos por agente ou subgrupo, atualizáveis antes/durante a execução.
3. Sincronização por dependência, condições e ponto GO, além de tempo.
4. Resolução, assistência a civis, comunicação e uso proporcional de força com avaliação de resultado.
5. Alternância entre comando e controle direto (P1), mantendo os demais agentes autônomos.
## Loop
Briefing fictício → equipe e equipamento → observar → planejar → GO → adaptar/pausar → assegurar objetivos → relatório. Não exigir reflexos para a melhor pontuação.
## Primeira missão
[Fractured Trust](missions/001_FRACTURED_TRUST.md) coloca a equipe em uma crise familiar fictícia. O jogador precisa localizar e proteger civis, obter apoio médico, assistir um ferido e buscar uma resolução pacífica. O resultado de uma conversa é apenas uma parte da avaliação. Relatos, descobertas e proteção efetiva são registros distintos. Consequências negativas permanecem abstratas.

Na [CU-006A](AI_SYSTEM.md#cu-006a), o laboratório conserva quatro agentes e quatro contatos de mapa. A equipe pode agir durante uma conversa conduzida por Mira. Em Live o tempo importa mesmo sem ordens. Planejar congela também o interlocutor e o movimento autônomo. A pessoa ouvida pode aceitar ajuda, recusar uma proposta ou encerrar a chamada. Repetir comandos não garante acordo. A [sequência B–E](../ROADMAP.md) reserva o cenário completo e a avaliação para outras entregas.

## Visão futura
Variações de abordagem discreta/dinâmica/emergencial, câmera de inspeção/microdrone fictícios, ferramentas de interação, controle manual, clima urbano e campanha com reputação. Nenhuma delas é prometida na v0.1.

## Cobertura no laboratório

A [CU-005C](decisions/0008-context-cover.md) explora uma escolha entre manter a proteção da parede e observar por um breve período. Uma nova informação pode mudar a próxima ordem. O jogador vê a distribuição do grupo antes de confirmar. Cada quina comporta um agente em pé (Stand) e um agachado (Low), mesmo que cheguem em momentos diferentes. Os agentes de apoio (Support) ocupam posições separadas. O protótipo não simula combate.

## Residência e portas na CU-006B

O jogador escolhe **House** para explorar uma residência de dois andares. A planta, as divisórias, os móveis fixos e os estados das seis portas são públicos. Cada pessoa aparece somente quando um agente a percebe. Trocar o andar exibido permite organizar a equipe sem descobrir ocupantes.

Uma porta fechada interrompe circulação e visão. **Approach** leva um agente até o lado acessível da porta. **Open** libera a passagem ao terminar. O jogador decide entre entrar com Move, conversar quando houver visão frontal ou investir tempo em **Inspect**. A inspeção dura 1,2 s e pode ser cancelada. O indicador de exposição mostra o tempo restante. O ponto de vista avança até perto do vão e retorna. A ausência de contato não garante que o cômodo esteja vazio.

O fechamento pode interromper a inspeção de outro agente. O último avistamento fica associado ao andar e ao ID descoberto. A escada leva um agente por vez ao outro pavimento. Ver [controles](HUD_SPECIFICATION.md#cu-006b-residence) e [decisões de projeto](decisions/0010-residence.md).

## Proposta para portas

A proposta da CU-005C originou a inspeção temporizada da CU-006B. Duração variável por pressão contínua e equipamentos de inspeção continuam fora do protótipo.
