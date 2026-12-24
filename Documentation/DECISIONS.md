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
- **Status:** Evoluído pela ADR-010 (Fase 2E)
- **Decisão:** Substituir definitivamente primitivas geométricas em personagens, vegetação e fachada heroica por MPFB2 `v2.0.18` + modelos 3D reais CC0 do Poly Haven + pré-assamento de mapas de cor em PNG direto para paridade 1:1 entre Blender e RealityKit (`63.6–65.2 FPS @ 1080p`).

## ADR-010 — Avaliação de Geradores 3D de Nova Geração e Teste Controlado Fase 2E
- **Data:** 2026-12-24
- **Status:** Estudo concluído (aguardando autorização do criador antes de contratar qualquer serviço externo)
- **Plataformas avaliadas (sem criar contas, sem envio de assets e sem contratação):**
  - **Hyper3D Rodin (Deemos):** Melhor qualidade geométrica/topologia quad + PBR até 8K + exportação GLB/FBX/USDZ. Plano Creator (~US$ 30/mês) ou Business com API (~US$ 120/mês), ou pay-per-asset via `fal.ai` (~US$ 0,40–0,50/modelo, uso comercial). Não possui auto-rigging integrado nativo para humanoides (rigging feito depois no Blender/MPFB2).
  - **Meshy AI:** Melhor fluxo completo (Image-to-3D + Smart Topology + PBR + Auto-Rigging + GLB/FBX/USDZ). Plano Free é CC-BY 4.0 público; plano Pro (~US$ 20/mês, 1.000 créditos, licença comercial privada e API) libera uso comercial privado completo.
  - **Tripo3D:** Forte para personagens/criaturas com Auto-Rigging + ciclos de animação + Smart UV/retopologia, ~US$ 20/mês (Pro) ou API pay-as-you-go (frações de dólar por ativo, licença comercial privada).
  - **Hunyuan3D 2.0/2.1 & Microsoft TRELLIS / TRELLIS.2 (Open-Weight / Local vs Cloud):** TRELLIS tem licença MIT permissiva; Hunyuan3D tem licença comunitária com restrições regionais/escala. **Requisito de hardware local:** ambos exigem **GPUs NVIDIA CUDA com 24–29 GB de VRAM**, sendo inviáveis para aceleração local na **AMD Radeon RX 6650 XT (8 GB VRAM, macOS Intel)** — podendo, porém, ser usados sob demanda via `fal.ai` (US$ 0,02–0,50/geração, licença comercial).
- **Decisão:** Manter `v0.2.3e` como teste controlado local (armadura temperada lisa, Guardião MPFB2, taverna com telhas 3D individuais, árvore com folhas sólidas sem artefatos alfa, água multi-ondas e solo macro não-repetitivo) e submeter o comparativo + custos para decisão de Thiago Malcher.
