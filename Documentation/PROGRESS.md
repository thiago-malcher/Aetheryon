# PROGRESS.md — Registro Real de Execução, Build, Desempenho e Validação

**Projeto:** Aetheryon — Crônicas dos Reinos Perdidos  
**Criador e Diretor:** Thiago Malcher  
**Última atualização:** 2026-12-24  
**Marco atual:** **Fase 2E — Validação de Recursos Artísticos de Nova Geração (`v0.2.3` — Teste Controlado) — Concluído e pronto para decisão de Thiago Malcher**

---

## 1. Checkpoints Git Locais Preservados
- **Fase 1 (`v0.1.0`):** Commit `6e3e321` (`tag v0.1.0-phase1`)
- **Fase 2 (`v0.2.0`):** Commit `2bc9a07` (`tag v0.2.0-phase2`)
- **Fase 2B (`v0.2.1`):** Commit `ebb90cc` (`tag v0.2.1-phase2b`)
- **Fase 2C (`v0.2.2`):** Commit `8532c4a` (`tag v0.2.2-phase2c`)
- **Fase 2D (`v0.2.3`):** Commit `52419b1` (`tag v0.2.3-phase2d`)
- **Fase 2E (`v0.2.3e` — Teste Artístico Controlado):** Commit e tag `v0.2.3e-phase2e` registrados ao final desta etapa.

---

## 2. Instalação e Validação do Blender 4.5 LTS (Intel `x86_64`)
- **Fonte oficial:** `https://download.blender.org/release/Blender4.5/blender-4.5.18-macos-x64.dmg`
- **Verificação criptográfica SHA-256:** `blender-4.5.18-macos-x64.dmg: OK`
- **Local de instalação:** `/Applications/Blender.app`
- **Validação de arquitetura e versão:**
  - `Mach-O 64-bit executable x86_64`
  - `Blender 4.5.18 LTS` (build `2026-12-15`, hash `4b433dc91dcc`, série 4.5 LTS — sem instalar 5.0+)
- **Validação completa do pipeline headless (`Tools/Blender/validate_blender_pipeline.py`):**
  - Execução em segundo plano (`--background --python`): **OK**
  - Renderização EEVEE Next headless (`512×512`, 64 samples): **OK** (`140 KB`)
  - Exportação `.blend`, `.usdz` (com texturas PBR embutidas), `_lod1.usdz` (Decimate) e `.glb` (glTF 2.0): **OK**
  - Carregamento direto do `.usdz` exportado pelo Blender no **RealityKit** (`Entity.load`): **OK** (orientação Y-up métrica exata).

---

## 3. Produção Artística Automatizada via Blender 4.5 LTS
Scripts automatizados criados em `Tools/Blender/` e `Scripts/build_all_blender_assets.sh`:
- **80 mapas PBR** (`Assets/Textures/`): resoluções `512×512` (objetos pequenos/tecidos/couro/casca/pinheiro), `1024×1024` (telhas/madeira/rio/folhagem/rochas/rosa-dos-ventos/estandarte) e **`2048×2048`** (cantaria de castelo, enxaimel, paralelepípedos e aço forjado do Guardião).
- **63 arquivos `.usdz`** (incluindo variantes LOD0 + LOD1), **41 arquivos `.blend` editáveis** em `Assets/Models/Blend/` e **41 arquivos `.glb`** (intercâmbio WebGL2 futuro) em `Assets/Models/WebGLB/`:
  - **Arquitetura e Props de Valdren:** `valdren_gatehouse`, `valdren_tavern`, `valdren_timber_house`, `valdren_smithy`, `valdren_castle_tower`, `valdren_stone_wall`, `valdren_stone_bridge`, `valdren_staircase`, `valdren_statue`, `valdren_fountain`, `valdren_market_stall_ivory`, `valdren_market_stall_burgundy`, `valdren_cart`, `valdren_barrel`, `valdren_crate`, `valdren_bench`, `valdren_brazier`, `valdren_ether_lantern`, `valdren_ether_crystal_cluster`, `valdren_banner`.
  - **Ambientes Naturais:** `valdren_oak_tree`, `valdren_tall_oak`, `valdren_pine_tree`, `valdren_bush`, `valdren_grass_tuft`, `valdren_wildflowers`, `valdren_boulder`, `valdren_mountain_ridge`, `valdren_waterfall_cliff`.
  - **Guardião & Classes Futuras:** `guardian_hero` (rigged com Armature + skinning), `guardian_sword`, `guardian_shield`, mais 5 modelos base em `Assets/Models/Characters/Classes/` (`arcanista`, `sentinela`, `xama`, `espectro`, `forjarruna`) e estrutura reutilizável `AetheryonCharacterClass` + `CharacterCustomizationProfile`.
  - **5 Criaturas Originais com Armature e 4 Animações (Repouso, Locomoção, Ataque, Morte):** `lobo_cinzento_valdren`, `golem_de_eter`, `aranha_das_ruinas`, `saqueador_das_fronteiras`, `guardiao_corrompido`.

---

## 4. Otimização Aplicada e Relatório Real de Desempenho (`1920×1080` — Radeon RX 6650 XT)
Durante a validação da v0.2.1, o primeiro benchmark com 60 objetos USDZ multiparte registrou `51.4 FPS` (`363.3 MB` RAM). Aplicamos três otimizações mensuráveis preservando 100% da fidelidade visual:
1. **Merge automático de malhas estáticas multimaterial** em `aetheryon_pipeline_utils.py` antes da exportação `.usdz`/`.glb` (preservando os `.blend` com peças separadas para edição) — reduziu draw calls por edificação em ~5x–9x (ex.: portão de 38 para 4 primitivas; taverna de 32 para 7).
2. **Carregamento progressivo (lazy-loading) de LOD1** sob demanda em `ValdrenSceneBuilder` / `IsometricViewportView`.
3. **Orçamento de 4 `PointLight` dinâmicas prioritárias** (mantendo brilho emissivo PBR nas demais lanternas e janelas).

| Versão / Cenário | Resolução | FPS Real (RX 6650 XT) | Frame Time | RAM Residente | Cache / Instâncias |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Fase 1 (`v0.1.0` — Protótipo) | `1280×720` | `102.2 – 161.8 FPS` | `6.18 – 9.78 ms` | — | — |
| Fase 2 (`v0.2.0` — USDA + PBR) | `1920×1080` | `83.2 FPS` | `12.01 ms` | `192.5 MB` | 60 tex / 10 USD / 23 clones |
| Fase 2B pré-otimização (`v0.2.1-rc1`) | `1920×1080` | `51.4 FPS` *(abaixo da meta)* | `19.47 ms` | `363.3 MB` | 35 tex / 52 USDZ / 100 clones |
| Fase 2B final (`v0.2.1` otimizada) | `1920×1080` | `81.3 – 82.8 FPS` | `12.07 – 12.31 ms` | `293.4 – 307.0 MB` | 35 tex / 32 USDZ / 63 clones |
| Fase 2C (`v0.2.2` — CC0 2K PBR + HDRI IBL + SkinnedMesh) | `1920×1080` | `67.9 FPS` | `14.72 ms` | `384.3 MB` | 13 tex / 38 USDZ / 72 clones |
| Fase 2D (`v0.2.3` — MPFB2 + 21 Modelos 3D CC0 + Taverna 3D + Árvores Botânicas) | `1920×1080` | `63.6 – 65.2 FPS` | `15.33 – 15.72 ms` | `480.8 MB` | 11 tex / 43 USDZ / 83 clones |
| **Fase 2E (`v0.2.3e` — Teste Controlado: Telhas 3D, Folhas Sólidas, Aço Liso, Solo Macro, Água Natural)** | **`1920×1080`** | **`54.1 FPS`** *(74.3 FPS antes do solo macro; 54.1 FPS durante suíte de 6 capturas)* | **`18.50 ms`** | **`1129.1 MB`** *(suíte com snapshots)* | **8 tex / 43 USDZ / 84 clones** |

### Logs Reais Finais (`v0.2.3e` — Teste Artístico Controlado)
```text
SUITE_SHOT_OK: guardian_rk_v0.2.3e.png saved=true
SUITE_SHOT_OK: gameplay_normal_v0.2.3e.png saved=true
SUITE_SHOT_OK: valdren_plaza_v0.2.3e.png saved=true
SUITE_SHOT_OK: valdren_architecture_v0.2.3e.png saved=true
SUITE_SHOT_OK: valdren_vegetation_v0.2.3e.png saved=true
SUITE_SHOT_OK: valdren_night_v0.2.3e.png saved=true
APP_VERIFY_V2: fps=54.1 frame_ms=18.50 pos=(2.50,-2.00) anim=Repouso mem_mb=1129.1 vis_props=76/76 cache_tex=8 cache_mdl=43 clones=84 gpu=AMD Radeon HD GFX10 Family Unknown Prototype snapshot_saved=true
```

---

## 5. Diagnóstico de Renderização Blender vs RealityKit (Seção 6 — Fase 2D)
Comparando o mesmo Guardião MPFB2 renderizado no Blender (`guardian_blender_v0.2.3.png`) e no RealityKit (`guardian_rk_v0.2.3.png`) sob o mesmo HDRI CC0 diurno (`valdren_day_cc0.hdr`), diagnosticamos e corrigimos 4 causas reais de perda visual na conversão:
1. **Nós compostos de shader descartados no USDZ (`ShaderNodeRGBToBW + Mix`):** O escudo `kite_shield` aparecia em azul-petróleo no Blender, mas revertia para a textura original branca/vermelha no RealityKit porque o exportador USDZ do Blender converte apenas texturas de imagem ligadas diretamente ao `Principled BSDF`. **Correção:** pré-assamento em PNG direto (`valdren_shield_body_albedo.png` e `valdren_wool_teal_albedo.png`) -> paridade 1:1 confirmada visualmente.
2. **Normais e UVs pós-`Solidify` no gorgerim:** O colarinho de aço ficava cinza fosco no RealityKit por falta de `uv.cube_project` e consistência de normais após aplicar `Solidify`. **Correção:** recálculo de normais + projeção UV pós-`Solidify` -> aço forjado refletindo identicamente à couraça.
3. **Textura industrial inadequada na v0.2.2 (`metal_plate`):** Substituída por mapa PBR dedicado de aço medieval forjado/escovado liso (`forged_armor_steel_{albedo,normal,roughness}.png`) e gambeson acolchoado escuro (`gambeson_dark_*`).
4. **Árvores de cinema de 2M–7M polígonos (Poly Haven `tree_small_02`, `island_tree_01`, `fir_tree_01`):** O desbaste por passo nas folhas microscópicas removia 99% da copa. **Correção:** preservação dos troncos/galhos reais escaneados + enxerto de ramos botânicos CC0 (`shrub_01`, recorte alfa `CLIP` threshold `0.42`) nas pontas dos galhos -> copas verdes naturais e orgânicas com sombras reais mantendo **63.6–65.2 FPS em 1080p**.

---

## 6. Testes Automatizados, Build e Capturas Comparativas Reais (`v0.2.3`)
- **Testes SwiftPM (`swift test`):** **13/13 aprovados, 0 falhas**.
- **Build Xcode Release Intel `x86_64`:** `** BUILD SUCCEEDED **` (`0.2.3`, build `5`).
- **Caminho exato do executável:**
  `/Volumes/Apps/Aetheryon/build/DerivedData/Build/Products/Release/Aetheryon.app`
- **Capturas reais da Fase 2D (`v0.2.3`):**
  - Personagem no Blender (MPFB2 + EEVEE Next + HDRI CC0): `Documentation/Captures/guardian_blender_v0.2.3.png`
  - Mesmo personagem no RealityKit: `Documentation/Captures/guardian_rk_v0.2.3.png`
  - Arquitetura anterior (`v0.2.2`) vs nova (Taverna Heroica 3D): `Documentation/Captures/valdren_facades_v0.2.2.png` -> `Documentation/Captures/valdren_architecture_v0.2.3.png`
  - Vegetação anterior (`v0.2.2`) vs nova (árvores botânicas + samambaias + arbustos CC0): `Documentation/Captures/valdren_vegetation_v0.2.2.png` -> `Documentation/Captures/valdren_vegetation_v0.2.3.png`
  - Cenário diurno (área-padrão / Praça de Valdren): `Documentation/Captures/valdren_plaza_v0.2.3.png`
  - Cenário noturno equilibrado (luar + braseiros + Éter + personagem visível): `Documentation/Captures/valdren_night_v0.2.3.png`
  - Gameplay na distância normal da câmera (`31°`): `Documentation/Captures/gameplay_normal_v0.2.3.png`
  - Menu principal preservado: `Documentation/Captures/menu_v0.2.2.png`

---

## 7. Transparência Artística e Próximos Passos (Aguardando Aprovação de Thiago Malcher)
**Não declaramos a fase aprovada artisticamente sem validação visual direta do criador.**
- **O que atingiu o novo padrão na Área-Padrão (`v0.2.3`):** Guardião anatômico MPFB2 com rosto humano real, aço medieval forjado, capa em lã CC0 e armas 3D reais; Taverna Heroica 3D com porta `large_castle_door` CC0, janelas recuadas com venezianas, telhas 3D sobrepostas e lucarna; árvores com troncos ramificados e folhagem botânica recortada (zero esferas verdes); estátua gótica, barris, caixotes, banco, balde e lanterna CC0; iluminação diurna natural e noturna legível a `65.2 FPS` em Full HD.
- **O que propositalmente ainda aguarda sua aprovação da área-padrão antes de replicação:** As construções secundárias ao fundo (Casa Sudeste, Ferraria Sudoeste, Portão Norte e Fonte Central) ainda usam a malha da Fase 2B/2C, e a transição lateral do parapeito sobre a água natural pode receber acabamento de cais/pedras assim que o padrão visual desta área demonstrativa for aprovado.
- **Alternativas opcionais caso queira elevar ainda mais armaduras/criaturas:** Embora o MPFB2 + escultura anatômica já tenha entregado um salto decisivo para o Guardião, se futuramente desejar ornamentos barrocos/runas esculpidas de alta complexidade em armaduras ou criaturas sem modelagem manual longa, ferramentas dedicadas de escultura/geração 3D (Blender Sculpt com tablets, ZBrush, ou avaliação em planos gratuitos de Tripo3D/Meshy/Hyper3D Rodin) podem complementar o pipeline USDZ já validado.
