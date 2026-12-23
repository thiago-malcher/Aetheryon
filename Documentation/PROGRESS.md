# PROGRESS.md — Registro Real de Execução, Build, Desempenho e Validação

**Projeto:** Aetheryon — Crônicas dos Reinos Perdidos  
**Criador e Diretor:** Thiago Malcher  
**Última atualização:** 2026-12-23  
**Marco atual:** **Fase 2 — Evolução Gráfica Profissional (v0.2.0) — Concluída e aguardando validação do criador**

---

## 1. Checkpoint Git Local Preservado
- **Checkpoint Fase 1 (`v0.1.0`):** Commit `6e3e321` + tag anotada `v0.1.0-phase1` (`Checkpoint Fase 1 (v0.1.0): fundacao 3D isometrica validada em RealityKit + Metal`).
- **Integridade:** Nenhum arquivo externo a `/Volumes/Apps/Aetheryon` foi modificado. Nenhuma ferramenta global foi instalada sem autorização.

---

## 2. Verificação de Ferramentas e Pipeline 3D
- **Blender:** **Não encontrado** na máquina (`which blender` e `/Applications/Blender.app` ausentes). Conforme a diretriz de não instalar ferramentas sem autorização, o Blender não foi instalado.
- **Solução nativa implementada na Fase 2 (`Tools/AssetBaker/main.swift`):**
  - Baker nativo em Swift (`CoreGraphics` + `ImageIO` + OpenUSD ASCII `.usda`) sem dependências externas, gerando em ~2.11s:
    - **12 conjuntos de texturas PBR de 5 canais** (60 arquivos PNG reais em `Assets/Textures/`: `_albedo`, `_normal`, `_roughness`, `_metallic`, `_ao`), incluindo medalhão `compass_rose` em 1024×1024.
    - **10 modelos 3D originais multiparte em `.usda`** (`uniform token subdivisionScheme = "none"`) em `Assets/Models/`.
- **Validação de formatos no RealityKit (macOS 26.7.4 Intel):**
  - **Suporte nativo validado em runtime:** `.usdz`, `.usda`, `.usdc` (`Entity.load(contentsOf:)` validado com 10 templates carregados e 23 instâncias clonadas).
  - **Formatos preparados para conversão prévia:** `.glb` e `.gltf` (reconhecidos em `SupportedModelFormat` com `isNativelySupportedByRealityKit = false`, aguardando pipeline de conversão caso modelos externos ou Blender sejam adotados).

---

## 3. Testes Automatizados (Fase 2 — 12/12 Aprovados)

### Comando Reproduzível
```zsh
./Scripts/test_core.sh
# ou:
swift test --package-path /Volumes/Apps/Aetheryon
```

### Resultado Real Obtido (`x86_64-apple-macos14.0`)
- **`AetheryonCoreTests` (`MovementAndCollisionTests`):** 5/5 aprovados (0.003s)
- **`AetheryonWorldTests` (`ValdrenCourtyardTests`):** 3/3 aprovados (0.003s) — valida modelos USD, minimapa real, spawn seguro, travessia da ponte e bloqueio do rio correndo/caminhando
- **`AetheryonAnimationTests` (`CharacterAnimationTests`):** 4/4 aprovados (0.004s) — valida máquina de estados (`Parado`, `Caminhando`, `Correndo`, `Rotação`, `Ataque`, `Dano`, `Interação`), sincronização de passada contra deslizamento dos pés e persistência `LocalJourneySave`
- **Total:** **12/12 aprovados, 0 falhas, 0 warnings.**

---

## 4. Build Nativo macOS Intel Release (`v0.2.0`)

### Comando Reproduzível
```zsh
./Scripts/build_macos.sh
```

### Resultado Real
- **Status:** `** BUILD SUCCEEDED **` (`Release`, arquitetura `x86_64`, versão `0.2.0`, build `2`)
- **Caminho exato do `.app`:**
  `/Volumes/Apps/Aetheryon/build/DerivedData/Build/Products/Release/Aetheryon.app`
- **Recursos embarcados no bundle (`Contents/Resources/`):**
  - `Aetheryon_Logo.png` (logotipo oficial preservado)
  - `Assets/Textures/` (60 mapas PBR PNG)
  - `Assets/Models/` (10 modelos `.usda` originais)
  - `Assets/Materials/pbr_catalog.json`

---

## 5. Relatório Real de Desempenho (Antes vs Depois — Radeon RX 6650 XT)

| Métrica | Fase 1 (`v0.1.0` — Protótipo Geométrico) | Fase 2 (`v0.2.0` — USD + 60 Mapas PBR + Partículas + Guardião) |
| :--- | :--- | :--- |
| **GPU Metal Ativa** | `AMD Radeon HD GFX10 Family Unknown Prototype` | `AMD Radeon HD GFX10 Family Unknown Prototype` |
| **Resolução de Teste** | `1280×720` | **`1920×1080`** (janela padrão Full HD) |
| **FPS Estável Medido** | `102.2 – 161.8 FPS` (176 FPS reportado pelo usuário) | **`83.2 FPS`** (`12.01 ms/frame` em Qualidade Alta, pós-aquecimento) |
| **Meta de Desempenho (60+ FPS @ 1080p)** | — | **ATINGIDA (+38% acima da meta de 60 FPS)** |
| **Memória Residente (RAM)** | Não instrumentado | **`192.5 MB`** |
| **Recursos em Cache (`AssetManager`)** | Nenhum (materiais simples) | **60 texturas PBR, 10 templates USD, 23 instâncias clonadas** |
| **Objetos 3D Visíveis (Culling)** | — | **`41 / 41`** dentro da distância de renderização (`52m`) |

### Log Real da Verificação Final (v0.2.0)
```text
MENU_VERIFY_OK: path=/Volumes/Apps/Aetheryon/Documentation/Captures/menu_v0.2.0.png size=1920x993 bytes=1335500
APP_VERIFY_V2: fps=83.2 frame_ms=12.01 pos=(4.69,-3.67) anim=Parado mem_mb=192.5 vis_props=41/41 cache_tex=60 cache_mdl=10 clones=23 gpu=AMD Radeon HD GFX10 Family Unknown Prototype snapshot_saved=true
```

---

## 6. Capturas Reais Verificadas e Correções Visuais Aplicadas
- **Menu Principal Comercial:** `Documentation/Captures/menu_v0.2.0.png` — logotipo oficial, fundo atmosférico cinematográfico de Valdren, botões com hover/pressionamento, sem textos técnicos na área principal, rodapé discreto `© 2026 Thiago Malcher`.
- **Cena 3D Reconstruída (Pátio de Valdren + Guardião):** `Documentation/Captures/gameplay_v0.2.0.png`.
- **Correções feitas após inspeção visual real:**
  1. Na primeira captura da Fase 2, modelos `.usda` sofreram arredondamento por subdivisão Catmull-Clark padrão do OpenUSD. Corrigido com `uniform token subdivisionScheme = "none"` e `doubleSided = 1` em `Tools/AssetBaker/main.swift`, restaurando arquitetura medieval nítida e fiel.
  2. Pedras das margens do rio foram ajustadas de padrão de blocos para material de rocha escura fosca orgânica.

---

## 7. Limitações Reais e Próximos Marcos Sugeridos
1. **Escultura orgânica avançada / Blender (Marco 2B opcional):** Como o **Blender** não está instalado na máquina, os modelos `.usda` e o esqueleto do Guardião foram gerados por geometria poligonal paramétrica em Swift (`Tools/AssetBaker`). Caso Thiago autorize a instalação do **Blender** (gratuito, open-source), poderemos criar scripts Python no Blender para esculpir personagens orgânicos com skinning de malha contínua (`SkinnedMesh`), folhagens orgânicas de alta densidade e conversão automatizada `GLB -> USDZ`.
2. **Sistemas de Gameplay Futuros (Fase 3):** Combate completo com dano/inimigos/IA, inventário completo com itens/saques, NPCs com diálogos e persistência SQLite robusta permanecem planejados — nenhum botão simula funcionalidade inexistente.
3. **VSync no macOS:** No RealityKit/AppKit macOS, a sincronização vertical é gerenciada pelo compositor Metal/Quartz do sistema; portanto a tela de Configurações informa isso de forma transparente em vez de oferecer uma chave sem efeito.
4. **Validação manual do criador:** Abrir `/Volumes/Apps/Aetheryon/build/DerivedData/Build/Products/Release/Aetheryon.app` e testar interativamente o novo Menu, HUD, Minimapa, Guardião (`WASD`, `Shift` correr, `Espaço` ataque demo, `F` interagir, `H` dano demo, `I` equipamento), seletor de horário do dia, configurações gráficas e botão `Continuar jornada` após salvar.
