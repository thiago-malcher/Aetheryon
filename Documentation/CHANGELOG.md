# CHANGELOG.md — Histórico de Alterações

## [0.1.0] — 2026-12-23 (Fase 1 Revisada — 3D Isométrico)
### Adicionado
- Validação técnica reproduzível de **RealityKit + Metal** (`Tools/RealityKitProbe`) em macOS 26.7.4 Intel (`x86_64`) + AMD Radeon RX 6650 XT (~180 FPS estáveis).
- Estrutura modular do projeto, repositório Git local e documentação completa alinhada à `Documentation/DIRETRIZ_3D.md`.
- Pacote SwiftPM com `AetheryonCore` e `AetheryonWorld` sem dependências de interface Apple, incluindo movimentação em 8 direções normalizada, sistema de colisão círculo-vs-AABB com deslizamento e estado de câmera isométrica.
- Camada de renderização `AetheryonRenderer` em RealityKit + Metal com cena 3D modular provisória do **Pátio de Valdren**, iluminação direcional com sombras, luzes pontuais de braseiros e cristais de Éter, oclusão de estruturas altas e diagnóstico de FPS/GPU.
- Aplicativo nativo macOS `Aetheryon.app` (projeto Xcode `Apps/macOS/Aetheryon.xcodeproj`) em SwiftUI/AppKit com logotipo oficial, menu inicial em pt-BR (`Jogar localmente`, `Jogar online` desabilitado/planejado, `Configurações`, `Sobre`, `Sair`).
- Suíte de testes automatizados (`AetheryonCoreTests` e `AetheryonWorldTests`) para movimentação, normalização diagonal, colisões, deslizamento, limites de mapa e câmera.
