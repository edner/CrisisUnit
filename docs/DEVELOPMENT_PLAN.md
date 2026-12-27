# Planejamento revisado — férias 2026/27
## Resumo executivo
Viável construir uma prova jogável pequena como solo developer com IA, sem prometer produção comercial em 30 dias. A hipótese deve ser testada: o ganho vem de ciclos curtos, execução de testes e feedback real, não geração única de um jogo completo. Escopo v0.1: ambiente fictício pequeno, quatro operadores, seleção/subgrupos, comando sincronizado, observação, NPCs e relatório. Controle manual, microdrones e variedade de equipamento são evolução P1, não bloqueadores. Campanha e multiplayer ficam fora.
## Produção assistida
Edner lidera design, priorização, arte, aprovação de PR e playtest. Codex implementa sistemas e testes, Antigravity oferece revisão/alternativas (Claude/Gemini conforme disponíveis), modelos menores auxiliam documentação. Não há dependência de nenhum provedor. Benchmark controlado em docs/MODEL_BENCHMARK.md: mesma tarefa, mesmo commit, evidência real. Usar o melhor modelo de código disponível no Codex, testar Astra/Ada caso presentes, e trocar somente quando benefício demonstrado. Não presumir nomes específicos anunciados em redes sociais.
## Método
Greybox → uma mecânica → teste CLI → jogar/observar → ajuste → commit → PR. GitHub é a memória central; AGENTS.md, GEMINI.md, CLAUDE.md, status e decisões compartilhadas. Um agente por tarefa e branch; revisão cruzada; worktrees para paralelismo. Ver AI_WORKFLOW.md.
## Gates de viabilidade
G1 (dia 7): seleção/movimento claros. G2 (dia 14): sincronização, dependências e pausa são compreensíveis e divertidas. G3 (dia 21): a informação parcial muda a decisão e é possível concluir sem violência. G4 (dia 30): cenário jogável, relatório, build e teste humano. Se um gate falhar, cortar P1, não acumular conteúdo.
## Riscos
Complexidade da IA e scheduler: escopo e testes determinísticos. Interface densa: protótipos e testes humanos. Dependência do modelo: documentos e CLI independentes. Performance e importação 3D: assets simples e profiling no M4/Windows. Licença: apenas IP original e assets com proveniência; licenciamento do projeto ainda depende de decisão do proprietário. Tempo: meta flexível, priorizar loop central.
## Arte e validação
Usar mockups originais como referência visual, não como screenshot do build. Substituir primitivas por assets originais após prova da mecânica; preservar legibilidade. Aferir testes automatizados, inspeção visual, playtests e métricas da máquina real. Ver ROADMAP.md, BACKLOG.md e TESTING.md.
