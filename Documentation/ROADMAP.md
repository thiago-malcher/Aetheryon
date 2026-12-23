# ROADMAP.md — Roteiro de Desenvolvimento (Revisão 3D)

**Projeto:** Aetheryon — Crônicas dos Reinos Perdidos

---

## Fase 1 — Fundação 3D Isométrica e Protótipo Nativo macOS (v0.1.0) — *Concluída (Aguardando Validação)*
- [x] Validação real de compatibilidade de **RealityKit + Metal** em macOS Intel (`x86_64`) + Radeon RX 6650 XT.
- [x] Inicialização do repositório Git local, estrutura modular e documentação completa atualizada para 3D.
- [x] Núcleo independente (`AetheryonCore` + `AetheryonWorld`) em SwiftPM sem dependência de Apple UI, com testes automatizados de movimentação 8 direções, colisão e câmera.
- [x] Aplicativo nativo SwiftUI/AppKit (`Aetheryon.app` v0.1.0) com logotipo oficial, menu inicial (`Jogar localmente`, `Jogar online` desabilitado/planejado, `Configurações`, `Sobre`, `Sair`).
- [x] Primeira cena 3D modular funcional do **Pátio de Valdren** com geometrias provisórias, câmera isométrica, zoom, rotação opcional, ocultação de obstáculos, movimentação 8 direções, colisões, iluminação dinâmica com sombras e diagnóstico de FPS.
- [x] Build `x86_64` via Xcode, execução de testes, validação real do `.app` e registro de evidências em `PROGRESS.md`.
- **Gate de validação:** Aguardar aprovação do criador antes de avançar para a Fase 2.

## Fase 2 — Pipeline de Assets 3D, Mundo Modular e Persistência Offline (v0.2.0) — *Planejado*
- Pipeline validado de importação de modelos 3D (`glTF/GLB` -> `.usdz`/RealityKit) e texturas PBR originais/licenciadas.
- Animações esqueléticas reais de personagem (idle, caminhada, corrida) e múltiplos andares/terrenos com altura variável.
- Persistência offline local com SQLite (`Engine/Persistence`) para criação de personagem, posição e configurações.
- Primeiros NPCs estáticos/diálogo e sistema básico de áudio ambiente (`Engine/Audio`).

## Fase 3 — Combate, Classes, Inventário e Progressão Local (v0.3.0) — *Planejado*
- Sistema de combate tático isométrico (`Engine/Combat`), habilidades iniciais das classes, atributos e criaturas (`Engine/AI`).
- Inventário, equipamentos, missões iniciais e HUD de gameplay completo.

## Fase 4 — Servidor Autoritativo e Modo LAN/Online (v0.4.0) — *Planejado*
- Servidor autoritativo em Swift (`Vapor`/`SwiftNIO`, `PostgreSQL`, `WebSockets`).
- Separação rigorosa entre progressão offline e online, autenticação, sincronização de entidades e validação de movimento/combate no servidor.

## Fase 5 — Cliente Web (WebGL2) e Distribuição (v0.5.0+) — *Planejado*
- Avaliação técnica de `Three.js` / `Babylon.js` com `WebGL2` e interop `Swift WebAssembly` para `Engine/Core`.
- Empacotamento Universal (`x86_64` + `arm64`), instalador `.dmg`, editores internos (`Tools/`) e expansão dos cinco reinos.
