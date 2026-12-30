"""Ensaio de marcha apenas no candidato A. Mantém a guarda acima da cintura."""
from pathlib import Path
LIBRARY_ONLY=True
exec(Path(__file__).with_name('cast.py').read_text())
rig=create('A')
equip('A',rig)
source=read('UAL2_Standard')
driver=next(o for o in source if o.type=='ARMATURE')
clip=next(a for a in bpy.data.actions if a.name.startswith('Walk_Carry_Loop'))
driver.animation_data_create()
driver.animation_data.action=clip
for t in driver.animation_data.nla_tracks:t.mute=True
scene=bpy.context.scene
for f in range(1,32,3):
    scene.frame_set(round(clip.frame_range[0]+(f-1)/30*(clip.frame_range[1]-clip.frame_range[0])))
    for b in rig.pose.bones:
        if not b.name.startswith(('thigh','calf','foot','ball','toe')):continue
        src=driver.pose.bones[b.name]
        a=(rig.matrix_world@b.bone.matrix_local).to_quaternion()
        c=a.inverted()@(driver.matrix_world@src.bone.matrix_local).to_quaternion()
        b.rotation_quaternion=c@src.matrix_basis.to_quaternion()@c.inverted()
        b.keyframe_insert('rotation_quaternion',frame=f)
for o in source:bpy.data.objects.remove(o,do_unlink=True)
shoe=bpy.data.objects['Male_Ranger_Feet_Boots']
for f in range(1,32):
    scene.frame_set(f)
    obj=shoe.evaluated_get(bpy.context.evaluated_depsgraph_get())
    floor=min((obj.matrix_world@v.co).z for v in obj.data.vertices)
    pelvis=rig.pose.bones['pelvis']
    shift=(rig.matrix_world@pelvis.bone.matrix_local).to_3x3().inverted()@Vector((0,0,-floor))
    pelvis.location+=shift
    pelvis.keyframe_insert('location',frame=f)
check('marcha')
scene.frame_set(8)
render('marcha',(0,0,.95),3.85,-55,5)
scene.frame_set(1)
export('marcha',True)
