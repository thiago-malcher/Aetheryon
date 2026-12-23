# PROGRESS.md — Registro Real de Execução, Build, Desempenho e Validação

**Projeto:** Aetheryon — Crônicas dos Reinos Perdidos  
**Criador e Diretor:** Thiago Malcher  
**Última atualização:** 2026-12-23  
**Marco atual:** **Fase 2C — Refinamento Artístico de Alta Qualidade (`v0.2.2`) — Concluída tecnicamente e pronta para avaliação visual do criador**

---

## 1. Checkpoints Git Locais Preservados
- **Fase 1 (`v0.1.0`):** Commit `6e3e321` (`tag v0.1.0-phase1`)
- **Fase 2 (`v0.2.0`):** Commit `2bc9a07` (`tag v0.2.0-phase2`)
- **Fase 2B (`v0.2.1`):** Commit `ebb90cc` (`tag v0.2.1-phase2b`)
- **Fase 2C (`v0.2.2`):** Commit e tag `v0.2.2-phase2c` registrados ao final desta etapa.

---

## 2. Instalação e Validação do Blender 4.5 LTS (Intel `x86_64`)
- **Fonte oficial:** `https://download.blender.org/release/Blender4.5/blender-4.5.18-macos-x64.dmg`
- **Verificação criptográfica SHA-256:** `blender-4.5.18-macos-x64.dmg: OK`
- **Local de instalação:** `/Applications/Blender.app`
- **Validação de arquitetura e versão:**
  - `Mach-O 64-bit executable x86_64`
  - `Blender 4.5.18 LTS` (build `2026-12-15`, hash `4b433dc91dcc`, série 4.5 LTS — sem instalar 5.0+)
- **Validação completa do pipeline headless (`Tools/Blender/validate_blender_pipeline.py`):**
  - Execução em segundo plano (`--background --python`): **OK**
  - Renderização EEVEE Next headless (`512×512`, 64 samples): **OK** (`140 KB`)
  - Exportação `.blend`, `.usdz` (com texturas PBR embutidas), `_lod1.usdz` (Decimate) e `.glb` (glTF 2.0): **OK**
  - Carregamento direto do `.usdz` exportado pelo Blender no **RealityKit** (`Entity.load`): **OK** (orientação Y-up métrica exata).

---

## 3. Produção Artística Automatizada via Blender 4.5 LTS
Scripts automatizados criados em `Tools/Blender/` e `Scripts/build_all_blender_assets.sh`:
- **80 mapas PBR** (`Assets/Textures/`): resoluções `512×512` (objetos pequenos/tecidos/couro/casca/pinheiro), `1024×1024` (telhas/madeira/rio/folhagem/rochas/rosa-dos-ventos/estandarte) e **`2048×2048`** (cantaria de castelo, enxaimel, paralelepípedos e aço forjado do Guardião).
- **63 arquivos `.usdz`** (incluindo variantes LOD0 + LOD1), **41 arquivos `.blend` editáveis** em `Assets/Models/Blend/` e **41 arquivos `.glb`** (intercâmbio WebGL2 futuro) em `Assets/Models/WebGLB/`:
  - **Arquitetura e Props de Valdren:** `valdren_gatehouse`, `valdren_tavern`, `valdren_timber_house`, `valdren_smithy`, `valdren_castle_tower`, `valdren_stone_wall`, `valdren_stone_bridge`, `valdren_staircase`, `valdren_statue`, `valdren_fountain`, `valdren_market_stall_ivory`, `valdren_market_stall_burgundy`, `valdren_cart`, `valdren_barrel`, `valdren_crate`, `valdren_bench`, `valdren_brazier`, `valdren_ether_lantern`, `valdren_ether_crystal_cluster`, `valdren_banner`.
  - **Ambientes Naturais:** `valdren_oak_tree`, `valdren_tall_oak`, `valdren_pine_tree`, `valdren_bush`, `valdren_grass_tuft`, `valdren_wildflowers`, `valdren_boulder`, `valdren_mountain_ridge`, `valdren_waterfall_cliff`.
  - **Guardião & Classes Futuras:** `guardian_hero` (rigged com Armature + skinning), `guardian_sword`, `guardian_shield`, mais 5 modelos base em `Assets/Models/Characters/Classes/` (`arcanista`, `sentinela`, `xama`, `espectro`, `forjarruna`) e estrutura reutilizável `AetheryonCharacterClass` + `CharacterCustomizationProfile`.
  - **5 Criaturas Originais com Armature e 4 Animações (Repouso, Locomoção, Ataque, Morte):** `lobo_cinzento_valdren`, `golem_de_eter`, `aranha_das_ruinas`, `saqueador_das_fronteiras`, `guardiao_corrompido`.

---

## 4. Otimização Aplicada e Relatório Real de Desempenho (`1920×1080` — Radeon RX 6650 XT)
Durante a validação da v0.2.1, o primeiro benchmark com 60 objetos USDZ multiparte registrou `51.4 FPS` (`363.3 MB` RAM). Aplicamos três otimizações mensuráveis preservando 100% da fidelidade visual:
1. **Merge automático de malhas estáticas multimaterial** em `aetheryon_pipeline_utils.py` antes da exportação `.usdz`/`.glb` (preservando os `.blend` com peças separadas para edição) — reduziu draw calls por edificação em ~5x–9x (ex.: portão de 38 para 4 primitivas; taverna de 32 para 7).
2. **Carregamento progressivo (lazy-loading) de LOD1** sob demanda em `ValdrenSceneBuilder` / `IsometricViewportView`.
3. **Orçamento de 4 `PointLight` dinâmicas prioritárias** (mantendo brilho emissivo PBR nas demais lanternas e janelas).

| Versão / Cenário | Resolução | FPS Real (RX 6650 XT) | Frame Time | RAM Residente | Cache / Instâncias |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Fase 1 (`v0.1.0` — Protótipo) | `1280×720` | `102.2 – 161.8 FPS` | `6.18 – 9.78 ms` | — | — |
| Fase 2 (`v0.2.0` — USDA + PBR) | `1920×1080` | `83.2 FPS` | `12.01 ms` | `192.5 MB` | 60 tex / 10 USD / 23 clones |
| Fase 2B pré-otimização (`v0.2.1-rc1`) | `1920×1080` | `51.4 FPS` *(abaixo da meta)* | `19.47 ms` | `363.3 MB` | 35 tex / 52 USDZ / 100 clones |
| Fase 2B final (`v0.2.1` otimizada) | `1920×1080` | `81.3 – 82.8 FPS` | `12.07 – 12.31 ms` | `293.4 – 307.0 MB` | 35 tex / 32 USDZ / 63 clones |
| **Fase 2C (`v0.2.2` — CC0 2K PBR + HDRI IBL + SkinnedMesh)** | **`1920×1080`** | **`67.9 FPS`** (**Meta >= 60 FPS mantida**) | **`14.72 ms`** | **`384.3 MB`** | **13 tex / 38 USDZ / 72 clones** |

### Logs Reais Finais (`v0.2.2`)
```text
MENU_VERIFY_OK: path=/Volumes/Apps/Aetheryon/Documentation/Captures/menu_v0.2.2.png size=1920x993 bytes=2799796
SUITE_SHOT_OK: guardian_closeup_v0.2.2.png saved=true
SUITE_SHOT_OK: gameplay_normal_v0.2.2.png saved=true
SUITE_SHOT_OK: valdren_plaza_v0.2.2.png saved=true
SUITE_SHOT_OK: valdren_facades_v0.2.2.png saved=true
SUITE_SHOT_OK: valdren_vegetation_v0.2.2.png saved=true
SUITE_SHOT_OK: valdren_night_v0.2.2.png saved=true
APP_VERIFY_V2: fps=67.9 frame_ms=14.72 pos=(2.50,-2.00) anim=Repouso mem_mb=384.3 vis_props=65/65 cache_tex=13 cache_mdl=38 clones=72 gpu=AMD Radeon HD GFX10 Family Unknown Prototype snapshot_saved=true
```

---

## 5. Testes Automatizados, Build e Capturas Comparativas Reais (`v0.2.2`)
- **Testes SwiftPM (`swift test`):** **13/13 aprovados, 0 falhas** (`AetheryonCoreTests` 5/5, `AetheryonWorldTests` 3/3, `AetheryonAnimationTests` 5/5).
- **Validação RealityKit de Skinning + HDRI IBL:** `guardian_skinned_idle.usdz` + 4 clipes esqueléticos leves (`walk`, `run`, `attack`, `block`) carregados e reproduzidos nativamente; 3 mapas HDRI 2K CC0 (`valdren_day_cc0.hdr`, `valdren_sunset_cc0.hdr`, `valdren_night_cc0.hdr`) carregados via `EnvironmentResource(equirectangular:)`.
- **Build Xcode Release Intel `x86_64`:** `** BUILD SUCCEEDED **` (`0.2.2`, build `4`).
- **Caminho exato do executável:**
  `/Volumes/Apps/Aetheryon/build/DerivedData/Build/Products/Release/Aetheryon.app`
- **Capturas comparativas reais (`v0.2.1` vs `v0.2.2`):**
  - Menu Principal: `Documentation/Captures/menu_v0.2.1.png` -> `Documentation/Captures/menu_v0.2.2.png`
  - Guardião (aproximação): `Documentation/Captures/guardian_v0.2.1.png` -> `Documentation/Captures/guardian_closeup_v0.2.2.png`
  - Guardião em distância normal (câmera 31°): `Documentation/Captures/gameplay_normal_v0.2.2.png`
  - Praça de Valdren (mesmo enquadramento): `Documentation/Captures/valdren_v0.2.1.png` -> `Documentation/Captures/valdren_plaza_v0.2.2.png`
  - Fachadas das construções: `Documentation/Captures/valdren_facades_v0.2.2.png`
  - Vegetação, rio e ponte: `Documentation/Captures/valdren_vegetation_v0.2.2.png`
  - Cena noturna real (HDRI noturno + braseiros + Éter): `Documentation/Captures/valdren_night_v0.2.2.png`

---

## 6. Avaliação Artística Honesta (Fase 2C) e Alternativas Especializadas Recomendadas
**Qualidade comercial NÃO é declarada atingida sem aprovação visual direta do criador Thiago Malcher.**

### Evoluções Comprovadas Visualmente na `v0.2.2`
1. **Menu Principal Cinematográfico (`menu_v0.2.2.png`):** Arte pictórica original de Valdren ao crepúsculo (uso exclusivo no menu), logotipo oficial destacado, botões legíveis em grafite/prata/Éter e rodapé `© 2026 Thiago Malcher` limpo e bem enquadrado.
2. **Solo Contínuo e Texturas PBR CC0 2K (`valdren_ground.usdz` + Poly Haven CC0):** Eliminou integralmente o aspecto artificial de "tabuleiro"; calçamento irregular de paralelepípedos com musgo, manchas orgânicas de terra/folhagem, mosaico central reduzido/desgastado, pedra de castelo, reboco, ardósia e madeira envelhecida reais.
3. **Iluminação Cinematográfica com HDRI IBL Real e Cena Noturna (`valdren_night_v0.2.2.png`):** Contraste natural entre sol e sombras direcionais de dia; à noite, luar azulado refletindo nos mapas normais/rugosidade dos paralelepípedos, brilho quente das janelas/braseiros com fagulhas e cristais de Éter luminosos.
4. **Câmera Isométrica 31° (FOV 27°), Trepadeiras e Canteiros:** Enquadramento menos vertical, revelando fachadas, janelas e relevo arquitetônico; trepadeiras orgânicas rentes às torres/taverna e canteiros em pedra.
5. **Pipeline Esquelético Real Validado no RealityKit:** O Guardião agora usa malha contínua com `SkinnedMesh` + `Armature` e reproduz 5 clipes esqueléticos nativos no RealityKit mantendo **67.9 FPS em 1080p**.

### Limitações Artísticas Reais Identificadas (Sem Mascarar)
1. **Anatomia e Rosto do Guardião (`guardian_closeup_v0.2.2.png`):** Embora tecnicamente funcional com `SkinnedMesh` + `Armature`, a geração da anatomia humana, rosto e armadura exclusivamente por script Python no Blender **ainda produz uma aparência estilizada/rudimentar em close-up** (pescoço cilíndrico, feições faciais simples e intersecções leves entre tabardo/correia/malha), distante de um personagem AA/comercial.
2. **Vegetação de Copas de Árvores:** Os carvalhos e pinheiros ainda utilizam massas volumétricas esculpidas simples em vez de cartas de folhagem (*foliage cards* com alpha cutout) e galhos ramificados.
3. **Sistemas de Gameplay:** Combate real, IA de criaturas, inventário completo e SQLite permanecem planejados para a Fase 3 (fora do escopo da Fase 2C).

### Alternativas Especializadas Recomendadas (Antes de Contratar Serviços Pagos)
Para elevar o Guardião, as demais 5 classes e as criaturas ao padrão comercial sem desperdiçar orçamento antecipado:
1. **Gratuito / Open-Source no Blender 4.5 LTS — MPFB2 (MakeHuman Plugin for Blender 2, licença CC0/AGPL):** Gera corpos e rostos humanos anatomicamente realistas com topologia limpa, olhos, mãos detalhadas e esqueleto Rigify completo diretamente dentro do Blender 4.5 já instalado na máquina — **custo zero**.
2. **Gratuito — Mixamo (Adobe, licença livre para uso comercial em jogos):** Biblioteca de animações humanas motion-captured (repouso, corrida, combate com espada e escudo, esquiva, morte) aplicáveis ao esqueleto do Guardião gerado no MPFB2/Blender — **custo zero**.
3. **Gratuito / CC0 — Folhagem e Pedras Photoscanned (Poly Haven / AmbientCG):** Substituir copas de árvores procedurais por modelos de árvores CC0 com folhas reais em *alpha cards*.
4. **Opcional (se desejar acelerar armaduras/criaturas esculpidas antes de contratar artista 3D):** Ferramentas especializadas de geração 3D sob avaliação prévia (ex.: Tripo3D, Meshy, Rodin/Hyper3D com planos gratuitos de teste) ou escultura dedicada no Blender Sculpt / ZBrush, seguida de retopologia e texturização PBR no pipeline já validado para RealityKit USDZ.
