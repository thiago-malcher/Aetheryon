# THIRD_PARTY_NOTICES.md — Avisos e Licenças de Terceiros

**Projeto:** Aetheryon — Crônicas dos Reinos Perdidos  
**Copyright © 2026 Thiago Malcher.**

---

## Bibliotecas e Frameworks Utilizadas na v0.1.0
Na Fase 1 (`0.1.0`), o aplicativo nativo macOS e o núcleo SwiftPM **não utilizam bibliotecas ou assets de terceiros externos** — apenas a biblioteca padrão da linguagem Swift e frameworks nativas do SDK do macOS fornecidas pela Apple:

- **Swift Standard Library & Swift Testing / XCTest** — Apache License 2.0 with Runtime Library Exception (Apple / Swift.org)
- **Apple macOS SDK Frameworks (`SwiftUI`, `AppKit`, `RealityKit`, `Metal`, `QuartzCore`, `simd`)** — Licenciadas sob os termos do Xcode & Apple SDKs Agreement

## Ferramentas de Produção Utilizadas na v0.2.1
- **Blender 4.5.18 LTS (macOS Intel x86_64)** — GNU General Public License v3.0 (Blender Foundation, obtido oficialmente de `https://download.blender.org/release/Blender4.5/blender-4.5.18-macos-x64.dmg` com SHA-256 verificado). Utilizado exclusivamente como ferramenta offline de produção de assets 3D (os arquivos `.blend`, `.usdz` e `.glb` produzidos são 100% originais do projeto e pertencem ao criador, não sofrendo contaminação GPL no código do jogo).

## Política para Fases Futuras
Qualquer biblioteca open-source (ex.: SQLite/GRDB, Vapor, SwiftNIO, Three.js/Babylon.js) ou pacote de assets 3D/áudio licenciado (CC0, CC-BY, licenças comerciais) incorporado em fases futuras será obrigatoriamente registrado neste documento e exibido na tela **Sobre** do aplicativo.
