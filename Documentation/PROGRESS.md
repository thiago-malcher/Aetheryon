# PROGRESS.md — Registro Real de Execução, Build e Validação

**Projeto:** Aetheryon — Crônicas dos Reinos Perdidos  
**Criador e Diretor:** Thiago Malcher  
**Última atualização:** 2026-12-23  
**Marco atual:** **Fase 1 Revisada (v0.1.0 — 3D Isométrico) — Concluída e aguardando validação do criador**

---

## 1. Ambiente Real Verificado
- **Sistema:** macOS `26.7.4` (Build `25G429`), Darwin `25.6.0`, arquitetura `x86_64` (`Mac-Pro-de-Thiago.local`)
- **Swift:** Apple Swift `6.3.2` (`swiftlang-6.3.2.1.108`), target `x86_64-apple-macosx26.0`
- **Xcode:** Xcode `26.5` (Build `17F42`) em `/Applications/Xcode.app/Contents/Developer`
- **GPU Metal detectada em execução real:** `AMD Radeon HD GFX10 Family Unknown Prototype` (Radeon RX 6650 XT)
  - `supportsFamily(.mac2) = true`
  - `supportsFamily(.metal3) = true`
  - `supportsRaytracing = true`
  - `hasUnifiedMemory = false` (GPU dedicada discreta)

---

## 2. Validação Prévia Obrigatória: RealityKit + Metal no Intel x86_64 + RX 6650 XT
Antes de implementar o aplicativo definitivo, foi compilado e executado o teste mínimo `Tools/RealityKitProbe/main.swift` (com câmera elevada FOV 26°, materiais PBR, 25+ malhas 3D, iluminação direcional com sombras reais e personagem em movimento).

### Comando Reproduzível
```zsh
./Scripts/verify_realitykit_probe.sh
```
*(Ou manualmente: `swiftc -target x86_64-apple-macosx14.0 -framework AppKit -framework Metal -framework RealityKit -framework QuartzCore Tools/RealityKitProbe/main.swift -o build/rk_probe && ./build/rk_probe`)*

### Log Real Obtido (1280×720, após aquecimento inicial do cache de shaders)
```text
=== METAL DEVICES (1) ===
[0] name=AMD Radeon HD GFX10 Family Unknown Prototype mac2=true metal3=true raytracing=true
FIRST_FRAME_AT: 0.033s
SEC_1: frames=165 fps=164.7
SEC_2: frames=181 fps=179.9
SEC_3: frames=180 fps=180.0
SEC_4: frames=181 fps=180.1
SUMMARY: total_frames=795 total_elapsed=4.507s steady_frames=791 steady_elapsed=4.402s steady_fps=179.7
```
- **Veredicto:** **APROVADO.** RealityKit + Metal funciona nativamente e com excelente desempenho (~180 FPS estáveis) no Mac Intel `x86_64` + Radeon RX 6650 XT.

---

## 3. Testes Automatizados da Lógica Independente (`AetheryonCore` + `AetheryonWorld`)
Os módulos `Engine/Core` e `Engine/World` não possuem dependências de `SwiftUI`, `AppKit`, `RealityKit` ou `Metal`.

### Comando Reproduzível
```zsh
./Scripts/test_core.sh
# ou:
swift test --package-path /Volumes/Apps/Aetheryon
```

### Resultado Real Obtido
- **Compilação (`x86_64-apple-macos14.0`):** Sucesso (0 erros, 0 warnings)
- **`MovementAndCollisionTests` (`AetheryonCoreTests`):** 5/5 aprovados (0.003s)
  - `testEightDirectionalInputHasConsistentSpeedIncludingDiagonals` — PASS
  - `testDiagonalMovementCoversSameDistanceAsCardinalMovement` — PASS
  - `testCollisionPreventsPenetrationAndAllowsSmoothSliding` — PASS
  - `testPlayableBoundsClampCharacter` — PASS
  - `testIsometricCameraZoomClampingAndFollow` — PASS
- **`ValdrenCourtyardTests` (`AetheryonWorldTests`):** 3/3 aprovados (0.003s)
  - `testValdrenCourtyardSpawnIsSafeAndMarkedProvisional` — PASS
  - `testBridgeIsWalkableAndRiverBlocksPassage` — PASS
  - `testCharacterCanWalkFromCenterOntoBridgeWithoutGettingStuck` — PASS
- **Total:** **8/8 testes aprovados, 0 falhas.**

---

## 4. Build Nativo macOS Intel (`x86_64`) e Caminho Exato do `.app`

### Comando Reproduzível
```zsh
./Scripts/build_macos.sh
# ou:
xcodebuild -project /Volumes/Apps/Aetheryon/Apps/macOS/Aetheryon.xcodeproj \
  -scheme Aetheryon \
  -configuration Release \
  -arch x86_64 \
  -derivedDataPath /Volumes/Apps/Aetheryon/build/DerivedData \
  build
```

### Resultado Real do Build
- **Status:** `** BUILD SUCCEEDED **` (Release, `x86_64`, assinatura local `"Sign to Run Locally"`)
- **Caminho exato do `.app` gerado:**
  `/Volumes/Apps/Aetheryon/build/DerivedData/Build/Products/Release/Aetheryon.app`
- **Verificação do binário (`file`):**
  `Mach-O 64-bit executable x86_64`
- **Recursos embarcados:** `Contents/Resources/Aetheryon_Logo.png` (1.670.784 bytes — logotipo oficial preservado)

---

## 5. Verificação Real de Execução do `Aetheryon.app` Compilado
O aplicativo compilado foi executado diretamente no macOS com acesso real à GPU AMD Radeon RX 6650 XT no modo de verificação de cena (`--verify-scene`), entrando na cena 3D **Pátio de Valdren**, executando movimentação do personagem, acompanhamento de câmera isométrica, iluminação/sombras e salvando captura real do framebuffer.

### Logs Reais de Execução
- **Execução de aquecimento/verificação (zoom 22.0m):**
  ```text
  APP_VERIFY_RESULT: fps=161.8 frame_ms=6.18 pos=(3.38,-8.88) zoom=22.0 yaw=45.0 gpu=AMD Radeon HD GFX10 Family Unknown Prototype snapshot_saved=true
  ```
- **Execução final pós-ajuste de enquadramento isométrico (zoom 29.0m + oclusão em todas as edificações):**
  ```text
  APP_VERIFY_RESULT: fps=102.2 frame_ms=9.78 pos=(4.31,-3.76) zoom=29.0 yaw=45.0 gpu=AMD Radeon HD GFX10 Family Unknown Prototype snapshot_saved=true
  ```
- **Inspeção visual do framebuffer:** Confirmados ao vivo o calçamento modular com rosa-dos-ventos de Éter, personagem adulto proporcional com armadura prata/capa Éter e anel de seleção no solo, portão norte com grade, estandartes e braseiros acesos, casa em enxaimel com telhado inclinado e sombras diagonais dinâmicas, tenda de mercado, rio turquesa de Éter e ponte com lanternas cristalinas.

### O que ainda requer validação manual interativa do criador
- Abrir `/Volumes/Apps/Aetheryon/build/DerivedData/Build/Products/Release/Aetheryon.app` pelo Finder ou Terminal (`open /Volumes/Apps/Aetheryon/build/DerivedData/Build/Products/Release/Aetheryon.app`) e testar pessoalmente:
  - Navegação completa pelo Menu Inicial (`Jogar localmente`, botão `Jogar online` desabilitado/planejado, `Configurações`, `Sobre`, `Sair`).
  - Sensação tátil de controle em 8 direções (`WASD`/Setas), deslizamento em colisões, scroll de zoom (`+`/`-`), rotação orbital (`Q`/`E`), reset (`R`), alternância de sombras/oclusão/FPS (`F3`) e redimensionamento de janela.

---

## 6. Limitações Explícitas da Fase 1 (v0.1.0)
1. **Geometrias Provisórias:** Todos os modelos 3D da cena **Pátio de Valdren** são protótipos procedurais em código (`RealityKit.MeshResource`) — não representam a arte 3D final modelada de `Assets/Branding/Aetheryon_Conceito_3D.png`.
2. **Animação Procedural Simples:** O personagem possui balanço procedural de pernas/capa/respiração; animações esqueléticas reais virão com o pipeline `glTF/GLB` -> `.usdz` na Fase 2.
3. **Sistemas Ainda Não Implementados (Planejados):** Combate, classes jogáveis, habilidades, inventário, NPCs, missões, persistência SQLite offline, áudio, servidor autoritativo (Swift/Vapor/PostgreSQL/WebSockets), cliente WebGL2 e instalador DMG.
4. **Arquitetura Compilada Nesta Fase:** Binário compilado e validado para `x86_64` (Intel); compilação Universal (`x86_64` + `arm64`) permanece planejada.

---

## 7. Próximo Marco (Aguardando Aprovação para Avançar)
**Fase 2 (v0.2.0):** Pipeline validado de importação de modelos 3D (`glTF/GLB` -> formato nativo RealityKit) com texturas PBR, animações esqueléticas, terrenos com múltiplos níveis/andares e persistência local offline com SQLite em `Engine/Persistence`.
