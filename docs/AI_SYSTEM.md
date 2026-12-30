# NPCs e informação parcial

## CU-006D · Evidência pública e consequências

O exercício jogável de House usa papéis de teste para a criança e a esposa. Um papel só se associa a um ID público após identificação frontal. O relato inicial não cria marcadores. A confirmação de cooperação permanece distinta de condição, proteção e evacuação. A seleção de Escort lê apenas o relato. A execução valida também o papel, a cooperação e a condição reais. A pessoa continua no último ponto confirmado se a ordem for interrompida.

Os prazos do exercício médico original continuam nos testes. No novo treino há um ferido reportado e os papéis saudáveis permitem praticar proteção. Uma piora privada gera histórico separado, sem atualização do rastreador. No fechamento, uma perda ainda desconhecida pode ser informada apenas como fato agregado conforme a [política da ADR 0012](decisions/0012-mission-outcomes.md).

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

## CU-006C — Condição privada e confirmação

Em House, o exercício começa com uma declaração de possível ferimento sem ID, contagem ou localização. A primeira detecção e Observe mantêm a condição em Unknown. Assess confirma a condição em um instante de missão. Assist confirma a estabilização. A última condição conhecida conserva sua própria hora mesmo que o contato volte a ser avistado. O término de uma escolta registra chegada. A evacuação confirmada retira o marcador e conserva o resultado para consulta por N. Um acordo na linha ou um Talk concluído não atende a pessoa.

Os tempos seguintes são parâmetros fictícios privados do exercício. Sem intervenção, o primeiro participante passa de Injured a Critical aos 45 s e a Deceased aos 105 s. O segundo muda aos 90 e 180 s. A configuração usa durações em ticks, com 10 ticks por segundo. Nenhum prazo aparece na HUD. Uma pessoa sem resposta não conclui Talk. Só uma avaliação confirma a condição. O estado comportamental, as reservas de assistência e a saída permanecem independentes. [Testes de privacidade](../game/tests/test_assistance.gd) comparam cenários ocultos, falhas de contato e reavaliação.

## CU-006B

A percepção exige coincidência de pavimento antes do teste de visão. O relatório guarda o andar do último avistamento, a posição e as fontes confirmadas. Apenas uma nova observação atualiza o registro. Um marcador antigo não autoriza Talk. Uma porta aberta permite detecção passiva e continua sujeita a orientação, paredes e móveis.

Na residência, o perfil móvel circula dentro do escritório. O relógio de missão mantém a rota e a negociação enquanto o jogador olha outro andar. [Inspect](decisions/0010-residence.md) usa a mesma projeção de conhecimento da equipe. O movimento dos olhos é temporário e a identificação depende da amostra final.

## CU-006A

A [ADR 0009](decisions/0009-mission-clock-and-negotiation.md) amplia o laboratório com um exercício de linha externa e deslocamento autônomo. As posições da tabela anterior são as iniciais. O relógio usa passos globais de 100 ms, inclusive depois da última ordem. O tempo de rodada e a amostragem de movimento dos agentes continuam separados.

### Movimento e percepção

Aos 15 s, o civil leste inicia um percurso de ida e volta entre (3, 2) e (3, −1,5). Move-se até 0,1 unidade por passo, verifica o mapa e descansa por três ou quatro segundos conforme a semente. Na vista inicial o muro interrompe a visão dos agentes. A posição, reação, identidade e horários da última amostra ficam congelados. O retorno recupera o mesmo ID. Apenas uma observação frontal válida identifica o perfil.

Moving e Resting admitem Talk local. A comunicação suspende a caminhada. Interromper restaura o estado anterior e concluir com sucesso encerra o contato conforme a tabela anterior. Uma nova partida durante uma conversa, uma conclusão fora dela e outra resolução são rejeitadas. Os marcadores permanecem sem colisão com rotas de agentes.

### Linha externa

O exercício simula Mira, negociadora externa, e Ari, uma voz sem posição no tabuleiro. O sorteio local define a disposição inicial, a possibilidade de recusar a primeira conexão e a resistência a um acordo final. Uma pessoa reage somente às mensagens entregues e ao silêncio percebido na linha. Agitação, confiança, abertura ao diálogo e estabilidade são parâmetros privados de ficção. Nenhum representa diagnóstico ou previsão de violência.

| Evento | Efeito |
|---|---|
| Call ou Reconnect | Offline, Interrupted ou Lost → Calling. Após um segundo, conexão aberta ou recusada. |
| Send | Open → Waiting. Uma única resposta é esperada após dois segundos. O prazo arredonda para o próximo passo. |
| Keep talking | A primeira aceitação reduz agitação e aumenta confiança e abertura. |
| Ask for information | Pode produzir uma declaração sem confirmação. O conhecimento da equipe permanece independente. |
| Offer assistance | Pode gerar compromisso parcial. Aceitar uma oferta não confirma atendimento. |
| Seek agreement | Exige compromisso e disposição compatíveis. Mesmo com progresso, a pessoa pode recusar. Agreed encerra a linha uma vez. |
| Repetição ou recusa | O mesmo benefício não se acumula. A pressão pode elevar agitação, reduzir estabilidade e resultar em Lost. |
| Interrupt | Descarta a resposta pendente sem desfazer o que foi dito. Reconnect conserva o histórico. |
| Silêncio | Trinta segundos de simulação em Open sem mensagem levam a Lost. A pausa conserva o saldo. |

O relatório público registra eventos em ordem, falas com tempo de missão, estimativas da última resposta, declarações e compromissos. A estimativa só muda ao ouvir uma resposta. O teste de negociação não cria contatos de mapa, objetivos ou consequências médicas. A integração do elenco da [missão](missions/001_FRACTURED_TRUST.md) permanece futura.
