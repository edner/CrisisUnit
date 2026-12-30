# Crisis Unit: Tactical Command — Art Bible v0.1 (Stylized Realism)

| Campo | Valor |
| --- | --- |
| **Versão** | `v0.1` — **Aprovada conceitualmente pelo Game Director (2026-12-30)** |
| **Direção Artística** | **Realismo Estilizado (Stylized Realism)** — Estética adulta, contemporânea, sofisticada e cinematográfica |
| **Variação Aprovada** | **Variação C — Hybrid Stylized Realism** (geometria, materiais e iluminação unificados para RTS + FPS; detalhes visuais sujeitos à aprovação dos mockups e primeiros protótipos) |
| **Alvo técnico** | Godot `4.8` Standard · macOS (MacBook Air M4 16 GB RAM) e Windows *(orçamentos poligonais, draw calls e 60 FPS são metas preliminares sujeitas a benchmarks)* |
| **Pranchas visuais** | [docs/mockups/art-direction/](../mockups/art-direction/) · [docs/mockups/cu-006b/](../mockups/cu-006b/) |

> [!IMPORTANT]
> **O que Stylized Realism NÃO é neste projeto:** NÃO é arte cartunesca, NÃO é low-poly facetado genérico, NÃO usa proporções exageradas/chibi e NÃO usa cores saturadas de quadrinhos. É uma estética **adulta, sóbria, arquitetonicamente convincente e cinematográfica**, na qual a simplificação geométrica e material é uma escolha intencional de legibilidade, coesão e sustentabilidade.

---

## 1. Os 10 Princípios Visuais de Crisis Unit

1. **Anatomia e proporções humanas realistas:** altura padrão de `1,78 m` (`1:7,5` cabeça-corpo), postura natural e peso corporal verossímil — respeitando a gravidade humana de uma crise real sem caricatura.
2. **Silhuetas reconhecíveis no RTS:** cada função da equipe (Comando, Ponto, Apoio, Negociação/Médico) distingue-se a `22 m` de distância por leitura de ombros, capacete/headset, equipamento dorsal fictício e faixa de identificação fosca — sem depender de contornos cartunescos grossos.
3. **Geometria intencionalmente simplificada:** planos arquitetônicos limpos, chanfros controlados em bordas que pegam luz (`bevel` de `1–2 cm` em móveis e portais) e remoção de micro-ruído que vira *aliasing* na câmera isométrica.
4. **Materiais PBR com detalhamento seletivo:** a sensação tátil vem da **variação disciplinada de *roughness*** (reboco fosco `0,85` × carvalho acetinado `0,52` × metal escuro escovado `0,35` × vidro `0,10`), não de sujeira fotográfica excessiva.
5. **Arquitetura contemporânea e convincente:** residências e interiores críveis (rodapés, batentes profundos, guarda-corpos, janelas proporcionais, mobiliário doméstico coerente), com pé-direito real (`2,9 m`) preparado para recorte no RTS e imersão total no FPS.
6. **Iluminação atmosférica e cinematográfica:** contraste controlado de temperatura — exterior frio em azul-ardósia crepuscular (`6500K–7200K`) contra bolsões internos quentes de abajures e luminárias (`2900K–3300K`) que guiam o olhar e reforçam a tensão.
7. **Paleta predominantemente dessaturada:** `80%` da cena opera entre `10%` e `24%` de saturação (ardósia, grafite, concreto, bege-gesso, madeira sóbria), reservando saturação seletiva apenas para sinais táticos e focos narrativos.
8. **Contraste visual a serviço da jogabilidade:** pisos e paredes mantêm valores médios-controlados para que operadores, contatos descobertos, fantasmas translúcidos (`LAST_SEEN`), portas e rotas tenham separação figura-fundo imediata.
9. **Equipamentos fictícios visualmente coerentes:** ótica, sensores compactos, coletes utilitários e terminais de comunicação possuem desenho industrial contemporâneo original, **sem marcas comerciais, sem brasões policiais reais e sem replicar procedimentos táticos reais**.
10. **Identidade artística original e consistente:** a mesma assinatura cromática, tipográfica e material costura 3D, iluminação, partículas discretas e HUD numa única obra coesa.

---

## 2. Estudo de Princípios em Referências Conceituais

> Estudo analítico exclusivo de linguagem visual, atmosfera e legibilidade — **zero reprodução** de assets, UI, mapas ou identidade de jogos comerciais.

| Referência estudada | Princípio absorvido para Crisis Unit | O que descartamos deliberadamente |
| --- | --- | --- |
| **Ready or Not** | Tensão arquitetônica realista em ambientes domésticos, peso da iluminação interna noturna/crepuscular e sensação de vulnerabilidade em batentes de porta no FPS. | Fotorrealismo de altíssimo custo, escuridão excessiva que prejudica visão isométrica e estética gráfica de violência explícita. |
| **Door Kickers 2** | Leitura instantânea de portas, linhas de visão, vetores de entrada e postura dos operadores de cima para baixo, com alto contraste entre arquitetura e unidade. | Visão estritamente 2D top-down e estética puramente militarizada sem dimensão emocional/narrativa doméstica. |
| **XCOM 2** | Contraste limpo entre arquitetura contemporânea, ícones diegéticos elegantes de cobertura/escudo e separação clara entre foco de ação e cenário. | Estética sci-fi exagerada, cores neon saturadas e proporções heroicas estilizadas. |
| **The Division** | Paleta urbana dessaturada adulta, materiais PBR contemporâneos críveis e HUD tática geométrica fina integrada com naturalidade ao espaço 3D. | Sobrecarga de números de RPG/loot e densidade extrema de detritos urbanos (inviável para equipe independente). |
| **This Is the Police** | Sobriedade temática, foco no dilema moral e na gestão de crise/negociação com identidade gráfica madura e contida. | Abstração flat/isométrica minimalista que não sustentaria a futura câmera em primeira pessoa. |

---

## 3. Comparativo das Três Variações Dentro do Realismo Estilizado

### Comparativo Direto Lado a Lado (Mesmo Ângulo da Residência *Fractured Trust*)

![Comparativo direto A × B × C no mesmo ambiente de Fractured Trust](../mockups/art-direction/comparison-a-b-c.png)

![Paletas de cores e orçamentos técnicos A × B × C (SVG)](../mockups/art-direction/stylized-realism-palettes-spec.svg)

---

### Variação A — Cinematic Stylized Realism

![Prancha Art Bible — Variação A: Cinematic Stylized Realism](../mockups/art-direction/variation-a-cinematic.png)

- **Proposta estética:** Prioriza drama cinematográfico, profundidade atmosférica e impacto emocional intenso — como um thriller policial contemporâneo de prestígio.
- **Vistas (ver prancha acima):**
  - *Isométrica externa:* Crepúsculo profundo / *blue hour*, asfalto ligeiramente úmido, janelas superiores com brilho âmbar suave através de cortinas.
  - *Isométrica interna & dois pavimentos:* Sombras marcadas, piscinas quentes de abajures contrastando com corredores frios em penumbra.
  - *Perspectiva FPS:* Imersão máxima — luz quente vazando pela fresta da porta em contraste com sombras densas no corredor.
  - *Personagens:* Equipamento escuro fosco com destaque sutil de luz de contorno (*rim light*) fria.
- **Paleta:** `#0D141C` (noite profunda) · `#1E2B38` (ardósia) · `#3D4B56` (concreto frio) · `#8F7C68` (madeira escura) · `#D99B52` (tungstênio quente) · `#4EC5D4` (ciano contido).
- **Materiais e texturas:** PBR com maior micro-variação de rugosidade (asfalto úmido, desgaste leve em rodapés e madeira).
- **Iluminação diurna vs. noturna:** Brilha especialmente no crepúsculo/noite; em dia nublado pede névoa leve e nuvens baixas para manter o clima pesado.
- **Complexidade de produção:** Média–Alta (exige calibragem fina de luz/exposição em cada cômodo para não criar zonas escuras ilegíveis no RTS).
- **Desempenho qualitativo (estimativa):** Moderado–Alto (depende mais de luzes pontuais com sombra, névoa volumétrica ou glow sutil; em `Compatibility` no M4 exige limitar luzes dinâmicas simultâneas).
- **Compatibilidade Godot 4.8 & MacBook Air M4 (16 GB):** Viável usando LightmapGI + 2–3 luzes dinâmicas por andar, mas exige controle rigoroso para manter 60 fps.
- **Ponto forte / Risco:** Máxima imersão cinematográfica; **risco real de zonas escuras esconderem quinas, portas e posturas durante o RTS isométrico.**

---

### Variação B — Tactical Stylized Realism

![Prancha Art Bible — Variação B: Tactical Stylized Realism](../mockups/art-direction/variation-b-tactical.png)

> *Nota de transparência:* Na prancha conceitual B, o rótulo do 5º swatch renderizou `#EDA854` (valor canônico na tabela e no SVG: `#E0A854`) e a arquitetura apresentou linhas de contorno ligeiramente mais marcadas; na implementação 3D final em Godot 4, a leitura virá de iluminação PBR limpa e oclusão de ambiente, sem contorno 2D cartunesco.

- **Proposta estética:** Prioriza clareza estratégica absoluta, precisão arquitetônica e leitura imediata de cobertura, portas e linhas de visão.
- **Vistas (ver prancha acima):**
  - *Isométrica externa:* Dia nublado neutro, leitura cristalina do driveway, paredes, portões e posicionamento da equipe.
  - *Isométrica interna & dois pavimentos:* Planos limpos com luz indireta generosa (nenhum canto opaco), separação imediata entre piso, mobiliário e operadores.
  - *Perspectiva FPS:* Corredor bem iluminado, extremamente limpo e legível, porém visualmente mais clínico/frio.
  - *Personagens:* Contraste figura-fundo elevado (uniforme cinza-frio sob colete grafite escuro + faixa ciano nítida).
- **Paleta:** `#121C26` · `#273847` · `#5A6B78` · `#B8AEA0` · `#E0A854` · `#5DEAF2`.
- **Materiais e texturas:** Superfícies mais homogêneas e limpas, baixa variação de desgaste, foco em cor de valor controlado.
- **Iluminação diurna vs. noturna:** Excelente em luz diurna nublada; à noite exige fill ambiental mais alto (reduzindo um pouco a sensação de mistério).
- **Complexidade de produção:** **Baixa–Média** (a mais rápida de produzir e calibrar).
- **Desempenho qualitativo (estimativa):** **Muito leve** (mínimo de pós-processamento e luzes dinâmicas; excelente folga em `Compatibility` no M4).
- **Compatibilidade Godot 4.8 & MacBook Air M4 (16 GB):** Excelente.
- **Ponto forte / Risco:** Melhor leitura estratégica pura; **risco de parecer clínico ou perder tensão emocional/atmosférica quando o jogador entrar em modo FPS (CU-009).**

---

### Variação C — Hybrid Stylized Realism ★ **DIREÇÃO DEFINITIVA RECOMENDADA**

![Prancha Art Bible — Variação C: Hybrid Stylized Realism](../mockups/art-direction/variation-c-hybrid.png)

![Estudo de Personagens e Iluminação Dia vs. Noite — Hybrid Stylized Realism](../mockups/art-direction/characters-and-lighting-study.png)

- **Proposta estética:** O ponto de equilíbrio projetado **desde o primeiro dia para a visão híbrida RTS + FPS com um único conjunto de assets**. Combina a sobriedade atmosférica e o contraste quente/frio da Variação A com o piso de luminosidade controlada e a clareza de silhueta da Variação B.
- **Vistas (ver pranchas acima + [hud-evolution-mockup.png](../mockups/cu-006b/hud-evolution-mockup.png) + [fps-perspective-mockup.png](../mockups/cu-006b/fps-perspective-mockup.png)):**
  - *Isométrica externa:* Final de tarde / início de crepúsculo (*late dusk*) — céu frio ardósia mantendo todo o terreno perfeitamente legível, enquanto luzes quentes internas já revelam vida e tensão nas janelas.
  - *Isométrica interna & dois pavimentos:* Recorte limpo em `2,4 m` no RTS com oclusão de ambiente suave, piso de carvalho/concreto em valor médio-baixo e iluminação ambiente calibrada para que **nenhuma porta ou quina desapareça no breu**.
  - *Screenshot conceitual com HUD:* HUD de vidro grafite translúcido (`#0E1722`) harmonizada com a paleta do cenário, destacando apenas interações ativas em ciano/âmbar.
  - *Perspectiva FPS:* Ao desativar o plano de recorte, a mesma geometria de `2,9 m` + teto + arandelas quentes cria imediatamente um thriller tático adulto, tenso e verossímil.
  - *Personagens:* 4 operadores com anatomia realista (`1,78 m`), silhuetas distintas por função (A1 Comando, A2 Ponto, A3 Recon/Apoio, A4 Negociação/Médico) e civis em roupas domésticas dessaturadas quentes que contrastam naturalmente com os uniformes escuros frios da equipe.
- **Paleta oficial:**
  - *Base escura / HUD:* `#0F1924` (Deep Navy) · `#223242` (Tactical Slate)
  - *Arquitetura fria:* `#536270` (Concrete Steel) · `#3A4652` (Garage Floor)
  - *Arquitetura quente:* `#C7BFA9` (Matte Plaster) · `#7E5C49` (Warm Oak) · `#4F382F` (Walnut Trim)
  - *Sinais de jogo (uso restrito):* `#54DCE8` (Action Cyan) · `#D99F59` (Alert / Tungsten Amber) · `#6EE0A8` (Resolved Emerald) · `#E87A72` (Risk / Cancel Coral)
- **Iluminação diurna vs. noturna:** Suporta ambos os climas com a mesma malha e materiais — *Dia nublado* (6000K difusa + leve luz interna) para missões de rotina/reconhecimento e *Crepúsculo/Noite* (6800K exterior + 3100K interior, **recomendado para *Fractured Trust***) para máxima carga dramática.
- **Complexidade de produção:** **Média** (sustentável com kit modular em Blender + trim sheets + 2–3 LODs).
- **Desempenho qualitativo (estimativa preliminar):** **Alto** — meta preliminar de `60 fps` estáveis em `1080p` no MacBook Air M4 16 GB (sujeita a benchmarks reais na CU-007) usando `LightmapGI` para luz indireta + 1 `DirectionalLight3D` + até 4 luzes pontuais sem sombra ou com sombra estática nos cômodos principais.
- **Compatibilidade Godot 4.8:** Total (tanto em `GL Compatibility` durante a vertical slice quanto com upgrade futuro opcional para `Forward+` se necessário).

---

## 4. Direção Aprovada Conceitualmente e Justificativa

**Direção aprovada conceitualmente pelo Game Director (2026-12-30): Variação C — Hybrid Stylized Realism.** Os detalhes visuais específicos (materiais, silhuetas, iluminação por cômodo e acabamentos) permanecem sujeitos à validação sobre os mockups e os primeiros protótipos jogáveis no Godot 4.8.

| Critério de decisão | Por que Variação C vence A e B |
| --- | --- |
| **Identidade artística** | Cria uma assinatura própria, adulta e imediatamente reconhecível (crepúsculo frio × intimidade quente doméstica) sem cair em fotorrealismo genérico nem em visual de maquete clínica. |
| **Jogabilidade (RTS)** | Garante leitura rápida de quinas, portas, posturas (`Stand`/`Low`) e rotas sem sacrificar o clima de incerteza de *Fractured Trust*. |
| **Imersão (futuro FPS — CU-009)** | Os mesmos corredores, portas e personagens sustentam a tensão de primeira pessoa a `1,2 m` da câmera sem exigir duplicação de assets. |
| **Sustentabilidade da produção** | Texturas PBR seletivas (`1K` em arquitetura/móveis, `2K` em personagens) + modularidade permitem a uma equipe enxuta construir missões futuras em dias, não meses. |
| **Desempenho no M4 16 GB** | Mantém ampla margem de GPU/RAM unificada no MacBook Air M4 e portabilidade direta para placas intermediárias no Windows. |

> *Os padrões técnicos completos de densidade poligonal, texturas, ORM, LODs, rigging, sombras, nomenclatura e fluxo Blender → Godot → Git LFS estão detalhados em [ASSET_PRODUCTION_PIPELINE.md](ASSET_PRODUCTION_PIPELINE.md).*
