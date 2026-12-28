# NPCs e informação parcial

## Diretrizes do projeto

Personagens usam estados finitos, eventos fictícios e variação reproduzível por semente. Civis e suspeitos têm comportamentos distintos. Cada observação tem fonte e confiança. Um NPC só reage ao que percebeu ou recebeu por um evento do cenário. A posição de agentes fora da sua percepção permanece desconhecida. A equipe executa ordens válidas, informa bloqueios e cancelamentos e conserva os objetivos definidos pelo jogador. O jogo funciona sem LLM ou serviço externo.

## Proposta CU-005

**Em análise, sem implementação no jogo.** A [ADR 0006](decisions/0006-observation-and-npcs.md) define a separação entre estado privado, conhecimento da equipe e apresentação. A primeira pergunta do playtest é se o jogador muda seu plano ao receber uma observação.

### O que o jogador sabe

- **Desconhecido.** Nenhum marcador, contagem, nome ou alvo disponível.
- **Confirmado.** Ao concluir Observe, o agente revela os contatos ao alcance e sem obstáculo entre os centros. A equipe compartilha um único marcador por contato. O jogador vê a fonte, o instante e a reação observada. Uma observação simultânea por dois agentes mantém as duas fontes.
- **Última observação.** Quando todas as fontes perdem a visibilidade, a última posição fica congelada com o rótulo `Last seen`. A localização real, o estado atual e o papel privado continuam protegidos. Uma nova conclusão de Observe pode confirmar o mesmo ID novamente. Mover a câmera não atualiza o registro.

Enquanto a fonte mantém a visibilidade, a equipe acompanha as mudanças observáveis daquele contato. A descoberta inicial e a confirmação após perda exigem Observe. A proposta conserva os 1,2 s atuais da ação e usa alcance inclusivo de 4,5 unidades no plano X/Z. Um segmento que toca um obstáculo do mapa também fica bloqueado. O raio de navegação do agente afeta a rota, sem ampliar a silhueta visual da parede.

### Exemplo no laboratório

Usar os quatro agentes atuais, duas áreas e quatro personagens fictícios. As coordenadas usam `(x, z)` com ponto decimal. Os nomes da tabela servem ao teste interno. A interface atribui números de contato conforme as descobertas.

| Área | Civil | Suspeito |
|---|---|---|
| Oeste | C1 em `(-2, -2.5)` | S1 em `(-3, -3)` |
| Leste | C2 em `(3, 2)` | S2 em `(3, -2.5)` |

| Quem conclui Observe | Descobertas da consulta | Por quê |
|---|---|---|
| A2 em `(-2, 2)` | Nenhuma | C1 está no limite do alcance, atrás do bloco central |
| A2 em `(-4, -2)` | C1 e S1 | Ambos estão próximos e visíveis |
| A3 em `(0, 2)` | C2 | S2 está fora do alcance |
| A4 em `(3, -1.5)` | C2 e S2 | A equipe ganha uma segunda fonte para C2 e descobre S2 |

O jogador pode deslocar A2 depois da primeira observação vazia, observar novamente e escolher um contato para iniciar uma conversa. Ao retornar ao ponto inicial, A2 perde a visão de C1. O marcador conserva o último relato até nova confirmação.

### Comportamento proposto

A ação `Communicate` usa a fila existente. O jogador escolhe um agente que vê o contato confirmado e um alvo público. O alvo é revalidado na partida. Cada conversa produz uma resposta abstrata. O estresse inicial é privado e definido pela semente. A primeira versão limita a duas as conversas necessárias por personagem para que sempre exista uma solução pacífica.

| Estado | Evento | Próximo estado ou efeito |
|---|---|---|
| `Unaware` | Estímulo fictício percebido | `Concerned`. A câmera do jogador e a consulta de observação não alertam o personagem |
| `Unaware` ou `Concerned` | Início de conversa validado | `Communicating`. Guardar o estado anterior |
| `Communicating` | Cancelamento ou perda de contato | Restaurar o estado anterior. Não consumir a resposta nem avançar o progresso |
| `Communicating` | Civil conclui a conversa | `Compliant`. Confirma que aceita assistência |
| `Communicating` | Suspeito com estresse elevado na primeira conversa concluída | `Concerned`. Solicita novo contato. A ação terminou com sucesso, a situação ainda está aberta |
| `Communicating` | Suspeito com estresse baixo ou segunda conversa concluída | `Compliant`. Aceita a resolução |
| `Compliant` | Acordo confirmado | `Resolved` no mesmo lote. Registrar uma única resolução pacífica |
| `Resolved` | Nova tentativa | Impedir duplicação. Preservar o resultado |

`Moving` fica reservado para o deslocamento de NPCs na saída da CU-006. Em CU-005, `Resolved` encerra a interação do personagem. A avaliação da missão pertence à CU-006.

### Ordem de implementação após aprovação

1. **Conhecimento e visibilidade.** Escrever os casos da tabela, criar a consulta geométrica e os relatórios. Comparar dois mundos com dados privados distintos e observações públicas idênticas.
2. **Observe na simulação.** Integrar a conclusão da ação ao lote do scheduler. Exercitar Tab, pausas, cancelamentos, observadores simultâneos, perda de visão e nova confirmação.
3. **Estados e comunicação.** Validar reserva, conversas interrompidas, resposta por semente e resolução pacífica para ambos os papéis. Repetir a mesma sequência em Live e Planning.
4. **Apresentação e regressão.** Exibir somente relatos públicos. Verificar ausência de informações ocultas nos marcadores, cliques, prévias, erros e histórico. Repetir as 13 suítes, o replay de 400 sementes e a HUD nas três resoluções. Para os novos cenários, comparar também estados privados, relatórios e eventos em passos de 0,03 / 0,25 / 0,5 / 1 / 2 s e após Reset.

### Evidência disponível

Na base `b370245`, uma consulta exploratória em Godot 4.8 com `LabMap.route` e segmentos contra `LabMap.BLOCKS` confirmou os quatro conjuntos da tabela e o acesso às posições dos observadores. A rota de A2 ao segundo ponto levou cerca de 1,354 s no modelo de `MoveRoute`. Essas medidas validam a geometria do exemplo. A implementação e os testes de percepção, comportamento e comunicação continuam pendentes.
