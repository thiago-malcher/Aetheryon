"""Canteiro provisório de Valdren. Blender 4.5 -b -P Tools/Blender/riverbank032b.py"""
import bpy, random
from math import sin, cos, tau
from mathutils import Vector
from pathlib import Path

bpy.ops.wm.read_factory_settings(use_empty=True)
root = Path.cwd()
rng = random.Random(3202)
rand = rng.uniform
verts, faces, slots = [], [], []
def point(x,y,z):
    verts.append((x,y,z))
    return len(verts)-1

def face(slot,*indices):
    faces.append(indices)
    slots.append(slot)

def mound(x,y,z,w,d,h,slot):
    start=len(verts)
    segments, rings = (24,8) if slot == 0 else (9,5)
    for j in range(rings+1):
        a=(j/rings-.5)*tau/2
        for i in range(segments):
            t=i*tau/segments
            r=cos(a)*(1+.078*sin(5*t+z)+.05*cos(3*t+x))
            point(x+w*r*cos(t),y+d*r*sin(t),z+h*sin(a)+.009*r*sin(7*t))
            if j:
                k=start+segments*j+i
                l=start+segments*j+(i+1)%segments
                face(slot,k-segments,l-segments,l,k)

mound(0,0,-.055,1.04,.75,.17,0)
for i in range(24):
    t=rand(0,tau)
    s=rand(.033,.135)
    radius=rand(.52,1.02)
    mound(radius*cos(t),radius*.71*sin(t),max(.005,.14*(1-radius)),s,s*rand(.52,.92),s*.69,1)

def leaf(base,angle,length,width,rise,slot):
    u=Vector((cos(angle),sin(angle),0))
    v=Vector((-u.y,u.x,0))
    for j in range(6):
        t=j/5
        center=base+u*(length*t)+Vector((0,0,rise*(1.75*t-.75*t*t)+length*.26*sin(t*tau/2)))
        w=width*(.02+sin(t*tau/2)**.72)
        k=len(verts)
        for side in (-1,0,1):
            point(*(center+v*(side*w)+Vector((0,0,abs(side)*w*.35))))
        if j:
            for a in (k,k+1):
                face(slot,a-3,a,a+1,a-2)
                face(slot,a-2,a+1,a,a-3)

for i in range(86):
    t=rand(0,tau)
    r=rand(.16,.92)
    base=Vector((r*cos(t),r*.71*sin(t),.17*(1-r*r)**.5-.067))
    size=rand(.07,.26)*(1.25-r*.55)
    for j in range(6):
        leaf(base,t+j*2.4,size*rand(.35,1),size*rand(.036,.12),size*rand(.42,1.4),rng.choice([2,2,3,4]))
    if i%8==0:
        top=base+Vector((0,0,size*1.28))
        leaf(base,0,.001,.004,size*1.28,3)
        for j in range(6):
            leaf(top,j*tau/6,.036,.014,rand(.002,.026),5)
mesh=bpy.data.meshes.new('Margem')
mesh.from_pydata(verts,[],faces)
mesh.update()
obj=bpy.data.objects.new('Canteiro032B',mesh)
bpy.context.collection.objects.link(obj)
for name,color in zip(['Terra','Xisto','Musgo','Junco','Broto','Linho'],[(.105,.081,.038),(.24,.22,.18),(.042,.137,.048),(.135,.283,.063),(.29,.416,.082),(.95,.68,.28)]):
    mat=bpy.data.materials.new(name)
    mat.use_nodes=True
    bs=mat.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value=(*color,1)
    bs.inputs['Roughness'].default_value=.78
    mesh.materials.append(mat)
for f,s in zip(mesh.polygons,slots):
    f.material_index=s
    f.use_smooth=s<2
print('TRIS',sum(len(f.vertices)-2 for f in mesh.polygons))
bpy.ops.wm.usd_export(filepath=str(root/'Assets/Models/Art032/bank032b.usdz'),triangulate_meshes=True,convert_orientation=True,export_global_forward_selection='NEGATIVE_Z',export_global_up_selection='Y')
scene=bpy.context.scene
scene.world=bpy.data.worlds.new('Sky')
scene.world.color=(.32,.39,.48)
bpy.ops.object.light_add(type='AREA',location=(-1,-1,3))
bpy.context.object.data.energy=170
bpy.context.object.data.size=2
bpy.ops.object.camera_add(location=(1,-2.7,1.48))
scene.camera=bpy.context.object
scene.camera.rotation_euler=(Vector((0,0,.09))-scene.camera.location).to_track_quat('-Z','Y').to_euler()
scene.render.engine='CYCLES'
scene.cycles.samples=5
scene.render.filepath=str(root/'Documentation/Captures/F032B/canteiro-blender.png')
bpy.ops.render.render(write_still=True)
