"""Três estudos de elenco. Nenhuma dependência dos Guardiões 025–032B."""
from pathlib import Path
exec(Path(__file__).with_name('studio.py').read_text())

exec(Path(__file__).with_name('kit.py').read_text())

def fit(objects,rig):
    pieces=[]
    for o in objects:
        if o.type!='MESH':continue
        world=o.matrix_world.copy()
        o.parent=rig
        o.matrix_world=world
        for mod in o.modifiers:
            if mod.type=='ARMATURE':mod.object=rig
        pieces.append(o)
    for o in objects:
        if o.type!='MESH':bpy.data.objects.remove(o,do_unlink=True)
    return pieces

def animate(rig,clip):
    src=read('UAL2_Standard')
    driver=next(o for o in src if o.type=='ARMATURE')
    action=bpy.data.actions[clip]
    driver.animation_data_create()
    driver.animation_data.action=action
    for t in driver.animation_data.nla_tracks:t.mute=True
    scene=bpy.context.scene
    scene.frame_start=1
    scene.frame_end=31
    scene.render.fps=30
    # Transferir rotações relativas à pose de repouso, preservando comprimentos locais.
    for frame in range(1,32,3):
        scene.frame_set(round(action.frame_range[0]+(action.frame_range[1]-action.frame_range[0])*(frame-1)/30))
        for b in rig.pose.bones:
            original=driver.pose.bones.get(b.name)
            if not original:continue
            src_basis=(driver.matrix_world@original.bone.matrix_local).to_quaternion()
            dst_basis=(rig.matrix_world@b.bone.matrix_local).to_quaternion()
            change=dst_basis.inverted()@src_basis
            b.rotation_mode='QUATERNION'
            b.rotation_quaternion=change@original.matrix_basis.to_quaternion()@change.inverted()
            if b.name=='upperarm_l':
                relax=Euler((.54,0,.72)).to_quaternion()
                b.rotation_quaternion=dst_basis.inverted()@relax@dst_basis@b.rotation_quaternion
            b.keyframe_insert('rotation_quaternion',frame=frame)
    for o in src:bpy.data.objects.remove(o,do_unlink=True)
    scene.frame_set(1)

def create(key):
    reset()
    sex='Female' if key=='B' else 'Male'
    objects=read('Superhero_'+sex+'_FullBody')
    rig=next(o for o in objects if o.type=='ARMATURE')
    body=next(o for o in objects if o.name.lower().startswith('super'))
    # Reservar apenas anatomia exposta. As roupas têm malhas e pesos próprios.
    bm=bmesh.new()
    bm.from_mesh(body.data)
    def covered(v):
        x,y,z=body.matrix_world@v.co
        return (z < (1.448 if sex=="Female" else 1.505) or abs(x)>.112) and abs(x)<(.607 if sex=="Female" else .665)
    bmesh.ops.delete(bm,geom=[v for v in bm.verts if covered(v)],context='VERTS')
    bm.to_mesh(body.data)
    bm.free()
    body.data.materials.append(material("Luvas de couro",(.099,.041,.016),0,.59))
    for f in body.data.polygons:
        if abs((body.matrix_world@f.center).x)>.45:f.material_index=len(body.data.materials)-1
    outfit=fit(read(sex+'_Ranger'),rig)
    if key=='C':
        for o in outfit:
            if not any(t in o.name for t in ['Bracer','Boots','KneePads','Legs','Belts']):bpy.data.objects.remove(o,do_unlink=True)
        for o in fit(read('Male_Peasant'),rig):
            if not o.name.endswith(('Arms','Body')):bpy.data.objects.remove(o,do_unlink=True)
        for image in bpy.data.images:
            if 'Male_Dark' in image.name:
                image.filepath=str(next(lib.rglob('T_Superhero_Male_Ligh.png')))
                image.reload()
    else:
        for o in outfit:
            if 'Hood' in o.name:bpy.data.objects.remove(o,do_unlink=True)
    for hair in {'A':['Hair_Buzzed','Hair_Beard'],'B':['Hair_Long'],'C':['Hair_SimpleParted']}[key]:
        fit(read(hair),rig)
    animate(rig,'Idle_Shield_Loop')
    bpy.context.view_layer.update()
    for b in ['Head','hand_l','hand_r','index_01_r']:
        print('POSE',b,rig.matrix_world@rig.pose.bones[b].head,flush=True)
    return rig

exec(Path(__file__).with_name('checks.py').read_text())
if not globals().get("LIBRARY_ONLY",False):
    for key in sys.argv[sys.argv.index('--')+1:]:
        if key.startswith('-'): continue
        rig=create(key)
        equip(key,rig)
        bpy.context.view_layer.update()
        if '--preview' in sys.argv:
            render(key+'-pose',(0,0,.95),3.85,quick=True)
            continue
        check(key)
        for label,yaw in [('frente',0),('perfil',-90),('costas',180),('rosto',-20)]:
            close=label=='rosto'
            render(key+'-'+label,(-.045,-.063,1.65 if key=='B' else 1.70) if close else (0,0,.95),.75 if close else 3.85,yaw,3 if close else 5)
        export(key,True)
