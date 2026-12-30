# Game design — Crisis Unit: Tactical Command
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

## Proposta para portas

**Inspect opening** é uma ideia para avaliar quando o cenário tiver portas funcionais. A inspiração em “pie” vira uma escolha de tempo e de informação na interface. Uma porta é um objeto selecionável. O jogador pode pedir uma inspeção curta ou manter a ordem até o fim. A timeline mostra progresso e um indicador de exposição, sem desenhar o campo de visão. A duração pode aumentar o que foi observado, sem garantir que o espaço esteja vazio ou seguro.

- Porta fechada bloqueia visão. A ordem explica o impedimento sem revelar o interior. A abertura depende de uma ação separada.
- A inspeção atualiza o conhecimento aos poucos, limitada à geometria visível e à orientação do agente. Pausar congela a amostra. Cancelar recolhe o agente e conserva apenas os contatos já vistos. Se a porta fechar durante a ação, a observação termina e os relatos sem fonte viram fantasmas.
- Inspecionar nunca atravessa o limite por conta própria. O jogador decide se quer prosseguir com Move, observar outra vez ou conversar. Integrantes de apoio preservam as próprias filas. Nenhuma informação privada deve influenciar a prévia.
- Para aceitar o protótipo de portas, verificar oclusão, interrupção, mudança de estado da porta, repetição determinística, manutenção dos IDs conhecidos e ausência de travessia automática.

Esta proposta permanece fora da implementação da CU-005C.
