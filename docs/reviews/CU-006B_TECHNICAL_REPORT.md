# CU-006B — Residência, portas e múltiplos pavimentos

Implementação `761c0634a5e3c3c0dabd600f7a2579fb884b17ab` sobre `e2d068f` da CU-006A. Godot 4.8.stable.official.6b1d9928d Standard, macOS, Apple M4 e renderizador Compatibility.

## Dependência e escopo da revisão

O [PR #14](https://github.com/edner/CrisisUnit/pull/14) compara `feature/cu-006b-residence` com `feature/cu-006a-crisis-simulation`. O commit `e2d068f` é a ponta da CU-006A e ancestral direto da implementação da residência. O [PR #13](https://github.com/edner/CrisisUnit/pull/13) continua aberto para `develop/holiday-foundation` em `4faec85`. A CU-006B reutiliza o relógio de missão, a negociação e a memória de contatos da CU-006A. A comparação atual mostra somente as mudanças da residência. Após a integração do #13, conferir a base e o diff contra desenvolvimento antes de decidir sobre a CU-006B.

A [matriz de aceite](../BACKLOG.md#cu-006b-acceptance) associa os critérios às suítes executadas. A validação técnica está concluída. A aprovação do proprietário permanece pendente.

## Como experimentar

Abra [game/project.godot](../../game/project.godot), execute com F5 e escolha **House**. Para iniciar diretamente, abra [residence.tscn](../../game/scenes/residence.tscn) e pressione F6. O laboratório permanece como cena inicial.

1. Com A1 e D1 selecionados em Planning, pressione **Approach → Open → GO**. Depois da abertura, escolha **Inspect**. Pause com Espaço e retome antes de fechar. O contato permanece no último ponto observado.
2. Em Live, selecione A4, escolha **Stairs → Approach**, espere a chegada e use **Go up**. Confira G e U na lista de agentes. Alterne a vista com Page Down e Page Up.
3. No piso superior, escolha D5. Aproxime o agente, espere a chegada, abra a porta e inspecione. Observe a diferença entre identificar uma pessoa e ter visão frontal para Talk. A tecla I abre a negociação independente.
4. Use **Reset → Lab** para retornar ao cenário de regressão. Os [controles](../HUD_SPECIFICATION.md#cu-006b-residence) e a [ADR 0010](../decisions/0010-residence.md) detalham as restrições.

## Evidência

Em 30/12/2026, as duas baterias foram repetidas em uma extração limpa de `git archive aa7ebdb game`. O conteúdo de `game/` coincide com o da implementação `761c063` e tem identificador `dcc608f5823193e8e796b6d2ed9aa099ca9fd5df`. A atualização de publicação limita-se à documentação.

| Verificação executada | Resultado |
|---|---|
| Importação, suítes sem janela e abertura por dez quadros de cada cena | 24 de 24 suítes na árvore de trabalho e 24 de 24 em uma extração limpa de `git archive HEAD game`. Ambas as cenas abriram nas duas execuções. |
| Auditoria do agendador | 400 sementes × 4 passos, nenhuma violação e eventos idênticos por semente. |
| Regressão de cobertura e crise | 70 combinações de cobertura e 96 replays de crise. |
| Residência | Seis portas, oclusão, travessia explícita, reservas, inspeção interrompida e adiada, memória, ida e volta entre pisos e Reset. Quatro passos de simulação reproduziram os mesmos eventos, posições finais, histórico da chamada e relatos. |
| Interface gráfica | 9 suítes × 3 resoluções, 27 de 27. Conferidos os cabeçalhos dos 117 PNGs, 39 por tamanho. As quatro capturas revisadas abaixo coincidem byte a byte com as da nova execução. |

As [instruções de teste](../TESTING.md#cu-006b) reproduzem as duas baterias. As execuções finais terminaram sem avisos ou erros nos logs. Em sondagens preliminares, o ambiente restrito do macOS impediu a leitura de certificados pelo Godot. As baterias registradas rodaram com acesso normal ao sistema.

## Ajustes durante a revisão

O rótulo da porta aberta cobria parte de um contato recém-descoberto. A projeção agora reserva espaço para as silhuetas públicas e a suíte gráfica verifica o caso de D1. A reserva da escada passou a considerar segmentos que cruzam o patamar de chegada, inclusive quando o destino da rota fica além dele. Uma inspeção adiada cuja porta foi fechada por outro agente falha ao iniciar sem bloquear ordens de terceiros.

## Capturas do Godot

![Térreo no início da simulação, sem contatos publicados, 1920 × 1080](../screenshots/cu-006b-residence.png)

![Inspeção pausada na garagem, 1152 × 720](../screenshots/cu-006b-inspection.png)

![A4 no piso superior e memória do térreo na lista, 2560 × 1080](../screenshots/cu-006b-upper.png)

![Identificação concluída no escritório, 1152 × 720](../screenshots/cu-006b-study.png)

## Limites

A planta e o mobiliário fixo são conhecidos. As silhuetas e a voz externa pertencem ao exercício. A escala e os ambientes são provisórios. O jogador visualiza um piso por vez. A escada transfere um agente por vez e encerra sua fila. Planeje o trajeto seguinte depois da chegada ou da abertura da porta. A cobertura usa divisórias permanentes. A integração do elenco, a assistência médica, os objetivos e o relatório de missão ficam para CU-006C–E. Permanecem pendentes o teste humano com trackpad e a validação de exportação e Windows.
