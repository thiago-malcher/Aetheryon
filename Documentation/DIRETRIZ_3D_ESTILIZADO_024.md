# Aetheryon — direção gráfica 3D estilizada premium (v0.2.4)
Proposta para aprovação de Thiago Malcher. Substitui a direção artística fotorrealista das referências anteriores, sem apagar arquivos ou substituir o renderer de imediato.

## Identidade original
Fantasia medieval de aventura adulta, alegre e misteriosa. Grandes silhuetas legíveis; bordas esculpidas e suavizadas; materiais com gradientes pintados e pouca granulação fotográfica. Paleta petrol/Éter, verde botânico, pedra calcária quente, madeira castanha, ardósia azul. Guardião de anatomia adulta estilizada, não infantil. Motivo da rosa dos ventos de Valdren. Não usar personagens, assets, mapas, interface, textos, código ou música de jogos existentes.

As três ilustrações em Assets/Concepts/Stylized_024 são referências originais, não malhas, nem gameplay real. A imagem Valdren_Visual_Target.png é uma meta de composição, não imagem a usar no piso ou fundo de gameplay.

## Base técnica preservada
Swift, Xcode, RealityKit + Metal, SwiftUI/AppKit, SwiftPM modular, macOS Intel, Radeon RX 6650 XT; Blender 4.5 LTS instalado. GLB para pipeline futuro web e USDZ para jogo. Preserve o menu, identidade, lore pt-BR, assinatura e checkpoints Git. Não trocar de motor nem apagar o projeto. Nenhuma assinatura/serviço pago. A decisão de mudar de engine só pode ser feita após medida real e autorização explícita.

## Implementação em marcos
1. Inspecionar o código atual, scripts e formatos do projeto. Medir baseline Release x86_64 na mesma praça 1080p Alta. Preservar Git e assets existentes; criar branch local de evolução, sem publicação.
2. Prototipar apenas Guardião e taverna. Blender: silhueta, malha, UV, normais, materiais, transformação de escala, exportação USDZ/GLB. TRELLIS.2 gratuito opcional, apenas para as novas artes originais; verificar a disponibilidade da cota; não usar créditos pagos nem contornar limitações. O resultado image-to-3D exige revisão; o esqueleto e as animações não são gerados por este processo automaticamente. Se não houver GLB aproveitável, usar modelagem especializada e validar primeiro, sem substituir por primitivas e alegar qualidade.
3. Guardião: usar rig humanoide compatível com o existente; testar locomoção, idle, ataque, defesa, esquiva e equipamentos separáveis. Roupas/armaduras com silhueta coerente; testar recortes e deformações. Manter fallback para personagem anterior se falhar.
4. Taverna: volumes assimétricos, telhas azul-ardósia, cantos boleados, vigas esculpidas, janelas profundas com luminosidade contida; materiais com variações suaves e detalhe em escala isométrica. Proteger colisores e testar enquadramento. Não declarar interior pronto se não existir.
5. Renderização: corrigir água, transparência e oclusão; ajustar sombras, luz ambiente, cores, iluminação quente/fria e legibilidade noturna. Priorizar materiais e recursos suportados de RealityKit. Avaliar shaders/Metal personalizado em prova isolada, somente se necessário e com verificação de compatibilidade no hardware local. Não prometer recursos inexistentes.
6. Produzir uma microárea jogável com os novos modelos; somente após aprovação, replicar estilo para praça, vegetação, ponte, fonte, portão e arquitetura secundária. LODs, atlas, culling, cache, orçamento de luzes e texturas. Não converter uma imagem de conceito em fundo de gameplay.
7. Comparar capturas in-game reais, dia/noite, detalhe e câmera de jogo. Executar testes SwiftPM, build Release Intel e benchmark de pelo menos 60 s por cenário aquecido: FPS médio, 1% low/p99 frame time, memória, recursos e falhas. Meta de 60 FPS médios em 1920×1080 Alta (não garantia). Comparar condições iguais; não confundir render Blender com resultado no executável.
8. Documentar licenças, procedência, hashes, decisões, limitações e rollback. Manter aprovação artística pendente até confirmação de Thiago.

## Uso deste pacote
Extrair com unzip -n na raiz do projeto; não sobrescreve arquivos anteriores. As referências ficam separadas dos assets de runtime. O script opcional Tools/ChatGPT/exportar_codigo_para_chatgpt.sh gera um ZIP leve de código-fonte textual rastreado, a partir da cópia de trabalho atual, sem histórico Git nem modelos e texturas. Revise o ZIP antes de enviar ao ChatGPT; não inclua senhas, chaves, tokens, dados privados ou arquivos que não deseja compartilhar.
