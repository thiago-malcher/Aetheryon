# PROGRESS.md — Registro Real de Execução, Build, Desempenho e Validação

**Projeto:** Aetheryon — Crônicas dos Reinos Perdidos  
**Criador e Diretor:** Thiago Malcher  
**Última atualização:** 2026-12-23  
**Marco atual:** **Fase 2B — Produção Gráfica Profissional Autônoma (v0.2.1) — Concluída e pronta para aprovação**

---

## 1. Checkpoints Git Locais Preservados
- **Fase 1 (`v0.1.0`):** Commit `6e3e321` (`tag v0.1.0-phase1`)
- **Fase 2 (`v0.2.0`):** Commit `2bc9a07` (`tag v0.2.0-phase2`)
- **Fase 2B (`v0.2.1`):** Commit e tag `v0.2.1-phase2b` registrados ao final desta etapa.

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
| **Fase 2B final (`v0.2.1` otimizada)** | **`1920×1080`** | **`81.3 – 82.8 FPS`** (**Meta >= 60 FPS atingida**) | **`12.07 – 12.31 ms`** | **`293.4 – 307.0 MB`** | **35 tex / 32 USDZ / 63 clones** |

### Logs Reais Finais (`v0.2.1`)
```text
MENU_VERIFY_OK: path=/Volumes/Apps/Aetheryon/Documentation/Captures/menu_v0.2.1.png size=1920x993 bytes=1331722
APP_VERIFY_V2: fps=82.8 frame_ms=12.07 pos=(0.00,0.00) anim=Repouso mem_mb=293.4 vis_props=56/60 cache_tex=35 cache_mdl=32 clones=63 gpu=AMD Radeon HD GFX10 Family Unknown Prototype snapshot_saved=true
APP_VERIFY_V2: fps=81.3 frame_ms=12.31 pos=(4.36,-3.43) anim=Repouso mem_mb=307.0 vis_props=60/60 cache_tex=35 cache_mdl=32 clones=63 gpu=AMD Radeon HD GFX10 Family Unknown Prototype snapshot_saved=true
```

---

## 5. Testes Automatizados, Build e Capturas Reais
- **Testes SwiftPM (`./Scripts/test_core.sh`):** **13/13 aprovados, 0 falhas** (`AetheryonCoreTests` 5/5, `AetheryonWorldTests` 3/3, `AetheryonAnimationTests` 5/5 — validando todas as 12 animações, 6 classes, 5 criaturas, LODs e vento).
- **Build Xcode Release Intel `x86_64` (`./Scripts/build_macos.sh`):** `** BUILD SUCCEEDED **` (`0.2.1`, build `3`).
- **Caminho exato do executável:**
  `/Volumes/Apps/Aetheryon/build/DerivedData/Build/Products/Release/Aetheryon.app`
- **Capturas reais verificadas:**
  - Menu Principal: `Documentation/Captures/menu_v0.2.1.png`
  - Guardião (close-up): `Documentation/Captures/guardian_v0.2.1.png`
  - Pátio de Valdren (`1920×1080`): `Documentation/Captures/valdren_v0.2.1.png`

---

## 6. Transparência sobre Qualidade Artística e Refinamentos Futuros
Em comparação direta com a arte conceitual pintada `Assets/Branding/Aetheryon_Conceito_3D.png`, o Pátio de Valdren e o Guardião deram um salto real de qualidade técnica e arquitetural mantendo **81+ FPS em 1080p**, mas os seguintes elementos permanecem identificados com transparência para refinamento artístico nas próximas iterações:
1. **Escultura facial e corporal orgânica do Guardião:** O rig articulado em tempo real possui rosto detalhado, armadura PBR 2K, capa e armas Blender USDZ separáveis, mas ainda utiliza segmentos articulados rígidos na malha em tempo real (enquanto `guardian_hero.usdz` possui malha contínua com Armature no Blender). Na Fase 3, podemos integrar animação esquelética direta (`SkinnedMesh` / clips `.usdz`) com rosto e dobras de tecido esculpidos em alta definição.
2. **Detalhamento fino de superfícies e desgaste orgânico:** As edificações (taverna, casa, ferraria, portão, estátuas, ponte, fonte) têm leitura medieval clara e nítida, podendo receber na próxima iteração hera trepadeira 3D, telhas individuais esculpidas nas bordas, desgaste/sujeira por vertex-color e baking de AO em Cycles no Blender.
3. **Sistemas de Gameplay (Fase 3):** Combate real com as 5 criaturas já modeladas/rigged, IA, inventário completo, NPCs/diálogos e banco SQLite completo ainda não foram implementados.
