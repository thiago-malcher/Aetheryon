"""Separação de peças na pose de ligação. Mantém cada grupo de pesos em A.usdz."""
from pathlib import Path
LIBRARY_ONLY=True
exec(Path(__file__).with_name('cast.py').read_text())
rig=create('A')
equip('A',rig)
rig.data.pose_position='REST'
bpy.context.view_layer.update()
for name,suffix in [('peitoral','Male_Ranger_Body'),('ombreira','Male_Ranger_Acc_Pauldron'),('luvas','SuperHero_Male'),('calcas','Male_Ranger_Legs'),('botas','Male_Ranger_Feet_Boots'),('cinto','Male_Ranger_Body_Belts'),('capa','Capa'),('bracadeiras','Male_Ranger_Arms_Bracer')]:
    src=bpy.data.objects[suffix]
    obj=bpy.data.objects.new(name,src.data.copy())
    bpy.context.collection.objects.link(obj)
    obj.data.transform(src.matrix_world)
    if name in ['luvas','bracadeiras']:
        bm=bmesh.new()
        bm.from_mesh(obj.data)
        bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.x<.45],context='VERTS')
        bm.to_mesh(obj.data)
        bm.free()
        obj.data.transform(Matrix.Rotation(-pi/2,4,'Y'))
    if name=='luvas':
        obj.data.materials.clear()
        obj.data.materials.append(material('Pelica',(.085,.035,.014),0,.6))
        for f in obj.data.polygons:f.material_index=0
    if name=='capa':
        obj.modifiers.new('Forro','SOLIDIFY').thickness=.005
    v=[v.co for v in obj.data.vertices]
    low=Vector(tuple(min(p[i] for p in v) for i in range(3)))
    high=Vector(tuple(max(p[i] for p in v) for i in range(3)))
    obj.data.transform(Matrix.Translation(-(low+high)/2))
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    print('MODULE',name,high-low,flush=True)
    bpy.ops.wm.usd_export(filepath=str(dest/(name+'.usdz')),selected_objects_only=True,export_armatures=False,export_materials=True,generate_preview_surface=True,export_textures=True,triangulate_meshes=True,convert_orientation=True,export_global_forward_selection='NEGATIVE_Z',export_global_up_selection='Y')
    bpy.data.objects.remove(obj,do_unlink=True)
