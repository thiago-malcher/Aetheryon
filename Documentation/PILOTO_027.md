# Aetheryon — Fase 027 (candidata)
Preserva a fase 026, os modelos e a marca. Trabalha sobre o esqueleto existente do Guardião 025, sem reproduzir um personagem de outro jogo. Novos materiais da armadura e acabamento da capa/escudo; não é uma escultura anatômica nova. O script Blender exporta nove USDZ com a própria malha/esqueleto e valida a existência de poses diferentes, incluindo salto in-place.
- WASD/setas: andar; Shift: correr. Velocidades iniciais 1,75 e 3,59 m/s, aceleração e frenagem limitadas.
- Espaço: salto físico (~0,735 m de altura, ~0,70 s no ar) com gravidade e bloqueio de salto duplo; colisões horizontais mantidas, não implementa plataformas ou escalada.
- J/clique esquerdo: ataque demonstrativo, bloqueia locomoção durante ação e evita reinício por tecla mantida.
- B defesa; V esquiva demonstrativa; restantes preservados.
- C alterna câmera elevada (16 m) e próxima (5,5 m), roda do mouse/ +/- zoom suavizado; arrastar botão direito orbita e inclina; R restaura. Câmera próxima não possui ainda colisão 3D própria.
- Testes adicionais de salto, limite de inclinação, aceleração e retorno do salto.
Verificação feita fora do Mac: patch textual, sintaxe Python e shell. Sem Swift/Xcode/RealityKit neste ambiente e sem arquivo Blender original, não há validação nativa nem visual de personagem/animações; o instalador depende do modelo local 025 e falha antes de alterar fontes se ele não existir, se o patch divergir ou se exportação falhar. Se build falhar após aplicação, os novos arquivos e log permanecem para diagnóstico. O jogo conserva o personagem anatômico existente e não promete sincronia perfeita da passada; os clipes são recriados por keyframes, não captura de movimento. Combate ainda é demonstrativo, sem dano a inimigos.
