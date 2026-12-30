# Aetheryon — piloto artístico 2F (candidato à v0.2.4)

Projeto original de Thiago Malcher, em português do Brasil. Experimento isolado, baseado no snapshot cc9ba0864b072dcde67e75c3e666c7ceae6ad3f6.

## Conteúdo
- Taverna original editável no Blender: cantaria arredondada, arcos, janelas âmbar, venezianas azul-petróleo, telhado curvo com telhas individuais, letreiro com rosa de Éter, chaminé e vigas.
- GLB LOD0 e LOD1 gerados no Blender 4.3.2; materiais de cor próprios, não fotogrametria. Render de estúdio real, não captura de gameplay. Nenhum recurso de jogo de terceiros foi copiado.
- Patch Swift: prioridade ao novo modelo com fallback para a taverna anterior; iluminação proposta mais clara; fundo opaco sob rio importado; não oscila o leito inteiro do rio; estandartes não recebem o fade de oclusão.
- Conversor USDZ para Blender 4.5 LTS no Mac.

## Instalação
Extraia este kit fora do projeto. Rode o instalador com Bash. Ele confere se o patch é aplicável, valida os dois USDZ antes de modificar o projeto, copia somente os novos arquivos e executa testes e build Release usando os scripts existentes.
Não instala ferramentas, não acessa serviços pagos, não publica Git, não apaga recursos existentes e não altera a versão oficial.

## Validação
O GLB, o .blend e o render foram produzidos de fato num ambiente Linux com Blender 4.3.2. O exportador USD não estava disponível nessa compilação. Xcode e RealityKit não foram executados nesse ambiente. O patch passou na verificação Git contra o snapshot, mas ainda requer compilação e inspeção no macOS.
Confira escala, orientação, porta, colisão, LOD, água, oclusão, dia/noite, FPS e memória em 1080p. O rio deve ser inspecionado para verificar se o fundo visual corrige o vazio sem mascarar margens ou ponte. Se houver problema, preserve o log e o diff.
O Guardião, a vegetação e os demais edifícios ainda não foram redesenhados. Este é um modelo piloto, não uma demonstração de qualidade comercial nem uma fase aprovada.
