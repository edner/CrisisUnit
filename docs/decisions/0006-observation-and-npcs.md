# ADR 0006 — Observações da equipe e estado privado dos NPCs

**Proposta para revisão do proprietário • CU-005 • 2026-12-28**

Base avaliada em `b370245`, após o [PR #9](https://github.com/edner/CrisisUnit/pull/9). Este documento descreve uma proposta. O laboratório atual ainda trata Observe como uma ação temporizada.

## Problema

A câmera ortográfica mostra o tabuleiro inteiro. Para que observar mude uma decisão, mover a câmera, consultar uma rota ou abrir o inspetor deve revelar apenas o que a equipe já descobriu. A mesma sequência de ações deve produzir os mesmos registros ao pausar, redirecionar ou mudar o tamanho do quadro.

## Decisão proposta

Usar GDScript tipado, objetos de domínio sem nós de cena e a rodada da [ADR 0003](0003-command-graph.md). A [ADR 0005](0005-live-command.md) permanece válida para ambos os modos. A sessão liga os seguintes elementos.

| Elemento proposto | Responsabilidade |
|---|---|
| `NpcState` | Manter ID interno estável, papel, posição, estado e parâmetros privados sorteados na criação do cenário. Receber apenas estímulos percebidos e interações válidas. |
| `ObservationQuery` | Consultar a posição amostrada do agente e a geometria de `LabMap`. Calcular alcance e oclusão, sem mutar a simulação ou consultar câmera, FPS ou seleção. |
| `TeamKnowledge` | Registrar descobertas, consolidar fontes e devolver cópias de `ContactReport`. Atribuir IDs públicos consecutivos somente na primeira descoberta. |
| `LabSession` | Validar intenções, associar o alvo público à ordem por ID estável e aplicar os efeitos do lote confirmado. Limpar as associações no término ou Reset. |
| Cena, mapa e HUD | Consumir apenas relatórios públicos para desenhar, selecionar ou detalhar NPCs. O inspetor continua lendo da ordem o progresso e o motivo público do término. |

Cada relatório contém ID público, posição observada, fonte, rodada, instante da observação, confiança e descrição observável. O número total de NPCs, IDs internos, semente, estresse, papéis ocultos e decisões futuras ficam fora da interface. Nem sombras, cliques, prévias de rota, ícones, mensagens de erro ou histórico público devem denunciar um contato desconhecido. Para a primeira versão, os NPCs são marcadores sem colisão com as rotas. Essa simplificação evita que um caminho bloqueado revele alguém atrás de uma parede.

## Tempo e consistência

1. Na criação, um gerador local usa a semente do cenário e a ordem estável de IDs internos. Sorteia uma vez por personagem, sem consumir aleatoriedade por quadro, consulta ou tentativa rejeitada.
2. O scheduler amostra o mundo nos instantes definidos pela [ADR 0003](0003-command-graph.md). A amostra de posição usada apenas para desenhar o fim de um quadro não publica observações. Uma pausa suspende os efeitos temporais. Uma nova rodada preserva o conhecimento e distingue tempos iguais pela dupla `(round_id, elapsed)`.
3. A validação de rascunhos, edições, comandos Live e partidas conjuntas não modifica NPCs. Só o lote aceito pode iniciar uma interação. Uma ordem de comunicação identifica um único agente e um único contato confirmado. Reservar o contato no plano impede duas conversas simultâneas. Validar o conjunto candidato antes de publicar qualquer reserva. Cancelamento, falha, remoção ou término liberam a reserva.
4. Ao concluir ações no mesmo instante, primeiro consolidar posições e estados, depois calcular as observações sobre uma única imagem lógica do mundo. Agrupar por contato, ordenar por ID estável e desempatar fontes pelo menor ID de agente. Publicar o lote antes dos sinais externos. Repetir a avaliação no mesmo instante não duplica efeitos, que são identificados pelo ID da ordem e pela transição.
5. Uma observação válida sem descobertas termina em `DONE`. Uma observação interrompida não revela nada. Revalidar a comunicação na partida e nos instantes de simulação. Se o agente perder o contato, encerrar com `FAILED` e causa pública `Contact unavailable`. Manter as regras de cascata e liberar a interação sem atribuir sucesso.
6. Reset limpa relatórios, reservas, IDs públicos e registros da partida. A mesma semente e as mesmas entradas restauram o mesmo cenário. Tab, GO e Resume conservam os registros prévios.

## Consequências e escopo

A consulta baseada no tabuleiro permite testes headless e uma apresentação independente da câmera. O custo inicial é manter duas representações pequenas, o mundo e as informações disponíveis à equipe. O [desenho de comportamento](../AI_SYSTEM.md) propõe uma cena de verificação, estados e critérios de aceite. A CU-006 tratará objetivos, saída e relatório. A CU-007 avaliará a legibilidade da timeline e o histórico recolhível. Controle manual continua em CU-009.
