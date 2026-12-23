# Aetheryon — Crônicas dos Reinos Perdidos

**Criador e Diretor:** Thiago Malcher  
**Idioma oficial:** Português (pt-BR)  
**Copyright © 2026 Thiago Malcher. Todos os direitos reservados.**

---

## Visão Geral

**Aetheryon — Crônicas dos Reinos Perdidos** é um MMORPG original de fantasia medieval sombria em **3D isométrico moderno**, desenvolvido nativamente em **Swift** com **SwiftUI/AppKit** e **RealityKit + Metal** para macOS, com núcleo de simulação modular independente de interface (`SwiftPM`) preparado para futura expansão multiplataforma e servidor autoritativo.

> **Status atual — Fase 1 (v0.1.0):** Fundação arquitetural, validação técnica de RealityKit + Metal em macOS Intel (`x86_64`) com Radeon RX 6650 XT, aplicativo nativo macOS com menu inicial e primeira cena 3D jogável do **Pátio de Valdren** usando geometrias provisórias claramente identificadas. Sistemas de combate, inventário, missões, persistência SQLite e servidor online **ainda não estão implementados** e constam no roadmap.

## Direção Gráfica Oficial

Conforme `Documentation/DIRETRIZ_3D.md` (que prevalece sobre as decisões 2D originais de `Documentation/PROMPT_MESTRE.md`):
- **Estilo:** 3D isométrico moderno, medieval semirrealista, personagens adultos proporcionais, materiais PBR, iluminação dinâmica e sombras em tempo real.
- **Referência conceitual:** `Assets/Branding/Aetheryon_Conceito_3D.png` (arte conceitual — não é captura de gameplay nem mapa jogável).
- **Identidade visual preservada:** `Assets/Branding/Aetheryon_Logo.png` e paleta oficial (`#10161C` grafite, `#BDC5CB` prata, `#087D83` Éter, `#E8E5DD` marfim).

## Estrutura do Projeto

```text
/Volumes/Apps/Aetheryon
├── Apps/
│   ├── macOS/            # Projeto Xcode nativo e app SwiftUI/AppKit (Aetheryon.xcodeproj)
│   └── Web/              # Planejado: cliente WebGL2 (Three.js ou Babylon.js) + Swift Wasm
├── Engine/
│   ├── Core/             # Simulação pura em Swift (movimento 8 direções, colisão, câmera)
│   ├── World/            # Definição modular do mundo e Pátio de Valdren (sem dependência UI)
│   ├── Renderer/         # Camada RealityKit + Metal para macOS
│   ├── Combat/           # Planejado
│   ├── Animation/        # Planejado
│   ├── Audio/            # Planejado
│   ├── Networking/       # Planejado
│   ├── AI/               # Planejado
│   └── Persistence/      # Planejado (SQLite offline)
├── Server/               # Planejado (Swift / Vapor / SwiftNIO / PostgreSQL / WebSockets)
├── Assets/               # Branding oficial e assets provisórios documentados
├── Tools/                # Utilitários técnicos (incluindo RealityKitProbe)
├── Tests/                # Testes automatizados do Core e World
├── Scripts/              # Scripts reproduzíveis de build e validação
├── Documentation/        # Documentação técnica, narrativa e de progresso
└── Distribution/         # Empacotamento futuro (DMG/launcher)
```

## Compilação e Testes

Consulte os comandos reproduzíveis completos e resultados reais de execução em `Documentation/PROGRESS.md` e `Scripts/`.

```bash
# 1. Executar testes automatizados da lógica independente (Core + World)
swift test

# 2. Compilar aplicativo macOS (.app) para Intel x86_64 via Xcode
xcodebuild -project Apps/macOS/Aetheryon.xcodeproj \
  -scheme Aetheryon \
  -configuration Release \
  -arch x86_64 \
  -derivedDataPath build/DerivedData \
  build
```

## Documentação

- [DIRETRIZ_3D.md](Documentation/DIRETRIZ_3D.md) — Diretriz 3D oficial aprovada (prioritária sobre renderização 2D)
- [PROMPT_MESTRE.md](Documentation/PROMPT_MESTRE.md) — Documento fundador do universo e escopo
- [GDD.md](Documentation/GDD.md) — Game Design Document (3D Isométrico)
- [ARCHITECTURE.md](Documentation/ARCHITECTURE.md) — Arquitetura modular Swift + RealityKit + Metal
- [ART_DIRECTION.md](Documentation/ART_DIRECTION.md) — Direção de arte 3D e paleta oficial
- [LORE.md](Documentation/LORE.md) — Universo, A Grande Ruptura, Cinco Reinos e Classes
- [ROADMAP.md](Documentation/ROADMAP.md) — Marcos de desenvolvimento por fase
- [PROTOCOL.md](Documentation/PROTOCOL.md) — Esboço de protocolo autoritativo futuro
- [DECISIONS.md](Documentation/DECISIONS.md) — Registro de decisões arquiteturais (ADRs)
- [ASSET_MANIFEST.md](Documentation/ASSET_MANIFEST.md) — Inventário e procedência de assets
- [THIRD_PARTY_NOTICES.md](Documentation/THIRD_PARTY_NOTICES.md) — Licenças e avisos de terceiros
- [PROGRESS.md](Documentation/PROGRESS.md) — Log real de execução, build, testes e validações
- [CHANGELOG.md](Documentation/CHANGELOG.md) — Histórico de versões
