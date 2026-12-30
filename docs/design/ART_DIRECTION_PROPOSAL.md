# Crisis Unit: Tactical Command — Proposta Macro de Direção Artística

| Campo | Valor |
| --- | --- |
| **Escopo** | Avaliação comparativa das três grandes abordagens estéticas (A, B e C) e alinhamento com a diretriz do Game Director estabelecendo **Realismo Estilizado (Stylized Realism)** |
| **Status** | **Aprovada conceitualmente pelo Game Director (2026-12-30)** — Macro B (**Realismo Estilizado**) → Variação C (**Hybrid Stylized Realism**), sujeita à validação em protótipos |
| **Documento detalhado (Art Bible v0.1)** | [ART_BIBLE.md](ART_BIBLE.md) (aprofunda as 3 variações dentro de Stylized Realism: Cinematic, Tactical e Hybrid) |
| **Comparativos visuais** | [comparison-a-b-c.png](../mockups/art-direction/comparison-a-b-c.png) · [stylized-realism-palettes-spec.svg](../mockups/art-direction/stylized-realism-palettes-spec.svg) |

---

## 1. Alinhamento com a Diretriz do Game Director

Na Fase 5 da revisão da CU-006B, avaliamos as três macro-direções clássicas para um jogo tático contemporâneo com evolução híbrida RTS + FPS:
- **Macro A — Realismo Tático Cinematográfico (Fotorrealismo PBR pleno)**
- **Macro B — Realismo Estilizado de Alta Qualidade (Stylized Realism)** ← *Estabelecida como direção preferencial pelo Game Director*
- **Macro C — Visual Estratégico Minimalista e Sofisticado (Abstração arquitetônica limpa)**

Este documento compara objetivamente as três macro-direções para fundamentar por que a decisão pelo **Realismo Estilizado** é estrategicamente superior para *Crisis Unit*, e em seguida encaminha a especificação detalhada de suas três sub-variações (**Cinematic**, **Tactical** e **Hybrid**) para a [Art Bible v0.1](ART_BIBLE.md).

---

## 2. Comparativo das Três Macro-Direções

### Macro A — Realismo Tático Cinematográfico (Fotorrealismo Pleno)
- **Paleta de cores:** Tons fotográficos densos (pretos profundos, concreto úmido, madeira envelhecida, sujeira ambiental realista, ciano/âmbar contidos).
- **Iluminação:** Global Illumination pesada (SDFGI/VoxelGI), reflexos planares/SSR complexos, múltiplos focos dinâmicos com sombras suaves de alta resolução, pós-processamento fílmico intenso.
- **Materiais e texturas:** PBR fotogramétrico 2K–4K por asset (micro-arranhões, sujeira procedural em camadas, múltiplos shaders de tecido/pele/vidro).
- **Estilo dos personagens:** Anatomia 100% realista de alta contagem poligonal (40k–80k tris), captura facial/movimento detalhada, equipamentos ricos em fivelas e tiras individuais.
- **Linguagem de interface:** Diegética ultra-fina ou vidro escuro quase transparente para não competir com o fotorrealismo.
- **Referências de estudo estético:** *Ready or Not*, *Tom Clancy's The Division* (apenas análise de atmosfera, densidade material e iluminação).
- **Complexidade e custo computacional:** **Muito Altos.** Exige time de arte especializado em fotogrametria/sculpting e coloca pressão severa sobre o renderizador Compatibility / Metal do MacBook Air M4 16 GB quando houver múltiplos pavimentos e futura câmera FPS.
- **Viabilidade independente:** **Baixa** para vertical slice e equipe enxuta (alto risco de "vale da estranheza" em animações/rostos e lentidão extrema na produção de novos cenários).
- **Mesma geometria RTS + FPS:** Tecnicamente possível com LODs agressivos, mas exige manutenção custosa de 3–4 níveis de malha e texturas pesadas.

### Macro B — Realismo Estilizado de Alta Qualidade (*Stylized Realism*) ★ **ESCOLHIDA**
- **Paleta de cores:** Predominantemente dessaturada (ardósia, grafite, concreto frio, gesso fosco) equilibrada com madeiras quentes contemporâneas e acentos controlados de ciano (`#54DCE8`) e âmbar (`#D99F59`) reservados estritamente a leitura tática e narrativa.
- **Iluminação:** Atmosférica e direcionada (crepúsculo frio lá fora × piscinas quentes internas), usando LightmapGI / iluminação mista leve + sombras limpas, sem depender de ray tracing pesado.
- **Materiais e texturas:** PBR com **detalhamento seletivo** (1K–2K com mapas ORM compactados, foco na resposta correta de *roughness* entre reboco fosco, madeira acetinada e metal escovado, evitando ruído fotográfico excessivo).
- **Estilo dos personagens:** **Anatomia e proporções humanas realistas (`1,78 m`, proporção 1:7,5 — jamais cartunesco ou low-poly genérico)**, mas com geometria limpa e silhuetas de equipamento intencionalmente legíveis a 22 m (RTS) e convincentes a 1,2 m (FPS).
- **Linguagem de interface:** Vidro tático grafite/navy contemporâneo com tipografia técnica precisa, bordas finas e alta legibilidade em 1152×720, 1080p e ultrawide.
- **Referências de estudo estético:** Síntese original estudando atmosfera de *Ready or Not* / *The Division*, clareza tática de *Door Kickers 2* / *XCOM 2* e sobriedade narrativa de *This Is the Police*.
- **Complexidade e custo computacional:** **Moderados e previsíveis.** Compatível com `GL Compatibility` e `Forward+` no Godot 4.8, rodando com ampla folga no MacBook Air M4 16 GB.
- **Viabilidade independente:** **Alta.** Ideal para pipeline modular Blender + trim sheets + assistência de IA na ideação/texturas base.
- **Mesma geometria RTS + FPS:** **Excelente** — é exatamente o ponto ótimo onde o mesmo ativo 3D (com 2–3 LODs simples) parece limpo no RTS e imersivo/adulto no FPS.

### Macro C — Visual Estratégico Minimalista e Sofisticado
- **Paleta de cores:** Arquitetura quase monocromática (maquete tática em azul-aço, branco-gelo e concreto neutro) com fortes acentos gráficos de estado.
- **Iluminação:** Difusa, quase de estúdio/maquete arquitetônica, com sombras muito suaves e mínima dramaticidade atmosférica.
- **Materiais e texturas:** Superfícies foscas quase lisas com variação mínima de roughness e micro-textura quase inexistente.
- **Estilo dos personagens:** Silhuetas humanas estilizadas/simplificadas quase sem detalhamento facial ou de vestuário.
- **Linguagem de interface:** Editorial/gráfica minimalista, fundindo mapa e HUD como um painel de controle abstrato.
- **Referências de estudo estético:** Maquetes arquitetônicas contemporâneas e abstração gráfica sóbria (como princípios de leitura de *This Is the Police* aplicados ao 3D).
- **Complexidade e custo computacional:** **Baixos.** Muito rápido de produzir e levíssimo no M4.
- **Viabilidade independente:** **Muito Alta para RTS puro**, porém **inadequada para a visão futura de FPS (CU-009)**: ao descer a câmera para `1,65 m` de altura em primeira pessoa, superfícies excessivamente minimalistas parecem vazias, frias e perdem o peso emocional humano de *Fractured Trust*.

---

## 3. Matriz Comparativa e Recomendação Definitiva

| Critério | Macro A (Fotorrealismo) | Macro B (Stylized Realism) ★ | Macro C (Minimalista) |
| --- | :---: | :---: | :---: |
| Identidade adulta e tensão narrativa | Muito Alta | **Muito Alta** | Média |
| Legibilidade tática em RTS isométrico | Média (ruído visual) | **Alta** | Muito Alta |
| Imersão em futura câmera FPS (CU-009) | Muito Alta | **Alta** | Baixa |
| Reaproveitamento da mesma geometria RTS + FPS | Difícil / caro | **Excelente** | Fraco no FPS |
| Sustentabilidade para dev independente | Baixa | **Alta** | Muito Alta |
| Conforto no MacBook Air M4 (16 GB) | Baixo–Médio | **Alto** | Muito Alto |
| Envelhecimento visual ao longo dos anos | Envelhece rápido | **Atemporal** | Bom, porém frio |

**Decisão consolidada (2026-12-30):** **Realismo Estilizado (Macro B)** — especificamente na sub-variação **C · Hybrid Stylized Realism** — aprovado conceitualmente pelo Game Director como identidade visual preferencial, com detalhes visuais sujeitos à aprovação dos mockups e dos primeiros protótipos. Especificação completa na [Art Bible v0.1 (docs/design/ART_BIBLE.md)](ART_BIBLE.md).
