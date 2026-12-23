# ASSET_MANIFEST.md — Inventário e Procedência de Assets (v0.2.1)

Todos os recursos utilizados no projeto possuem origem 100% original documentada. Nenhum modelo, textura, criatura ou ativo proprietário de terceiros é utilizado.

## 1. Branding e Arte Conceitual Oficial (Preservados)
| Arquivo | Tipo | Procedência / Licença | Uso |
| :--- | :--- | :--- | :--- |
| `Assets/Branding/Aetheryon_Logo.png` | Logotipo oficial PNG | Original (Thiago Malcher, © 2026) | Menu principal, Sobre, bundle do app |
| `Assets/Branding/Aetheryon_Conceito_3D.png` | Arte conceitual 3D | Original (Thiago Malcher, © 2026) | **Somente referência artística oficial** |
| `Assets/Branding/Aetheryon_Conceito_Gameplay.png` | Arte conceitual histórica | Original (Thiago Malcher, © 2026) | Registro histórico preservado |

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

### Ambientes Naturais (`Tools/Blender/generate_nature_and_creatures.py`)
- `Environment/`: `valdren_oak_tree`, `valdren_tall_oak`, `valdren_pine_tree`, `valdren_bush`, `valdren_grass_tuft`, `valdren_wildflowers`, `valdren_boulder`, `valdren_mountain_ridge`, `valdren_waterfall_cliff` (+ LOD1 nas árvores/rochas/penhasco/montanhas)

### Guardião, Armas Separadas e 5 Classes Futuras (`Tools/Blender/generate_guardian_and_classes.py`)
- `Characters/`: `guardian_hero` (rigged com Armature + pesos de deformação)
- `Weapons/`: `guardian_sword`, `guardian_shield` (separáveis)
- `Characters/Classes/`: `arcanista_base`, `sentinela_base`, `xama_base`, `espectro_base`, `forjarruna_base`

### 5 Criaturas Originais Rigged (`Tools/Blender/generate_nature_and_creatures.py`)
- `Creatures/` (com Armature e animações base de Repouso, Locomoção, Ataque e Morte): `lobo_cinzento_valdren`, `golem_de_eter`, `aranha_das_ruinas`, `saqueador_das_fronteiras`, `guardiao_corrompido`
