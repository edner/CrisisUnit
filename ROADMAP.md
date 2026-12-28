# Roadmap — 30 dias de férias
Meta: uma vertical slice v0.1 de 5–10 minutos; não um jogo comercial completo. Os dias são uma estimativa, não garantia. Priorizar P0 e suspender P1 se a base atrasar.
| Dias | Entrega | Gate |
|---|---|---|
| 1–3 | CU-001: fundação, import, laboratório, benchmark de modelos | smoke + testes, abrir em ambos os IDEs |
| 4–7 | CU-002: câmera, seleção, cenário greybox, movimento e obstáculos | quatro unidades selecionáveis, trajetos válidos |
| 8–14 | CU-003/004, CU-004R2 e [CU-004L](docs/decisions/0005-live-command.md) • filas, HUD, replanejamento e comando imediato | Tab congela a simulação ao planejar, GO ou Resume confirma a execução e agentes livres aceitam ordens sem interromper planos |
| 15–21 | [CU-005](docs/AI_SYSTEM.md) e CU-006 • percepção híbrida, NPCs, objetivos e relatório | detecção e reencontro automáticos, memória do último avistamento, cenário reproduzível e saída pacífica |
| 22–26 | CU-007: feedback visual, arte provisória original, acessibilidade e UX | três playtests e ajustes documentados |
| 27–30 | CU-008: build macOS/Windows, regressão, demonstração e backlog | pacote testado em hardware real, revisão do proprietário |
## Depois do gate P0
Na CU-009 (P1), avaliar a transferência exclusiva de um agente entre RTS e FPS, preservando o relógio dos demais e reconciliando a fila ao devolver o controle. A CU-004L expõe a disponibilidade de cada agente. A perspectiva e o controle manual ficam para essa avaliação.

Também em P1 ficam câmera/drone fictício, equipamentos com efeitos abstratos, múltiplos modos de abordagem, áudio original e maior variedade de incidentes.
P2: campanha, progressão, editor de cenários e modding. Multiplayer só após prova de arquitetura.
