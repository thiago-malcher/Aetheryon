"""Verificação visual dos USDZ reais no Cycles, em metros."""
from pathlib import Path
import bpy
from mathutils import Vector
root=Path.cwd()
for model,views in [
    ('Characters/guardian_032b_idle',[('guardiao',(.96,-3.05,1.46),(0,-.1,.97)),('face',(.17,-.72,1.84),(0,-.12,1.79))]),
    ('Characters/buckler_032b_idle',[('broquel',(.96,-3.05,1.46),(0,-.1,.97))]),
    ('Buildings/tavern032b',[('taverna',(8,-16,8),(0,0,3.6))])]:
    import sys
    if '--buckler-only' in sys.argv and 'buckler' not in model:
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.wm.usd_import(filepath=str(root/f'Assets/Models/{model}.usdz'))
    scene=bpy.context.scene
    scene.frame_set(1)
    scene.world=bpy.data.worlds.new('Sky')
    scene.world.color=(.31,.39,.51)
    bpy.ops.object.light_add(type='SUN',location=(-3,-4,6))
    light=bpy.context.object
    light.rotation_euler=(-light.location).to_track_quat('-Z','Y').to_euler()
    light.data.energy=3
    light.data.angle=.16
    bpy.ops.object.camera_add()
    scene.camera=bpy.context.object
    scene.camera.data.lens=31
    scene.render.engine='CYCLES'
    scene.cycles.samples=5
    for name,location,target in views:
        scene.camera.location=location
        scene.camera.rotation_euler=(Vector(target)-Vector(location)).to_track_quat('-Z','Y').to_euler()
        scene.render.filepath=str(root/f'Documentation/Captures/F032B/revisao/{name}-blender.png')
        bpy.ops.render.render(write_still=True)
