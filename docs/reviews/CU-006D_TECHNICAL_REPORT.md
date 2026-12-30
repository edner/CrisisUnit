# CU-006D — Mission Objectives, Consequences & Evaluation

**Aguardando revisão técnica independente.** Branch `feature/cu-006d-mission-outcomes` para `develop/holiday-foundation`. [ADR 0012](../decisions/0012-mission-outcomes.md) · [Reprodução](../TESTING.md#cu-006d) · [Controles](../HUD_SPECIFICATION.md#cu-006d--objectives-and-debrief).

## Base e mudanças

Após `git fetch origin`, o PR #18 constava em `9e0da89` com pais `e8ac9b6` e `45dff17`. O PR #17 constava em `44899f5` com pais `de8068a` e `9e0da89`. Ambos os merges e a correção revisada têm árvore `9011d2fced5bdf0bf12589beb3e89e58f01a78a3`. O worktree isolado partiu de `f04244e`, que só altera quatro documentos.

| Commit | Mudança e evidência |
|---|---|
| `8e07832` | CU6C-07. CoverCoordinator valida ocupação, altura, postura e prévia. LabSession continua publicando rotas e lotes. |
| `1d92d03` | CU6C-07 e R-06. HudCoordinator atualiza unidade, contato e ações. ResidenceControls adapta a apresentação por andar e as interações da residência. As 135 capturas coincidiram byte a byte com a etapa anterior. |
| `6c0e807` | CU6C-04 e CU6C-05. D1 permanece recuperável após cancelamento. A chegada de um civil saudável pode confirmar proteção com apoio ausente ou ocupado. A entrega médica exige assistência e atribuição. |
| `cc97d28` | Regras, evidências, consequências, classificação e fechamento. Exercício de House com dois papéis de proteção e um ferido reportado. A configuração anterior com dois feridos segue em testes. |
| `489b6e6` | DES-04. Tracker no cabeçalho da residência, encerramento deliberado, relatório, retorno ao laboratório e critérios de HUD e cancelamento. Árvore de jogo `2b0eb8d4bfe66ccf89c4e40ed331449e1546fff1`. |

## Antes e depois

Godot 4.8.stable.official.6b1d9928d Standard em macOS, Apple M4, Compatibility sobre Metal. O runner headless verifica os diagnósticos além do código de saída.

| Verificação | Base | CU-006D |
|---|---|---|
| Importação, headless e dois smokes de dez quadros | 30/30 antes de editar | 30/30 em cada extração, 31/31 com proteção, 32/32 com domínio, 33/33 no worktree e em arquivo limpo de `489b6e6` |
| Auditoria do scheduler | 400 sementes × quatro passos | Zero violações e traços iguais em 0,25 / 0,5 / 1 / 2 s |
| Replays anteriores | Integrados ao runner | Preservados, incluindo 70 de cobertura, 96 de crise, quatro passos de residência e oito de assistência |
| Novas regressões | Ausentes | Quatro passos de cancelamento em D1, sete passos de missão completa, seis desfechos, pausa e Reset |
| HUD real | Referência documental da [consolidação](../PROJECT_STATUS.md#cu-006c-consolidation) | 30/30 e 135 dimensões em cada extração. Final 33/33 e 147/147 dimensões em 1152×720, 1920×1080 e 2560×1080. Seis posições estáveis do ponteiro em cada passagem completa |
| Git | Base limpa no worktree | `git diff --check` limpo. Nenhuma alteração à arte conceitual, README, ADRs e revisões anteriores |

**Investigação.** A primeira importação restrita registrou erro de leitura dos certificados do macOS. Repetimos os runners fora do sandbox sem filtrar erros. Uma chamada de sincronização de piso no retarget e uma inferência de tipo no debrief foram corrigidas após falhas de compilação. A reprodução da porta mostrou que recuar um agente ainda podia manter visão por colegas. Para testar a perda de visão, a regressão primeiro verifica a recusa após o recuo, depois vira cada fonte para longe. Nenhum teste anterior foi alterado. As execuções completas de Planning e Live não reproduziram a entrada Observe extra relatada na consolidação. A origem histórica permanece indeterminada.

## Roteiro de experimentação

1. Abra `game/project.godot`, execute a cena inicial e escolha **House → Objectives**. Observe os cinco objetivos públicos. A esposa ainda aparece como Unknown. Nenhum ocupante é marcado.
2. Use **GO**, **Negotiate → Call** e, após cada resposta, **Keep talking**, **Offer assistance** e **Seek agreement** na semente padrão. Pressione Tab para pausar e abra **Objectives**. A crise pode estar resolvida com assistência pendente. Experimente **End early → Confirm end**, examine o relatório parcial e use **Reset exercise**.
3. Para a execução completa, repita o acordo ou intercale a chamada com as ordens. Solicite apoio uma vez em **Care**. Com A1, escolha **D1 → Approach → Open** aguardando cada término em Live. Aproxime-se do contato visível. Use F se necessário. Execute **Assess → Assist → Escort → Evacuate** aguardando cada confirmação. Experimente cancelar a escolta com X na passagem e retomar.
4. Neste exercício, use D2 e D3 para testar os dois papéis saudáveis. Escolha o contato com N, aproxime-se e use **Observe**, **Assess**, **Talk** e **Escort**. Confirme Protected sem Assist ou Evacuate. O recurso médico mantém o próprio histórico.
5. Abra **Objectives → Complete mission**. No replay de acordo, o relatório registra cinco objetivos resolvidos, duas proteções, uma assistência, uma evacuação e um despacho. Role os eventos, reinicie ou use **Return to Lab**. Em outra execução, tente a via de diálogo local com um suspeito identificado do exercício para comparar a avaliação sem acordo externo.

## Capturas originais

| Objetivos · 2560×1080 | Acordo com pendências · 1152×720 |
|---|---|
| ![Relatos e situação desconhecida](../screenshots/cu-006d-objectives.png) | ![Relatório parcial](../screenshots/cu-006d-partial.png) |
| Proteção · 1920×1080 | Relatório completo · 1152×720 |
| ![Escolta saudável](../screenshots/cu-006d-protection.png) | ![Avaliação e histórico](../screenshots/cu-006d-debrief.png) |

## Limites

- A classificação, os pesos e os tetos são parâmetros de teste. Os objetivos usam um ferido reportado por exercício. O relatório conserva resultados individuais. Uma perda não observada pode ser informada só no encerramento, sem identificação, conforme a ADR 0012.
- O rastreador cobre parte do mapa enquanto aberto. O painel de histórico rola. A validação usou comandos programáticos, eventos reais de viewport e inspeção de capturas. Playtest humano com trackpad, Windows e exportações permanecem pendentes.
- Escolta apenas no mesmo andar. CU6C-06, DES-01, briefing, posicionamento narrativo, variação e playtest integral permanecem para CU-006E. Arte, animação e HUD definitiva seguem para CU-007. Sem combate ou FPS.
