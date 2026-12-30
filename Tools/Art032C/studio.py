"""Bancada 032C. Executar scripts na raiz com Blender 4.5 em segundo plano."""
import bpy, bmesh, sys, json, math, random
from mathutils import Vector, Matrix, Euler
from pathlib import Path
from math import sin,cos,pi,tau
root=Path.cwd()
lib=root/'Fase031/library'
dest=root/'Assets/Models/Art032C'
shots=root/'Documentation/Captures/F032C/blender'
work=root/'build/032C'
for folder in (dest,shots,work): folder.mkdir(exist_ok=True,parents=True)

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def read(name):
    p=next(lib.rglob(name+'.gl*'))
    before=set(bpy.data.objects)
    if p.suffix=='.gltf':
        doc=json.loads(p.read_text())
        for item in doc.get('images',[])+doc.get('buffers',[]):
            path=p.parent/item['uri']
            if not path.exists():
                alt=path.name.replace('_png.png','.png')
                path=next((f for f in p.parent.parent.parent.rglob(alt) if 'Unity' not in str(f)),path)
            if not path.exists(): raise FileNotFoundError(path)
            item['uri']=str(path)
        p=work/p.name
        p.write_text(json.dumps(doc))
    bpy.ops.import_scene.gltf(filepath=str(p),import_pack_images=False)
    objects=[o for o in bpy.context.scene.objects if o not in before and o.name.split('.')[0]!='Icosphere']
    for o in list(bpy.context.scene.objects):
        if o.name.startswith('Icosphere'): bpy.data.objects.remove(o,do_unlink=True)
    return objects

def material(name,color,metal=0,rough=.54,glow=0,alpha=1):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    bs=m.node_tree.nodes.get('Principled BSDF')
    for k,v in [('Base Color',(*color,1)),('Metallic',metal),('Roughness',rough),('Emission Color',(*color,1)),('Emission Strength',glow),('Alpha',alpha)]:
        bs.inputs[k].default_value=v
    return m

def mesh(name,verts,faces,mat):
    m=bpy.data.meshes.new(name)
    m.from_pydata(verts,[],faces)
    m.update()
    o=bpy.data.objects.new(name,m)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(mat)
    return o

def export(name,animated=False):
    meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
    print('AUDIT',name,len(meshes),sum(len(o.data.uv_layers)>0 for o in meshes),sum(len(f.vertices)-2 for o in meshes for f in o.data.polygons),flush=True)
    result=bpy.ops.wm.usd_export(filepath=str(dest/(name+'.usdz')),export_animation=animated,export_armatures=animated,export_materials=True,generate_preview_surface=True,export_normals=True,export_uvmaps=True,export_textures=True,triangulate_meshes=True,convert_orientation=True,export_global_forward_selection='NEGATIVE_Z',export_global_up_selection='Y')
    assert 'FINISHED' in result

def render(name,target,distance,yaw=0,pitch=5,night=False,quick=False):
    scene=bpy.context.scene
    scene.world=bpy.data.worlds.new('Atelier')
    scene.world.color=(.035,.065,.13) if night else (.32,.39,.5)
    objs=[]
    for direction,power,color in [((-4,-6,7),3.4,(1,.83,.64)),((3,2,4),2,(.64,.82,1))]:
        bpy.ops.object.light_add(type='SUN',location=direction)
        lamp=bpy.context.object
        lamp.rotation_euler=(-Vector(direction)).to_track_quat('-Z','Y').to_euler()
        lamp.data.energy=power*(.19 if night else 1)
        lamp.data.color=color
        lamp.data.angle=.17
        objs.append(lamp)
    a,b=math.radians(yaw),math.radians(pitch)
    v=Vector((sin(a)*cos(b),-cos(a)*cos(b),sin(b)))
    bpy.ops.object.camera_add(location=Vector(target)+distance*v)
    cam=bpy.context.object
    scene.camera=cam
    cam.rotation_euler=(-v).to_track_quat('-Z','Y').to_euler()
    cam.data.lens=cam.data.sensor_width/(2*math.tan(math.radians(16))*16/9)
    scene.render.engine='CYCLES'
    scene.cycles.samples=2 if quick else 4
    scene.cycles.use_denoising=True
    scene.render.resolution_percentage=33 if quick else 100
    scene.render.resolution_x=1920
    scene.render.resolution_y=1080
    scene.render.filepath=str(shots/(name+'.png'))
    bpy.ops.render.render(write_still=True)
    for o in objs+[cam]: bpy.data.objects.remove(o,do_unlink=True)

def pipe(name,points,radius,mat,closed=False):
    points=list(map(Vector,points))
    verts=[]
    faces=[]
    for i,p in enumerate(points):
        along=(points[(i+1)%len(points) if closed else min(i+1,len(points)-1)]-points[i-1 if closed else max(0,i-1)]).normalized()
        side=along.cross(Vector((0,1,0)) if abs(along.y)<.9 else Vector((1,0,0))).normalized()
        up=along.cross(side)
        for j in range(10):
            angle=tau*j/10
            verts.append(p+radius*(cos(angle)*side+sin(angle)*up))
            if i or closed:
                k=i*10+j
                l=i*10+(j+1)%10
                faces.append(((k-10)%(10*len(points)),(l-10)%(10*len(points)),l,k))
    o=mesh(name,verts,faces,mat)
    for f in o.data.polygons:f.use_smooth=True
    return o

def lathe(name,profile,mat,n=40,center=(0,0,0)):
    verts=[]
    faces=[]
    for i,(h,r) in enumerate(profile):
        for j in range(n):
            a=tau*j/n
            verts.append(Vector(center)+Vector((r*cos(a),r*sin(a),h)))
            if i:
                k=i*n+j
                l=i*n+(j+1)%n
                faces.append((k-n,l-n,l,k))
    o=mesh(name,verts,faces,mat)
    for f in o.data.polygons:f.use_smooth=True
    return o
