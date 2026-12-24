# THIRD_PARTY_NOTICES.md — Avisos e Licenças de Terceiros

**Projeto:** Aetheryon — Crônicas dos Reinos Perdidos  
**Copyright © 2026 Thiago Malcher.**

---

## Bibliotecas e Frameworks Utilizadas na v0.1.0
Na Fase 1 (`0.1.0`), o aplicativo nativo macOS e o núcleo SwiftPM **não utilizam bibliotecas ou assets de terceiros externos** — apenas a biblioteca padrão da linguagem Swift e frameworks nativas do SDK do macOS fornecidas pela Apple:

- **Swift Standard Library & Swift Testing / XCTest** — Apache License 2.0 with Runtime Library Exception (Apple / Swift.org)
- **Apple macOS SDK Frameworks (`SwiftUI`, `AppKit`, `RealityKit`, `Metal`, `QuartzCore`, `simd`)** — Licenciadas sob os termos do Xcode & Apple SDKs Agreement

## Ferramentas de Produção Utilizadas na v0.2.1 – v0.2.3
- **Blender 4.5.18 LTS (macOS Intel x86_64)** — GNU General Public License v3.0 (Blender Foundation, obtido oficialmente de `https://download.blender.org/release/Blender4.5/blender-4.5.18-macos-x64.dmg` com SHA-256 verificado). Utilizado exclusivamente como ferramenta offline de produção de assets 3D.
- **MPFB2 `v2.0.18` (MakeHuman Plugin for Blender 2)** — AGPL-3.0 / Assets de saída CC0 1.0 (plataforma oficial `extensions.blender.org`, SHA-256 `c075b3e9b94b8e5556a5f03f4653602d02ea306de08126e8f55ed6dee28a2dad`).
- **MakeHuman Community System Asset Pack (`makehuman_system_assets_cc0.zip`)** — **CC0 1.0 Universal (Domínio Público)** (`https://files.makehumancommunity.org/asset_packs/makehuman_system_assets/makehuman_system_assets_cc0.zip`), utilizado como base anatômica humana, olhos, sobrancelhas, cabelo, pele e botas personalizadas para o Guardião original de Aetheryon.

## Modelos 3D Reais CC0 e Tecidos Adicionais Utilizados na v0.2.3 (Fase 2D)
Licença: **CC0 1.0 Universal (Domínio Público — uso comercial livre)** — Fonte oficial: **Poly Haven** (`https://polyhaven.com/license`), com manifesto detalhado em `Assets/Models/CC0/PROVENANCE_MODELS_CC0.json`:
- **Árvores e Vegetação Botânica 3D:** `tree_small_02`, `island_tree_01`, `fir_tree_01`, `shrub_01`, `shrub_02`, `fern_02`, `grass_medium_01`, `periwinkle_plant`
- **Rochas Photoscanned:** `boulder_01`, `rock_moss_set_01`
- **Arquitetura, Props Medievais e Armas Base (Personalizadas para Valdren):** `large_castle_door`, `large_iron_gate`, `wooden_lantern_01`, `Lantern_01`, `wine_barrel_01`, `wooden_crate_01`, `painted_wooden_bench`, `wooden_bucket_01`, `gothic_statue`, `kite_shield`, `antique_estoc`
- **Texturas PBR de Tecidos 2K CC0:** `caban` (`wool_cc0`) e `rough_linen` (`linen_cc0`)

## Recursos Ambientais e HDRIs CC0 Utilizados na v0.2.2 (Fase 2C)
Autorizados expressamente pelo criador Thiago Malcher para materiais ambientais genéricos e iluminação HDRI sob licença **CC0 1.0 Universal (Domínio Público — uso comercial livre, sem restrições)**, obtidos exclusivamente da fonte oficial **Poly Haven** (`https://polyhaven.com/license`), com manifesto técnico completo em `Assets/Textures/CC0/PROVENANCE_CC0.json`:

### Mapas de Ambiente HDRI 2K (`.hdr` em `Assets/Lighting/`)
- `valdren_day_cc0.hdr` — Poly Haven `kloppenheim_06_puresky` (CC0 1.0)
- `valdren_sunset_cc0.hdr` — Poly Haven `kiara_1_dawn` (CC0 1.0)
- `valdren_night_cc0.hdr` — Poly Haven `dikhololo_night` (CC0 1.0)

### Conjuntos de Texturas PBR Photoscanned 2K (`Assets/Textures/CC0/` — 41 mapas JPG)
- `cobblestone_cc0` — Poly Haven `cobblestone_floor_04` (CC0 1.0)
- `castle_stone_cc0` — Poly Haven `stone_wall` (CC0 1.0)
- `plaster_cc0` — Poly Haven `rough_plaster_brick` (CC0 1.0)
- `roof_slate_cc0` — Poly Haven `roof_slates_02` (CC0 1.0)
- `aged_wood_cc0` — Poly Haven `weathered_brown_planks` (CC0 1.0)
- `leather_cc0` — Poly Haven `brown_leather` (CC0 1.0)
- `steel_cc0` — Poly Haven `metal_plate` (CC0 1.0)
- `dirt_moss_cc0` — Poly Haven `forest_floor` (CC0 1.0)
- `bark_cc0` — Poly Haven `bark_brown_02` (CC0 1.0)
- `rock_cc0` — Poly Haven `rock_05` (CC0 1.0)

*Nota:* Todos os personagens, criaturas, logotipo, símbolos, história, equipamentos e cenários do universo de Aetheryon permanecem 100% exclusivos e originais do projeto.

## Política para Fases Futuras
Qualquer biblioteca open-source (ex.: SQLite/GRDB, Vapor, SwiftNIO, Three.js/Babylon.js) ou pacote de assets 3D/áudio licenciado (CC0, CC-BY, licenças comerciais) incorporado em fases futuras será obrigatoriamente registrado neste documento e exibido na tela **Sobre** do aplicativo.
