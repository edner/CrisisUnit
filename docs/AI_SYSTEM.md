# NPCs e informação parcial

## Diretrizes do projeto

Personagens usam estados finitos, eventos fictícios e variação reproduzível por semente. Civis e suspeitos têm comportamentos distintos. Cada observação tem fonte e confiança. Um NPC só reage ao que percebeu ou recebeu por um evento do cenário. A posição de agentes fora da sua percepção permanece desconhecida. A equipe executa ordens válidas, informa bloqueios e cancelamentos e conserva os objetivos definidos pelo jogador. O jogo funciona sem LLM ou serviço externo.

## CU-005 e CU-005R — Modelo híbrido e orientação

A [ADR 0006](decisions/0006-observation-and-npcs.md) separa estado privado, conhecimento da equipe e apresentação. A pergunta para o playtest é se o jogador muda seu plano ao obter uma informação nova.

### O que o jogador sabe

- **Desconhecido.** Nenhum marcador, contagem, nome ou alvo disponível antes do primeiro avistamento.
- **Detectado.** Qualquer agente pode descobrir uma pessoa automaticamente. Todas as fontes compartilham um único ID público. A interface mostra `Unknown` e os agentes com visão, sem revelar o perfil.
- **Identificado.** Observe exige 1,2 s para identificar. Em uma quina no modo Live, segurar Peek prolonga a exposição até soltar. Soltar antes do tempo mínimo preserva apenas as informações já adquiridas. Ao completar a observação, o agente identifica as pessoas na visão frontal de quem observou. O perfil fica na memória da equipe e a reação visível é atualizada enquanto houver alguma fonte frontal. Uma ação cancelada não revela detalhes novos.
- **Última observação.** Quando o último agente perde a visão, resta uma silhueta translúcida com a posição e a pose do último instante visível. O marcador recebe um ponto de interrogação. O painel indica `Last seen`, rodada e tempo. Mudanças ocultas não alteram esse registro. O fantasma não pode receber Talk. Qualquer agente que recupere a visão restaura automaticamente o contato com o mesmo ID.

### Para onde o agente olha

Move alinha o agente aos trechos da rota. Ao parar ele mantém a última direção. Face permite virá-lo no lugar. A [ADR 0007](decisions/0007-agent-facing.md) define o modelo angular do laboratório, sem limite de distância.

| Ângulo em relação à frente | Informação disponível com linha livre |
|---|---|
| 0° a 60° inclusive | Presença, posição e reação observável. O próprio agente pode identificar com Observe e conversar com Talk. |
| Acima de 60° até 90° inclusive | Presença e posição. Uma identidade já conhecida permanece disponível. A periferia sozinha não revela novas reações. |
| Acima de 90° | Nenhuma nova informação desse agente. Se a equipe inteira perder o contato, fica o fantasma. |

A posição coincidente é frontal. Um segmento que toca um obstáculo também fica bloqueado. A câmera e a seleção não modificam a percepção. A amostra de referência é a da simulação, nas transições e nos passos de 1/60 s, para que a memória não dependa da cadência de renderização.

### Exemplo no laboratório

O laboratório usa os quatro agentes atuais, duas áreas e quatro personagens fictícios. As coordenadas usam `(x, z)` com ponto decimal. Os nomes da tabela servem ao teste interno. A interface atribui números de contato conforme as descobertas.

| Área | Civil | Suspeito |
|---|---|---|
| Oeste | C1 em `(-2, -2.5)` | S1 em `(-3, -3)` |
| Leste | C2 em `(3, 2)` | S2 em `(3, -2.5)` |

| Posição e direção do agente | Contatos vistos por ele | Por quê |
|---|---|---|
| A2 em `(-2, 2)`, rumo inicial | Nenhum | Bloco central à frente e civil do leste atrás |
| A2 em `(-4, -2)`, rumo `(0, -1)` | Suspeito oeste frontal, civil oeste e suspeito leste periféricos | O corredor ao leste está livre |
| A3 em `(0, 2)`, rumo `(1, 0)` | Civil leste frontal | O bloco a leste oculta o suspeito |
| A2 em `(-2.5, 3.5)`, voltado a `(3, 2)` | Civil leste frontal | Linha livre de cerca de 5,70 unidades até o marcador público C1 |

No início, A3 e A4 já detectam juntos o civil do leste. Ele recebe o marcador público C1. Ao mover A2 até `(-4, -2)`, o suspeito a oeste ganha o ID público C2. Observe identifica esse suspeito. O civil oeste e o suspeito leste, C3 e C4 na interface, continuam sem identificação até uma observação frontal. Ao voltar, A2 deixa três fantasmas se ninguém mais os vê. O [roteiro de validação](TESTING.md#cu-005r-agent-facing) cobre o giro sem deslocamento.

### Comunicação

A ação `Communicate` aparece como Talk. O jogador escolhe um único agente com visão frontal do contato. É possível conversar com uma pessoa ainda sem perfil identificado. O plano reserva o contato e revalida a visão do agente ao iniciar e durante a interação de 1,2 s. A primeira versão limita a duas as conversas necessárias por personagem para permitir uma solução pacífica. A semente padrão é 5. A variação de estresse é definida no início e Reset repete o sorteio.

| Estado | Evento | Próximo estado ou efeito |
|---|---|---|
| `Unaware` ou `Concerned` | Início de conversa validado | `Communicating`. Guardar o estado anterior |
| `Communicating` | Cancelamento ou perda de contato | Restaurar o estado anterior. Não consumir a resposta nem avançar o progresso |
| `Communicating` | Civil conclui a conversa | `Compliant`. Confirma que aceita assistência |
| `Communicating` | Suspeito com estresse elevado na primeira conversa concluída | `Concerned`. Solicita novo contato. A ação terminou com sucesso, a situação ainda está aberta |
| `Communicating` | Suspeito com estresse baixo ou segunda conversa concluída | `Compliant`. Aceita a resolução |
| `Compliant` | Acordo confirmado | `Resolved` no mesmo lote. Registrar uma única resolução pacífica |
| `Resolved` | Nova tentativa | Impedir duplicação. Preservar o resultado |

`Moving` fica reservado para o deslocamento de NPCs na saída da CU-006. Em CU-005, `Resolved` encerra a interação do personagem. A avaliação da missão pertence à CU-006.

### Limites do laboratório

Os quatro personagens ficam em posições fixas e não bloqueiam rotas. Os testes mudam a posição e a reação de um NPC fora de vista para verificar que não há vazamento. A cena jogável produz perdas de visão e reencontros ao mover os agentes. A saída dos NPCs, os objetivos e o relatório de missão ficam na CU-006.
