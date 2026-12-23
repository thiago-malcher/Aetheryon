# ART_DIRECTION.md — Direção de Arte 3D Isométrica

**Projeto:** Aetheryon — Crônicas dos Reinos Perdidos  
**Referência Oficial:** `Assets/Branding/Aetheryon_Conceito_3D.png`  
**Logotipo Preservado:** `Assets/Branding/Aetheryon_Logo.png`  
**Status:** Alinhada à `DIRETRIZ_3D.md` (substitui definitivamente a direção 2D/pixel art anterior).

---

## 1. Identidade Visual e Paleta Oficial
| Cor | Hex | Uso Principal |
| :--- | :--- | :--- |
| **Grafite Profundo** | `#10161C` | Fundos de UI, sombras frias, pedra molhada, ferro escurecido |
| **Prata Forjada** | `#BDC5CB` | Bordas metálicas, tipografia secundária, armaduras de Valdren |
| **Éter** | `#087D83` | Energia mágica, cristais, estandartes, anel de seleção, acentos de UI |
| **Marfim Antigo** | `#E8E5DD` | Textos principais de alta legibilidade, pergaminhos, pedra iluminada |

## 2. Linguagem Visual 3D
- **Estilo:** Medieval semirrealista com leitura tática clara em visão isométrica elevada.
- **Proporções:** Personagens adultos proporcionais (evitar estilo chibi/cartoon exagerado), silhueta destacada com capa em tons de Éter/prata e anel sutil de seleção no solo.
- **Materiais PBR:** Pedra talhada e paralelepípedos com rugosidade média-alta, madeira escura em enxaimel, telhas cerâmicas/ardósia, metais polidos e superfícies emissivas de Éter e fogo.
- **Iluminação:** Luz solar direcional quente (ângulo diagonal gerando sombras marcantes sobre o calçamento, como em `Aetheryon_Conceito_3D.png`), complementada por luzes pontuais quentes de braseiros e brilho frio turquesa dos cristais de Éter e reflexos na água.
- **Câmera Isométrica:** Projeção elevada com FOV reduzido (`26°`, simulando ortográfica com leve profundidade natural), acompanhando o personagem com zoom limitado e rotação opcional. Estruturas altas à frente do personagem podem reduzir opacidade para preservar visibilidade.

## 3. UI e Tipografia
- Interface própria, limpa e elegante em **pt-BR**.
- Títulos com estilo serifado medieval em marfim/prata, corpo de texto sem serifa de alta legibilidade e painéis translúcidos em grafite `#10161C` com filetes sutis em prata/Éter.

## 4. Transparência sobre Protótipos (Fase 1)
A imagem `Assets/Branding/Aetheryon_Conceito_3D.png` é exclusivamente **arte conceitual de referência**. A cena 3D da Fase 1 (**Pátio de Valdren**) utiliza geometrias modulares provisórias geradas por código (`MeshResource` + `PhysicallyBasedMaterial`) para validar arquitetura, câmera, colisões, escala e iluminação — **não representa a arte final modelada**.
