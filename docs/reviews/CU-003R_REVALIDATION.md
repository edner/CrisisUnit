# CU-003R — Revalidação técnica independente
Data: 2026-12-27 · Crisis Unit: Tactical Command

## Parecer

- **GO — CU-003R (scheduler e domínio)**: os nove contratos revisados passaram. Não há bloqueio conhecido no escopo testado para integrar a correção.
- **CONDITIONAL GO — conclusão da CU-004 integrada**: o scheduler atende ao replanejamento em pausa, porém a HUD ainda não expõe integralmente essa capacidade. A revisão da integração não equivale à aprovação de uma CU-004 completa. Corrigir R-01 antes de declarar a CU-004 pronta e iniciar CU-005.
- Nenhum merge ou código de produção foi alterado.

## Proveniência e método

| Alvo | SHA |
| --- | --- |
| CU-003R | `5556b29bdb27031a7c224e01fcfdade269906c3b` |
| Integração CU-003R + CU-004 | `15a411ed2534508aa4ebd89a72c12b2c68264601` |
| Auditoria original (scripts sem alterações) | `36a0b1581736a1e8b24a71175c82b5bd640fb759` |

Os arquivos de jogo de cada alvo foram recuperados pelo conector GitHub em snapshots separados, com verificação SHA-1 de blob Git. Foram lidos AGENTS.md e documentos pertinentes. Não foi possível usar clone HTTPS direto neste ambiente (falha de certificado); não foi desativada a verificação TLS. Os snapshots não incluem todos os documentos e imagens externos à pasta game. Nenhuma pasta local do desenvolvedor foi usada. A revisão examinou o scheduler, as transações de edição, o estado do mundo e a HUD; repetiu os testes publicados, os scripts originais independentes e acrescentou dois probes próprios.

Ambiente: Linux, Godot 4.8.stable.official.6b1d9928d, headless.

## F-01 a F-09

| Achado | Resultado no domínio (ambos os SHAs) | Evidência |
| --- | --- | --- |
| F-01 — condição por callback | RESOLVED | Ordem liberada em 1,0 s nos passos 0,25/0,3/10 s. |
| F-02 — falha de movimento | RESOLVED | Falha em 0,50 s, erro de posição 0,000 u nos passos 0,10/0,25/1,00 s. |
| F-03 — início do timeout em barreira | RESOLVED | Sinal t=3, barreira pronta t=4, conclusão t=5; nenhum timeout anterior à elegibilidade. |
| F-04 — oscilação prolonga timeout | RESOLVED | Depois da elegibilidade, falsa/verdadeira/falsa não altera o prazo. Probe próprio combinou edição em pausa e duas condições; falha em t=4 nos quatro passos. |
| F-05 — cascata/reentrância | RESOLVED | Listener observa dependente já cancelado; probe original de clear encerra com zero ordens, sem SCRIPT ERROR. |
| F-06 — replanejamento em pausa | RESOLVED no domínio; PARTIALLY RESOLVED na HUD | Inserções, remoções, reordenação, links e retarget de pendentes testados no domínio; ativas e encerradas protegidas; rejeição atômica; HUD ainda limita operações, R-01. |
| F-07 — cancelamento em cascata FIFO | RESOLVED por decisão de design | Cancelamento propaga pela fila, com cause_id preservado. Comportamento intencional aprovado, não uma regressão. |
| F-08 — separação FIFO/links | RESOLVED | predecessor e explicit_dependencies separados, inclusive quando coincidem; recomputação FIFO em troca de ordem. Interface em pausa ainda não permite editar links, R-01. |
| F-09 — alvo obsoleto após Move ignorado | RESOLVED | Registro da última submissão impede B/J de selecionar Observe anterior; teste de viewport e contrato do mundo passam. |

### Quatro marcadores históricos

Os scripts originais, executados sem modificar seus asserts, retornaram em ambos os alvos: 0 falhas de contrato / 4 marcadores; F-01, F-02, F-03, F-05, F-06 não reproduzidos.

- F-04: o script antigo verifica antes de a barreira inteira estar elegível; conforme D-1, o prazo ainda não começou. O contrato revisado verifica após elegibilidade e o probe independente confirma não extensão em quatro partições.
- F-07: cascata de cancelamento aprovada, proposital.
- F-08: a lista agregada de compatibilidade dependencies ainda contém ambas as espécies; o domínio usa predecessor e explicit_dependencies separadamente.
- F-09: o teste antigo inspeciona o último rascunho na fila, não o alvo real do último envio usado por B/J. O teste revisado cobre essa distinção.

## R-01 — Replanejamento da HUD incompleto (Medium; escopo CU-004)

A regra aprovada permite editar pendentes durante a pausa. A interface oferece edição de delay/gate, criação de ordens e cancelamento, mas o link só opera sobre rascunhos: `order_timeline.gd::_show_inspector` desabilita Link para WAITING; `refresh` cancela o modo de vínculo quando running; `command_lab.gd::_toggle_link` rejeita um pré-requisito WAITING. A suíte de HUD existente chega a esperar que Link esteja desabilitado na pausa; portanto o verde não demonstra o fluxo completo. Isso é uma lacuna de integração/UX, não uma regressão do scheduler nem violação da especificação histórica (que documenta links apenas de drafts). A nova edição por D-2 é mais ampla.

Reprodução por viewport headless: H, O, 2, T, H, Enter, avançar 0,1 s, Space, Q (inspeciona ordem pendente), L, E, L. Duas ordens WAITING em faixas diferentes. O vínculo não é criado; diretamente `plan.add_dependency(1, 2)` é aceito. O probe diagnostica essa diferença, sem transformar a limitação conhecida numa suíte obrigatória. Não foi feita inspeção visual. Reordenação, remoção sem cascata e retarget de pendentes existem no domínio, mas não há controles equivalentes explícitos na timeline; esta parte foi constatada por leitura do código.

Critérios de aceite propostos para CU-004:
1. Permitir adicionar/remover links entre pendentes em pausa; preservar regras do grafo e proteção de ordens ativas/terminais.
2. Expor reordenação da fila e remoção de pendentes como operação distinta do cancelamento em cascata; mostrar feedback de rejeição e manter relógio/histórico/posições intactos.
3. Expor alteração de destino de Move pendente com a mesma validação atômica de rotas do domínio.
4. Atualizar especificação de HUD e teste de viewport; verificar via mouse e teclado, incluindo ciclo rejeitado e retomada sincronizada. Testar graficamente antes do aceite final.

## Testes efetivamente executados

| Teste | CU-003R | Integração |
| --- | --- | --- |
| Import, runner headless e smoke de 10 frames | PASS, 7 suítes | PASS, 8 suítes |
| Auditoria atualizada: 400 seeds × 4 passos | 0 violações, traços idênticos | 0 violações, traços idênticos |
| Auditoria original (mesma amostragem) | 0 falhas, 4 marcadores | 0 falhas, 4 marcadores |
| Reset reentrante original | PASS | PASS |
| Probe independente de revisão/timeout (4 partições) | 0 falhas | 0 falhas |
| Probe independente de ligação em pausa | N/A | lacuna R-01 reproduzida |

O teste novo combina, em cada passo de 0,125 / 0,3 / 0,7 / 10 s, barreira com duas condições, rejeição de uma edição mista inválida e aceite de edição independente durante pausa, deadline e continuação de ator independente. O probe de HUD usa eventos reais de viewport, não chamadas diretas para simular atalhos; a chamada direta ao domínio serve como contraste.

Reprodução depois do import, na raiz:
```sh
sh game/tests/run_headless.sh
godot --headless --path game --script res://tests/audit/test_cu003r_independent.gd
godot --headless --path game --script res://tests/audit/probe_cu004_pause_links.gd
```

Para repetir os scripts históricos no alvo atual, use cópias do arquivo com o mesmo nome recuperadas via git show do SHA de auditoria original, sem substituir os testes de produção; execute via --script apontando para as cópias absolutas e --path game. Ambos os novos probes são opcionais; o segundo é diagnóstico e deve ser atualizado para verificar a correção de R-01.

Medidas ilustrativas da auditoria original (Linux): cancelamento do primeiro de 1.000 comandos 4,25 ms / 4,08 ms; simulação de 64 atores × 16 ordens com média de advance 0,311 ms / 0,328 ms. Não são benchmarks de hardware-alvo ou garantias de FPS.

## Avaliação técnica (0–10, julgamento de revisão, não métricas medidas)

| Dimensão | Nota |
| --- | --- |
| Arquitetura | 8,5 |
| Qualidade de código | 8 |
| Confiabilidade | 8,5 |
| Testabilidade | 9 |
| Escalabilidade | 7 |
| Manutenibilidade | 8 |
| Prontidão para concluir CU-004 | 7,5 |

Pontos fortes: relógio determinístico nos cenários exercitados, transações atômicas, separação domínio/apresentação, causalidade de cancelamento, proteção de histórico e cobertura de regressão. Riscos: integração de novos NPCs/condições/obstáculos ainda requer testes de carga e regressão; APIs de edição superiores ao que a HUD oferece; documentação de status no SHA de integração ainda descrevia a fase anterior e os achados antigos.

Limitações: sem DISPLAY ou Xvfb, não realizei execução gráfica com janela, inspeção das três resoluções nem playtest humano. Windows/macOS e exportação não foram validados independentemente. Como snapshot e revisão amostral não provam ausência de defeitos, o GO se aplica à confiabilidade demonstrada no escopo atual.

## Próxima decisão

Recomendo integrar o PR #6 de correção do domínio após checar base e head no GitHub; sem fazer merge automático. Manter CU-004 em integração até R-01 e validação gráfica local. Não iniciar CU-005 como dependência da HUD ainda incompleta. Não alterar main, README, mockups ou código de produção nesta revisão.
