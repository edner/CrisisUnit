# CU-006CR — Medical & Evacuation Reliability

**Aguardando revalidação independente e aprovação do proprietário.** Correção para o [PR #17](https://github.com/edner/CrisisUnit/pull/17), a partir de `feature/cu-006c-medical-evacuation` em `e8ac9b6978afe63a6f34415037abbfe8fa18a052`. Branch isolada `fix/cu-006cr-medical-reliability`. Código e testes em `fabe1278cbff854a235031ae6232200d2540a02f`.

A [revisão de Claude Opus](CU-006C_TECHNICAL_REVIEW.md) emitiu **CONDITIONAL GO**, com nota de arquitetura 8,6/10. O commit `fffc5a0` preserva a árvore da [revisão original](https://github.com/edner/CrisisUnit/commit/d27d187443e2749f77ea654e356da8b12c8d4f57). A comparação do arquivo confirma o mesmo blob `33daeb31659f3cc3009ffb74b8fa28d273195db7`. Este relatório registra a validação da implementação.

## Reprodução e resultado

A base passou nas 29 suítes existentes. A [nova suíte](../../game/tests/test_medical_reliability.gd) isolada sobre um arquivo limpo da base terminou com código 1 e 31 asserções falhas, sem erros de script. Há várias amostras por cenário. A mesma suíte em `fabe127` terminou com código 0 e nenhuma falha. O [protocolo](../TESTING.md#cu-006cr) permite repetir a comparação.

| Achado | Antes em e8ac9b6 | Depois em fabe127 |
|---|---|---|
| CU6C-01 · T3a | A2 em (−3, 3.5). Prévia liberada, submissão devolvia `Invalid plan or blocked route.` | A1 chega com C1 a (4.5, 3.5). A alternativa também vence quando um Move reserva a primeira saída ou há outro contato visível nela. |
| CU6C-01 · T3b | D1 fechada. Prévia liberada e clique sem rota. Com Close pendente o clique também falhava. | Prévia, botão e submissão concordam. Sem opção válida, exibem `No route to a free evacuation area.` Uma área alternativa interna funciona mesmo quando Close bloqueia a rota mais curta. |
| CU6C-02 · T2 | Talk em t = 105 s. Após 0,5 s, C1 estava em COMMUNICATING e a equipe via Talking apesar da perda privada. | Aos 0,5 s, o agente está chamando, sem gesto ou fala de C1. Aos 1,2 s, No reply encerra a ordem. A avaliação antiga permanece até nova confirmação. |
| CU6C-03 · T7b | A fila aceitou Move (−4.5, 1) antes de Assess, Assist, Escort e Evacuate. Com dependência explícita, a fila de Assist virou [6, 5]. | As quatro edições retornam falso. A fila de Assist fica [5, 6]. Ordens, histórico, revisão, rotas, dependências e reservas mantêm identidade e conteúdo. Um deslocamento próximo continua permitido e Assist termina. |

## Regras verificadas

- **Escolta.** A prévia e a submissão de Care montam uma edição temporária. A validação de cada centro de zona reutiliza as regras da transação, com posições da equipe no andar, contatos visíveis, destinos reservados, portas e patamares. A menor duração de percurso vence com desempate pela ordem da planta. Cancelar uma reserva libera o destino. Uma posição privada sem observação não tem efeito. Somente a transação aceita publica rotas e reservas.
- **Diálogo.** Em House, o texto Calling… depende da ordem ativa. Enquanto a condição pode evoluir em privado, a equipe só mostra resultados de diálogo confirmados. Um contato falecido não entra em comunicação. A perda durante uma tentativa interrompe o estado privado sem adiantar a resposta. A suíte compara mensagens, duração, estado da ordem e relato em 0, 0,5 e 1,19 s para inícios em 100, 104,6 e 105 s. A tentativa com resposta também dura 1,2 s. Pausa, cancelamento e reset não produzem uma resposta. O laboratório mantém o diálogo anterior.
- **Fila.** Para uma ordem local editável que muda de origem, a validação usa andar, alcance e linha de visão até a posição pública. A nova origem segue o último trajeto anterior na fila proposta. As verificações privadas ficam para a execução. A suíte cobre DRAFT e WAITING, mudança de destino, duas posições privadas para o mesmo relato e preservação da reserva de entrega.

## Validação executada

Godot 4.8.stable.official.6b1d9928d Standard, macOS 26.6.2 arm64, Apple M4, Compatibility com OpenGL sobre Metal.

| Verificação | Resultado |
|---|---|
| `sh game/tests/run_headless.sh` | Base 29/29. Patch 30/30 no worktree e em arquivo limpo de fabe127. Importação e dois smokes de dez frames em cada execução. |
| Auditoria e replays | 400 sementes × 4 passos, zero violações e traços idênticos por semente. 70 casos de cobertura, 96 execuções de crise, quatro passos de residência e oito de assistência e evacuação. |
| Concorrência e ciclo de vida | Duas escoltas, entregas sucessivas com apoio exclusivo, negociação em paralelo, cancelamentos, liberação, privacidade, pausa e reset passaram. |
| `sh game/tests/run_hud_review.sh` | 30/30 execuções gráficas e seis posições estáveis do ponteiro. Dimensões verificadas nos 135 PNGs, 45 por resolução em 1152×720, 1920×1080 e 2560×1080. |
| Git | `git diff --check` limpo nas alterações próprias. A comparação completa desde e8ac9b6 sinaliza apenas os espaços finais das quebras Markdown originais nas linhas 3–8 da revisão preservada. |

### Evidência visual

[Saída alternativa](../screenshots/cu-006cr-alternative.png) · A2 na primeira área e rota de A1 até a segunda. [Chamada pendente](../screenshots/cu-006cr-calling.png) · A ordem tem 0,7 s restantes, a condição consta como Unknown e o marcador não gesticula. Inspeção visual dessas duas capturas em 1152×720.

## Limitações e próxima decisão

A escolta continua no mesmo andar e usa um centro por área. Não há previsão de portas futuras nem garantia contra mudanças após a submissão. Permanecem uma ação local por contato, uma equipe de apoio e a cobertura parcial do mapa pelos painéis. Playtest humano com trackpad, exportação e Windows seguem pendentes.

O [backlog](../BACKLOG.md#cu-006cr-follow-up) registra CU6C-04 a CU6C-07. Permanecem futuros o tratamento do cancelamento em portas, a saída segura sem consumo médico para civis saudáveis elegíveis, as escadas e o mobiliário configuráveis, a transição conjunta entre andares e a modularização incremental. Aguardar nova avaliação de CU6C-01 a CU6C-03 antes da integração. CU-006D não foi iniciada.
