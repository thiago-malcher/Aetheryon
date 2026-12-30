"""Derivados provisórios da praça. Executar no diretório raiz com Blender 4.5."""
from pathlib import Path
import bpy
from mathutils import Vector

out = Path.cwd() / 'Assets/Models/Art032'
out.mkdir(exist_ok=True)
for name, height in [('oak', 5.8), ('q_Dummy', 1.85), ('q_Bush_Common_Flowers', .75), ('q_Flower_4_Group', .4)]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    source = 'Fase030' if name == 'oak' else 'Fase031'
    bpy.ops.import_scene.gltf(filepath=str(Path.cwd()/source/'game/art'/f'{name}.glb'))
    objects = list(bpy.context.scene.objects)
    bounds = [obj.matrix_world @ Vector(v) for obj in objects if obj.type == 'MESH' for v in obj.bound_box]
    low, high = min(p.z for p in bounds), max(p.z for p in bounds)
    factor = height / (high - low)
    for obj in objects:
        if not obj.parent:
            obj.location = (obj.location - Vector((0,0,low))) * factor
            obj.scale *= factor
    bpy.ops.wm.usd_export(filepath=str(out/f'{name}.usdz'), export_materials=True,
        generate_preview_surface=True, export_textures=True, triangulate_meshes=True,
        convert_orientation=True, export_global_forward_selection='NEGATIVE_Z',
        export_global_up_selection='Y')
