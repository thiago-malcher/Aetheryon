import bpy,pathlib,sys,math
from mathutils import Vector
root=pathlib.Path(sys.argv[sys.argv.index('--')+1]);out=root/'Documentation'
bpy.ops.wm.read_factory_settings(use_empty=True)
def load(name,xyz):
    before=set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(root/'Assets/Models/WebGLB026'/(name+'.glb')))
    for o in set(bpy.data.objects)-before:
        if not o.parent:o.location+=Vector(xyz)
for name,xyz in [
 ('valdren_026_gatehouse',(0,6,0)),('valdren_026_house',(-6.4,-.6,0)),('valdren_026_smithy',(6.4,-.6,0)),
 ('valdren_026_market_teal',(-5.1,-7.0,0)),('valdren_026_market_red',(5.1,-7.0,0)),('valdren_026_fountain',(0,-3.1,0)),
 ('valdren_026_lantern',(-2.7,-8.2,0)),('valdren_026_lantern',(2.7,-8.2,0)),
 ('valdren_026_bridge',(0,-13,0))]:load(name,xyz)
sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.samples=28;sc.cycles.use_denoising=False
sc.render.resolution_x=1280;sc.render.resolution_y=1000;sc.render.resolution_percentage=100
m=bpy.data.materials.new('Studio ground');m.diffuse_color=(.20,.25,.20,1)
bpy.ops.mesh.primitive_plane_add(size=100,location=(0,0,-.15));bpy.context.object.data.materials.append(m)
sc.world=bpy.data.worlds.new('Sky');sc.world.use_nodes=True;sc.world.node_tree.nodes['Background'].inputs[0].default_value=(.47,.62,.80,1);sc.world.node_tree.nodes['Background'].inputs[1].default_value=.46
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
cam=bpy.data.objects.new('Camera',bpy.data.cameras.new('Camera'));sc.collection.objects.link(cam);cam.location=(10,-29,25);aim(cam,(0,-3,2.3));cam.data.type='ORTHO';cam.data.ortho_scale=31;sc.camera=cam
for n,p,power,size in [('Key',(-13,-11,20),5000,9),('Fill',(14,-8,14),2200,10),('Rim',(4,12,18),3800,8)]:
    l=bpy.data.lights.new(n,'AREA');l.energy=power;l.shape='DISK';l.size=size;o=bpy.data.objects.new(n,l);sc.collection.objects.link(o);o.location=p;aim(o,(0,-2,1))
sc.render.image_settings.file_format='PNG';sc.render.filepath=str(out/'Valdren_026_Modelos.png');bpy.ops.render.render(write_still=True)
# Vista aproximada da residência/mercado: a mesma geometria exportada.
cam.location=(-14,-18,12);aim(cam,(-4.5,-2.7,2.5));cam.data.ortho_scale=13
sc.render.resolution_x=1000;sc.render.resolution_y=800;sc.render.filepath=str(out/'Valdren_026_Detalhes.png');bpy.ops.render.render(write_still=True)
