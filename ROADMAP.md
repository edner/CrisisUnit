# Roadmap — 30 dias de férias

**Marco de desenvolvimento em 30/12/2026.** A [base consolidada](docs/PROJECT_STATUS.md#development-baseline) de `develop/holiday-foundation` inclui o laboratório até a CU-005CR. A validação humana com trackpad continua pendente. A CU-006A abre o ciclo de [Fractured Trust](docs/missions/001_FRACTURED_TRUST.md) no laboratório. A [CU-006B](docs/reviews/CU-006B_TECHNICAL_REPORT.md) está em revisão no [PR #14](https://github.com/edner/CrisisUnit/pull/14) e depende da CU-006A no [PR #13](https://github.com/edner/CrisisUnit/pull/13). A CU-006C permanece planejada.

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
| CU-006A | Negociação e comportamento dinâmico no laboratório, com tempo global e pausa |
| CU-006B | [Residência](docs/decisions/0010-residence.md) com seis portas, inspeção e escada entre dois pavimentos |
| CU-006C | Assistência médica e evacuação |
| CU-006D | Objetivos, consequências e avaliação |
| CU-006E | Integração e playtest de Fractured Trust |

## Depois do gate P0
Na CU-009 (P1), avaliar a transferência exclusiva de um agente entre RTS e FPS, preservando o relógio dos demais e reconciliando a fila ao devolver o controle. A CU-004L expõe a disponibilidade de cada agente. A perspectiva e o controle manual ficam para essa avaliação.

Também em P1 ficam câmera/drone fictício, equipamentos com efeitos abstratos, múltiplos modos de abordagem, áudio original e maior variedade de incidentes.
Em mapas externos maiores, avaliar perda gradual de detalhes à distância e o papel de observadores especializados. O laboratório atual mantém visão livre de limite de distância.

P2: campanha, progressão, editor de cenários e modding. Multiplayer só após prova de arquitetura.
