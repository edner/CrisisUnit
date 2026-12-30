# CU-006A — Relatório técnico

**Implementação** · [460e4f4](https://github.com/edner/CrisisUnit/commit/460e4f42f0a46460c133e2f3c5e5418651cba231) em `feature/cu-006a-crisis-simulation`, baseada na ponta remota `4faec8563a206222a208c7bff3530a9998de5880` de `develop/holiday-foundation`. O laboratório continua como cena inicial. Esta é a verificação da implementação pelo autor da mudança.

## Resultado no laboratório

O tempo da missão continua após a última ordem e durante uma ligação sem ordens. A [ADR 0009](../decisions/0009-mission-clock-and-negotiation.md) define a ordem dos passos e a propriedade de cada estado. A [descrição da missão](../missions/001_FRACTURED_TRUST.md) separa as informações iniciais dos fatos de autoria. A linha de exercício e o contato móvel são personagens distintos.

| Evidência inspecionada | Resultado visível |
|---|---|
| [Pausa · 1152×720](../screenshots/cu-006a-paused.png) | A missão está em 6,6 s e a rodada em 0,6 s. A1 e A2 têm partidas sincronizadas. Offer assistance aparece durante a pausa com Resume disponível. |
| [Acordo parcial · 1920×1080](../screenshots/cu-006a-partial.png) | A rodada terminou em 1,8 s. A linha continua em 8 s de missão. A declaração e o compromisso estão separados. |
| [Acordo · 2560×1080](../screenshots/cu-006a-agreed.png) | Aos 10 s a resposta final fecha os comandos da linha. O histórico, a seleção e os controles da equipe permanecem disponíveis. |
| [Memória · 1152×720](../screenshots/cu-006a-memory.png) | Aos 18 s a equipe está ociosa. C1 conserva a posição de 16,8 s e Talk está indisponível. |

## Verificação executada

Godot 4.8.stable.official.6b1d9928d Standard, macOS 26.6.2, Apple M4, Compatibility. Os [comandos de reprodução](../TESTING.md#cu-006a) usam os runners do projeto.

| Verificação | Resultado |
|---|---|
| Importação, 20 suítes anteriores, duas novas e inicialização por dez frames | 22/22 sem falhas no worktree e em uma extração limpa de game/ do commit 460e4f4. |
| Auditoria do scheduler | 400 sementes × passos de 0,25, 0,5, 1 e 2 s. Zero violações e sequências de eventos idênticas. |
| Regressão de cobertura | 70 combinações de altura, resultado e passo. |
| Replays da crise | Sementes 0–15 com passos de 0,016, 0,03, 0,25, 0,71, 2 e 30 s. Cada semente preservou eventos, registros públicos, posições e resultado em todos os passos. A mesma sequência chegou a acordo em 12 das 16 sementes. Essa contagem descreve o teste, sem estimar probabilidade de jogo. |
| HUD | Oito suítes em cada uma das três resoluções, 24/24 sem falhas. Seis verificações estáveis do ponteiro nativo. Dimensões dos 105 PNGs conferidas no cabeçalho. Quatro capturas finais revisadas visualmente e incluídas acima. |

### Falhas e correções durante a entrega

- A execução restrita do Godot registrou erro de acesso aos certificados do macOS. A validação com acesso normal foi executada novamente, sem erros ou avisos do motor nos logs finais.
- Três verificações do novo teste de paralelismo falharam juntas. A chamada em 4,037 s só conecta em 5,1 s. Os destinos do primeiro lote também provocavam conflito de ocupação e a rodada já havia terminado em 1 s. A prova passou a usar dois destinos distintos, a aguardar 1,1 s e a exigir conclusão de ambos. O contrato de ocupação foi mantido.
- Na primeira revisão gráfica, os botões bloqueados ocultavam a escolha enquanto a resposta estava pendente. O painel passou a escrever a abordagem em uma linha própria. A identificação dos dois tempos foi reforçada e as capturas foram repetidas.

## T-06 — Custo da atualização dos contatos

O [diagnóstico](../../game/tests/audit/profile_contacts.gd) usa a cena real em headless, quatro agentes, um contato público, A3 livre com visão e A1 em deslocamento imediato. A primeira linha usa uma ordem. A terceira inclui 399 redirecionamentos. O caso de fila longa usa 400 ordens Hold distribuídas por três agentes. Cada valor representa a mediana de cinco lotes de mil chamadas, em microssegundos por chamada, na base e após a mudança. As colunas incluem chamadas internas e não devem ser somadas.

| Carga | _sync_contacts antes → depois | talk_conflict antes → depois | control_state antes → depois |
|---|---:|---:|---:|
| 1 ordem | 19,975 → 21,197 | 3,392 → 3,569 | 0,612 → 0,613 |
| 120 ordens | 33,099 → 21,965 | 15,712 → 3,580 | 11,529 → 0,611 |
| 400 ordens | 63,778 → 20,827 | 45,342 → 3,525 | 38,906 → 0,604 |
| 400 pendentes | 78,473 → 20,793 | 59,419 → 3,505 | 0,297 → 0,299 |

A sessão publica um índice de reservas Talk junto com as rotas validadas. A consulta de controle inspeciona só as filas pendentes. O caso de uma ordem continua na mesma ordem de grandeza, com leve aumento no tempo de sincronização. Reter 100 cópias de um único contato acrescentou 100 objetos Godot antes e depois. O contador mede objetos retidos e não todas as alocações temporárias. Mantivemos cópias independentes para preservar a fronteira pública. O diagnóstico isola a consulta por quadro e exclui a renderização, o custo da submissão e a latência física de entrada.

## T-08 e limites

As guardas internas rejeitam início sobreposto, conclusão sem conversa local, efeitos repetidos e saída de estado terminal. O teste de lean permanece. A extração de ocupação de quinas e seleção continua no backlog. A conversa é parametrizada, com uma linha, um interlocutor e uma resposta pendente. O comportamento móvel cobre um civil em uma rota. A sobreposição provisória cobre parte do tabuleiro e pode ser fechada durante a chamada. Não houve playtest humano com trackpad, validação Windows ou exportação. A próxima entrega proposta é CU-006B, sujeita à decisão do proprietário.
