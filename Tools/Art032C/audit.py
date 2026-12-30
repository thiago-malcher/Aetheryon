"""Reimportação sem retocar os USDZ. UV, materiais, normais, texturas e ossos."""
from pathlib import Path
exec(Path(__file__).with_name('studio.py').read_text())
import zipfile,hashlib
result={}
for path in sorted(dest.glob('*.usdz')):
    reset()
    with zipfile.ZipFile(path) as z:
        assert z.testzip() is None
        textures=[n for n in z.namelist() if n.startswith('textures/')]
    assert 'FINISHED' in bpy.ops.wm.usd_import(filepath=str(path))
    meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
    bones=[len(o.data.bones) for o in bpy.context.scene.objects if o.type=='ARMATURE']
    materials=set(m for o in meshes for m in o.data.materials if m)
    def maps(kind):
        return sum(any(n.type==kind for n in m.node_tree.nodes) for m in materials if m.use_nodes)
    result[path.stem]=dict(sha256=hashlib.sha256(path.read_bytes()).hexdigest(),meshes=len(meshes),triangles=sum(len(p.vertices)-2 for o in meshes for p in o.data.polygons),uv=sum(bool(o.data.uv_layers) for o in meshes),normals=sum(o.data.has_custom_normals for o in meshes),materials=len(materials),normalMaps=maps('NORMAL_MAP'),textures=textures,bones=bones,actions=[list(a.frame_range) for a in bpy.data.actions])
    print('REIMPORT',path.name,len(meshes),len(textures),bones,flush=True)
(shots.parent/'usdz.json').write_text(json.dumps(result,indent=2))
