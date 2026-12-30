# ADR 0011 — Assistência, apoio externo e evacuação

CU-006C · Implementada em House para revisão independente

## Contexto

Uma declaração pode motivar a busca de uma pessoa. O estado dela pode mudar antes do contato, inclusive enquanto a linha externa está ocupada. A chegada do apoio, o fim da assistência e a saída da pessoa precisam de evidências distintas. O exercício usa tempos fictícios de jogo.

## Decisão

Manter a ordem temporal da [ADR 0009](0009-mission-clock-and-negotiation.md). CommandPlan consome o delta. LabCrisis recebe os índices do MissionClock, avança linha, apoio e condições e só então percorre as rotas privadas. Um prazo de condição coincidente com o término de Assist vence antes da validação final. Pausa suspende o avanço em todos os canais. Uma revisão ou cancelamento explícito pode alterar o plano durante a pausa.

| Dono | Contrato |
|---|---|
| Health | Healthy → Injured → Critical → Deceased, com dois prazos em ticks. Assist pode levar Injured ou Critical a Stabilized. Os dois estados finais persistem até Reset. |
| CareState | Guarda assistência e evacuação em eixos separados, com uma ordem ativa por pessoa. Um término exige o mesmo ID. Cancelar a entrega devolve a pessoa à área de saída. |
| MedicalSupport | Uma solicitação por missão ativa. Requested → En Route → Available. Evacuate ocupa o recurso em Assigned. Interrupção o libera, sucesso registra Completed. A mesma equipe pode atender outra pessoa sem um segundo deslocamento. |
| MedicalOrders e LabSession | O lote candidato reserva o ID público entre Talk e as quatro ações locais. Uma única evacuação pode estar pendente. Só publicar as reservas depois de validar todo o lote, as rotas, portas e patamares. Liberar em remoção, cancelamento, falha ou conclusão. |
| TeamKnowledge | Conservar a declaração sem associação a um ID. Registrar condição e hora apenas por Assess ou Assist concluídos. Registrar chegada e evacuação separadamente. Só a saída confirmada suprime definitivamente a silhueta. |
| ResidenceLayout e ResidenceExercise | Separar geometria, portas, pontos iniciais dos agentes e áreas públicas dos locais e prazos privados. Os dois pavimentos preservam a [ADR 0010](0010-residence.md). |

A HUD consulta cópias dos relatos, a ordem pública e a disponibilidade de apoio. A prévia de uma ação usa apenas essas informações, a geometria e a equipe. Na execução, a validação exige origem confirmada próxima, visão frontal do agente e mesmo andar. Uma falha não atribui condição nova ao relato. A [memória da equipe](0006-observation-and-npcs.md) pode estar desatualizada até uma nova avaliação.

Escort usa MoveRoute, inclusive para bloquear Close sobre a rota. A pessoa acompanha a posição confirmada do agente e a apresentação desloca apenas a silhueta. Sem reserva de destino por NPC oculto. Após interrupção, ambos ficam na última posição amostrada. Uma entrega concluída conserva o registro público para consulta.

## Consequências

Cada etapa local precisa da confirmação anterior. Não se pode reservar a pessoa para toda a sequência antecipadamente. A sincronização com outras filas permanece disponível. Solicitar apoio segue a linha externa como ação de missão, sem ocupar um agente ou alterar o GO. Usar o scheduler e a percepção existentes preserva as regras de pausa, cancelamento e replay.

O protótipo tem duas áreas no térreo. Não há escolta pela escada nem previsão de portas futuras. A planta definitiva, a configuração narrativa e o playtest da missão ficam na CU-006E. A [matriz de validação](../reviews/CU-006C_TECHNICAL_REPORT.md) registra as evidências e limites.

## Adendo CU-006CR

A prévia e a submissão de Care simulam a mesma edição antes de publicar reservas. Escort testa o centro de cada área no andar atual com as regras do plano, inclusive portas, patamares, ocupantes visíveis e destinos reservados. Vence a rota válida mais curta, com desempate pela ordem das áreas na planta. Uma edição que muda a origem de uma ação local pendente precisa respeitar andar, alcance e linha de visão até a última posição pública. A execução continua responsável pela confirmação.

Em House, a indicação de chamada vem da ordem ativa do agente. Enquanto a condição pode mudar privadamente, a equipe só publica resultados confirmados de diálogo. Uma tentativa sem resposta ocupa o intervalo normal de 1,2 s e não substitui uma avaliação. O laboratório mantém o comportamento anterior.

O [backlog de continuidade](../BACKLOG.md#cu-006cr-follow-up) registra a separação futura entre área segura e entrega médica, a ocupação de portas, a transição entre pavimentos e a modularização.
