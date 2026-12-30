"""Valida entregáveis da oficina sem gerar ou retocar imagens."""
from pathlib import Path
import ast, hashlib, json, re, struct, sys
root=Path.cwd()
d=root/'Documentation/Captures/F032C'
assets=root/'Assets/Models/Art032C'
for script in Path('Tools/Art032C').glob('*.py'):
    ast.parse(script.read_text())
def png(path):
    with path.open('rb') as f:
        h=f.read(24)
    assert h[:8]==b'\x89PNG\r\n\x1a\n' and struct.unpack('>II',h[16:])==(1920,1080),path
for folder in ['blender','realitykit','importacao']:
    for k in 'ABC':
        for angle in ['frente','perfil','costas','rosto']:
            png(d/folder/f'{k}-{angle}.png')
for p in (d/'realitykit').glob('*.png'):png(p)
for name in 'peitoral ombreira luvas calcas botas cinto capa espada escudo escudo-verso broquel lanterna eter braseiro braseiro-chama bau barril fonte bosque casa agua dia noite percurso marcha'.split():
    png(d/'realitykit'/f'{name}.png')
assert (d/'realitykit/braseiro.png').read_bytes()!=(d/'realitykit/braseiro-chama.png').read_bytes()
assert (d/'realitykit/dia.png').read_bytes()!=(d/'realitykit/noite.png').read_bytes()
models=json.loads((d/'usdz.json').read_text())
assert set(models)=={p.stem for p in assets.glob('*.usdz')}
for k,v in models.items():
    assert v['meshes'] and v['triangles'] and v['normals']==v['meshes'],k
    assert hashlib.sha256((assets/(k+'.usdz')).read_bytes()).hexdigest()==v['sha256'],k
    if k in ['A','B','C','marcha']:
        assert v['bones']==[65] and [1.,31.] in v['actions']
        data=json.loads((d/f'{k}-contatos.json').read_text())
        heights=[r[2] for r in data if r[1]=='sole_z_m']
        assert len(heights)==7
        if k=='marcha': assert max(map(abs,heights))<.001
        print(k,'altura da sola',min(heights),max(heights))
if '--bench' in sys.argv:
    for label in ['baseline','repeat','pose','hero','buildings','reload','lights','foliage','shadows','water','materials']:
        prefix=d/'bench/isolado'/label
        png(prefix.with_suffix('.png'))
        log=prefix.with_suffix('.log').read_text()
        assert f'PROBE {label} ' in log and 'snapshot_saved=true' in log
        assert log.count('FPS_SAMPLE')>=25
    # Os links gerados pelo JavaScript são conferidos ao executar a galeria.
    static_html=re.sub(r'<script.*?</script>', '', (d/'index.html').read_text(), flags=re.S)
    for link in re.findall('href="([^"#]+)"',static_html):
        assert (d/link).is_file(),link
print('USDZ',len(models),'RealityKit',len(list((d/'realitykit').glob('*.png'))),'Full HD')
