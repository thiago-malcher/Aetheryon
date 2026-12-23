# GDD — Game Design Document (Revisão 3D Isométrico)

**Projeto:** Aetheryon — Crônicas dos Reinos Perdidos  
**Criador e Diretor:** Thiago Malcher  
**Versão do Documento:** 0.2 (Alinhado à `DIRETRIZ_3D.md`)  
**Idioma:** pt-BR

---

## 1. Conceito Central
Aetheryon é um MMORPG original de fantasia medieval sombria em **3D isométrico moderno**, ambientado em um mundo fragmentado pela **Grande Ruptura** e sustentado pelo **Éter**. O jogador explora cinco reinos distintos, domina uma das seis classes jogáveis e participa de aventuras solo (offline), cooperativas locais (LAN) ou em mundos persistentes online com servidor autoritativo.

## 2. Pilares de Design
1. **Leitura Isométrica Tática em 3D Real:** Câmera elevada (baixa distorção / FOV reduzido ou projeção ortográfica) oferecendo visão clara do terreno, posicionamento, obstáculos e combate, sem recorrer à câmera de terceira pessoa sobre o ombro.
2. **Movimentação Precisa em 8 Direções:** Controle responsivo por teclado (`WASD` e setas) com normalização vetorial para velocidade idêntica em diagonais e deslizamento suave em colisões.
3. **Atmosfera Medieval Semirrealista com Éter:** Pedra desgastada, madeira, ferro forjado e tecidos contrastados pelo brilho turquesa-azulado do Éter (`#087D83`), com luz direcional dinâmica e sombras reais.
4. **Progressão Honesta e Separada:** Modo offline local com banco SQLite totalmente isolado da progressão online validada por servidor autoritativo.

## 3. Câmera e Controles (Fase 1)
- **Movimento:** `W/A/S/D` ou setas direcionais (8 direções alinhadas ao plano de visão da câmera isométrica, velocidade constante de `5.2 m/s`).
- **Câmera:** Acompanhamento suave do personagem, elevação isométrica fixa, **zoom limitado** (scroll do mouse ou teclas `+`/`-`), **rotação orbital opcional** (`Q`/`E` ou botão de reset) e **ocultação/transparência de obstáculos elevados** quando obstruem a linha de visão do personagem.
- **Menu / Pausa:** Tecla `Esc` abre menu rápido ou retorna à tela inicial.
- **Diagnóstico:** HUD opcional de FPS, coordenadas, orientação da câmera e dispositivo Metal (`F3` ou via Configurações).

## 4. Reinos e Classes (Escopo Narrativo)
- **Reinos:** Valdren (Ferro), Sylvaris (Esmeralda), Azkaroth (Areias), Frosthelm (Glacial), Nocthar (Sombras).
- **Classes:** Guardião, Arcanista, Sentinela, Xamã, Espectro, Forjarruna.
- **Área de Protótipo da Fase 1:** **Pátio de Valdren** — pátio modular com laje de pedra e rosa-dos-ventos de Éter, portão norte com torres e estandartes, tendas de mercado, casas medievais em enxaimel, ponte leste sobre rio de Éter e lanternas cristalinas (implementado nesta fase com geometrias 3D provisórias).

## 5. Estado dos Sistemas
| Sistema | Estado na v0.1.0 |
| :--- | :--- |
| App nativo macOS, menu inicial, logo, créditos | Implementado |
| Cena 3D isométrica (Pátio de Valdren — protótipo geométrico) | Implementado |
| Movimentação 8 direções, colisão com deslizamento, câmera e zoom | Implementado |
| Iluminação direcional, sombras, luzes de Éter/braseiros, diagnóstico FPS | Implementado |
| Combate, classes jogáveis, habilidades, inventário, NPCs, missões | Planejado (Fases futuras) |
| Persistência SQLite offline | Planejado (Fase 2) |
| Modo LAN / Online com servidor autoritativo | Planejado (Fases 3–4) |
| Cliente WebGL2 (Three.js/Babylon.js + Swift Wasm) | Planejado (Fase 5) |
