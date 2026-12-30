# AETHERYON - Memoria compartilhada de desenvolvimento

## Identidade

- Projeto: Aetheryon
- Autor: Thiago Malcher
- Idioma: Portugues brasileiro
- Diretorio: /Volumes/Apps/Aetheryon
- Genero: MMORPG 3D isometrico original

## Checkpoint inicial registrado

- Versao: v0.2.3e-phase2e
- Commit: cc9ba08
- Branch: main

Estes dados representam o checkpoint identificado
em 25/12/2026. Consultar o Git antes de cada tarefa.

## Arquitetura principal

- Swift 6
- SwiftUI e AppKit
- RealityKit
- Metal
- Blender 4.5 LTS
- macOS Intel x86_64

Modulos SwiftPM:
- AetheryonCore
- AetheryonWorld
- AetheryonAnimation
- AetheryonRenderer

## Ambiente de desenvolvimento

- Intel Xeon E5-2680 v4
- 32 GB de RAM
- AMD Radeon RX 6650 XT 8 GB
- Xcode
- Git
- Aider com Qwen Coder local

## Laboratorios identificados

- Fase029
- Fase030
- Fase031

Nao considerar estes laboratorios como concluidos,
integrados ou aprovados sem verificar suas evidencias.
Godot e experimental, nao o motor principal autorizado.

## Documentos oficiais

- AGENTS.md
- Documentation/DIRETRIZ_3D.md
- Documentation/PROMPT_MESTRE.md
- Documentation/ARCHITECTURE.md
- Documentation/ROADMAP.md
- Documentation/PROGRESS.md
- Documentation/DECISIONS.md
- Documentation/CHANGELOG.md

## Protocolo de continuidade

Antes de iniciar qualquer tarefa:

1. Ler AGENTS.md e os documentos obrigatorios.
2. Consultar este arquivo.
3. Verificar Git e arquivos reais.
4. Identificar o ultimo checkpoint.
5. Nao repetir etapas concluidas.
6. Nao inventar resultados.
7. Preservar alteracoes existentes.
8. Nao executar commits sem autorizacao.

Ao concluir uma tarefa, atualizar esta memoria com:

- Data.
- Objetivo.
- Arquivos modificados.
- Decisoes tomadas.
- Testes realizados.
- Resultados comprovados.
- Problemas pendentes.
- Proxima tarefa recomendada.

As instrucoes oficiais de AGENTS.md prevalecem
sobre este arquivo.

## Proxima tarefa

Auditar o estado real das fases 029, 030 e 031.
Comparar os resultados experimentais com o motor nativo.
Identificar a proxima etapa sem substituir a arquitetura
ou alterar codigo antes da aprovacao do usuario.


## 25/12/2026 — Fase 032 • Clareira da Guarda

Checkpoint de partida cc9ba08 com alterações prévias no índice e na árvore de trabalho. Trabalho local, sem commit. Autorização limitada à área demonstrativa. Aguardar avaliação artística de Thiago antes de expandir.

- A área ocupa o trecho já caminhável entre taverna e ponte. Em Engine/World, ValdrenCourtyardBuilder posiciona 14 instâncias provisórias e BridgeTraining valida alcance de 2 m, cone frontal de 90° e limite de três golpes. Estado em memória por viewport, sem premiação ou gravação. Em Engine/Renderer, IsometricViewportView sincroniza impacto, recuo e diagnóstico. MetalDiagnostics expõe o contador para Apps/macOS/Aetheryon/GamePlayView.swift.
- Conversão em Tools/Blender/valdren032.py e Assets/Models/Art032. Ver ASSET_MANIFEST.md. Aproveitados o carvalho procedural 030 e três GLB CC0 Quaternius 031. O rig GLB experimental 029 ainda exige validação de retargeting. Mantido o Guardião já presente. Godot permanece separado.
- Release Intel sem assinatura, Xcode com -scheme Aetheryon -configuration Release -arch x86_64 -derivedDataPath build/F032 CODE_SIGNING_ALLOWED=NO. Aplicativo em build/F032/Build/Products/Release/Aetheryon.app. Logs locais build/032final.log e build/032finaltest.log. swift test --scratch-path build/F032Tests --disable-sandbox passou 19 XCTest, inclusive os dois novos em Tests/AetheryonWorldTests/BridgeTrainingTests.swift.
- [Comparação interativa](Captures/F032/index.html). A opção --verify-suite registra apenas a cena RealityKit a 1920×993 nesta tela. Antes e final usam o mesmo enquadramento de gameplay. A pasta depois é intermediária. A tomada antiga de arquitetura era obstruída pelo telhado. A suíte final respeita o alvo de câmera das tomadas de detalhe e inclui treino032.png. O log final confirma um ataque e TRAINING_HITS 1. A conclusão dos três golpes foi testada na lógica, sem ensaio manual da interface.
- Limites visuais observados incluem variação de estilo entre copa estilizada e vegetação antiga, pouca definição facial, água com padrão repetido e baixo contraste à noite. Criação de personagem, progressão, economia, inventário completo, persistência do treino e multiplayer não foram implementados nesta entrega.
- Benchmark final isolado com --verify-scene, ida e volta automática praça–ponte por 30 s, descarte inicial de oito atualizações. PNG confirmado em 1920×1080. Média de 48,5 atualizações/s do RealityKit (20,61 ms), 28 janelas de aproximadamente 1 s entre 17,95 e 54,00 FPS. Não mede apresentação física no monitor. Metal informou AMD Radeon HD GFX10 Family Unknown Prototype. A meta de 60 sustentados ficou pendente. [Log](Captures/F032/final/benchmark.log) e [captura](Captures/F032/final/benchmark.png).
- Próximo passo após revisão artística da área: investigar a queda para 17,95 FPS, o custo de sombras e visibilidade de 90/90 objetos na amostra final antes de ampliar o mapa.

## 25/12/2026 • Fase 032B em revisão artística

Sem aprovação de Thiago Malcher, expansão do mapa ou commit. Havia edições e execuções simultâneas no workspace. Preservados os modelos antigos. Consultar [direção obrigatória](ART_BIBLE.md), [manifesto](ASSET_MANIFEST.md), [galeria](Captures/F032B/revisao/index.html) e [medições com limites](Captures/F032B/revisao/medicao.md).

- Referências provisórias integradas à clareira jogável. Guardião 032B com alteração local de malha, peitoral e capa, lanternas Pavio e Gota de Éter, taverna com alpendre de carvalho e LOD, dois canteiros de juncos e flores. Geração local em Tools/Blender. O relevo do canteiro é decorativo. A taverna não tem interior jogável. Manter o restante do mapa fora deste ensaio.
- Release Intel compilada em build/Review032B. Suíte RealityKit com 16 tomadas Full HD, nove recursos animados e TRAINING_HITS 1. A tentativa inicial de ocultar o escudo permaneceu visível. Blender 4.5.18 reimportou os 18 clipes do Guardião e do broquel, com os mesmos 53 nomes de ossos e deformação amostrada. [Rig](Captures/F032B/revisao/rig.log). Ainda conferir apoio plantar, dedos, empunhadura, colisões de tecido e transições.
- swift test --scratch-path build/032B/Tests --disable-sandbox passou 22 XCTest. Novos testes de saturação de atributos, item guardado, erro de equipamento e escopo das referências. [Log](Captures/F032B/revisao/testes.log). CharacterLoadout é experimental em memória. Criação, raças, inventário, persistência e economia completos seguem pendentes.
- [Rota](Captures/F032B/revisao/rota.log) da build anterior ao broquel, 1920 × 1080, 45,2 atualizações/s, 22,13 ms, 28 janelas de 42,74 a 47,97, sombras ligadas, 91/92 props ativos e um LOD1. Uma instância do cliente com build concorrente. Meta de 60 sustentados pendente. Na repetição usar -ApplePersistenceIgnoreState YES para evitar restauração da janela de teste. O script Scripts/benchmark_032b.sh usa a pasta F032BFinal.
- Próxima revisão deve comparar a deformação e as submissões Metal com apenas um cliente e sem builds, medir draw calls e rever os materiais lisos do traje, as mechas, a junção do solo com o calçamento e a repetição no rio. Aguardar aceite visual antes de replicar.

- Segunda suíte Intel em build/F032BFinal com -ApplePersistenceIgnoreState YES. [16 capturas 1920 × 1080](Captures/F032B/revisao/index.html) e [log](Captures/F032B/revisao/suite.log). Confirmado visualmente o [broquel](Captures/F032B/revisao/broquel.png) após SHIELD_READY buckler_032b 9. G solicita a troca de montagem completa. Reversão, latência aceitável e entrada manual seguem sem validação. A troca por peça individual continua pendente.

### 032B • Medição final do cliente com broquel em 25/12/2026

[Galeria de 16 capturas Full HD](Captures/F032B/galeria.html), [análise e limites](Captures/F032B/LEITURA.md), [log](Captures/F032B/validado.log) e [PNG](Captures/F032B/validado.png). Release x86_64 em build/F032BFinal/Build/Products/Release/Aetheryon.app. Rota de 30 s com escala integral, 46,1 atualizações/s em média e 21,69 ms. Foram 28 janelas de 43,79 a 48,48 contra 48,3 de média e 19,18 de mínimo no controle 032. Meta de 60 não atingida. Atualização Swift instrumentada de 0,315 ms, 91/92 objetos ativos, 45 modelos em cache, 96 clones, 1 LOD1 ativo. LODs solicitados de forma assíncrona em macOS 15+. O teste --no-shadows ainda informou SHADOW true, sem isolamento válido. Trace intermediário em build/032b-Metal.trace. Investigar primeiro a codificação de Render Command 1 e DeformerEncoder, conferir sombras e draw calls com captura de quadro. Preservar resolução e repetir com bash Scripts/benchmark_032b.sh. Sem commit. Fase 032 aberta, aguardando aprovação artística.

- Última rota da F032BFinal com sombras, culling e Full HD [confirmado](Captures/F032B/validado.png). [Log](Captures/F032B/validado.log) com 46,1 atualizações/s, 21,69 ms e 28 janelas entre 43,79 e 48,48. Meta de 60 pendente. Fase aberta.

## 2026-12-25 • 032C • Estudos interrompidos para avaliação artística

A 032B foi rejeitada. A 032C continua aberta e depende de aprovação visual de Thiago Malcher. Não expandir o mapa. [Galeria](Captures/F032C/index.html) · [Parecer](Captures/F032C/LEITURA.md) · [Direção](ART_BIBLE.md) · [Fontes](ASSET_MANIFEST.md) · [Reprodução](../Tools/Art032C/README.md).

- Nova montagem em Blender com módulos locais CC0, três silhuetas e duas anatomias. A e C usam o mesmo corpo. As comparações mostram Cycles, USDZ direto e RealityKit ajustado. Permanecem diferenças de materiais, iluminação e transparência. Os 27 USDZ de Assets/Models/Art032C são provisórios. O empacotamento atual copia também esse diretório para Resources/Assets/Models, cerca de 561 MiB com texturas repetidas. Separar os estudos antes da distribuição.
- A bancada independente em Tools/Art032C/Atelier.swift usa AppKit, RealityKit e Metal. Iniciar com bash Scripts/atelier_032c.sh em macOS 15. WASD move, N troca dia/noite, Esc fecha. Capturas da cena e dos itens em Captures/F032C/realitykit. Deslocamento automatizado testado. A bancada não substitui o cliente.
- Sete amostras por clipe revelaram interseções de capa, braço, punho e equipamento. A marcha de A corrige a altura mínima da sola nas amostras. Faltam validação contínua, expressão facial, correções de gola e pegada, troca dinâmica das roupas, vegetação mais orgânica e melhor leitura noturna. Interrompida a replicação. Próximo passo artístico é selecionar ou rejeitar uma base e trabalhar uma escultura facial e a mão antes de fazer mais trajes.
- Build Release Intel concluída em build/F032C/Build/Products/Release. [24 XCTest passaram](Captures/F032C/testes.log). AdventureIntent, AdventureRequest e AdventureProgress em Engine/Core são contratos e validações locais. Não há nova economia, missões, fabricação, criação de personagem ou autoridade de servidor funcional. Sem commit.
- [11 ensaios em Full HD](Captures/F032C/bench/isolado/README.md) na rota histórica, com 46,3 atualizações/s nos dois controles, 91/92 ativos, 51,8 sem sombra solar confirmada pelo componente e 51,3 sem vegetação. Meta de 60 pendente. Não somar os ganhos. Analisar passes de sombra e folhagem, draw calls, instâncias e deformação em Metal. [Verificação](Captures/F032C/verificacao.log) de hashes de 27 USDZ, 41 PNG RealityKit Full HD, registros da rota e 66 imagens referenciadas pela galeria.

## 2026-12-29 • Configuração do ambiente macOS 26.7.5 e sincronização inicial com GitHub

- **Objetivo:** Preparar o sistema macOS 26.7.5 (`x86_64`) com todas as dependências necessárias para edição/compilação de Aetheryon e iniciar a sincronização com o repositório GitHub `https://github.com/thiago-malcher/Aetheryon.git` (autorizado explicitamente por Thiago Malcher).
- **Ferramentas instaladas e validadas no sistema:**
  - `git-lfs` `3.8.1` (`~/.local/bin/git-lfs`, inicializado com `git lfs install`).
  - GitHub CLI `gh` `2.108.0` (`~/.local/bin/gh`).
  - Homebrew em prefixo de usuário (`~/homebrew/bin/brew`), com `PATH` adicionado em `~/.zprofile` e `~/.zshrc` incluindo `~/.local/bin`, `~/homebrew/bin` e `/Applications/Blender.app/Contents/MacOS`.
  - **Blender 4.5.18 LTS Intel (`x86_64`)** em `/Applications/Blender.app` (build `4b433dc91dcc`, SHA-256 verificado contra `blender-4.5.18.sha256` oficial).
  - Extensão **MPFB2 `v2.0.18`** (SHA-256 `c075b3e9b94b8e5556a5f03f4653602d02ea306de08126e8f55ed6dee28a2dad` verificado) + pacote **MakeHuman CC0** (`makehuman_system_assets_cc0.zip`) instalados e validados em Blender headless (`12` sobrancelhas, `10` cabelos, `2` olhos, `23` peles, `20` vestimentas com `shoes04`).
- **Testes e validações comprovados:**
  - `swift test --scratch-path /Volumes/Apps/Aetheryon/build/VerifyEnvTests --disable-sandbox`: **24/24 XCTest aprovados, 0 falhas** (Xcode 26.5 `17F42`, Swift 6.3.2).
  - `xcodebuild -project Apps/macOS/Aetheryon.xcodeproj -scheme Aetheryon -configuration Debug -arch x86_64 CODE_SIGNING_ALLOWED=NO build`: **`** BUILD SUCCEEDED **`**, executável `Mach-O 64-bit executable x86_64`.
  - Blender 4.5.18 LTS headless export: USDZ (`10.137 B`, `106 ms`) e GLB (`10.852 B`, `18 ms`) validados em diretório temporário (removido ao final).
- **GitHub (`origin`):**
  - O repositório remoto `https://github.com/thiago-malcher/Aetheryon.git` estava vazio (`0` refs).
  - Enviados commit a commit todos os 6 commits históricos de `main` (`6e3e321` até `cc9ba08`) e as 6 tags (`v0.1.0-phase1` até `v0.2.3e-phase2e`), configurando `main` para rastrear `origin/main`.
  - Após autorização explícita de Thiago Malcher, organizados e enviados 3 commits limpos sobre `main` sem depender de cota Git LFS (`.gitattributes` preservado como referência em `Documentation/gitattributes.lfs.reference`, eliminando 223 falsos diffs de ponteiro LFS; `.gitignore` atualizado para manter `Fase029–033`, `Assets/Models/Art032C`, `Documentation/Captures/F032*` e `xcuserdata/` apenas localmente sem apagar nenhum arquivo):
    - `222963f`: código nativo (`Apps/`, `Engine/`), 24 testes (`Tests/`), scripts (`Scripts/`), ferramentas (`Tools/`), `AGENTS.md`, `THIRD_PARTY_NOTICES.md` e documentação (`Documentation/`).
    - `628c5d3`: assets 3D ativos de Valdren (`Concepts`, `Art026`, `Art032`, `Buildings`, `Stylized025`, `Blend`, `WebGLB`).
    - `7528181`: clipes animados USDZ do Guardião (`025`, `027`, `032B`) e variante com broquel (`Assets/Models/Characters/`).
  - Projeto `Apps/macOS/Aetheryon.xcodeproj` aberto no Xcode.
- **Pendências:**
  - `gh auth login` não aceitou o token do Keychain por falta do escopo `read:org` (o `git push` funciona normalmente via Keychain; se desejar usar o CLI `gh`, rodar `gh auth login` no Terminal).
  - Laboratórios experimentais (`Fase029`–`Fase033`), `Assets/Models/Art032C` e capturas `Documentation/Captures/F032*` permanecem intactos localmente fora do remoto.
  - Segue aberta a decisão artística da Fase 032C conforme registro anterior.
- **Próximo passo recomendado:** Continuar a edição no Xcode/Blender ou realizar a avaliação artística da Fase 032C no ambiente já sincronizado com `origin/main`.
