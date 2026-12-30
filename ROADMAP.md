# Roadmap — 30 dias de férias

**Marco de desenvolvimento em 30/12/2026.** A [base consolidada](docs/PROJECT_STATUS.md#cu-006c-consolidation) de `develop/holiday-foundation` inclui a simulação de crise, a residência de dois pavimentos, assistência médica e evacuação. A [Art Bible v0.1](docs/design/ART_BIBLE.md) e as [propostas DES-01 a DES-14](docs/reviews/CU-006B_GAME_DESIGN_REVIEW.md) orientam as próximas entregas. O [PR #15](https://github.com/edner/CrisisUnit/pull/15) incorporou apenas documentação e mockups.

Após o GO independente, o [PR #18](https://github.com/edner/CrisisUnit/pull/18) integrou a CU-006CR à CU-006C e o [PR #17](https://github.com/edner/CrisisUnit/pull/17) levou ambas a desenvolvimento. A [CU-006D](docs/reviews/CU-006D_TECHNICAL_REPORT.md) trata CU6C-04, CU6C-05, CU6C-07 e DES-04 em revisão. CU6C-06 continua para a CU-006E. R-05 recebeu os limites por instância, posições configuráveis e descritores de portas. A planta final de DES-01 fica para a CU-006E. Continuam pendentes [R-04, R-07 e R-08](docs/BACKLOG.md#cu-006br-follow-up), o playtest humano com trackpad e a validação da exportação para Windows.

Meta: uma vertical slice v0.1 de 5–10 minutos; não um jogo comercial completo. Os dias são uma estimativa, não garantia. Priorizar P0 e suspender P1 se a base atrasar.
| Dias | Entrega | Gate |
|---|---|---|
| 1–3 | CU-001: fundação, import, laboratório, benchmark de modelos | smoke + testes, abrir em ambos os IDEs |
| 4–7 | CU-002: câmera, seleção, cenário greybox, movimento e obstáculos | quatro unidades selecionáveis, trajetos válidos |
| 8–14 | CU-003/004, CU-004R2 e [CU-004L](docs/decisions/0005-live-command.md) • filas, HUD, replanejamento e comando imediato | Tab congela a simulação ao planejar, GO ou Resume confirma a execução e agentes livres aceitam ordens sem interromper planos |
| 15–21 | [CU-005](docs/AI_SYSTEM.md), [CU-005R](docs/decisions/0007-agent-facing.md), [CU-005C e CU-005CR](docs/decisions/0008-context-cover.md) e CU-006A–E • percepção, cobertura e missão | visão frontal e periférica, reencontro automático, memória do último avistamento, cenário reproduzível e saída pacífica |
| 22–26 | CU-007: feedback visual, arte provisória original, acessibilidade e UX | três playtests e ajustes documentados |
| 27–30 | CU-008: build macOS/Windows, regressão, demonstração e backlog | pacote testado em hardware real, revisão do proprietário |
## CU-006 — Fractured Trust

A janela original é uma estimativa. Reavaliar os dias após cada etapa com o proprietário. Ver [critérios de aceite](docs/BACKLOG.md).

| Etapa | Entrega |
|---|---|
| CU-006A · Integrada | Negociação e comportamento dinâmico no laboratório, com tempo global e pausa |
| CU-006B · Integrada | [Residência](docs/decisions/0010-residence.md) com seis portas, inspeção e escada entre dois pavimentos |
| CU-006BR · Integrada | [Confiabilidade da residência](docs/reviews/CU-006BR_TECHNICAL_REPORT.md) com negociação acessível, movimentação por pavimento e rejeição de Face entre andares |
| CU-006C · Integrada | [Assistência e evacuação](docs/decisions/0011-assistance-and-evacuation.md) no exercício House |
| CU-006CR · Integrada | [Confiabilidade da assistência e evacuação](docs/reviews/CU-006CR_TECHNICAL_REPORT.md) |
| CU-006D · Em revisão | [Objetivos e avaliação](docs/decisions/0012-mission-outcomes.md), proteção, consequências e relatório final no exercício House |
| CU-006E | Concluir DES-01 com escadas e mobiliário configuráveis, validar escolta entre pavimentos, integrar e testar Fractured Trust |

## Depois do gate P0
Na CU-009 (P1), avaliar a transferência exclusiva de um agente entre RTS e FPS, preservando o relógio dos demais e reconciliando a fila ao devolver o controle. A CU-004L expõe a disponibilidade de cada agente. A perspectiva e o controle manual ficam para essa avaliação.

Também em P1 ficam câmera/drone fictício, equipamentos com efeitos abstratos, múltiplos modos de abordagem, áudio original e maior variedade de incidentes.
Em mapas externos maiores, avaliar perda gradual de detalhes à distância e o papel de observadores especializados. O laboratório atual mantém visão livre de limite de distância.

P2: campanha, progressão, editor de cenários e modding. Multiplayer só após prova de arquitetura.
