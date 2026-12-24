# DECISIONS.md — Registro de Decisões Arquiteturais (ADR)

## ADR-001 — Direção Gráfica Definitiva 3D Isométrico Moderno
- **Data:** 2026-12-23
- **Status:** Aprovado (substitui decisões 2D/SpriteKit/PixiJS do `PROMPT_MESTRE.md`)
- **Fonte:** `Documentation/DIRETRIZ_3D.md`
- **Decisão:** Adotar 3D isométrico moderno com modelos tridimensionais reais, materiais PBR, iluminação dinâmica e sombras, mantendo gameplay superior em 8 direções, logotipo, narrativa e identidade original.

## ADR-002 — Escolha e Validação de RealityKit + Metal para Cliente Nativo macOS
- **Data:** 2026-12-23
- **Status:** Validado e Aprovado
- **Contexto:** Era obrigatório validar RealityKit + Metal no hardware real do projeto (macOS 26.7.4 Intel `x86_64`, Xcode 26.5, Swift 6.3.2, AMD Radeon RX 6650 XT) antes de construir o motor, evitando SceneKit (depreciado) e motores de terceiros.
- **Evidência:** Executado `Tools/RealityKitProbe` compilado para `x86_64`. A GPU dedicada foi detectada pelo Metal (`AMD Radeon HD GFX10 Family Unknown Prototype`, `familyMac2=true`, `familyMetal3=true`, `supportsRaytracing=true`). Renderizou cena 3D com materiais PBR, 25+ malhas e sombras direcionais em 1280×720 a **179.7 FPS estáveis** (primeiro frame em 0.033s após cache de shaders). Snapshot PNG verificado visualmente.
- **Consequência:** RealityKit + Metal está aprovado como renderizador nativo macOS da Fase 1.

## ADR-003 — Separação Estrita via SwiftPM (`AetheryonCore`, `AetheryonWorld`, `AetheryonRenderer`)
- **Data:** 2026-12-23
- **Status:** Aprovado
- **Decisão:** Manter `AetheryonCore` e `AetheryonWorld` livres de imports de `AppKit`, `SwiftUI`, `RealityKit` ou `Metal`. Apenas `AetheryonRenderer` e `Apps/macOS/Aetheryon` dependem das frameworks da Apple.
- **Benefício:** Testes unitários rápidos via `swift test`, reuso direto no futuro servidor Linux em Swift e viabilidade de avaliação futura de Swift WebAssembly.

## ADR-004 — Projeção Isométrica com Câmera de Baixo FOV (26°)
- **Data:** 2026-12-23
- **Status:** Aprovado para Fase 1
- **Contexto:** `DIRETRIZ_3D.md` permite câmera elevada ortográfica ou perspectiva com FOV reduzido.
- **Decisão:** Utilizar `PerspectiveCamera` com `fieldOfViewInDegrees = 26` em elevação isométrica (ângulo ~40°), oferecendo leitura praticamente ortográfica sem distorção angular excessiva, com suporte nativo estável a sombras, iluminação e oclusão no RealityKit macOS.
- **Revisão futura:** Avaliar alternância opcional para câmera puramente ortográfica caso desejado na Fase 2.

## ADR-005 — Cliente Web Planejado (WebGL2 + glTF/GLB)
- **Data:** 2026-12-23
- **Status:** Planejado (não implementado na Fase 1/2)
- **Decisão:** Substituir PixiJS por planejamento com `Three.js` ou `Babylon.js` (WebGL2), usando `glTF/GLB` como formato de intercâmbio 3D e avaliando `Swift WebAssembly` para lógica compartilhada em etapa posterior.

## ADR-006 — Pipeline Nativo OpenUSD + PBR Baker na Ausência do Blender (Fase 2)
- **Data:** 2026-12-23
- **Status:** Evoluído pela ADR-007 (Fase 2B)

## ADR-007 — Pipeline Automatizado Blender 4.5.18 LTS Intel (`x86_64`) -> USDZ (LOD0/LOD1) + GLB (Fase 2B)
- **Data:** 2026-12-23
- **Status:** Aprovado e Validado
- **Decisão:** Instalar oficialmente **Blender 4.5.18 LTS** (`macos-x64`, sem adotar 5.0+) como ferramenta offline de produção automatizada via scripts Python (`Tools/Blender/`). Preservar todos os arquivos `.blend` com peças separadas para edição futura, mesclar malhas estáticas multimaterial antes do export `.usdz`/`.glb` para reduzir draw calls em 5x–9x, gerar LOD1 via Decimate sob demanda e manter o RealityKit + Metal como único motor de renderização nativo macOS.
- **Evidência:** 63 arquivos `.usdz`, 41 `.blend`, 41 `.glb`, 13/13 testes aprovados e **81.3–82.8 FPS em 1920×1080** na Radeon RX 6650 XT.

## ADR-008 — Texturas PBR CC0 2K, HDRI IBL Nativo e SkinnedMesh Esquelético no RealityKit (Fase 2C)
- **Data:** 2026-12-23
- **Status:** Evoluído pela ADR-009 (Fase 2D)

## ADR-009 — Pipeline MPFB2 (MakeHuman CC0) + Modelos 3D Reais CC0 (Poly Haven) + Paridade USDZ (Fase 2D)
- **Data:** 2026-12-23
- **Status:** Validado tecnicamente (aguardando aprovação artística da área-padrão)
- **Decisão:** Substituir definitivamente primitivas geométricas em personagens, vegetação e fachada heroica por: (1) **MPFB2 `v2.0.18`** + MakeHuman System Assets CC0 + armadura esculpida diretamente sobre a malha anatômica humana com esqueleto `game_engine` (53 ossos); (2) **Modelos 3D reais CC0 do Poly Haven** otimizados para jogo (troncos reais + folhagem botânica recortada `CLIP`, samambaias, arbustos, rochas, barris, lanterna, estátua gótica, `large_castle_door`, `antique_estoc`, `kite_shield`); (3) **Pré-assamento de mapas de cor em PNG direto** (evitando nós `RGBToBW+Mix` ignorados pelo exportador USDZ) para paridade 1:1 entre Blender e RealityKit.
- **Evidência:** Paridade confirmada em `guardian_blender_v0.2.3.png` vs `guardian_rk_v0.2.3.png`, 13/13 testes aprovados e **63.6–65.2 FPS em `1920×1080`** na Radeon RX 6650 XT.
