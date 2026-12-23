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
- **Status:** Validado tecnicamente (aguardando revisão artística do criador)
- **Decisão:** Adotar texturas ambientais genéricas photoscanned CC0 2K e mapas HDRI 2K CC0 (Poly Haven, procedência em `Assets/Textures/CC0/PROVENANCE_CC0.json`) carregados no RealityKit via `EnvironmentResource(equirectangular:)` (macOS 15+); migrar o Guardião para `SkinnedMesh` + `Armature` contínuos com clipes esqueléticos `.usdz` leves (`export_textures=False` nos clipes secundários) e solo contínuo orgânico (`valdren_ground.usdz`).
- **Lição Aprendida (Honestidade Artística):** O pipeline técnico de skinning e PBR/HDRI atingiu **67.9 FPS @ 1920×1080**, mas a modelagem humana inteiramente via script Python no Blender atingiu seu limite estético para rostos e anatomia em close-up; recomenda-se integrar **MPFB2 (MakeHuman CC0)** dentro do Blender 4.5 LTS + animações Mixamo gratuitas para a próxima elevação de personagens antes de qualquer serviço pago.
