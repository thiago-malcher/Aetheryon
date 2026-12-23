# Aetheryon — Crônicas dos Reinos Perdidos
Criador e diretor: Thiago Malcher. Projeto brasileiro, idioma pt-BR. Copyright © 2026 Thiago Malcher.

Atue como arquiteto, engenheiro Swift e desenvolvedor de jogos. Trabalhe no diretório /Volumes/Apps/Aetheryon. Desenvolva um MMORPG original 2D HD com profundidade visual 2.5D, não um RPG 3D convencional. Não copie código, assets, interface, mapas, histórias, músicas ou personagens de Tibia ou outros jogos. Utilize conteúdo original ou devidamente licenciado. Preserve as duas artes em Assets/Branding; a imagem de gameplay é somente referência, não um mapa jogável.

## Arquitetura
- Swift como linguagem principal; SwiftUI/AppKit para interface macOS; SpriteKit para renderização 2D com aceleração Metal; GameplayKit opcional.
- SwiftPM para Core compartilhado sem dependências de Apple UI; separar renderização, simulação e persistência.
- SQLite local; futuramente Swift/Vapor/SwiftNIO, PostgreSQL e WebSockets para servidor autoritativo; Swift WebAssembly, TypeScript e PixiJS para navegador. Validar interop em etapa posterior antes de comprometer a arquitetura.
- macOS Intel x86_64 (Swift 6.3.2, Xcode 26.5 reportados); planejar Universal Intel/Apple Silicon. Não utilizar Electron, Godot, Unity, Unreal ou WebView como motor principal. Não alterar macOS, EFI, OpenCore, SIP ou arquivos fora do projeto. Não instalar ferramentas sem necessidade ou autorização.

## Universo e identidade
A Grande Ruptura fragmentou um mundo sustentado por Éter. Cinco reinos: Valdren (Ferro), Sylvaris (Esmeralda), Azkaroth (Areias), Frosthelm (Glacial), Nocthar (Sombras). Classes: Guardião, Arcanista, Sentinela, Xamã, Espectro e Forjarruna. Paleta: #10161C grafite, #BDC5CB prata, #087D83 Éter, #E8E5DD marfim. UI própria, limpa, pt-BR, títulos medievais e texto legível. Pixel art HD modular, perspectiva superior, terrenos com colisão e sprites independentes. Créditos no Sobre, licenças de terceiros acessíveis e registradas.

## Organização
Crie estrutura modular com Apps/macOS, Apps/Web, Engine/Core, Engine/Renderer, Engine/World, Engine/Combat, Engine/Animation, Engine/Audio, Engine/Networking, Engine/AI, Engine/Persistence, Server, Assets, Tools, Tests, Scripts, Documentation, Distribution; adaptar ao Xcode e SwiftPM e registrar decisões. Criar README.md, AGENTS.md, Documentation/GDD.md, ARCHITECTURE.md, ROADMAP.md, ART_DIRECTION.md, LORE.md, PROTOCOL.md, PROGRESS.md, DECISIONS.md, ASSET_MANIFEST.md, THIRD_PARTY_NOTICES.md e CHANGELOG.md. Antes de cada sessão, consultar arquitetura, roadmap e progresso. Preserve arquivos existentes; não publique o Git; não inclua credenciais.

## Escopo futuro
Mundo aberto e andares, combate, progressão, classes, habilidades, inventário, NPCs, missões, criaturas, chefes, mercado, banco, guildas, chat, PvP/PvE, moradias, profissões, companheiros, montarias, clima e ciclo dia/noite, editores de mapas/itens/criaturas/quest, moderação, launcher, instalador DMG, offline/LAN/online. O servidor deve validar ações e separar a progressão offline da online. Nenhuma função planejada deve ser anunciada como pronta.

## Executar agora apenas fase 1
1. Inspecionar ferramentas/arquivos e iniciar Git local se não existir.
2. Criar arquitetura e documentação; criar projeto Xcode macOS funcional (versão 0.1.0).
3. Implementar tela inicial com Assets/Branding/Aetheryon_Logo.png e menu Jogar localmente, Jogar online (desabilitado com estado planejado), Configurações, Sobre, Sair.
4. Implementar cena SpriteKit real, terreno modular original temporário, personagem, movimento por teclado em 8 direções com velocidade consistente, colisão, câmera, zoom, redimensionamento e FPS opcional. Assets provisórios identificados. Não usar screenshot como mapa.
5. Implementar testes automatizados de movimentação e colisão no Core, compilar para macOS Intel, executar testes, gerar .app local. Verificar execução real se o ambiente permitir; se não, declarar exatamente qual verificação ficou pendente. Não declarar sucesso sem evidência.
6. Atualizar PROGRESS.md, incluir comandos reproduzíveis de build/teste, caminho exato do .app e resultados reais. Parar nessa fase para validação do usuário. Nenhuma instalação global ou implantação online nesta fase.

Não responda apenas com planejamento: implemente, compile e teste o que estiver ao alcance. Reporte dificuldades de forma objetiva. Não invente resultados.
