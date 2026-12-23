# ASSET_MANIFEST.md — Inventário e Procedência de Assets (v0.2.0)

Todos os recursos utilizados no projeto possuem origem 100% original documentada. Nenhum modelo, textura ou recurso proprietário de terceiros é utilizado.

## 1. Branding e Arte Conceitual Oficial (Preservados)
| Arquivo | Tipo | Procedência / Licença | Uso |
| :--- | :--- | :--- | :--- |
| `Assets/Branding/Aetheryon_Logo.png` | Logotipo oficial PNG | Original (Thiago Malcher, © 2026) | Menu principal, Sobre, bundle do app |
| `Assets/Branding/Aetheryon_Conceito_3D.png` | Arte conceitual 3D | Original (Thiago Malcher, © 2026) | **Somente referência artística oficial** |
| `Assets/Branding/Aetheryon_Conceito_Gameplay.png` | Arte conceitual histórica | Original (Thiago Malcher, © 2026) | Registro histórico preservado |

## 2. Conjuntos de Texturas PBR Originais (`Assets/Textures/`)
Gerados de forma determinística e reproduzível por `Tools/AssetBaker/main.swift` (Original © 2026 Thiago Malcher). Cada conjunto contém 5 mapas PNG: `_albedo`, `_normal`, `_roughness`, `_metallic`, `_ao` (60 arquivos no total).

| Conjunto | Resolução | Aplicação |
| :--- | :--- | :--- |
| `cobblestone` | 512×512 (seamless) | Calçamento de paralelepípedos do Pátio de Valdren e ponte |
| `castle_stone` | 512×512 (seamless) | Muralhas, torres, portão, fundações e parapeitos |
| `plaster_timber` | 512×512 (seamless) | Fachadas em enxaimel das casas medievais |
| `slate_roof` | 512×512 (seamless) | Telhados inclinados com telhas de ardósia |
| `dark_wood` | 512×512 (seamless) | Vigas, portas, bancadas, barris, bancos, carroça e troncos |
| `forged_steel` | 512×512 (seamless) | Armadura medieval do Guardião, lâmina da espada e borda do escudo |
| `banner_ether` | 512×512 | Estandartes oficiais de Valdren (azul-petróleo `#087D83` + estrela dourada) |
| `awning_ivory` | 512×512 (seamless) | Toldo listrado da Banca de Alquimia |
| `awning_burgundy` | 512×512 (seamless) | Toldo listrado da Banca de Suprimentos |
| `foliage_leaf` | 512×512 (seamless) | Copas de árvores, arbustos e folhagem |
| `river_water` | 512×512 (seamless) | Superfície de água do Rio de Éter com ondas e espuma |
| `compass_rose` | 1024×1024 | Medalhão monumental da rosa-dos-ventos no centro da praça |

## 3. Modelos 3D Originais em OpenUSD (`Assets/Models/`)
Gerados em `.usda` (`subdivisionScheme = "none"`, UVs e materiais PBR integrados) por `Tools/AssetBaker/main.swift`, carregados em cache e instanciados via `AetheryonAssetManager`:

| Arquivo | Categoria | Descrição |
| :--- | :--- | :--- |
| `Assets/Models/Buildings/valdren_timber_house.usda` | Edificação | Casa medieval em pedra/enxaimel com chaminé, vigas, porta, janelas iluminadas e telhado de telhas |
| `Assets/Models/Environment/valdren_gatehouse.usda` | Arquitetura | Portão fortificado de Valdren com duas torres, ameias, arco e grade de ferro |
| `Assets/Models/Environment/valdren_tree.usda` | Vegetação | Carvalho medieval com tronco afunilado, galhos e copa em múltiplos clusters |
| `Assets/Models/Props/valdren_barrel.usda` | Prop | Barril cooperado de carvalho com aros de ferro |
| `Assets/Models/Props/valdren_cart.usda` | Prop | Carroça medieval de madeira com rodas raiadas e varais |
| `Assets/Models/Props/valdren_bench.usda` | Prop | Banco medieval de madeira com suportes de ferro |
| `Assets/Models/Props/valdren_brazier.usda` | Prop | Braseiro forjado em ferro com brasas emissivas |
| `Assets/Models/Props/valdren_ether_lantern.usda` | Prop | Pedestal de pedra com gaiola de ferro e cristal octaédrico de Éter |
| `Assets/Models/Weapons/guardian_sword.usda` | Equipamento separável | Espada longa de aço forjado com guarda dourada e empunhadura de couro |
| `Assets/Models/Weapons/guardian_shield.usda` | Equipamento separável | Escudo medieval de Valdren em aço, face Éter e emblema dourado |
