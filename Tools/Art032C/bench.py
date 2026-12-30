"""Resumo de janelas SceneEvents.Update. Rodar na raiz do projeto."""
from pathlib import Path
import re, struct
folder=Path('Documentation/Captures/F032C/bench/isolado')
rows=[]
html_rows=[]
for key,title in zip('baseline repeat hero pose foliage shadows lights water buildings reload materials'.split(),['Controle','Repetição','Sem Guardião','Pose congelada','Sem vegetação','Sem sombra solar','Sem luzes locais','Sem superfície do rio','Sem seis construções','Recarga Art032','Material simples em LOD0']):
    text=(folder/(key+'.log')).read_text()
    match=re.search(r'APP_VERIFY_V2: fps=([\d.]+) frame_ms=([\d.]+).*vis_props=(\d+/\d+).*clones=(\d+).*snapshot_saved=true',text)
    assert match and 'PROBE '+key in text,key
    fps,ms,visible,clones=match.groups()
    samples=list(map(float,re.findall(r'FPS_SAMPLE ([\d.]+)',text)))
    assert len(samples)>=25
    assert struct.unpack('>II',(folder/(key+'.png')).read_bytes()[16:24])==(1920,1080)
    html_rows.append(f'<tr><td><a href="bench/isolado/{key}.png">{title}</a></td><td><a href="bench/isolado/{key}.log">{fps}</a></td><td>{ms}</td><td>{min(samples):.2f}</td><td>{visible}</td></tr>')
    rows.append(f'| [{title}]({key}.png) | [{fps}]({key}.log) | {ms} | {len(samples)} | {min(samples):.2f} | {max(samples):.2f} | {visible} | {clones} |')
(folder/'README.md').write_text('''# Praça–ponte · 032C

Release Intel, 1920 × 1080, 30 s por processo, oito atualizações iniciais descartadas. A taxa é a de SceneEvents.Update e não mede apresentação física. Cada linha liga ao PNG e ao log. A rota e o controle da câmera são os mesmos da 032B. O ponto final pode variar com a integração do movimento.

| Variação | Média/s | ms | Janelas | Mín. | Máx. | Ativos | Clones |
|---|---:|---:|---:|---:|---:|---:|---:|
'''+ '\n'.join(rows)+'''
    
A pose congelada interrompe a reprodução do esqueleto e conserva a malha vinculada. Ela não elimina todo o trabalho de skinning. A recarga ignora o cache de clones da pasta Art032, sem garantir que o Metal tenha deixado de compartilhar buffers. Os materiais simples só substituem o LOD0 dos objetos gerenciados. Os ensaios de exclusão são diagnósticos e não são configurações de entrega. A contagem de clones não equivale a draw calls.

Ensaios sequenciais, uma execução por variante. Sem renderização Blender, compilação ou Atelier em paralelo nesta série. Não atribuir variações pequenas a uma única causa. O script Scripts/benchmark_032c.sh preserva as capturas existentes. A cena nova de bancada é independente desta rota.
''')
gallery=folder.parent.parent/'index.html'
table='''<div id="results"><p>Rota histórica praça–ponte em Full HD. Cada linha abre a captura e a média abre o log. As janelas medem atualizações do RealityKit, sem confirmação de apresentação física. Nenhuma alteração diagnóstica foi adotada como solução.</p>
<table style="width:100%;text-align:left;line-height:1.8;font-variant-numeric:tabular-nums"><thead><tr><th>Ensaio</th><th>Média/s</th><th>ms</th><th>Mín./s</th><th>Ativos</th></tr></thead><tbody>'''+''.join(html_rows)+'''</tbody></table></div>'''
updated,n=re.subn(r'<div id="results">.*?</div>',table,gallery.read_text(),flags=re.S)
assert n==1
gallery.write_text(updated)
