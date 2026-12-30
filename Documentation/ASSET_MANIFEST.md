# ASSET_MANIFEST.md — Inventário e Procedência de Assets (v0.2.3)

Todos os recursos utilizados no projeto possuem origem 100% documentada: conteúdos exclusivos do universo de Aetheryon são originais do criador Thiago Malcher, e materiais ambientais, modelos 3D genéricos, HDRIs e base anatômica da Fase 2C/2D utilizam exclusivamente ativos **CC0 1.0 Universal** (Poly Haven e MakeHuman/MPFB2) com procedência integral registrada.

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

## 1C. Modelos 3D Reais CC0 e Base Anatômica MPFB2 (Fase 2D — `v0.2.3`)
- **MakeHuman / MPFB2 System Assets (CC0 1.0):** Malha anatômica humana, pele realista, olhos (`low-poly`), sobrancelhas (`eyebrow004`), cabelo (`short04`) e botas (`shoes04`) personalizados em `guardian_mpfb2_{idle,walk,run,attack,block}.usdz` + `guardian_mpfb2.blend`.
- **Poly Haven 21 Modelos 3D Reais CC0 (`Assets/Models/CC0/PROVENANCE_MODELS_CC0.json`):** Convertidos para USDZ otimizados (LOD0/LOD1) em `Environment/` (`cc0_deciduous_tree`, `cc0_tall_oak_tree`, `cc0_fir_pine_tree`, `cc0_shrub_01`, `cc0_shrub_02`, `cc0_fern`, `cc0_grass_clump`, `cc0_wildflowers`, `cc0_mossy_boulder`, `cc0_river_rocks`, `cc0_iron_gate`), `Props/` (`cc0_wooden_lantern`, `cc0_metal_lantern`, `cc0_wine_barrel`, `cc0_wooden_crate`, `cc0_wooden_bench`, `cc0_wooden_bucket`, `cc0_gothic_statue`), integrados na `valdren_hero_tavern.usdz` (`large_castle_door`) e no Guardião MPFB2 (`antique_estoc`, `kite_shield` com textura de Valdren `valdren_shield_body_albedo.png`).
- **Texturas PBR adicionais (`Assets/Textures/` e `CC0/`):** `wool_cc0` (`caban`), `linen_cc0` (`rough_linen`), `forged_armor_steel_{albedo,normal,roughness}.png`, `gambeson_dark_{albedo,normal,roughness}.png`, `valdren_wool_teal_albedo.png`, `valdren_shield_body_albedo.png`.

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

## Fase 032 — Clareira da Guarda, avaliação local

Modelos provisórios em `Assets/Models/Art032`. O script `Tools/Blender/valdren032.py` importa GLB, ajusta altura e base e exporta USDZ Y-up com USD Preview Surface pelo Blender 4.5.18. Sem dependência de Godot na execução.

- `oak.usdz` deriva de `Fase030/game/art/oak.glb`, carvalho procedural original de `Fase030/tree.py`. Ver [registro 030](../Fase030/Documentation/ASSET_MANIFEST.md).
- `q_Dummy.usdz` (Fantasy Props MegaKit), `q_Bush_Common_Flowers.usdz` e `q_Flower_4_Group.usdz` (Stylized Nature MegaKit) derivam dos GLB homônimos em `Fase031/game/art`. Quaternius, CC0 1.0. [Licenças](../Fase031/Documentation/ASSET_MANIFEST.md) e [originais com hashes](../Fase031/Documentation/ativos.csv).
- O [Guardião experimental 029](../Fase029/ASSET_MANIFEST.md) usa poses derivadas de 027 e clipes GLB. Mantido o rig nativo existente. A correspondência de ossos, contatos e acessórios desse GLB com o cliente permanece sem validação.

### 032B • Guardião e rio provisórios

- `Assets/Models/Characters/guardian_032b_*.usdz` são nove variantes animadas do Guardião MPFB2 local de `guardian_025.blend`. Reutilizam os materiais de pele, olhos, cabelo e espada do projeto. Escultura local, metal azulado, couro, guarnição, dobra da capa e rosa facetada em `Tools/Blender/guardian032b.py`. Gerar na raiz com `AETH_032B=1 /Applications/Blender.app/Contents/MacOS/Blender -b --python-exit-code 1 -P Tools/Blender/rebuild_guardian_027.py -- "$PWD" "$PWD"`. Preservados os clipes 027.
- Rio provisório em `Engine/Renderer/ValdrenSceneBuilder.swift`, superfície procedural original de 12.480 triângulos com UV variáveis, reutilizando o mapa local natural_water_normal.png. Reflexo ambiental PBR.

### 032B • Alpendre, lanternas e canteiro de referência

Arte provisória original local de Valdren. Usar o Blender 4.5 na raiz com -b --factory-startup --python-exit-code 1 -P e o script indicado.

- `Tools/Blender/riverbank032b.py` gera `Assets/Models/Art032/bank032b.usdz` com terra, xisto, juncos, brotos e flores em uma malha com seis materiais e 26.264 triângulos. Duas instâncias decorativas sem colisão na clareira.
- `Tools/Blender/lamps032b.py` gera `pavio032b.usdz` e `gota032b.usdz` em Art032. Vidro com alfa e chama estática no alpendre, núcleo emissivo suspenso na entrada norte da ponte. O render de estúdio alinha as luminárias pela altura dos núcleos. No mundo os centros ficam a 1,62 m e 2,95 m.
- `Tools/Blender/generate_stylized_tavern.py -- "$PWD" --porch032b` deriva do gerador original local os arquivos `Assets/Models/Buildings/tavern032b{,_lod1}.usdz`. Alpendre com mísulas de carvalho, telhas, remates, folhas em bronze e rebites na porta. LOD0 com 56.898 e LOD1 com 27.311 triângulos. Fachada sem interior acessível.
- `Tools/Blender/review032b.py` reimporta os USDZ para inspeção no Cycles. Capturas em Documentation/Captures/F032B/revisao.

### 032B • Broquel provisório

`Assets/Models/Characters/buckler_032b_*.usdz` reutiliza a base 032B. Broquel de bronze torneado com umbo e anel de aço azulado, criado no gerador local com os mesmos suportes e pesos da mão esquerda. Para gerar, adicionar `AETH_BUCKLER=1` junto de `AETH_032B=1`. A troca por G substitui o conjunto de nove clipes visualmente compatíveis. Os dois conjuntos ocupam cerca de 342 MiB em disco.

### 032C • Lote de avaliação separado

Todos os 27 USDZ em `Assets/Models/Art032C` são estudos provisórios. [Inventário e hashes dos derivados](Captures/F032C/usdz.json) e [fontes catalogadas](../Fase031/Documentation/ativos.csv). Autor das bibliotecas originais abaixo, Quaternius. Usadas somente as edições Standard locais com CC0 1.0. Não houve compras ou extração de jogos.

| Fontes | Derivados e alterações locais |
|---|---|
| [Universal Base Characters](../Fase031/library/base/License_Standard.txt) | Superhero Male e Female, sobrancelhas, olhos, cabelo Buzzed, Beard, Long e SimpleParted. Máscara anatômica e material para mãos. |
| [Modular Character Outfits Fantasy](../Fase031/library/outfit/License_Standard.txt) | Ranger masculino e feminino e partes de Peasant masculino. A, B, C, marcha, componentes avulsos de vestuário. |
| [Universal Animation Library 2](../Fase031/library/ual2/License.txt) | Idle_Shield_Loop e Walk_Carry_Loop de UAL2_Standard. Adaptações de postura, transferência de rotações e amostras de apoio. |
| [Fantasy Props MegaKit](../Fase031/library/fantasy/License_Standard.txt) | Chest_Wood, Barrel e Sword_Bronze. Alteração de material da lâmina e fixação ao esqueleto. |
| [Medieval Village MegaKit](../Fase031/library/medieval/License_Standard.txt) | Módulos de fachada, janela, porta, telhado, chaminé e piso em casa e piso. Adições locais de oitão, madeiramento e vidro. |
| [Stylized Nature MegaKit](../Fase031/library/stylized/License_Standard.txt) | CommonTree, Fern, Bush, Grass, Flower e Rock em bosque, jardim e margem. |

Desenvolvimento procedural local de capa, escudo, broquel, lanternas, braseiro, fonte, água do rio, efeitos de fogo, suportes e ornamentos em Tools/Art032C. Iluminação do trecho com os HDRI existentes valdren_day_cc0.hdr e valdren_night_cc0.hdr. A bancada sinaliza arte provisória no título da janela. Os USDZ de inspeção duplicam atlas e representam cerca de 561 MiB no lote. Não aprovados para distribuição. [Processo e limitações](../Tools/Art032C/README.md).
