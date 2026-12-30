# CU-006BR — Residence Reliability

**30/12/2026 · Correção para revisão em `feature/cu-006b-residence`.** R-01, R-02 e R-03 foram reproduzidos na implementação de `050429d` e passaram com as correções. A decisão sobre a integração da residência continua com o proprietário.

## Revisões e integração

- O [PR #13](https://github.com/edner/CrisisUnit/pull/13) estava aberto, sem conflitos, com destino a `develop/holiday-foundation` e ponta `e2d068f90d134762fac6b7c9f6daa645f2714a33`. O GitHub conferiu esse SHA no merge. O commit [38aa449](https://github.com/edner/CrisisUnit/commit/38aa449932bac002c5838ba8dc94071fbacffccc) preservou os pais `4faec85` e `e2d068f` nessa ordem. Sua árvore `363ff542dc90cd90a5ceaa19064000bd8c40483e` é idêntica à aprovada.
- A base comum de `38aa449` e `050429d` é `e2d068f`. A simulação com `git merge-tree --write-tree 38aa449 050429d` produziu a própria árvore de `050429d` sem conflito. O [PR #14](https://github.com/edner/CrisisUnit/pull/14) permanece aberto contra `feature/cu-006a-crisis-simulation`. A simulação não alterou seu destino.
- A branch isolada `fix/cu-006br-residence-reliability` parte de `050429d26368dcaf9ebf4b48d3eae22025f89f14`. [1844b27](https://github.com/edner/CrisisUnit/commit/1844b278c0099d273bd4f2d88800105475701e96) acrescenta apenas testes e captura. [b446635](https://github.com/edner/CrisisUnit/commit/b446635cd143d40473e092f5bafcd1951a36a7cd) corrige os três casos. Árvore validada de `game/` em `b446635` é `7712bd8573ba680e4c33d6926e58779e3c8a3ccc`.
- A [revisão independente do Claude](CU-006B_TECHNICAL_REVIEW.md) conserva o conteúdo de [cf4ce6c](https://github.com/edner/CrisisUnit/commit/cf4ce6c2ee9763df2292b234ae5f8562ca1aa315), blob Git `68ee59a61d4cbb98d1373711f6c147aa45a2d1ba`. O parecer original continua registrado como CONDITIONAL GO.

## R-01 · Negociação e controles da residência

Em House, abrir Negotiate fazia o painel receber cliques destinados à barra. O controlador agora informa ao painel o espaço já reservado para a barra. O topo passa de 73 para 106 e a borda inferior permanece em 485. O histórico rolável passa de 127 para 94 unidades de altura. O laboratório mantém o tamanho original.

A [regressão de viewport](../../game/tests/test_residence_hud.gd) mede a interseção dos retângulos em coordenadas lógicas do Godot. As capturas têm as dimensões físicas indicadas. O teste abre a linha, inicia uma chamada, clica em Upper e Ground, seleciona outra porta e envia a abordagem sem fechar o painel.

| Janela | Antes · interseção | Depois · interseção | Falhas da suíte gráfica |
|---|---|---|---|
| 1152×720 | [268,5 × 29](../screenshots/cu-006br-1152x720-before.png) | [0 × 0](../screenshots/cu-006br-1152x720-after.png) | 4 → 0 |
| 1920×1080 | [204,5 × 29](../screenshots/cu-006br-1920x1080-before.png) | [0 × 0](../screenshots/cu-006br-1920x1080-after.png) | 2 → 0 |
| 2560×1080 | [0 × 0](../screenshots/cu-006br-2560x1080-before.png) | [0 × 0](../screenshots/cu-006br-2560x1080-after.png) | 0 → 0 |

| Antes em 1152×720 | Depois em 1152×720 |
|---|---|
| ![A negociação cobre os seletores de andar](../screenshots/cu-006br-1152x720-before.png) | ![Os controles continuam disponíveis durante a chamada](../screenshots/cu-006br-1152x720-after.png) |

## R-02 e R-03 · Domínio

A [suíte da residência](../../game/tests/test_residence.gd) registrou seis falhas antes das correções e nenhuma depois.

| Caso | Antes | Depois |
|---|---|---|
| R-02 · térreo | O móvel do andar superior interrompia o NPC em `(-4.5, -2.699999)` com passos de 0,017 e 2 s. | Chegou a `(-4.5, -3.5)` nos dois passos. |
| R-02 · superior | A rota livre até `(-1.5, -2)` já funcionava. O mesmo ponto é bloqueado no térreo. | Chegou ao destino nos dois passos. Nenhum dos percursos publicou contatos atrás das portas fechadas. |
| R-03 · Live e Planning | Após A4 subir, Face aceitou A1 e A4 no mesmo lote. Falharam as verificações de rejeição e de estado em cada modo. | A resposta é `Select agents on one floor.` antes de montar as ordens. Ordens, eventos, orientações e última submissão permanecem intactos, inclusive com Hold em rascunho. A1 e A2 continuam aceitos juntos. |

Em cada passo, `LabCrisis.step_on_floors` escolhe o mapa vigente pelo nível privado de `_walker`. O relógio, a linha externa e a publicação de avistamentos seguem as [ADR 0009](../decisions/0009-mission-clock-and-negotiation.md) e [0010](../decisions/0010-residence.md). A validação de Face ocorre após conferir a seleção e antes de qualquer edição.

## Validação

Godot 4.8.stable.official.6b1d9928d Standard, macOS 26.6.2, Apple M4, Compatibility sobre Metal. [Como reproduzir](../TESTING.md#cu-006br).

| Verificação | Resultado |
|---|---|
| `sh game/tests/run_headless.sh` | Importação, 24/24 suítes e dez quadros de cada cena, Command Lab e House, no worktree e em extração limpa de `b446635`. |
| Auditoria do scheduler | 400 sementes × 0,25 / 0,5 / 1 / 2 s. Zero violações e sequências de eventos idênticas por semente. |
| Replays | 70 casos de cobertura e 96 de crise (16 sementes × 6 passos). A residência reproduziu posições, pavimentos, relatos, histórico da linha e eventos em 1/60, 0,017, 0,23 e 1 s. |
| Verificação adicional em extração limpa | Um script temporário comparou `_run_house` em 0,016 / 0,03 / 0,25 / 0,5 / 2 s com 1/60 s sem divergência. Invertendo os andares das rotas de R-02, os móveis locais bloquearam o NPC em `(-0.2, -2)` e `(-4.5, -2.699999)` sem publicar contatos. |
| `sh game/tests/run_hud_review.sh` | 27/27 execuções gráficas. Dimensões conferidas nos 120 PNGs. Inspeção visual do quadro `40-house-line` corrigido nos três tamanhos. |
| `git diff --check` | Sem erros de espaçamento. |

## Limites e próxima decisão

O painel aberto ainda cobre parte do mapa nas duas janelas menores. A gaveta DES-02 e as demais [propostas do Gemini no PR #15](https://github.com/edner/CrisisUnit/blob/77ea13959454026655267d409f4d6c7f5cca4071/docs/reviews/CU-006B_GAME_DESIGN_REVIEW.md) ficam como referência. A planta e a arte permanecem inalteradas. A residência padrão mantém o NPC móvel no piso superior. O percurso no térreo é um cenário de teste.

[R-04 a R-08](../BACKLOG.md#cu-006br-follow-up) permanecem no backlog, inclusive a diferença de até um passo de 60 Hz entre fechar a porta e marcar uma inspeção ativa como falha. Playtest humano com trackpad e validação Windows seguem pendentes. A próxima decisão é a revisão da CU-006BR antes de qualquer integração do #14 ou #15. CU-006C não foi iniciada.
