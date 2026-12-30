# Crisis Unit: Tactical Command — Pipeline de Produção de Assets (v0.1)

| Campo | Valor |
| --- | --- |
| **Direção alvo** | **Hybrid Stylized Realism** ([ART_BIBLE.md](ART_BIBLE.md)) |
| **Ferramentas centrais** | **Blender 4.x** (modelagem/UV/rig/animação) · **Godot 4.8 Standard** (importação `.glb`, shaders, iluminação) · **IA assistida** (ideação, conceitos, base de texturas/áudio — nunca substituto de topologia final) · **Git LFS** (binários) |
| **Dependências proprietárias** | **Nenhuma obrigatória** (workflow 100% viável com Blender + Krita/Material Maker/ArmorPaint + Godot) |
| **Hardware de referência** | MacBook Air M4 (16 GB RAM unificada, macOS) + Windows desktop/laptop intermediário |

> [!IMPORTANT]
> **Metas preliminares vs. benchmarks medidos:** Todos os números de triângulos, draw calls (`< 180`), VRAM (`< 600 MB`) e `60 fps` abaixo são **metas preliminares de orçamento de produção**, **não benchmarks medidos** na build greybox atual da CU-006B. Cada marco de produção (a partir dos primeiros protótipos na CU-007) deverá medir desempenho real no Profiler do Godot 4.8 no MacBook Air M4 (16 GB) e em Windows, ajustando os limites com base em dados empíricos.

---

## 1. Fluxo Ponta a Ponta (Blender → Godot 4.8)

```text
[1. Conceito / Blockout]       [2. Modelagem Modular]        [3. PBR & Baking]
Referência + IA (concept)  ──▶ Blender (escala 1m = 1u,  ──▶ Trim Sheets / Atlas ORM
+ Planta validada em jogo      grid 0,5 m, origem limpa)      (Krita / Material Maker)
                                                                      │
[6. Versionamento]             [5. Integração Godot 4.8]     [4. Exportação GLB]
.blend/.wav/.png fonte     ◀── Cena .tscn, colisão simples, ◀── .glb (glTF 2.0 binary,
em Git LFS + asset manifest    LODs, shader cutaway_y         Y-up, escala aplicada)
```

### Papel disciplinado de ferramentas de IA no pipeline
- **Permitido e incentivado:** geração de *moodboards*, variações de paleta/iluminação, *concept art* de mobiliário/silhuetas de equipamento fictício, rascunhos de texturas tileáveis (sempre revisados, padronizados e convertidos em mapas PBR limpos) e prototipagem de variações sonoras originais/licenciadas.
- **Restrição de qualidade e procedência:** malhas 3D geradas por IA **nunca vão direto para o jogo** sem retopologia limpa em Blender (garantindo pivô exato no grid de `0,5 m`, normais consistentes, LODs e UVs econômicos). Todo asset externo ou assistido deve constar no **Asset Manifest** com origem, licença e autor (`ART_DIRECTION.md`).

---

## 2. Padrões Técnicos por Categoria de Asset

### 2.1 Escala e Grid (Inviolável — Compatibilidade RTS + FPS)
- **Unidade:** `1 unidade Godot = 1 metro real` (`Blender Metric 1.0`).
- **Grade arquitetônica:** múltiplos exatos de **`0,50 m`** (compatível com `LabMap.CELL = 0.5`).
- **Dimensões humanas e arquitetônicas padrão:**
  - Altura do operador / adulto: **`1,78 m`** (olhos em FPS: `1,65 m`; agachado `Low`: `1,15 m`).
  - Pé-direito livre: **`2,90 m`** (laje/entrepiso `0,20 m` → passo vertical de **`3,10 m`** entre pavimentos).
  - Porta padrão: vão livre **`1,00 × 2,10 m`** (batente com pivô exatamente na dobradiça para rotação `0° → 95°`).
  - Espessura de parede: externa `0,25 m`, interna `0,15 m`.

### 2.2 Orçamento de Densidade Poligonal, Texturas e LODs (Metas)

| Categoria | LOD0 (FPS / Close `0–6 m`) | LOD1 (RTS Padrão `6–22 m`) | LOD2 (Distante `> 22 m`) | Texturas PBR (albedo + normal + ORM) | Observações de produção |
| --- | :---: | :---: | :---: | :---: | --- |
| **Operadores (A1–A4)** | `14k – 22k` tris | `6k – 9k` tris | `2,5k – 4k` tris | `2048 × 2048` (corpo + gear em 1–2 materiais) | Esqueleto único compartilhado; variantes por anexos modulares (capacete, bolsa, sensor). |
| **Civis / NPCs** | `10k – 16k` tris | `4,5k – 7k` tris | `2k – 3k` tris | `1024 × 1024` a `2048 × 2048` | Mesmo rig humanoide para reaproveitamento de animações base (caminhar, conversar, hesitar). |
| **Equipamentos fictícios** | `1,2k – 3k` tris | `500 – 1,2k` tris | `200` tris | `1024 × 1024` (atlas compartilhado) | Câmera sob porta, tablet/rádio, kit médico abstrato, microdrone (CU-010+). |
| **Módulos arquitetônicos** (parede `2×2,9 m`, piso `2×2 m`, escada) | `150 – 600` tris | `80 – 250` tris | Box simplificado | `1024 × 1024` *tileable* + **Architectural Trim Sheet `2048 × 2048`** | Reaproveita 1 trim sheet para rodapés, batentes, molduras e guarda-corpos em toda a casa. |
| **Portas e janelas interativas** | `800 – 1,8k` tris | `350 – 700` tris | `120` tris | Compartilhado no Trim Sheet (`1024²`/`2048²`) | Folha separada do batente com pivô na dobradiça; maçaneta modelada para leitura em FPS. |
| **Mobiliário hero** (sofá, cama, ilha, escrivaninha) | `1,5k – 4k` tris | `600 – 1,5k` tris | `200 – 400` tris | `1024 × 1024` por peça ou atlas por cômodo | Chanfros de `1–2 cm` nas arestas principais para capturar luz suave sem normal maps ruidosos. |
| **Props pequenos** (abajur, livros, cadeira, quadros) | `200 – 900` tris | `100 – 350` tris | Desligado (`visibility_range`) | `1024 × 1024` (atlas por tema) | Ocultar props puramente decorativos além de `28 m` para economizar draw calls. |
| **Veículo da garagem (sedã)** | `12k – 18k` tris | `5k – 8k` tris | `2k` tris | `2048 × 2048` (lataria + vidro separado) | Geometria estática simplificada no interior (vidros levemente escurecidos). |

---

## 3. Padrões de Materiais PBR, Shaders e Iluminação no Godot 4.8

### 3.1 Materiais PBR (Empacotamento ORM)
- Usar sempre o padrão **Metallic-Roughness com textura ORM empacotada**:
  - `*_albedo.png` (sRGB, **sem sombras pintadas**, saturação contida conforme Art Bible).
  - `*_normal.png` (OpenGL `+Y`, normal map limpo para chanfros/veios de madeira/tecido).
  - `*_orm.png` (Linear: **R** = Ambient Occlusion, **G** = Roughness, **B** = Metallic).
- **Faixas de Roughness da Hybrid Stylized Realism:**
  - Reboco / parede fosca: `0,82 – 0,92` (evita brilho plástico sob luz de teto).
  - Tecido / estofado / uniforme: `0,78 – 0,90`.
  - Madeira acetinada (piso carvalho, portas): `0,45 – 0,65`.
  - Concreto da garagem: `0,72 – 0,85`.
  - Metal escovado / equipamento: `0,30 – 0,48` (`metallic: 0,75 – 0,95`).
  - Vidro de janelas/pátio: `0,08 – 0,15` com transparência leve e reflexo discreto.

### 3.2 Shader de Recorte Arquitetônico (`cutaway_wall.gdshader`)
- Um único `ShaderMaterial` leve aplicado às paredes e tetos permite usar a **mesma cena 3D de `2,9 m` em RTS e FPS**:
  - Uniform global `cutaway_height` (em RTS no térreo = `2,40 m`; no piso superior = `5,50 m`; em FPS = `999,0 m`, desativado!).
  - Uniform opcional `fade_focus_pos` para aplicar *dithered fade* suave em qualquer parede posicionada diretamente entre a câmera RTS e um agente selecionado.
  - Corte limpo com cor de tampa escura (`#14202C`) na seção transversal para manter leitura de planta profissional.

### 3.3 Iluminação, Sombras e Metas de Otimização (M4 16 GB)
- **Luz base:** `WorldEnvironment` com céu procedural crepuscular + `DirectionalLight3D` fria (`6500K`, sombra direcional única com `2048` ou `4096` e `max_distance = 45 m`).
- **Luz interior:** `LightmapGI` pré-assado (*baked*) para luminárias fixas dos cômodos (garantindo piscinas quentes `3100K` ricas a **custo quase zero por quadro** no M4 e em `GL Compatibility`!), somado a no máximo `2–4` luzes dinâmicas leves sem sombra (ou com sombra apenas em portas que abrem/fecham, se o orçamento de frame permitir).
- **Orçamento-alvo para a cena completa *Fractured Trust* (Metas):**
  - Triângulos visíveis simultâneos em RTS: **`< 250.000 tris`** (com LOD1/LOD2 ativos).
  - Draw calls por quadro: **`< 180`** (via `MultiMeshInstance3D` para módulos repetidos/vegetação e compartilhamento de Trim Sheets).
  - VRAM de texturas residentes (cena + personagens + UI): **`< 600 MB`** (compressão VRAM `BPTC`/`ASTC` no Godot 4.8).
  - Frame time alvo: **`< 16,6 ms` (`60 fps` estáveis)** em `1920×1080` no MacBook Air M4 16 GB.

---

## 4. Rigging, Animações, VFX e Áudio

### 4.1 Rigging e Animações (Esqueleto Unificado)
- **Rig único humanoide** compatível com `SkeletonProfileHumanoid` do Godot 4.8 (`~52–60 ossos`, sem ossos faciais pesados na v0.1).
- **Biblioteca mínima v0.1 (reutilizada por todos os operadores):**
  1. `idle_stand`, `idle_crouch` (com micro-respiração sutil)
  2. `walk_tactical` (velocidade `4,0 u/s` alinhada a `MoveRoute.SPEED` para evitar deslize de pés!), `turn_left_90`, `turn_right_90`
  3. `cover_enter_stand`, `cover_enter_low`, `cover_peek_left`, `cover_peek_right`
  4. `door_approach_open`, `door_close`, `door_inspect_lean`
  5. `talk_calm_gesture`, `assist_kneel` (para CU-006C assistência médica abstrata)
- **Biblioteca mínima NPCs:** `idle_tense`, `idle_calm`, `walk_civilian`, `talk_listen`, `talk_agree`, `seated_or_injured_abstract` (postura discreta sem conteúdo gráfico).
- Exportação de animações como biblioteca compartilhada `.glb` (`AnimationLibrary` no Godot) — uma animação vale para todos os personagens do mesmo rig!

### 4.2 Efeitos Visuais (VFX) e Sonoros (SFX)
- **VFX contidos (sem poluição arcade):** partículas sutis de poeira/chuva leve externa no crepúsculo, feixe suave de luz sob portas entreabertas, anel diegético limpo no piso para confirmação de clique e indicador sutil de onda sonora no `Talk`/Negociação.
- **Pipeline de Áudio (fontes originais/licenciadas, formato `.wav` em Git LFS → `.ogg`/`.wav` comprimido no Godot):**
  - **Camada 1 (Ambiente):** exterior noturno sutil, silêncio interno com leve zumbido doméstico (atenuação por pavimento/porta aberta!).
  - **Camada 2 (Foley):** passos em madeira vs. concreto da garagem, trava/dobradiça de porta, tecido discreto ao agachar.
  - **Camada 3 (UI & Rádio):** cliques táticos secos e macios (volume baixo), filtro passa-banda (`300 Hz–3,4 kHz`) na voz/bipes da linha externa de negociação.

---

## 5. Organização de Pastas, Nomenclatura e Git LFS

```text
assets_src/                         # Fontes pesadas rastreadas em Git LFS (fora de game/)
  manifest.md                       # Proveniência, licença e autor de todo asset
  blender/
    architecture/                   # Kit modular residencial (.blend)
    characters/                     # Rig mestre + operadores + civis (.blend)
    props/                          # Mobiliário, portas, veículo (.blend)
  textures_src/                     # Fontes Krita / Material Maker (.kra, .ptex)
  audio_src/                        # Masters 48kHz 24-bit (.wav)

game/assets/                        # Exportados otimizados prontos para o Godot 4.8
  architecture/residence/           # arch_wall_2m_a.glb, arch_door_int_a.glb, arch_stairs_a.glb
  characters/                       # chr_operator_rig.glb, chr_operator_a1.glb, chr_civilian_a.glb
  props/                            # prp_sofa_modern_a.glb, prp_sedan_a.glb
  materials/                        # mat_arch_trim.tres, mat_cutaway_wall.gdshader
  textures/                         # tex_oak_floor_albedo.png, tex_oak_floor_orm.png
  audio/                            # sfx_door_open_01.ogg, amb_dusk_ext_loop.ogg
```

### Convenção de nomenclatura
- Sempre em **inglês**, `snake_case`, prefixo de categoria (`arch_`, `chr_`, `prp_`, `eqp_`, `mat_`, `tex_`, `sfx_`, `amb_`), variante (`_a`, `_b`) e sufixo de canal (`_albedo`, `_normal`, `_orm`, `_lod0`).
- **Git LFS (`.gitattributes` existente no repositório):** o repositório já configura em Git LFS `*.blend`, `*.fbx`, `*.glb`, `*.psd`, `*.wav`, `*.ogg` e `*.mp4`. Imagens leves de documentação (`docs/screenshots/*.png`, `docs/mockups/**/*.png`, `*.svg`) permanecem em Git padrão, respeitando integralmente o `.gitattributes` existente. Quando entrarem fontes de textura pesadas (`.kra`, `.png` > 1 MB em `assets_src/`), avaliar extensão pontual via aprovação do proprietário. **Nunca** commitar `.godot/`, caches de shader ou backups `.blend1`.
