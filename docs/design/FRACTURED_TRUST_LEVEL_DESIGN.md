# Fractured Trust — Documento de Level Design (Revisão CU-006B → v2)

| Campo | Valor |
| --- | --- |
| **Missão** | Mission 01 — *Fractured Trust* ([001_FRACTURED_TRUST.md](../missions/001_FRACTURED_TRUST.md)) |
| **Base observada** | `feature/cu-006b-residence` (`050429d`), `game/scripts/world/residence.gd` e `residence_view.gd` |
| **Status** | **Aprovada conceitualmente pelo Game Director (2026-12-30)** — detalhes visuais e proporções finais sujeitos à validação em protótipo; preserva 100% da premissa narrativa original |
| **Visualizações** | [Planta arquitetônica v2 (SVG)](../mockups/cu-006b/fractured-trust-floorplan-v2.svg) · [Mockup isométrico dois pavimentos](../mockups/cu-006b/residence-isometric-proposal.png) · [Mockup perspectiva FPS](../mockups/cu-006b/fps-perspective-mockup.png) |

---

## 1. Diagnóstico do Protótipo Atual (`050429d`)

A implementação da CU-006B cumpriu muito bem seu papel de **prova técnica de dois pavimentos, portas e inspeção**. Porém, avaliando o espaço como **ambiente real de estratégia narrativa**, surgem cinco fragilidades claras:

| Critério | Observado na CU-006B (`residence.gd`) | Impacto na experiência do jogador |
| --- | --- | --- |
| **Coerência arquitetônica** | Ambos os andares compartilham a mesma matriz `PARTITIONS` (`14 × 10 m`): um corredor sul contínuo e 3 caixas idênticas ao norte (`Garage`, `Dining`, `Lounge` / `West suite`, `Study`, `East suite`). | Lê-se como **corredor de motel/alojamento**, não como residência familiar de alto padrão. |
| **Área externa e aproximação** | Inexistente. Não há rua, driveway, portão de garagem, jardim ou pátio; `A1–A4` nascem **já dentro da casa** no corredor sul. | Elimina o momento mais tenso de uma crise residencial: avaliar o perímetro, escolher por onde entrar e decidir se vale tentar diálogo antes de cruzar a soleira. |
| **Janelas e luz natural** | Zero janelas. Todas as paredes externas são blocos opacos contínuos. | Reduz variedade tática (sem reconhecimento parcial de fora, sem risco de ser visto passando em frente a uma janela) e empobrece a iluminação natural. |
| **Identidade narrativa dos cômodos** | `West suite` e `East suite` são idênticas (`_bed`); dois sofás flutuam no corredor superior sem função; `Dining` e `Lounge` são isolados por parede fechada com porta. | Não comunica quem mora ali nem reforça emocionalmente a busca pela filha confinada ou pelo homem ferido na garagem. |
| **Adequação ao futuro FPS** | Paredes internas com `0,85 m` de altura e paredes sul/leste fixas em `0,28 m`. | Incompatível com visão em primeira pessoa (`1,65 m` de altura dos olhos) sem migrar para pé-direito real (`2,9 m`) com recorte dinâmico no RTS. |

---

## 2. Conceito Espacial Proposto — Residência Contemporânea em "L" (`26 × 22 m`)

![Planta arquitetônica proposta de Fractured Trust](../mockups/cu-006b/fractured-trust-floorplan-v2.svg)

![Mockup isométrico da residência Fractured Trust em dois pavimentos](../mockups/cu-006b/residence-isometric-proposal.png)

### 2.1 Escala métrica unificada (RTS + FPS)
- **Terreno jogável:** `26 × 22 m` (grade tática de `0,5 m` mantida integralmente para compatibilidade com `AStarGrid2D` e `LabMap.CELL`).
- **Pegada da casa:** `16 × 12 m` (~`192 m²` no térreo + ~`136 m²` no pavimento superior em formato **L**, deixando o telhado inclinado da garagem visível do andar de cima).
- **Pé-direito real:** `2,90 m` por pavimento (`3,10 m` de piso a piso); portas padrão `1,00 × 2,10 m` (folha dupla/vidro `2,00 × 2,10 m` no pátio traseiro); corredores internos com largura confortável de `1,60–2,00 m` (espaço suficiente para `Pair Cover` sem claustrofobia excessiva no FPS).

### 2.2 Distribuição funcional e narrativa dos ambientes

#### Perímetro Externo (Novo — Essencial para Ritmo e Tensão)
1. **Driveway e Calçada (Sudoeste):** ponto de staging inicial da equipe (`A1–A4` começam **fora** da casa!). Visão direta do portão fechado da garagem (`D0`), da varanda frontal (`D1`) e da janela do Escritório no andar superior.
2. **Varanda Frontal e Jardim com Muretas/Arbustos Baixos:** oferecem cobertura externa legível para posicionar agentes enquanto a negociadora (`Mira`) tenta o primeiro contato pela linha externa.
3. **Corredor Lateral Leste e Pátio Traseiro (Norte):** caminho secundário de aproximação que permite observar parcialmente a cozinha/sala através das janelas e portas de vidro do pátio (`D3`), criando dilema real entre **tempo** (dar a volta) e **informação/segurança** (evitar a entrada principal exposta).

#### Pavimento Térreo (Zona Pública e Social — Fluxo Aberto com Dilemas de Linha de Visão)
1. **Garagem (`5,5 × 6,5 m`, Oeste):** piso de concreto frio, sedã estacionado criando cobertura/ocultação natural ao redor do veículo, bancada lateral. Possui **três acessos**: portão externo (`D0`), porta interna para o hall/área de serviço (`D2`) e acesso lateral estreito. É o primeiro foco narrativo ("ligação interrompida de um homem ferido na garagem"), criando urgência imediata para assistência médica (CU-006C).
2. **Área de Serviço / Mudroom (Noroeste):** zona de transição compacta ligando garagem, cozinha e porta lateral dos fundos. Excelente ponto de decisão tática com espaço restrito.
3. **Hall de Entrada (Sul-Centro):** conecta a porta principal (`D1`) à sala de estar, cozinha e à escada aberta central-leste.
4. **Cozinha e Sala de Jantar Integrada (Norte-Centro):** ilha central (cobertura baixa e quebra parcial de linha de visão) e mesa de jantar. Diferente da CU-006B, não fica isolada atrás de uma porta de escritório — cria leitura doméstica autêntica.
5. **Sala de Estar (Leste):** sofá, mesa de centro, estante e grandes portas de vidro para o pátio traseiro (`D3`). Linhas de visão longas tornam o avanço apressado arriscado sem inspeção prévia.
6. **Escada Central-Leste:** posicionada próxima ao eixo hall/estar com guarda-corpo vazado, servindo de âncora espacial imediata para o jogador localizar o vínculo vertical entre os dois andares.

#### Pavimento Superior (Zona Íntima — Corredor Estreito e Alta Incerteza)
1. **Galeria / Corredor Superior (`1,8 m` de largura):** recebe o patamar da escada e distribui 3 portas fechadas próximas (`D4`, `D5`, `D6`) mais um banheiro/alcova. O corredor mais estreito muda imediatamente o **ritmo emocional** ao subir: o espaço se fecha, o silêncio pesa e cada porta exige escolha consciente entre negociar, inspecionar ou avançar.
2. **Escritório (`Study`, Noroeste):** escrivaninha voltada para a janela que dá vista para o driveway, estante de livros, luminária quente. Conecta narrativa e tática: quem está no escritório consegue perceber aproximações frontais descuidadas.
3. **Suíte Principal (`Master Suite`, Nordeste):** cama de casal, poltrona, janela para o pátio traseiro, espaço amplo com pontos cegos atrás da cabeceira/armário.
4. **Quarto da Criança (Sudoeste):** proporção menor, cama de solteiro, abajur morno, estante baixa com livros/objetos simples — **identidade visual inequívoca sem apelo melodramático**, reforçando o objetivo central de proteção.
5. **Banheiro / Recuo de Corredor (Sul-Centro):** pequeno volume que quebra a simetria artificial do corredor e oferece ponto de cobertura ou verificação rápida.

---

## 3. Fluxo de Jogabilidade, Tensão e Rejogabilidade

### 3.1 Três atos espaciais orgânicos em *Fractured Trust*
1. **Ato 1 — Perímetro e Primeiras Escolhas (0:00–1:30):** Equipe fora da casa; jogador inicia a ligação externa (`Negotiate`), escolhe se contém o perímetro frontal, envia dois agentes para a garagem (urgência do ferido) ou flanqueia pelo corredor lateral para olhar pelas janelas do pátio.
2. **Ato 2 — Térreo e Assistência (1:30–4:00):** Acesso à garagem (localizar e acionar assistência para o ferido sem deixar a escada desprotegida), limpeza visual cautelosa da área social e decisão sobre quando subir.
3. **Ato 3 — Pavimento Superior e Resolução (4:00–7:00):** Subida controlada pela escada, leitura de portas fechadas (`D4`/`D5`/`D6`), coordenação entre negociação verbal contínua e posicionamento não-agressivo no corredor superior para localizar a criança, confirmar o estado da esposa e encerrar a crise sem violência.

### 3.2 Rejogabilidade sem quebrar autoria
Sem transformar o cenário em labirinto procedural, a **semente do cenário** pode variar com regras narrativas verossímeis:
- **Alocação superior:** se a criança e o pai estão no Quarto da Criança, na Suíte ou separados entre Escritório e Quarto; onde a esposa está (térreo nos fundos vs suíte superior).
- **Estado inicial de aberturas:** porta interna da garagem fechada vs entreaberta; porta do pátio trancada vs destrancada.
- **Perfil emocional inicial:** receptividade na linha externa e velocidade com que o estado do ferido na garagem exige assistência prioritária.

### 3.3 Compatibilidade nativa com FPS (CU-009)
- **Altura de mobiliário coerente:** ilha de cozinha (`0,90 m`), sofás (`0,82 m`), camas (`0,58 m`), sedã (`1,45 m`), bancadas (`0,92 m`) e guarda-corpo da escada (`1,05 m`) funcionam tanto como bloqueios/coberturas legíveis em RTS quanto como obstáculos verossímeis em `1,65 m` de altura de olhos no FPS.
- **Framing de portas e luz:** portas com batentes profundos e feixe de luz quente vazando por baixo da folha criam pontos focais naturais em primeira pessoa (ver [fps-perspective-mockup.png](../mockups/cu-006b/fps-perspective-mockup.png)).

---

## 4. Transição Incremental (Sem Retrabalho para o Astra)

Para respeitar o cronograma de CU-006C–E e CU-007:
- **Etapa 1 (CU-006C–E):** Manter o motor de `Residence` (`boards[0..1]`, portas, `Inspect`, escada) intacto; testar primeiro a ampliação da planta para incluir o **staging externo + garagem com acesso externo + quarto superior distinto** ainda em blocos limpos de `residence_view.gd`.
- **Etapa 2 (CU-007):** Substituir os blocos procedurais por módulos GLB em **Hybrid Stylized Realism** (`2,9 m` de pé-direito com shader `cutaway_y`), janelas com visão parcial e mobiliário modular seguindo [ASSET_PRODUCTION_PIPELINE.md](ASSET_PRODUCTION_PIPELINE.md).
