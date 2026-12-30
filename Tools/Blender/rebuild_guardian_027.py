"""Atualização original de acabamento e clipes: parte do personagem 025 já existente no Mac."""
import bpy, math, pathlib, sys, zipfile
from mathutils import Vector, Matrix
root, out = map(pathlib.Path, sys.argv[sys.argv.index('--')+1:])
chars=out/'Assets/Models/Characters'; blends=out/'Assets/Models/Blend'
chars.mkdir(parents=True,exist_ok=True); blends.mkdir(parents=True,exist_ok=True)
src=root/'Assets/Models/Blend/guardian_025.blend'
if not src.is_file(): raise FileNotFoundError(src)
bpy.ops.wm.open_mainfile(filepath=str(src))
if bpy.context.object and bpy.context.object.mode != 'OBJECT': bpy.ops.object.mode_set(mode='OBJECT')
rig=next((o for o in bpy.context.scene.objects if o.type=='ARMATURE' and 'hand_l' in o.data.bones),None)
if rig is None: raise RuntimeError('Esqueleto MPFB2 não encontrado')
rig.animation_data_clear()
for pb in rig.pose.bones: pb.matrix_basis = Matrix.Identity(4)
bpy.context.scene.frame_set(1)
bpy.context.view_layer.update()
def material(n,c,r=.52,m=0):
    ma=bpy.data.materials.new(n);ma.use_nodes=True;ma.diffuse_color=(*c,1)
    p=ma.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*c,1);p.inputs['Roughness'].default_value=r;p.inputs['Metallic'].default_value=m
    return ma
fabric=material('027 woven midnight teal',(.028,.13,.17),.85)
trim=material('027 ochre woven edging',(.46,.27,.065),.88)
back=material('027 dark oak shield back',(.16,.075,.035),.76)
for obj in bpy.context.scene.objects:
    if obj.type!='MESH': continue
    if obj.name == 'GuardianCloak':
        # A capa existente tem malha de tecido; preserva os pesos e encurta a barra.
        zs=[v.co.z for v in obj.data.vertices];lo,hi=min(zs),max(zs); span=max(hi-lo,.001)
        for v in obj.data.vertices:
            t=(hi-v.co.z)/span
            v.co.z += .15*span*t*t
        obj.data.materials.append(fabric); body=len(obj.data.materials)-1
        obj.data.materials.append(trim); edge=len(obj.data.materials)-1
        for f in obj.data.polygons:
            t=(hi-f.center.z)/span
            f.material_index=edge if t>.79 else body
        obj.data.update()
    if obj.name.startswith('Shield025BronzeRim') and obj.data.polygons:
        obj.data.materials.append(back)
        obj.data.polygons[0].material_index=len(obj.data.materials)-1
for ma in bpy.data.materials:
    if not ma.use_nodes or not ma.name.startswith('GuardianForgedSteel'): continue
    bs=next((n for n in ma.node_tree.nodes if n.type=='BSDF_PRINCIPLED'),None)
    if bs:
        for name,value in [('Roughness',.56),('Metallic',.40)]:
            inp=bs.inputs[name]
            for link in list(inp.links): ma.node_tree.links.remove(link)
            inp.default_value=value
import os
variant = os.getenv('AETH_032B') == '1'
if variant:
    exec((root/'Tools/Blender/guardian032b.py').read_text())
bpy.ops.file.pack_all()

def pose_bone_world_delta(rig, bone_name, euler_xyz):
    pb = rig.pose.bones.get(bone_name)
    if not pb:
        return
    pb.rotation_mode = "XYZ"
    pb.rotation_euler = euler_xyz


def clear_pose(rig):
    if rig.animation_data:
        rig.animation_data_clear()
    bpy.context.view_layer.objects.active = rig
    if rig.mode != "POSE": bpy.ops.object.mode_set(mode="POSE")
    for pb in rig.pose.bones:
        pb.rotation_mode = "XYZ"
        pb.location = (0, 0, 0)
        pb.rotation_euler = (0, 0, 0)
        pb.scale = (1, 1, 1)


def apply_hero_base_stance(rig, overrides=None, pelvis_dz=0.0):
    """Aplica postura heroica natural (braços baixos saindo da T-pose, dedos fechados na espada,
    postura firme de guarda medieval)."""
    # O rig game_engine do MPFB2 já inicia em A-pose (~48° abaixado): ajustes suaves colocam
    # braços firmes ao lado do corpo, escudo à esquerda e espada pronta à direita!
    base = {
        "upperarm_l": (0.04, 0.0, -0.26),
        "lowerarm_l": (-0.12, 0.0, 0.0),
        "upperarm_r": (0.04, 0.0, 0.28),
        "lowerarm_r": (-0.08, 0.0, 0.0),
        "hand_r": (0.0, 0.0, 0.0),
        "thigh_l": (-0.04, 0.0, -0.05),
        "thigh_r": (0.04, 0.0, 0.05),
        "calf_l": (0.06, 0.0, 0.0),
        "calf_r": (0.05, 0.0, 0.0),
        "spine_01": (0.02, 0.0, 0.0),
        "spine_02": (0.02, 0.0, 0.0),
        "head": (-0.03, 0.0, 0.0),
    }
    # Dedos da mão direita naturalmente fechados em torno do punho da espada
    for finger in ("index", "middle", "ring", "pinky"):
        base[f"{finger}_01_r"] = (0.75, 0.0, 0.0)
        base[f"{finger}_02_r"] = (0.85, 0.0, 0.0)
        base[f"{finger}_03_r"] = (0.55, 0.0, 0.0)
        base[f"{finger}_01_l"] = (0.65, 0.0, 0.0)
        base[f"{finger}_02_l"] = (0.75, 0.0, 0.0)
    base["thumb_01_r"] = (0.35, 0.0, 0.35)
    base["thumb_02_r"] = (0.45, 0.0, 0.0)

    if overrides:
        for k, v in overrides.items():
            if k in base:
                base[k] = (base[k][0] + v[0], base[k][1] + v[1], base[k][2] + v[2])
            else:
                base[k] = v

    for bname, rot in base.items():
        pose_bone_world_delta(rig, bname, rot)

    pel = rig.pose.bones.get("pelvis")
    if pel:
        pel.location = (0.0, pelvis_dz, 0.0)


def key_pose(rig, frame, overrides=None, pelvis_dz=0.0):
    bpy.context.scene.frame_set(frame)
    for pb in rig.pose.bones:
        pb.rotation_euler = (0, 0, 0)
        pb.location = (0, 0, 0)
    overrides = dict(overrides or {})
    for side in ('l','r'):
        thigh=overrides.get('thigh_'+side,(0,0,0))[0]
        calf=overrides.get('calf_'+side,(0,0,0))[0]
        if abs(thigh)+abs(calf) > .05:
            overrides.setdefault('foot_'+side,(-thigh*.32-calf*.24,0,0))
    apply_hero_base_stance(rig, overrides=overrides, pelvis_dz=pelvis_dz)
    for pb in rig.pose.bones:
        pb.keyframe_insert(data_path="rotation_euler", frame=frame)
    if "pelvis" in rig.pose.bones:
        rig.pose.bones["pelvis"].keyframe_insert(data_path="location", frame=frame)



def export_usdz_clip(name, end_frame):
    if rig.mode != 'OBJECT': bpy.ops.object.mode_set(mode='OBJECT')
    scene=bpy.context.scene; scene.frame_start=1;scene.frame_end=end_frame;scene.frame_set(1)
    if not rig.animation_data or not rig.animation_data.action: raise RuntimeError('Clipe sem Action: '+name)
    # Exercita dois frames para impedir exportação acidental de pose estática.
    def signature(frame):
        scene.frame_set(frame);bpy.context.view_layer.update()
        return [tuple(pb.rotation_euler) for pb in rig.pose.bones]
    if signature(1)==signature(max(2,end_frame//3)) and signature(1)==signature(max(2,end_frame//2)):
        raise RuntimeError('Clipe sem mudança de pose: '+name)
    scene.frame_set(1)
    if variant: name=name.replace('guardian_027','buckler_032b' if os.getenv('AETH_BUCKLER') == '1' else 'guardian_032b')
    target=chars/(name+'.usdz')
    result=bpy.ops.wm.usd_export(filepath=str(target),selected_objects_only=False,export_animation=True,
        export_materials=True,generate_preview_surface=True,export_textures=True,export_armatures=True,
        export_normals=True,export_uvmaps=True,triangulate_meshes=True,convert_orientation=True,
        export_global_forward_selection='NEGATIVE_Z',export_global_up_selection='Y')
    if 'FINISHED' not in result: raise RuntimeError(name)
    with zipfile.ZipFile(target) as z:
        if z.testzip(): raise RuntimeError('USDZ corrompido: '+name)
    print('AETH_EXPORT_ANIM:',name,flush=True)
bpy.context.scene.render.fps=30
# --- Animação 1: REPOUSO (frames 1..60) ---
clear_pose(rig)
key_pose(rig, 1,  {"spine_02": (0.00, 0, 0), "head": (0.0, 0, 0.04)}, pelvis_dz=0.0)
key_pose(rig, 30, {"spine_02": (0.03, 0, 0), "upperarm_l": (0.02, 0, 0.03), "upperarm_r": (0.02, 0, -0.03), "head": (0.01, 0, -0.04)}, pelvis_dz=0.008)
key_pose(rig, 60, {"spine_02": (0.00, 0, 0), "head": (0.0, 0, 0.04)}, pelvis_dz=0.0)

if rig.mode != "OBJECT": bpy.ops.object.mode_set(mode="OBJECT")
bpy.context.scene.frame_set(1)
if not variant: bpy.ops.wm.save_as_mainfile(filepath=str(blends/'guardian_027.blend'))
export_usdz_clip("guardian_027_idle", 60)

# --- Animação 2: CAMINHADA NATURAL (frames 1..30) ---
clear_pose(rig)
key_pose(rig, 1,  {"thigh_l": (0.38, 0, 0), "calf_l": (-0.12, 0, 0), "thigh_r": (-0.34, 0, 0), "calf_r": (0.28, 0, 0), "upperarm_l": (-0.18, 0, 0), "upperarm_r": (0.22, 0, 0), "spine_02": (0.05, 0.07, 0)}, pelvis_dz=-0.015)
key_pose(rig, 8,  {"thigh_l": (0.05, 0, 0), "calf_l": (0.08, 0, 0), "thigh_r": (0.02, 0, 0), "calf_r": (0.38, 0, 0), "spine_02": (0.04, 0.0, 0)}, pelvis_dz=0.022)
key_pose(rig, 15, {"thigh_l": (-0.34, 0, 0), "calf_l": (0.28, 0, 0), "thigh_r": (0.38, 0, 0), "calf_r": (-0.12, 0, 0), "upperarm_l": (0.20, 0, 0), "upperarm_r": (-0.22, 0, 0), "spine_02": (0.05, -0.07, 0)}, pelvis_dz=-0.015)
key_pose(rig, 23, {"thigh_l": (0.02, 0, 0), "calf_l": (0.38, 0, 0), "thigh_r": (0.05, 0, 0), "calf_r": (0.08, 0, 0), "spine_02": (0.04, 0.0, 0)}, pelvis_dz=0.022)
key_pose(rig, 30, {"thigh_l": (0.38, 0, 0), "calf_l": (-0.12, 0, 0), "thigh_r": (-0.34, 0, 0), "calf_r": (0.28, 0, 0), "upperarm_l": (-0.18, 0, 0), "upperarm_r": (0.22, 0, 0), "spine_02": (0.05, 0.07, 0)}, pelvis_dz=-0.015)
export_usdz_clip("guardian_027_walk", 30)

# --- Animação 3: CORRIDA (frames 1..20) ---
clear_pose(rig)
key_pose(rig, 1,  {"thigh_l": (0.64, 0, 0), "calf_l": (0.18, 0, 0), "thigh_r": (-0.54, 0, 0), "calf_r": (0.68, 0, 0), "upperarm_l": (-0.34, 0, 0), "upperarm_r": (0.40, 0, 0), "spine_01": (0.12, 0, 0), "spine_02": (0.10, 0.12, 0)}, pelvis_dz=-0.03)
key_pose(rig, 6,  {"thigh_l": (0.08, 0, 0), "calf_l": (0.25, 0, 0), "thigh_r": (0.10, 0, 0), "calf_r": (0.72, 0, 0), "spine_01": (0.12, 0, 0)}, pelvis_dz=0.045)
key_pose(rig, 11, {"thigh_l": (-0.54, 0, 0), "calf_l": (0.68, 0, 0), "thigh_r": (0.64, 0, 0), "calf_r": (0.18, 0, 0), "upperarm_l": (0.34, 0, 0), "upperarm_r": (-0.38, 0, 0), "spine_01": (0.12, 0, 0), "spine_02": (0.10, -0.12, 0)}, pelvis_dz=-0.03)
key_pose(rig, 16, {"thigh_l": (0.10, 0, 0), "calf_l": (0.72, 0, 0), "thigh_r": (0.08, 0, 0), "calf_r": (0.25, 0, 0), "spine_01": (0.12, 0, 0)}, pelvis_dz=0.045)
key_pose(rig, 20, {"thigh_l": (0.64, 0, 0), "calf_l": (0.18, 0, 0), "thigh_r": (-0.54, 0, 0), "calf_r": (0.68, 0, 0), "upperarm_l": (-0.34, 0, 0), "upperarm_r": (0.40, 0, 0), "spine_01": (0.12, 0, 0), "spine_02": (0.10, 0.12, 0)}, pelvis_dz=-0.03)
export_usdz_clip("guardian_027_run", 20)

# --- Animação 4: ATAQUE (frames 1..20) ---
clear_pose(rig)
key_pose(rig, 1)
key_pose(rig, 6,  {"spine_02": (-0.06, -0.35, 0), "upperarm_r": (-0.85, 0.35, -0.45), "lowerarm_r": (0.45, 0, 0.25), "upperarm_l": (0.25, 0, 0.20)})
key_pose(rig, 12, {"spine_02": (0.14, 0.42, 0), "upperarm_r": (0.95, -0.35, -0.25), "lowerarm_r": (-0.15, 0, -0.10), "upperarm_l": (-0.10, 0, 0.10)})
key_pose(rig, 20)
export_usdz_clip("guardian_027_attack", 20)

# --- Animação 5: DEFESA COM ESCUDO (frames 1..22) ---
clear_pose(rig)
key_pose(rig, 1)
key_pose(rig, 7,  {"spine_02": (0.08, 0.28, 0), "upperarm_l": (0.55, 0.25, 0.45), "lowerarm_l": (0.55, 0, 0.35), "upperarm_r": (-0.25, 0, 0.10)}, pelvis_dz=-0.03)
key_pose(rig, 15, {"spine_02": (0.08, 0.28, 0), "upperarm_l": (0.55, 0.25, 0.45), "lowerarm_l": (0.55, 0, 0.35), "upperarm_r": (-0.25, 0, 0.10)}, pelvis_dz=-0.03)
key_pose(rig, 22)
export_usdz_clip("guardian_027_block", 22)


for name, frames, pose in [
    ('dodge',16,{'thigh_l':(.55,0,.16),'thigh_r':(-.42,0,-.12),'calf_l':(.66,0,0),'calf_r':(.35,0,0),'spine_01':(.34,0,.15)}),
    ('hit',13,{'spine_01':(-.32,0,.12),'head':(-.25,0,0),'upperarm_r':(-.38,0,.25),'upperarm_l':(.22,0,-.2)}),
    ('interact',20,{'spine_01':(.14,0,0),'upperarm_r':(.65,0,-.35),'lowerarm_r':(.55,0,0)})
]:
    clear_pose(rig);key_pose(rig,1);key_pose(rig,frames//2,pose,pelvis_dz=-.035);key_pose(rig,frames)
    export_usdz_clip('guardian_027_'+name,frames)

# Salto in-place: deslocamento vertical calculado no motor, não no clipe.
clear_pose(rig)
key_pose(rig,1)
key_pose(rig,4,{'thigh_l':(.26,0,0),'thigh_r':(.26,0,0),'calf_l':(.40,0,0),'calf_r':(.40,0,0),'spine_01':(.16,0,0)},pelvis_dz=-.035)
key_pose(rig,10,{'thigh_l':(.48,0,0),'thigh_r':(.30,0,0),'calf_l':(.65,0,0),'calf_r':(.55,0,0),'upperarm_l':(.18,0,.10),'upperarm_r':(-.18,0,-.10),'spine_01':(.10,0,0)})
key_pose(rig,17,{'thigh_l':(.18,0,0),'thigh_r':(.14,0,0),'calf_l':(.18,0,0),'calf_r':(.20,0,0)})
key_pose(rig,21,{'thigh_l':(.25,0,0),'thigh_r':(.25,0,0),'calf_l':(.35,0,0),'calf_r':(.35,0,0),'spine_01':(.14,0,0)},pelvis_dz=-.05)
key_pose(rig,25)
export_usdz_clip('guardian_027_jump',25)
