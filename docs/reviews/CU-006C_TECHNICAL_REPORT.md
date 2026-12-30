# CU-006C — Medical Assistance & Evacuation

30/12/2026 · Pronta para revisão técnica independente em `feature/cu-006c-medical-evacuation`, com destino a `develop/holiday-foundation`.

## Base e alterações

Após `git fetch origin`, a base remota era `de8068a`. Os merges #13 (`38aa449`), #16 (`1aa121e`, incorporado pelo #14), #14 (`ed24276`) e #15 (`331ad6b`) constavam no histórico. Os quatro commits de entrega eram ancestrais. A árvore de jogo da base coincidia com `295e5ef` e os documentos de design com `77ea139`. A implementação foi feita em worktree isolado a partir da referência remota.

- `854e8b4` trata R-05. Os limites pertencem ao mapa. ResidenceLayout fornece paredes e móveis por pavimento, posições iniciais dos agentes, áreas de evacuação e descritores DoorSpec. O teste de geometria usa uma área de 26 × 22, uma porta vertical e IDs fora da ordem dos andares. A planta visível continua sendo o protótipo da CU-006B.
- [26101da](https://github.com/edner/CrisisUnit/commit/26101da4a0184ce0b544aaa03fafc6dca595f101) inclui o domínio, a integração, o painel e as novas suítes. Árvore de jogo `3cef37d22923503c02d8d55bd727e8a9bc9ccc85`. A [ADR 0011](../decisions/0011-assistance-and-evacuation.md) define transições, reservas e desempates. O scheduler, MissionClock, a negociação e as 24 suítes anteriores permanecem sem alterações.
- O laboratório inicial conserva o comportamento anterior. Em House, dois participantes têm prazos independentes. A [configuração privada](../../game/scripts/crisis/residence_exercise.gd) fica separada da geometria pública. A [HUD](../HUD_SPECIFICATION.md#cu-006c-medical-exercise) recebe cópias dos relatos e uma declaração sem identidade. Apenas uma ação local bem-sucedida confirma a condição, a assistência ou a entrega.

## Antes e depois

Godot 4.8.stable.official.6b1d9928d Standard, macOS, Apple M4, Compatibility sobre Metal. Execuções locais em 30/12/2026. Os comandos estão em [TESTING](../TESTING.md#cu-006c).

| Verificação | Base de8068a | CU-006C |
|---|---|---|
| Importação, suítes headless, smoke de dez quadros em Lab e House | 24/24 e dois smokes | 29/29 e dois smokes no worktree e em extração limpa de 26101da |
| Scheduler | 400 sementes × 4 passos, 0 violações | Mesmo volume, 0 violações, eventos idênticos entre passos por semente |
| Cobertura, crise e residência | 70, 96 e 4 execuções | 70, 96 e 4 execuções sem regressão |
| Replay de assistência e evacuação | Indisponível | 8 passos com os mesmos resultados |
| HUD em janelas reais | 27 execuções e 120 PNGs no [registro da consolidação](../PROJECT_STATUS.md#cu-006-consolidation), sem repetição gráfica da base nesta tarefa | 30/30 execuções e 132/132 dimensões corretas. Seis posicionamentos estáveis do ponteiro |
| Diagnósticos finais | Sem erros ou avisos | Sem erros ou avisos nos três logs finais. `git diff --check` limpo |

**Correções durante a validação.** A primeira importação restrita encontrou erro de acesso aos certificados do macOS. Repetimos a execução fora do sandbox, sem suprimir diagnósticos. A regressão de contatos detectou uma lista vazia sem o tipo de área do laboratório. Foi corrigida para `Array[Rect2]`. Os testes passaram a contar o primeiro tick da caminhada, manter uma segunda fila aberta ao replanejar e clicar em uma célula visível da garagem. O primeiro clique projetado em (−4,5, −1) atingia a parede. A revisão gráfica mostrou duas silhuetas sobrepostas durante a escolta. O ajuste é apenas de apresentação e tem uma asserção específica.

## Cenários A a L

Todos passaram. As referências abaixo estão nas suítes de [saúde](../../game/tests/test_health.gd), [assistência](../../game/tests/test_assistance.gd), [evacuação](../../game/tests/test_evacuation.gd), [cenário](../../game/tests/test_scenario.gd) e [HUD](../../game/tests/test_medical_hud.gd).

| Caso | Exercício e resultado observado |
|---|---|
| A | `_idle_health` alcança Critical e Deceased sem ordens nem revelações. |
| B | `_planning` usa dependência, atraso e início conjunto. Assist confirma Stabilized sem saída automática. |
| C | `_response` verifica pedido fracionário, resposta configurável, cópia do histórico, duplicatas e proprietário da atribuição. |
| D | `_interruption`, `_failure` e `_delayed` cancelam, afastam o alvo, alteram o pavimento e exercitam a falha no prazo exato. Sem assistência antecipada nem reserva residual. |
| E | `_cancel_escort` e `_handoff` interrompem escolta e entrega. Chegada, apoio disponível e evacuação são fatos separados. |
| F | `_interruption` e `_exercise` mantêm uma resposta externa em paralelo com Assist. |
| G | Pausas sem fila, em atendimento, na rota e na entrega preservam os saldos. A revisão durante pausa respeita a rodada aberta. |
| H | `_failure` rejeita as quatro ações entre andares em Live e Planning. A suíte de cenário também rejeita a porta de outro piso. |
| I | `_hidden_twins` compara localização, condição e quantidade de ferimentos privadas distintas. `_memory` preserva posição e hora ocultas. Mesmo após reencontro a condição requer nova avaliação. |
| J | `_handoff` reinicia durante a entrega. `_exercise` reabre o painel e verifica ausência do registro anterior. |
| K | `_idle_health` usa dois percursos em pisos diferentes. `_two_people` confirma assistência e escolta paralelas, reserva única de apoio, duas entregas e um envio. |
| L | `_evacuation` compara eventos, posições, memória, estados e históricos em 0,007 / 1⁄60 / 0,017 / 0,23 / 0,5 / 1 / 2 / 10 s. |

## Roteiro de experimentação

1. Abra `game/project.godot` e execute a cena inicial. Escolha **House** e **Care** ou **K**. Observe a declaração sem contato no mapa.
2. Com A1 e D1 selecionados, use **Approach → Open → GO**. Clique em **Request medical support**. Abra **I**, use **Call** e feche a janela com **I**. A chamada continua.
3. Após a abertura, clique no piso da garagem junto a C1, em (−4,5, −1,5). Se necessário, use **F** e clique em C1. Conclua **Assess**. A hora acompanha a condição. **Observe** continua responsável pelo perfil.
4. Use **Tab**, enfileire **Assist** e confirme com **GO**. Abra **I**, envie uma abordagem e pause com **Espaço**. Confira o progresso e retome. Para experimentar interrupção, cancele a ordem ativa e repita a assistência.
5. Ao ver Stabilized, use **Escort**. Confirme a chegada à área turquesa. Com apoio disponível, use **Evacuate**. O marcador some e o histórico mantém a confirmação.
6. Reinicie com **Shift + R**. Em uma segunda execução, use GO vazio e espere além dos prazos. Abra D1 e compare a detecção com a avaliação. A equipe não recebe o estado privado pelo simples avanço do tempo.

| Avaliação · 1152 × 720 | Assistência e negociação em pausa · 1920 × 1080 |
|---|---|
| ![Avaliação de C1](../screenshots/cu-006c-assessment.png) | ![Pausa com ambos os painéis](../screenshots/cu-006c-care-paused.png) |
| Escolta · 1152 × 720 | Evacuação · 2560 × 1080 |
| ![Escolta com silhuetas separadas](../screenshots/cu-006c-escort.png) | ![Saída confirmada](../screenshots/cu-006c-evacuated.png) |

## Limites e validação pendente

- Uma ordem local por contato por vez. A próxima etapa depende da confirmação anterior. A escolta segue uma rota do mesmo pavimento, com o centro da área mais próxima como destino. Em conflito de ocupação, libere o destino e tente de novo. A transferência pela escada fica fora do exercício.
- Os painéis provisórios podem cobrir parte do mapa. A planta em L, acessos externos, distribuição narrativa e playtest de Fractured Trust ficam para CU-006E. Não há objetivos, avaliação final, combate, FPS ou produção de arte.
- O playtest humano com trackpad, as exportações e a validação em Windows continuam pendentes. Revisão técnica independente pendente. Nenhum merge solicitado.
