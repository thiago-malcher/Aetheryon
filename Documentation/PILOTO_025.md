# Aetheryon — candidato v0.2.5: animações e integração visual de Valdren
Criador: Thiago Malcher.

## Alterações
- Reaproveita o arquivo MPFB2 existente para reconstruir um escudo original de Valdren com face distante da mão, alça em U e pesos rígidos no osso hand_l. Elimina o modelo anterior somente na cópia.
- Oito USDZ completos por estado: idle, walk, run, attack, block, dodge, hit, interact. O script testa mudanças de pose antes da exportação. Clipes são reproduzidos na própria entidade/hierarquia, procurando o recurso também nos descendentes. O log nativo informa READY/MISSING/NO_RESOURCE e PLAY. A troca de modelos é imediata; ainda não há crossfade esquelético entre hierarquias, nem garantia de zero deslizamento ou de desempenho. Ataque e defesa continuam demos sem sistema de dano.
- Processa todas as referências estáticas USDZ do Pátio, incluindo LOD e terreno, em pasta de variante sem substituir os originais. Unifica a paleta PBR, mantém geometrias, escalas e colisões existentes. Inclui novo terreno decorativo exterior e rio com superfície opaca. A paleta é estilizada e não copia recursos de outro jogo. Não é reconstrução definitiva de cada malha.
- Nenhum arquivo original de arte é destruído; nenhuma conta/serviço externo, nenhum gasto. Não muda o número de versão oficial antes de validar.

## Validação real pendente
O script de estilização de materiais foi executado no Blender 4.3.2 em Linux sobre o GLB real da taverna do piloto 024. Os scripts passaram na compilação sintática Python, e o patch na verificação Git. Não temos os demais assets do Mac nem um runtime Apple nesta sessão. Blender 4.5 LTS do Mac deverá importar/exportar os USDZ e Xcode deverá testar/compilar. Se um asset não existir ou a exportação falhar, o instalador para antes de aplicar o patch. Se o build falhar depois de aplicar, preserva mudanças e logs.

## Aceitação
No jogo: WASD/setas, Shift, Espaço, B, V, H, F; gravação contínua de 15–25 segundos. Confirmar no log os oito READY e transições PLAY; verificar interpenetração da mão, escudo e corpo em TODAS as poses. Conferir pés/arma, dia/noite, mapa no zoom máximo, margens e água, uso de RAM/FPS F3. Os modelos antigos de arquitetura e props foram repaletizados, não remodelados integralmente. Rosto, rig anatômico, animações avançadas, detalhamento artesanal de cada construção, roupa e criaturas ainda requerem produção especializada. Não considerar qualidade comercial atingida.
