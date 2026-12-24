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

## Fase 2 — Evolução Gráfica Profissional 3D, Guardião Animado, HUD e Menu Comercial (v0.2.0) — *Concluída (Aguardando Validação)*
- [x] Checkpoint Git local da Fase 1 (`v0.1.0-phase1`).
- [x] Pipeline modular de recursos 3D (`AetheryonAssetManager` + `Tools/AssetBaker`) com 60 mapas PBR de 5 canais e 10 modelos `.usda` originais com cache/instanciamento.
- [x] Reconstrução do Pátio de Valdren com casas em enxaimel, portão monumental, mercado, carroça, barris, bancos, árvores, vegetação, estandartes, braseiros, lanternas de Éter, rio e ponte.
- [x] Personagem jogável articulado da classe Guardião (espada e escudo separáveis em USD) com 7 animações suaves e sincronização de passada contra deslizamento dos pés (`AetheryonAnimation`).
- [x] Motor de iluminação por horário do dia, sombras configuráveis e partículas ambientais (`ParticleEmitterComponent`).
- [x] Novo Menu Principal comercial, HUD original com minimapa real e configurações gráficas efetivas persistidas localmente.
- [x] 12/12 testes automatizados aprovados, build Release Intel `x86_64`, benchmark real `1920×1080` (`83.2 FPS` na RX 6650 XT) e capturas reais verificadas.
- **Marco 2B (`v0.2.1`) — Concluído:** Instalação oficial do Blender 4.5.18 LTS Intel (`x86_64`), pipeline automatizado `.blend` -> `.usdz` (LOD0/LOD1) + `.glb`, 80 mapas PBR (512/1024/2048), arquitetura completa de Valdren (taverna, ferraria, casa, torre, portão, muralha, ponte, escadaria, estátuas, fonte, mercado, cachoeira), 12 animações do Guardião + armas separáveis USDZ, 6 classes estruturadas, 5 criaturas rigged, ciclo Dia/Noite, vento, Frustum+Distance culling e **81.3–82.8 FPS @ 1920×1080** na RX 6650 XT.
- **Marco 2C (`v0.2.2`) — Aprovado tecnicamente / evoluído pela Fase 2D:** Malha contínua + `SkinnedMesh`, 10 conjuntos PBR CC0 2K + 3 HDRIs CC0 2K, solo orgânico e menu cinematográfico (`67.9 FPS @ 1080p`).
- **Marco 2D (`v0.2.3`) — Concluído tecnicamente (Aguardando Aprovação Artística do Criador):** Instalação do **MPFB2 `v2.0.18`** + pacote MakeHuman CC0 no Blender 4.5 LTS, novo Guardião anatômico com armadura de aço forjado liso e armas 3D reais CC0, diagnóstico e paridade Blender ↔ RealityKit, 18 modelos 3D reais CC0 do Poly Haven (árvores ramificadas com folhagem botânica recortada, samambaias, arbustos, rochas, barris, lanternas, estátua gótica — zero esferas verdes), Taverna Heroica 3D + Rio Natural em camadas na área-padrão, noite legível e **`63.6 – 65.2 FPS @ 1920×1080`** na RX 6650 XT.
- **Gate de validação:** Aguardar aprovação artística da Área-Padrão (`v0.2.3`) por Thiago Malcher antes de replicar o mesmo acabamento nas edificações secundárias ou avançar para a Fase 3.

## Fase 3 — Combate, Classes, Inventário e Progressão Local (v0.3.0) — *Planejado*
- Sistema de combate tático isométrico (`Engine/Combat`), habilidades iniciais das classes, atributos e criaturas (`Engine/AI`).
- Inventário, equipamentos, missões iniciais e HUD de gameplay completo.

## Fase 4 — Servidor Autoritativo e Modo LAN/Online (v0.4.0) — *Planejado*
- Servidor autoritativo em Swift (`Vapor`/`SwiftNIO`, `PostgreSQL`, `WebSockets`).
- Separação rigorosa entre progressão offline e online, autenticação, sincronização de entidades e validação de movimento/combate no servidor.

## Fase 5 — Cliente Web (WebGL2) e Distribuição (v0.5.0+) — *Planejado*
- Avaliação técnica de `Three.js` / `Babylon.js` com `WebGL2` e interop `Swift WebAssembly` para `Engine/Core`.
- Empacotamento Universal (`x86_64` + `arm64`), instalador `.dmg`, editores internos (`Tools/`) e expansão dos cinco reinos.
