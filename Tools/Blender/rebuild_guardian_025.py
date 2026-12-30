"""Reconstrói escudo original e clipes completos a partir do .blend local existente."""
import bpy, math, pathlib, sys, zipfile
from mathutils import Vector, Matrix
root, out = map(pathlib.Path, sys.argv[sys.argv.index('--')+1:])
chars=out/'Assets/Models/Characters'; blends=out/'Assets/Models/Blend'
chars.mkdir(parents=True,exist_ok=True); blends.mkdir(parents=True,exist_ok=True)
src=root/'Assets/Models/Blend/guardian_mpfb2.blend'
if not src.is_file(): raise FileNotFoundError(src)
bpy.ops.wm.open_mainfile(filepath=str(src))
if bpy.context.object and bpy.context.object.mode != 'OBJECT': bpy.ops.object.mode_set(mode='OBJECT')
rig=next((o for o in bpy.context.scene.objects if o.type=='ARMATURE' and 'hand_l' in o.data.bones),None)
if rig is None: raise RuntimeError('Esqueleto MPFB2 não encontrado')
rig.animation_data_clear()
for pb in rig.pose.bones: pb.matrix_basis = Matrix.Identity(4)
bpy.context.view_layer.update()
old=[o for o in bpy.context.scene.objects if o.type=='MESH' and o.name.startswith('GuardianValdrenShield')]
if not old: raise RuntimeError('Escudo anterior não encontrado: não criar duplicata')
for o in old: bpy.data.objects.remove(o,do_unlink=True)
def material(n,c,r=.52,m=0):
    ma=bpy.data.materials.new(n);ma.use_nodes=True;ma.diffuse_color=(*c,1)
    p=ma.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*c,1);p.inputs['Roughness'].default_value=r;p.inputs['Metallic'].default_value=m
    return ma
teal=material('Valdren shield enamel',(.025,.22,.26),.47,.16)
bronze=material('Valdren shield bronze',(.49,.27,.072),.42,.62)
leather=material('Valdren grip leather',(.11,.048,.022),.8)
# Eixos mundiais de repouso; face afastada da mão e do braço, presa ao osso hand_l.
bone=rig.data.bones['hand_l']; hand=rig.matrix_world@((bone.head_local+bone.tail_local)*.48)
pelvis=rig.matrix_world@rig.data.bones['pelvis'].head_local
side=1 if hand.x>pelvis.x else -1
normal=Vector((side*.56,-.83,0)).normalized(); vertical=Vector((0,0,1)); horizontal=vertical.cross(normal).normalized()
center=hand+normal*.16+vertical*.10
outline=[(-.26,.30),(-.15,.37),(.15,.37),(.26,.30),(.29,.07),(.24,-.20),(0,-.39),(-.24,-.20),(-.29,.07)]
def skin_mesh(name, verts, faces, mat, bevel=0):
    me=bpy.data.meshes.new(name); me.from_pydata(verts,[],faces); me.update()
    obj=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(obj); obj.data.materials.append(mat)
    vg=obj.vertex_groups.new(name='hand_l'); vg.add(list(range(len(verts))),1,'REPLACE')
    obj.parent=rig;obj.matrix_parent_inverse=rig.matrix_world.inverted()
    if bevel:
        mod=obj.modifiers.new('Soft edge','BEVEL');mod.width=bevel;mod.segments=2
    mod=obj.modifiers.new('Skin to hand','ARMATURE');mod.object=rig
    return obj
def panel(name,poly,offset,thick,mat,bevel=.009):
    n=len(poly); v=[center+horizontal*x+vertical*z+normal*(offset+d) for d in (0,thick) for x,z in poly]
    f=[tuple(reversed(range(n))),tuple(range(n,n*2))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    return skin_mesh(name,v,f,mat,bevel)
panel('Shield025BronzeRim',outline,0,.038,bronze)
panel('Shield025Enamel',[(x*.89,z*.91) for x,z in outline],.038,.018,teal)
star=[((.165 if k%2==0 else .054)*math.cos(k*math.pi/6),(.165 if k%2==0 else .054)*math.sin(k*math.pi/6)) for k in range(12)]
panel('Shield025EtherStar',star,.057,.012,bronze,.003)
# Alça em U: a região da empunhadura fica na mão, não a face do escudo.
def grip_bar(name,a,b,width):
    axis=(b-a).normalized(); u=axis.cross(normal)
    if u.length<.1: u=axis.cross(vertical)
    u.normalize();v=axis.cross(u).normalized()
    pts=[p+u*x*width+v*z*width for p in (a,b) for x,z in ((-1,-1),(1,-1),(1,1),(-1,1))]
    return skin_mesh(name,pts,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],leather,.006)
a=hand-horizontal*.065; b=hand+horizontal*.065
grip_bar('Shield025Grip',a,b,.019)
for i,p in enumerate((a,b)): grip_bar('Shield025GripSupport'+str(i),p,p+normal*.16,.017)
# Ajuste de acabamento sem alterar a malha anatômica, olhos ou cabelo.
for ma in bpy.data.materials:
    if not ma.use_nodes or not any(x in ma.name.lower() for x in ('steel','armor','armour')): continue
    bs=next((n for n in ma.node_tree.nodes if n.type=='BSDF_PRINCIPLED'),None)
    if bs:
        for name,value in [('Roughness',.43),('Metallic',.62)]:
            inp=bs.inputs[name]
            for link in list(inp.links): ma.node_tree.links.remove(link)
            inp.default_value=value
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
bpy.ops.wm.save_as_mainfile(filepath=str(blends/'guardian_025.blend'))
export_usdz_clip("guardian_025_idle", 60)

# --- Animação 2: CAMINHADA NATURAL (frames 1..30) ---
clear_pose(rig)
key_pose(rig, 1,  {"thigh_l": (0.38, 0, 0), "calf_l": (-0.12, 0, 0), "thigh_r": (-0.34, 0, 0), "calf_r": (0.28, 0, 0), "upperarm_l": (-0.18, 0, 0), "upperarm_r": (0.22, 0, 0), "spine_02": (0.05, 0.07, 0)}, pelvis_dz=-0.015)
key_pose(rig, 8,  {"thigh_l": (0.05, 0, 0), "calf_l": (0.08, 0, 0), "thigh_r": (0.02, 0, 0), "calf_r": (0.38, 0, 0), "spine_02": (0.04, 0.0, 0)}, pelvis_dz=0.022)
key_pose(rig, 15, {"thigh_l": (-0.34, 0, 0), "calf_l": (0.28, 0, 0), "thigh_r": (0.38, 0, 0), "calf_r": (-0.12, 0, 0), "upperarm_l": (0.20, 0, 0), "upperarm_r": (-0.22, 0, 0), "spine_02": (0.05, -0.07, 0)}, pelvis_dz=-0.015)
key_pose(rig, 23, {"thigh_l": (0.02, 0, 0), "calf_l": (0.38, 0, 0), "thigh_r": (0.05, 0, 0), "calf_r": (0.08, 0, 0), "spine_02": (0.04, 0.0, 0)}, pelvis_dz=0.022)
key_pose(rig, 30, {"thigh_l": (0.38, 0, 0), "calf_l": (-0.12, 0, 0), "thigh_r": (-0.34, 0, 0), "calf_r": (0.28, 0, 0), "upperarm_l": (-0.18, 0, 0), "upperarm_r": (0.22, 0, 0), "spine_02": (0.05, 0.07, 0)}, pelvis_dz=-0.015)
export_usdz_clip("guardian_025_walk", 30)

# --- Animação 3: CORRIDA (frames 1..20) ---
clear_pose(rig)
key_pose(rig, 1,  {"thigh_l": (0.64, 0, 0), "calf_l": (0.18, 0, 0), "thigh_r": (-0.54, 0, 0), "calf_r": (0.68, 0, 0), "upperarm_l": (-0.34, 0, 0), "upperarm_r": (0.40, 0, 0), "spine_01": (0.12, 0, 0), "spine_02": (0.10, 0.12, 0)}, pelvis_dz=-0.03)
key_pose(rig, 6,  {"thigh_l": (0.08, 0, 0), "calf_l": (0.25, 0, 0), "thigh_r": (0.10, 0, 0), "calf_r": (0.72, 0, 0), "spine_01": (0.12, 0, 0)}, pelvis_dz=0.045)
key_pose(rig, 11, {"thigh_l": (-0.54, 0, 0), "calf_l": (0.68, 0, 0), "thigh_r": (0.64, 0, 0), "calf_r": (0.18, 0, 0), "upperarm_l": (0.34, 0, 0), "upperarm_r": (-0.38, 0, 0), "spine_01": (0.12, 0, 0), "spine_02": (0.10, -0.12, 0)}, pelvis_dz=-0.03)
key_pose(rig, 16, {"thigh_l": (0.10, 0, 0), "calf_l": (0.72, 0, 0), "thigh_r": (0.08, 0, 0), "calf_r": (0.25, 0, 0), "spine_01": (0.12, 0, 0)}, pelvis_dz=0.045)
key_pose(rig, 20, {"thigh_l": (0.64, 0, 0), "calf_l": (0.18, 0, 0), "thigh_r": (-0.54, 0, 0), "calf_r": (0.68, 0, 0), "upperarm_l": (-0.34, 0, 0), "upperarm_r": (0.40, 0, 0), "spine_01": (0.12, 0, 0), "spine_02": (0.10, 0.12, 0)}, pelvis_dz=-0.03)
export_usdz_clip("guardian_025_run", 20)

# --- Animação 4: ATAQUE (frames 1..20) ---
clear_pose(rig)
key_pose(rig, 1)
key_pose(rig, 6,  {"spine_02": (-0.06, -0.35, 0), "upperarm_r": (-0.85, 0.35, -0.45), "lowerarm_r": (0.45, 0, 0.25), "upperarm_l": (0.25, 0, 0.20)})
key_pose(rig, 12, {"spine_02": (0.14, 0.42, 0), "upperarm_r": (0.95, -0.35, -0.25), "lowerarm_r": (-0.15, 0, -0.10), "upperarm_l": (-0.10, 0, 0.10)})
key_pose(rig, 20)
export_usdz_clip("guardian_025_attack", 20)

# --- Animação 5: DEFESA COM ESCUDO (frames 1..22) ---
clear_pose(rig)
key_pose(rig, 1)
key_pose(rig, 7,  {"spine_02": (0.08, 0.28, 0), "upperarm_l": (0.55, 0.25, 0.45), "lowerarm_l": (0.55, 0, 0.35), "upperarm_r": (-0.25, 0, 0.10)}, pelvis_dz=-0.03)
key_pose(rig, 15, {"spine_02": (0.08, 0.28, 0), "upperarm_l": (0.55, 0.25, 0.45), "lowerarm_l": (0.55, 0, 0.35), "upperarm_r": (-0.25, 0, 0.10)}, pelvis_dz=-0.03)
key_pose(rig, 22)
export_usdz_clip("guardian_025_block", 22)


for name, frames, pose in [
    ('dodge',16,{'thigh_l':(.55,0,.16),'thigh_r':(-.42,0,-.12),'calf_l':(.66,0,0),'calf_r':(.35,0,0),'spine_01':(.34,0,.15)}),
    ('hit',13,{'spine_01':(-.32,0,.12),'head':(-.25,0,0),'upperarm_r':(-.38,0,.25),'upperarm_l':(.22,0,-.2)}),
    ('interact',20,{'spine_01':(.14,0,0),'upperarm_r':(.65,0,-.35),'lowerarm_r':(.55,0,0)})
]:
    clear_pose(rig);key_pose(rig,1);key_pose(rig,frames//2,pose,pelvis_dz=-.035);key_pose(rig,frames)
    export_usdz_clip('guardian_025_'+name,frames)
