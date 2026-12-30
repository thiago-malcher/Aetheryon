"""Cria uma variante visual de todos os modelos estáticos usados no Pátio, sem sobrescrever originais."""
import bpy, pathlib, sys, re, random, math, zipfile, json
from mathutils import Vector
root,out=map(pathlib.Path,sys.argv[sys.argv.index('--')+1:])
world=(root/'Engine/World/ValdrenCourtyardBuilder.swift').read_text()
paths=set(re.findall(r'"(Models/[^"]+\.usdz)"',world))
paths.update(['Models/Buildings/valdren_stylized_tavern.usdz','Models/Buildings/valdren_stylized_tavern_lod1.usdz','Models/Environment/valdren_ground.usdz'])
# Gera LOD com os modelos existentes preservando dimensões, pivô e colisões.
palette={
 'stone':[(.52,.43,.33),(.65,.55,.41),(.58,.51,.41)],
 'plaster':[(.84,.72,.52),(.77,.65,.46),(.91,.80,.60)],
 'wood':[(.30,.13,.057),(.40,.20,.085),(.35,.16,.07)],
 'roof':[(.032,.17,.24),(.055,.24,.33),(.10,.30,.35)],
 'leaf':[(.12,.29,.09),(.20,.41,.12),(.32,.49,.13)],
 'grass':[(.18,.35,.09),(.30,.45,.11),(.39,.48,.13)],
 'earth':[(.30,.28,.15),(.39,.33,.19),(.40,.39,.22)],
 'iron':[(.10,.13,.14),(.17,.22,.24)],
 'gold':[(.55,.33,.075),(.67,.41,.11)],
 'cloth':[(.07,.28,.32),(.13,.34,.38),(.63,.22,.13)],
 'glass':[(.73,.38,.10),(.95,.58,.17)],
 'crystal':[(.035,.66,.67),(.09,.75,.69)],
 'water':[(.028,.27,.31),(.05,.38,.38)],
 'flower':[(.65,.27,.32),(.74,.54,.13),(.43,.28,.59)],
}
def classify(desc,asset):
    d=desc.lower();a=asset.lower()
    for key,words in [
      ('glass',('window','glass','amber','emissivewarm')),('crystal',('crystal','etherglow','etherlight')),
      ('gold',('gold','brass','bronze','copper','compass')),('roof',('slate','roof','shingle','tile')),
      ('leaf',('leaf','leaves','foliage','needle','canopy','shrub','fern')),('grass',('grass',)),
      ('flower',('flower','petal','blossom')),('water',('water','river','foam')),
      ('cloth',('awning','banner','cloth','fabric','wool','enamel','teal')),
      ('iron',('metal','iron','steel','hinge')),('wood',('wood','oak','bark','timber','plank','door')),
      ('plaster',('plaster','limewash','stucco')),('earth',('soil','dirt','ground','moss','earth','mud')),
      ('stone',('stone','rock','brick','mortar','quoin','limestone','cobble','masonry'))]:
        if any(w in d for w in words):return key
    if 'tree' in a or 'pine' in a: return 'leaf'
    if any(w in a for w in ('shrub','fern','grass','ivy','flower')): return 'leaf'
    if any(w in a for w in ('barrel','bench','cart','crate','bucket','stall')):return 'wood'
    if 'banner' in a:return 'cloth'
    if 'crystal' in a:return 'crystal'
    return 'stone'
def mat_style(ma, asset):
    if not ma.use_nodes:ma.use_nodes=True
    nt=ma.node_tree
    p=next((n for n in nt.nodes if n.type=='BSDF_PRINCIPLED'),None)
    if p is None:
        nt.nodes.clear();p=nt.nodes.new('ShaderNodeBsdfPrincipled');o=nt.nodes.new('ShaderNodeOutputMaterial');nt.links.new(p.outputs['BSDF'],o.inputs['Surface'])
    # A classificação também usa nome da imagem, sem nomes genéricos do objeto.
    d=ma.name+' '+ ' '.join(n.image.name for n in nt.nodes if n.type=='TEX_IMAGE' and n.image)
    k=classify(d,asset);options=palette[k];c=options[sum(map(ord,ma.name))%len(options)]
    # Preserva alfa recortado de folhagem e mapas de relevo de baixa frequência.
    # Tinta unificada substitui base color fotográfica; mantêm-se malhas e recortes.
    for field in ('Base Color','Roughness','Metallic','Emission Color','Emission Strength'):
        for link in list(p.inputs[field].links): nt.links.remove(link)
    p.inputs['Base Color'].default_value=(*c,1);ma.diffuse_color=(*c,1)
    p.inputs['Roughness'].default_value=.40 if k in ('water','glass','crystal') else .48 if k in ('iron','gold') else .74
    p.inputs['Metallic'].default_value=.57 if k in ('iron','gold') else .03
    p.inputs['Emission Color'].default_value=(*c,1)
    p.inputs['Emission Strength'].default_value=.65 if k in ('glass','crystal') else 0
    # Mantém ligação de alfa existente quando necessária; demais materiais não ficam translúcidos.
    if k not in ('leaf','grass','flower') and not any(w in asset.lower() for w in ('tree','pine','shrub','fern','ivy','grass','flower')):
        for link in list(p.inputs['Alpha'].links):nt.links.remove(link)
        p.inputs['Alpha'].default_value=1
    # Evita o aspecto fotográfico incompatível, mas preserva relevo de materiais.
    if k in ('leaf','grass','cloth'):
        for link in list(p.inputs['Normal'].links):nt.links.remove(link)
    return k
def export(target):
    target.parent.mkdir(parents=True,exist_ok=True)
    result=bpy.ops.wm.usd_export(filepath=str(target),selected_objects_only=False,export_materials=True,
     generate_preview_surface=True,export_textures=True,export_normals=True,export_uvmaps=True,
     triangulate_meshes=True,convert_orientation=True,export_global_forward_selection='NEGATIVE_Z',export_global_up_selection='Y')
    if 'FINISHED' not in result:raise RuntimeError(str(target))
    with zipfile.ZipFile(target) as z:
        if z.testzip() or not any(n.endswith(('.usd','.usdc','.usda')) for n in z.namelist()):raise RuntimeError(str(target))
entries=[]
for rel in sorted(paths):
    p=pathlib.Path(rel); name=p.stem; source=root/'Assets'/p
    glb=root/'Assets/Models/WebGLB'/(name+'.glb')
    bpy.ops.wm.read_factory_settings(use_empty=True)
    # USDZ é fonte preferida para conservar o LOD original, escala e geometria já usados pelo jogo.
    if source.is_file():
        bpy.ops.wm.usd_import(filepath=str(source), import_materials=True)
    elif glb.is_file():
        bpy.ops.import_scene.gltf(filepath=str(glb))
    elif name.endswith('_lod1'):
        # Sem LOD original: usar o modelo principal, não criar entidade faltante.
        primary=source.with_name(name.removesuffix('_lod1')+'.usdz')
        if not primary.exists(): raise FileNotFoundError(source)
        bpy.ops.wm.usd_import(filepath=str(primary),import_materials=True)
    else:raise FileNotFoundError(source)
    objs=[o for o in bpy.context.scene.objects if o.type=='MESH']
    if not objs: raise RuntimeError('Sem malha: '+rel)
    cats={}
    for ma in bpy.data.materials: cats[ma.name]=mat_style(ma,name)
    if not bpy.data.materials: raise RuntimeError('Sem materiais importados: '+rel)
    # Mantém o mesh original, topologia, recortes, pivô e proporções; a mudança é na direção de materiais.
    target=out/'Assets/Models/Stylized025'/pathlib.Path(*p.parts[1:])
    export(target)
    entries.append({'source':rel,'target':str(target.relative_to(out/'Assets')),'mesh_count':len(objs),'palette':cats})
    print('AETH_STYLE_OK:',rel,flush=True)
# A nova variante é sempre separada dos modelos originais.
manifest=out/'Documentation';manifest.mkdir(exist_ok=True)
(manifest/'STYLIZED025_MANIFEST.json').write_text(json.dumps(entries,indent=2,ensure_ascii=False))
print('AETH_STYLE_TOTAL:',len(entries),flush=True)
# Novo relevo externo: substitui o vazio azul ao redor da área transitável, sem mudar colisões.
bpy.ops.wm.read_factory_settings(use_empty=True)
def plain(n,c):
    m=bpy.data.materials.new(n);m.use_nodes=True;m.diffuse_color=(*c,1)
    p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*c,1);p.inputs['Roughness'].default_value=.85
    return m
gr=[plain('Meadow %s'%i,c) for i,c in enumerate(((.16,.30,.10),(.21,.36,.13),(.26,.40,.16),(.30,.42,.18),(.38,.42,.23)))]
cliff=plain('Weathered cliff',(.37,.31,.24))
def hills(x,y):
    # Potencial suave: a borda do pátio permanece no nível do muro existente.
    edge=max(0, -15-x, x-20.5, abs(y)-13)
    f=min(edge/11,1)
    return -.30+f*(.65+2.1*(.5+.5*math.sin(x*.13+y*.17))+1.4*(.5+.5*math.cos(y*.20-x*.08)))
def patch(x0,x1,y0,y1):
    nx=max(2,int((x1-x0)/1.6));ny=max(2,int((y1-y0)/1.6))
    vs=[(x0+(x1-x0)*i/nx,y0+(y1-y0)*j/ny,hills(x0+(x1-x0)*i/nx,y0+(y1-y0)*j/ny)) for j in range(ny+1) for i in range(nx+1)]
    fs=[(j*(nx+1)+i,j*(nx+1)+i+1,(j+1)*(nx+1)+i+1,(j+1)*(nx+1)+i) for j in range(ny) for i in range(nx)]
    m=bpy.data.meshes.new('Rolling meadow');m.from_pydata(vs,[],fs);m.update()
    o=bpy.data.objects.new('Rolling meadow',m);bpy.context.collection.objects.link(o)
    for mat in gr:m.materials.append(mat)
    for f in m.polygons:
        f.material_index=int((.5+.5*math.sin(f.center.x*.21+f.center.y*.15))*4);f.use_smooth=True
    return o
# Não atravessa o canal central; rio prolongado pelo renderizador.
patch(-65,-15.3,-65,65);patch(-15.3,9.7,14,65);patch(-15.3,9.7,-65,-14);patch(21.5,68,-65,65)
# Árvores decorativas distantes, 3D com troncos e copas escalonadas, não colidíveis.
rng=random.Random(250)
bark=plain('Meadow bark',(.23,.12,.052));pine=[plain('Pine %s'%i,c) for i,c in enumerate(((.08,.22,.13),(.12,.30,.15),(.19,.36,.17)))]
for k in range(62):
    x=rng.uniform(-52,54); y=rng.uniform(-47,47)
    if (-18<x<23 and -17<y<17) or (9.7<x<21.5):continue
    z=hills(x,y); h=rng.uniform(2.5,5.8)
    bpy.ops.mesh.primitive_cone_add(vertices=8,radius1=.14,radius2=.07,depth=h*.72,location=(x,y,z+h*.36))
    bpy.context.object.data.materials.append(bark)
    for i in range(3):
        r=h*(.27-.06*i)
        bpy.ops.mesh.primitive_cone_add(vertices=10,radius1=r,radius2=.05,depth=h*.48,location=(x,y,z+h*(.46+.19*i)))
        bpy.context.object.data.materials.append(pine[i])
bpy.ops.object.select_all(action='SELECT')
bpy.context.view_layer.objects.active=next(o for o in bpy.context.selected_objects if o.type=='MESH')
bpy.ops.object.join()
export(out/'Assets/Models/Stylized025/Environment/valdren_surround_025.usdz')
print('AETH_STYLE_SURROUND_OK',flush=True)
