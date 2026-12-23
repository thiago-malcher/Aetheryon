# CHANGELOG.md — Histórico de Alterações

## [0.2.2] — 2026-12-23 (Fase 2C — Refinamento Artístico: SkinnedMesh Real, PBR CC0 2K, HDRI IBL e Menu Cinematográfico)
### Adicionado e Aprimorado
- **Guardião com Malha Contínua + Skinning Real no RealityKit:** Substituição do boneco segmentado rígido por `guardian_skinned_idle.usdz` (malha anatômica contínua + Armature + pesos de deformação) e 4 clipes esqueléticos leves (`walk`, `run`, `attack`, `block`) reproduzidos nativamente via `playAnimation`, com sombra de contato sob as botas e anel de Éter refinado.
- **Texturas PBR Photoscanned CC0 2K (Poly Haven — 10 conjuntos, 41 mapas JPG):** Calçamento irregular (`cobblestone_floor_04`), cantaria (`stone_wall`), reboco envelhecido (`rough_plaster_brick`), ardósia (`roof_slates_02`), madeira envelhecida (`weathered_brown_planks`), couro (`brown_leather`), aço escovado (`metal_plate`), terra/musgo (`forest_floor`), casca (`bark_brown_02`) e rocha (`rock_05`), com procedência integral registrada em `Assets/Textures/CC0/PROVENANCE_CC0.json` e `THIRD_PARTY_NOTICES.md`.
- **Iluminação Cinematográfica com HDRI IBL Real (`EnvironmentResource(equirectangular:)`):** 3 mapas HDRI 2K CC0 em `Assets/Lighting/` (`valdren_day_cc0.hdr`, `valdren_sunset_cc0.hdr`, `valdren_night_cc0.hdr`), contraste solar revisado com sombras direcionais nítidas e cena noturna real com luar azulado refletindo nos paralelepípedos e brilho quente nos braseiros/janelas/cristais de Éter.
- **Refinamento do Pátio de Valdren:** Solo contínuo orgânico com suaves desníveis (`valdren_ground.usdz`), manchas de terra e musgo, mosaico central reduzido e integrado ao piso (eliminando aparência de tabuleiro), trepadeiras 3D orgânicas rentes às paredes (`valdren_ivy_vine.usdz`) e canteiros em pedra (`valdren_garden_planter.usdz`).
- **Câmera Isométrica Cinematográfica:** Inclinação reduzida para `31°`, distância padrão `22.5m` (`11...38m`) e FOV `27°`, valorizando fachadas e profundidade sem perder leitura tática.
- **Menu Principal Cinematográfico:** Substituição das silhuetas geométricas por arte pictórica original de Valdren ao crepúsculo (`Assets/Branding/Aetheryon_Menu_BG.png`, uso exclusivo no menu), logotipo oficial, vinheta de legibilidade, partículas sutis e rodapé `© 2026 Thiago Malcher` enquadrado em qualquer resolução.
- **Suíte Comparativa Automatizada (`--verify-suite`):** 7 capturas reais da `v0.2.2` validadas visualmente (menu, Guardião aproximado, distância normal, praça, fachadas, vegetação e cena noturna), **13/13 testes aprovados** e **`67.9 FPS` (`14.72 ms`) em `1920×1080` Qualidade Alta** na Radeon RX 6650 XT (`384.3 MB` RAM).

## [0.2.1] — 2026-12-23 (Fase 2B — Produção Gráfica Profissional Autônoma com Blender 4.5 LTS)
### Adicionado
- Instalação oficial validada do **Blender 4.5.18 LTS** (`x86_64`, SHA-256 verificado) e pipeline headless automatizado em Python (`Tools/Blender/` + `Scripts/build_all_blender_assets.sh`).
- 80 mapas PBR em resoluções padronizadas (`512×512`, `1024×1024`, `2048×2048`), 41 arquivos-fonte `.blend`, 63 modelos `.usdz` (LOD0 + LOD1) para RealityKit e 41 arquivos `.glb` para futura versão WebGL2.
- Conjunto arquitetural modular expandido de Valdren: Taverna com janelas em caixilhos iluminadas e placa suspensa, Ferraria com forja/bigorna, Casa em enxaimel, Portão fortificado com arco em aduelas, Muralha modular, Torre defensiva, Ponte arqueada de pedra, Escadaria, Estátuas monumentais, Fonte de Éter, 2 bancas de mercado, carroça com rodas raiadas, barris, caixotes, bancos, braseiros, lanternas e cristais de Éter.
- Ambientes naturais: carvalhos variados, pinheiros, arbustos, grama, flores silvestres, rochas musgosas, cordilheira distante, cachoeira em penhasco e movimento suave de vento em vegetação e estandartes.
- 5 criaturas originais com Armature e animações base (Repouso, Locomoção, Ataque, Morte) em `Assets/Models/Creatures/`: Lobo Cinzento de Valdren, Golem de Éter, Aranha das Ruínas, Saqueador das Fronteiras e Guardião Corrompido.
- Guardião atualizado com rosto detalhado (olhos, sobrancelhas, nariz, cabelo, diadema), espada longa e escudo de Valdren esculpidos no Blender (`.usdz` separáveis com alternância mão/bainha dorsal) e todas as **12 animações** (`Repouso`, `Caminhada`, `Corrida`, `Rotação`, `Ataque`, `Defesa`, `Esquiva`, `Dano`, `Interação`, `Morte`, `Levantar`, `Equipar Arma`).
- Arquitetura reutilizável das 6 classes (`AetheryonCharacterClass` + `CharacterCustomizationProfile`) com 5 modelos base iniciais em `Assets/Models/Characters/Classes/`.
- Ciclo dinâmico opcional de Dia/Noite, partículas de fumaça de chaminé/forja e névoa de cachoeira, Frustum + Distance Culling, LOD0/LOD1 progressivo sob demanda e merge de malhas estáticas no export (otimizando o desempenho de `51.4 FPS` para **`81.3 – 82.8 FPS` em `1920×1080`** na Radeon RX 6650 XT).

## [0.2.0] — 2026-12-23 (Fase 2 — Evolução Gráfica Profissional)
### Adicionado
- Pipeline modular de recursos 3D (`AetheryonAssetManager` + `Tools/AssetBaker/main.swift`) com cache de texturas, materiais e templates USD com instanciamento (`clone(recursive: true)`).
- 12 conjuntos completos de texturas PBR de 5 canais (60 PNGs: Albedo, Normal, Roughness, Metallic, AO) e 10 modelos 3D originais multiparte em `.usda` embarcados no bundle do aplicativo.
- Reconstrução visual do **Pátio de Valdren**: casas medievais em enxaimel com telhados de telhas e janelas iluminadas, portão fortificado com ameias e grade de ferro, bancas de mercado com toldos listrados e frascos, carroça, barris, bancos, árvores em camadas, arbustos/flores, rio com margens rochosas, ponte de pedra, estandartes oficiais e lanternas/braseiros.
- Personagem jogável articulado da classe **Guardião** (`GuardianCharacterRig` + `AetheryonAnimation`) com proporções adultas, armadura de aço PBR, capa azul-petróleo em dois segmentos, espada e escudo separáveis em `.usda` e 7 animações com transições suaves e sincronização de passada (`Parado`, `Caminhando`, `Correndo`, `Rotação`, `Ataque Demo`, `Dano Demo`, `Interação`).
- Motor de iluminação por horário do dia (`Amanhecer`, `Meio-dia`, `Entardecer`, `Noite de Éter`), luzes locais dinâmicas e partículas ambientais RealityKit (`ParticleEmitterComponent`: motas de Éter, brasas e névoa do rio).
- Menu Principal comercial redesenhado (fundo cinematográfico, botões com hover/pressionamento, sem textos técnicos na tela principal, suporte real a `Continuar jornada` quando existe salvamento local válido).
- Interface de Gameplay (HUD) original: retrato do Guardião, nome, nível, barras de Vida e Mana/Éter, minimapa real desenhado a partir do mapa de Valdren, barra de atalhos honesta, prévia de equipamentos (`I`), menu de pausa (`Esc`) e painel técnico `F3` com RAM/cache/culling.
- Configurações gráficas efetivas e persistentes: presets `Baixa`/`Média`/`Alta`/`Ultra`, limite de FPS, qualidade de sombras, distância de renderização (culling/LOD), qualidade de partículas, escala de renderização, horário do dia e modo janela/tela cheia.
- 4 novos testes automatizados em `AetheryonAnimationTests` (total: 12/12 aprovados).
- Capturas reais em `Documentation/Captures/menu_v0.2.0.png` e `gameplay_v0.2.0.png` + benchmark real em `1920×1080` atingindo **83.2 FPS** na Radeon RX 6650 XT.

## [0.1.0] — 2026-12-23 (Fase 1 Revisada — 3D Isométrico)
### Adicionado
- Validação técnica reproduzível de **RealityKit + Metal** (`Tools/RealityKitProbe`) em macOS 26.7.4 Intel (`x86_64`) + AMD Radeon RX 6650 XT (~180 FPS estáveis).
- Estrutura modular do projeto, repositório Git local e documentação completa alinhada à `Documentation/DIRETRIZ_3D.md`.
- Pacote SwiftPM com `AetheryonCore` e `AetheryonWorld` sem dependências de interface Apple, incluindo movimentação em 8 direções normalizada, sistema de colisão círculo-vs-AABB com deslizamento e estado de câmera isométrica.
- Camada de renderização `AetheryonRenderer` em RealityKit + Metal com cena 3D modular provisória do **Pátio de Valdren**, iluminação direcional com sombras, luzes pontuais de braseiros e cristais de Éter, oclusão de estruturas altas e diagnóstico de FPS/GPU.
- Aplicativo nativo macOS `Aetheryon.app` (projeto Xcode `Apps/macOS/Aetheryon.xcodeproj`) em SwiftUI/AppKit com logotipo oficial, menu inicial em pt-BR (`Jogar localmente`, `Jogar online` desabilitado/planejado, `Configurações`, `Sobre`, `Sair`).
- Suíte de testes automatizados (`AetheryonCoreTests` e `AetheryonWorldTests`) para movimentação, normalização diagonal, colisões, deslizamento, limites de mapa e câmera.
