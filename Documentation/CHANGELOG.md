# CHANGELOG.md — Histórico de Alterações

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
