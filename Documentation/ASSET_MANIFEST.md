# ASSET_MANIFEST.md — Inventário e Procedência de Assets

Todos os recursos utilizados no projeto devem ter origem original ou licença explicitamente documentada.

## 1. Branding e Arte Conceitual Oficial (Preservados)
| Arquivo | Tipo | Procedência / Licença | Uso Permitido |
| :--- | :--- | :--- | :--- |
| `Assets/Branding/Aetheryon_Logo.png` | Logotipo oficial PNG | Original do projeto (Thiago Malcher, © 2026) | Tela inicial, tela Sobre, identidade do aplicativo |
| `Assets/Branding/Aetheryon_Conceito_3D.png` | Arte conceitual 3D oficial | Original do projeto (Thiago Malcher, © 2026) | **Somente referência artística** (não é gameplay nem mapa jogável) |
| `Assets/Branding/Aetheryon_Conceito_Gameplay.png` | Arte conceitual histórica (2D) | Original do projeto (Thiago Malcher, © 2026) | Preservada como registro histórico de identidade; substituída na direção visual por `Aetheryon_Conceito_3D.png` |

## 2. Assets 3D Provisórios da Fase 1 (Protótipo Geométrico)
> **Aviso:** Todos os elementos 3D da cena **Pátio de Valdren** na versão `0.1.0` são **geometrias procedurais provisórias** criadas via `RealityKit.MeshResource` e `PhysicallyBasedMaterial` em código original (`Engine/Renderer/ValdrenSceneBuilder.swift`). Não utilizam malhas, texturas ou sprites de terceiros e não representam a arte final modelada.

| Identificador | Tipo | Estado | Descrição |
| :--- | :--- | :--- | :--- |
| `proto_valdren_plaza` | Malha procedural + PBR | Provisório | Calçamento modular de pedra e rosa-dos-ventos de Éter no centro do pátio |
| `proto_valdren_gate` | Malha procedural + PBR | Provisório | Portão norte arqueado em blocos, torres laterais, grade e estandartes de Éter |
| `proto_valdren_walls` | Malha procedural + PBR | Provisório | Muralhas, parapeitos de pedra e colunas com tochas/braseiros |
| `proto_valdren_buildings` | Malha procedural + PBR | Provisório | Casas medievais em pedra/madeira (enxaimel) com telhados inclinados |
| `proto_valdren_market` | Malha procedural + PBR | Provisório | Tendas de mercado com bancadas e toldos em tecido bege/bordô |
| `proto_valdren_bridge_river` | Malha procedural + PBR | Provisório | Ponte de pedra leste, rio turquesa de Éter e lanternas cristalinas emissivas |
| `proto_valdren_foliage` | Malha procedural + PBR | Provisório | Árvores estilizadas provisórias (tronco e copa geométrica) |
| `proto_hero_placeholder` | Malha procedural + PBR | Provisório | Personagem adulto proporcional provisório com armadura prata, capa Éter e anel de seleção no solo |
