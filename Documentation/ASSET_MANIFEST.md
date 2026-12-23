# ASSET_MANIFEST.md — Inventário e Procedência de Assets (v0.2.2)

Todos os recursos utilizados no projeto possuem origem 100% documentada: conteúdos exclusivos do universo de Aetheryon são originais do criador Thiago Malcher, e materiais ambientais genéricos + HDRIs da Fase 2C utilizam exclusivamente ativos CC0 1.0 (Poly Haven) com procedência registrada.

## 1. Branding e Arte Conceitual Oficial (Preservados)
| Arquivo | Tipo | Procedência / Licença | Uso |
| :--- | :--- | :--- | :--- |
| `Assets/Branding/Aetheryon_Logo.png` | Logotipo oficial PNG | Original (Thiago Malcher, © 2026) | Menu principal, Sobre, bundle do app |
| `Assets/Branding/Aetheryon_Menu_BG.png` | Arte pictórica de Valdren ao crepúsculo (`1344×756`) | Original do projeto (© 2026 Thiago Malcher) | **Somente fundo do Menu Principal** (nunca cenário jogável) |
| `Assets/Branding/Aetheryon_Conceito_3D.png` | Arte conceitual 3D | Original (Thiago Malcher, © 2026) | **Somente referência artística oficial** |
| `Assets/Branding/Aetheryon_Conceito_Gameplay.png` | Arte conceitual histórica | Original (Thiago Malcher, © 2026) | Registro histórico preservado |

## 1B. Recursos Ambientais e Iluminação HDRI CC0 2K (Fase 2C — `v0.2.2`)
Licença: **CC0 1.0 Universal (Domínio Público)** — Fonte oficial: **Poly Haven** (`https://polyhaven.com/license`) — Registro JSON detalhado: `Assets/Textures/CC0/PROVENANCE_CC0.json` e `Documentation/THIRD_PARTY_NOTICES.md`.
- **HDRIs 2K (`Assets/Lighting/`):** `valdren_day_cc0.hdr` (`kloppenheim_06_puresky`), `valdren_sunset_cc0.hdr` (`kiara_1_dawn`), `valdren_night_cc0.hdr` (`dikhololo_night`).
- **10 Conjuntos PBR Photoscanned 2K (`Assets/Textures/CC0/` — 41 mapas JPG):** `cobblestone_cc0`, `castle_stone_cc0`, `plaster_cc0`, `roof_slate_cc0`, `aged_wood_cc0`, `leather_cc0`, `steel_cc0`, `dirt_moss_cc0`, `bark_cc0`, `rock_cc0`.

## 2. Texturas PBR Originais (`Assets/Textures/` — 80 mapas PNG)
Geradas por `Tools/AssetBaker/main.swift` (Original © 2026 Thiago Malcher), com 5 canais (`_albedo`, `_normal`, `_roughness`, `_metallic`, `_ao`):
- **2048×2048 (construções/terreno/personagem principais):** `cobblestone`, `castle_stone`, `plaster_timber`, `forged_steel`
- **1024×1024 (objetos médios e superfícies naturais):** `slate_roof`, `dark_wood`, `banner_ether`, `compass_rose`, `river_water`, `foliage_leaf`, `mossy_rock`
- **512×512 (objetos pequenos e tecidos):** `awning_ivory`, `awning_burgundy`, `bark_oak`, `leather_brown`, `pine_needle`

## 3. Modelos 3D Originais Produzidos no Blender 4.5.18 LTS (`Assets/Models/`)
Todos os modelos abaixo possuem arquivo-fonte editável em `Assets/Models/Blend/*.blend`, exportação validada para RealityKit em `Assets/Models/<Categoria>/*.usdz` (com `_lod1.usdz` onde aplicável) e intercâmbio WebGL2 em `Assets/Models/WebGLB/*.glb`.

### Arquitetura e Props de Valdren (`Tools/Blender/generate_valdren_architecture.py`)
- `Buildings/`: `valdren_tavern`, `valdren_timber_house`, `valdren_smithy`, `valdren_castle_tower` (+ LOD1)
- `Environment/`: `valdren_gatehouse`, `valdren_stone_wall`, `valdren_stone_bridge`, `valdren_staircase` (+ LOD1)
- `Props/`: `valdren_statue`, `valdren_fountain`, `valdren_market_stall_ivory`, `valdren_market_stall_burgundy`, `valdren_cart`, `valdren_barrel`, `valdren_crate`, `valdren_bench`, `valdren_brazier`, `valdren_ether_lantern`, `valdren_ether_crystal_cluster`, `valdren_banner`

### Ambientes Naturais e Terreno Orgânico (`Tools/Blender/generate_nature_and_creatures.py` e `generate_valdren_ground_and_ivy.py`)
- `Environment/`: `valdren_ground`, `valdren_ivy_vine`, `valdren_garden_planter`, `valdren_oak_tree`, `valdren_tall_oak`, `valdren_pine_tree`, `valdren_bush`, `valdren_grass_tuft`, `valdren_wildflowers`, `valdren_boulder`, `valdren_mountain_ridge`, `valdren_waterfall_cliff` (+ LOD1 nas árvores/rochas/penhasco/montanhas)

### Guardião Skinned (Fase 2C), Armas Separadas e 5 Classes Futuras (`Tools/Blender/generate_skinned_guardian.py` e `generate_guardian_and_classes.py`)
- `Characters/`: `guardian_skinned_idle.usdz` (malha contínua + Armature + Skinning) + 4 clipes esqueléticos leves (`guardian_skinned_walk.usdz`, `guardian_skinned_run.usdz`, `guardian_skinned_attack.usdz`, `guardian_skinned_block.usdz`), mais `guardian_hero.usdz` preservado
- `Weapons/`: `guardian_sword`, `guardian_shield` (separáveis)
- `Characters/Classes/`: `arcanista_base`, `sentinela_base`, `xama_base`, `espectro_base`, `forjarruna_base`

### 5 Criaturas Originais Rigged (`Tools/Blender/generate_nature_and_creatures.py`)
- `Creatures/` (com Armature e animações base de Repouso, Locomoção, Ataque e Morte): `lobo_cinzento_valdren`, `golem_de_eter`, `aranha_das_ruinas`, `saqueador_das_fronteiras`, `guardiao_corrompido`
