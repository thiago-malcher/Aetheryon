# ARCHITECTURE.md — Arquitetura Técnica (3D Isométrico)

**Projeto:** Aetheryon — Crônicas dos Reinos Perdidos  
**Versão:** 0.2 (Revisada conforme `DIRETRIZ_3D.md`)

---

## 1. Princípios Arquiteturais
1. **Separação Estrita entre Simulação e Renderização:** A lógica de movimentação, física de colisão, definição de mapas e regras de mundo reside em módulos SwiftPM puros (`AetheryonCore` e `AetheryonWorld`) sem qualquer dependência de `SwiftUI`, `AppKit`, `RealityKit` ou `Metal`.
2. **Nativo macOS com RealityKit + Metal:** Em substituição definitiva ao SpriteKit 2D, o cliente macOS utiliza **RealityKit** sobre **Metal** em janela nativa **SwiftUI/AppKit**. SceneKit foi descartado por estar depreciado.
3. **Compatibilidade Validada em Intel (`x86_64`) + Radeon RX 6650 XT:** Antes da implementação do motor, o probe `Tools/RealityKitProbe` validou compilação `x86_64`, inicialização Metal 3 na GPU dedicada AMD Radeon RX 6650 XT, renderização PBR com sombras direcionais e taxa estável de ~180 FPS a 1280×720.
4. **Universalidade Futura:** Arquitetura pronta para compilação Universal (`x86_64` + `arm64`), servidor autoritativo Linux em Swift (`Vapor`/`SwiftNIO` + `PostgreSQL` + `WebSockets`) e futuro cliente navegador em `Three.js` ou `Babylon.js` (WebGL2) com avaliação futura de `Swift WebAssembly` e assets `glTF/GLB`.

## 2. Diagrama de Módulos (Fase 1)

```text
+-------------------------------------------------------------------+
| Apps/macOS/Aetheryon (SwiftUI + AppKit + Xcode Project)           |
|  - Menu Inicial (Logo oficial, Jogar localmente/online, Config,   |
|    Sobre, Sair)                                                   |
|  - Viewport 3D, Captura de Teclado/Scroll, HUD de Diagnóstico     |
+-------------------------------+-----------------------------------+
                                |
                                v
+-------------------------------------------------------------------+
| Engine/Renderer (AetheryonRenderer - SwiftPM, macOS Only)         |
|  - RealityKit ARView (non-AR macOS) + Metal GPU Inspector         |
|  - Construtor procedural da cena 3D modular (Pátio de Valdren)    |
|  - Câmera isométrica (FOV reduzido 26°), zoom, órbita opcional    |
|  - Sistema de iluminação (Sol + sombras, braseiros, cristais)     |
|  - Oclusão dinâmica de obstáculos elevados                        |
+---------------+-------------------------------+-------------------+
                |                               |
                v                               v
+-------------------------------+   +-------------------------------+
| Engine/World (AetheryonWorld) |   | Engine/Core (AetheryonCore)   |
|  - Sem dependências Apple UI  |   |  - Sem dependências Apple UI  |
|  - Modelo de cena, obstáculos |   |  - Vetores 2D/3D (SIMD/pure)  |
|  - Layout do Pátio de Valdren |   |  - Movimentação 8 direções    |
|  - Metadados de protótipos    |   |  - Colisão Círculo vs AABB    |
+-------------------------------+   |  - Estado de câmera e zoom    |
                                    +-------------------------------+
```

## 3. Fluxo de Simulação por Frame
1. O `NSView`/monitor de eventos captura teclas pressionadas (`WASD` / Setas), `Q`/`E` (rotação opcional), scroll (`+/-` zoom) e `Esc`.
2. A cada `SceneEvents.Update` do RealityKit (`deltaTime` limitado a `<= 0.05s` para estabilidade):
   - O vetor de entrada é projetado no plano XZ considerando o ângulo `yaw` atual da câmera isométrica.
   - `MovementController` (`AetheryonCore`) normaliza o vetor em 8 direções, garantindo velocidade constante em diagonais.
   - `CollisionWorld` (`AetheryonCore`) resolve colisões círculo-contra-AABB com separação por eixo e deslizamento suave ao longo de paredes, colunas, tendas e margens do rio, respeitando os limites do mapa.
   - `IsometricCameraState` (`AetheryonCore`) interpola suavemente o alvo da câmera e valida limites de zoom (`minZoom`..`maxZoom`).
   - `ValdrenSceneController` (`AetheryonRenderer`) atualiza a transformação do personagem 3D, rotação do corpo, animação procedural de passos/capa, luzes pulsantes (braseiros/Éter), oclusão de estruturas altas e telemetria de FPS.

## 4. Pipeline de Assets e Formatos (Planejamento Futuro)
- **Fase 1:** Geometrias modulares procedurais do RealityKit (`MeshResource`) + materiais PBR (`PhysicallyBasedMaterial`) claramente marcados como protótipo provisório.
- **Fases futuras:** Formato de intercâmbio **glTF / GLB** (com conversão validada para `.usdz` / `.reality` no cliente nativo macOS quando necessário), garantindo reaproveitamento futuro no cliente WebGL2.

## 5. Persistência e Rede (Fases Futuras — Não Implementadas na Fase 1)
- **Offline:** `Engine/Persistence` com SQLite local (perfis e saves isolados).
- **Online / LAN:** `Server/` em Swift (`Vapor`/`SwiftNIO`), `PostgreSQL`, comunicação `WebSockets` com validação autoritativa no servidor.
