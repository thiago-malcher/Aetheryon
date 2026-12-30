# AGENTS.md — Guia Operacional para Agentes de Engenharia

Antes de iniciar qualquer sessão de trabalho em `/Volumes/Apps/Aetheryon`, consulte obrigatoriamente:
1. `Documentation/DIRETRIZ_3D.md` (prioridade absoluta em renderização, câmera e direção de arte)
2. `Documentation/PROMPT_MESTRE.md` (identidade, universo, segurança e escopo geral)
3. `Documentation/ARCHITECTURE.md`
4. `Documentation/ROADMAP.md`
5. `Documentation/PROGRESS.md`
6. `Documentation/DECISIONS.md`

## Regras Invioláveis
- **Direção Gráfica:** 3D isométrico moderno com modelos 3D reais, materiais PBR e câmera elevada. Não usar pixel art, não usar SceneKit (depreciado), não usar screenshot como mapa, não adotar Electron/Unity/Unreal/Godot/WebView como motor principal sem autorização explícita.
- **Stack Nativa macOS:** Swift + SwiftUI/AppKit + RealityKit + Metal (compatibilidade validada em macOS Intel `x86_64` + Radeon RX 6650 XT).
- **Separação de Camadas:** `Engine/Core` e `Engine/World` (SwiftPM) **não podem importar** `AppKit`, `SwiftUI`, `RealityKit` ou `Metal`, garantindo portabilidade para servidor Linux e futura avaliação de Swift WebAssembly.
- **Originalidade e Licenciamento:** Não copiar código, assets, mapas, histórias ou UI de outros jogos. Todo asset temporário deve ser claramente identificado em código, UI e `Documentation/ASSET_MANIFEST.md`.
- **Integridade:** Preservar `Assets/Branding/*` e `Documentation/PROMPT_MESTRE.md` / `DIRETRIZ_3D.md`. Não alterar macOS, EFI, OpenCore, SIP ou arquivos fora de `/Volumes/Apps/Aetheryon`. Não instalar ferramentas globais sem autorização. Não publicar Git nem incluir credenciais.
- **Honestidade Técnica:** Nunca anunciar funcionalidade planejada como pronta. Nunca declarar sucesso sem compilar, testar e apresentar evidências reais.

## Memoria compartilhada entre agentes

Consultar obrigatoriamente `Documentation/AI_HANDOFF.md`
no inicio de cada sessao, alem dos documentos oficiais.

Ao finalizar uma tarefa, registrar nesse arquivo os
resultados comprovados, alteracoes, testes, pendencias
e o proximo passo.

