"""Original Valdren tavern, static prototype; Blender 4.3+; native USDZ + GLB."""
import bpy, math, random, pathlib, sys
from mathutils import Vector
from math import sin,cos,pi
random.seed(24)
root=pathlib.Path(sys.argv[sys.argv.index('--')+1]) if '--' in sys.argv else pathlib.Path(__file__).resolve().parents[2]
base=root/'Assets/Models'
for folder in ('Buildings','Blend','WebGLB'): (base/folder).mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
def mat(n,c,rough=.65,metal=0,em=0):
 m=bpy.data.materials.new(n); m.diffuse_color=(*c,1); m.use_nodes=True
 p=m.node_tree.nodes.get('Principled BSDF'); p.inputs['Base Color'].default_value=(*c,1); p.inputs['Roughness'].default_value=rough; p.inputs['Metallic'].default_value=metal
 if em: p.inputs['Emission Color'].default_value=(*c,1); p.inputs['Emission Strength'].default_value=em
 return m
stone=[mat('Limestone %d'%i,c) for i,c in enumerate([(0.61,.44,.26),(.72,.55,.35),(.67,.49,.29),(.56,.40,.25),(.77,.60,.40)])]
slate=[mat('Azure Slate %d'%i,c,.52) for i,c in enumerate([(.035,.15,.24),(.045,.20,.31),(.065,.25,.36),(.035,.18,.28),(.09,.29,.39)])]
wood=[mat('Carved Oak %d'%i,c) for i,c in enumerate([(.24,.095,.036),(.35,.15,.055),(.19,.067,.026)])]
cream=mat('Warm Limewash',(.79,.66,.49),.83); mortar=mat('Recessed Mortar',(.35,.26,.17)); recess=mat('Dark Recess',(.036,.025,.018)); glass=mat('Amber Glass',(.69,.31,.065),.32,0,.18); teal=mat('Petrol Enamel',(.035,.29,.30)); brass=mat('Antique Bronze',(.63,.36,.10),.38,.62); iron=mat('Forged Iron',(.055,.069,.075),.48,.5)
def finish(o, m, bevel=0):
 o.data.materials.append(m)
 if bevel:
  b=o.modifiers.new('Rounded edges','BEVEL'); b.width=bevel;b.segments=1
  b=o.modifiers.new('Weighted normals','WEIGHTED_NORMAL');b.keep_sharp=True
 return o
def box(n,loc,size,m,b=.04,rot=None):
 bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.name=n;o.dimensions=size;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 if rot: o.rotation_euler=rot
 return finish(o,m,b)
def mesh(n,v,f,m,b=0):
 me=bpy.data.meshes.new(n);me.from_pydata(v,[],f);me.update();o=bpy.data.objects.new(n,me);bpy.context.collection.objects.link(o);return finish(o,m,b)
def beam(n,a,b,w,d,m=wood[0]):
 a,b=Vector(a),Vector(b);o=box(n,(a+b)/2,(w,d,(b-a).length),m,min(w,d)*.16);o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler();return o
def tube(n,coords,r,m):
 c=bpy.data.curves.new(n,'CURVE');c.dimensions='3D';c.resolution_u=2;c.bevel_depth=r;c.bevel_resolution=2;s=c.splines.new('POLY');s.points.add(len(coords)-1)
 for p,v in zip(s.points,coords):p.co=(*v,1)
 o=bpy.data.objects.new(n,c);bpy.context.collection.objects.link(o);o.data.materials.append(m);return o
def extrude_xz(n,pts,y,th,m,b=.015):
 # CCW XZ polygon; two surfaces with outward sides; face normals recalc
 N=len(pts);v=[(x,y-d,z) for d in (0,th) for x,z in pts];f=[tuple(range(N)),tuple(reversed(range(N,2*N)))]+[(i,(i+1)%N,(i+1)%N+N,i+N) for i in range(N)]
 return mesh(n,v,f,m,b)
def archpts(x,z,w,h):
 r=w/2; spring=z+h-r
 return [(x-r,z),(x+r,z)]+[(x+r*cos(i*pi/12),spring+r*sin(i*pi/12)) for i in range(13)]
def arch(n,x,z,w,h,y,depth,trim,inner):
 pts=archpts(x,z,w,h);extrude_xz(n+' dark frame',pts,y,depth,recess,.018)
 inset=.11;extrude_xz(n+' inset',archpts(x,z+inset,w-2*inset,h-2*inset),y-depth-.018,.04,inner,.012)
 r=w/2; spr=z+h-r
 for i in range(12):
  a=i*pi/12;b=(i+1)*pi/12;ri=r;ro=r+.18
  p=[(x+ri*cos(a),spr+ri*sin(a)),(x+ro*cos(a),spr+ro*sin(a)),(x+ro*cos(b),spr+ro*sin(b)),(x+ri*cos(b),spr+ri*sin(b))]
  extrude_xz(n+' voussoir',p,y-.04,.16,trim,.022)
 for side in (-1,1):
  box(n+' jamb',(x+side*(r+.09),y-.13,(z+spr)/2),(.18,.18,spr-z),trim,.025)
def roofz(t): return 7.82-2.45*(abs(t)**.78)+.18*(abs(t)**6)
# proportions maintain original world footprint 7.4 x 5.4 m, front -Y
box('Ground body',(0,0,1.47),(7.4,5.4,2.94),mortar,.12)
box('Upper limewashed body',(0,0,4.16),(7.75,5.65,2.45),cream,.12)
# facade stone courses, alternating irregular sizes, omit central doorway and windows
for side in (-1,1):
 for row in range(6):
  z=.24+row*.47; start=-3.66-(.33 if row%2 else 0)
  while start<3.66:
   w=random.uniform(.62,1.03);a=max(-3.69,start);b=min(3.69,start+w);start+=w
   if b-a<.15:continue
   cx=(a+b)/2
   if side==-1 and (abs(cx)<1.02 or (1.35<abs(cx)<2.95 and z>1.08 and z<2.55)):continue
   box('Handcut facade stone',(cx,side*2.73,z),(b-a-.028,.22,.435),random.choice(stone),.073)
 for row in range(6):
  for k in range(7):
   y=-2.35+k*.78+(.12 if row%2 else 0)
   box('Return masonry',(side*3.71,y,.24+row*.47),(.23,.74,.435),random.choice(stone),.065)
# corners and sill front
for x in (-3.63,3.63):
 for y in (-2.7,2.7):
  for i in range(6):box('Corner quoin',(x,y,.24+.47*i),(.42,.37,.44),stone[(i+1)%5],.07)
for side in (-1,1):
 y=side*2.86
 for z in (2.94,5.28):box('Oak belt',(0,y,z),(7.92,.25,.25),wood[0],.06)
 for x in (-3.74,-1.28,1.30,3.74):box('Bent post',(x,y,4.13),(.24,.23,2.35),wood[1],.062,rot=(0,random.uniform(-.045,.045),0))
 for x,s in ((-3.64,1),(3.64,-1)):beam('Curved brace',(x,y,3.12),(x+s*.92,y,3.97),.18,.22,wood[0])
 for x in (-3,-1.8,-.65,.65,1.8,3):beam('Jetty bracket',(x,side*2.65,2.52),(x,side*2.99,2.97),.20,.22)
for side in (-1,1):
 x=side*3.88
 for z in (2.94,5.28):box('Return belt',(x,0,z),(.26,5.91,.25),wood[0],.06)
 for y in (-2.64,0,2.64):box('Return oak post',(x,y,4.13),(.25,.23,2.35),wood[1],.055)
# arch doors and windows
arch('Door',0,.14,1.55,2.46,-2.85,.12,stone[1],wood[1])
for x in (-.55,-.28,0,.28,.55):box('Door plank seam',(x,-3.045,1.04),(.025,.018,1.48),wood[2],.004)
for z in (.5,1.58):box('Iron strap',(0,-3.09,z),(1.23,.05,.11),iron,.025)
box('Door handle',(.49,-3.13,1.05),(.13,.085,.13),brass,.04)
for x in (-2.18,2.18):
 arch('Ground window',x,1.05,1.05,1.48,-2.85,.10,stone[1],glass)
 box('Stone sill',(x,-3.08,1.02),(1.49,.40,.16),stone[2],.06)
 for dx in (-.18,.18):box('Window muntin',(x+dx,-3.055,1.68),(.045,.06,1.01),wood[0],.012)
 box('Crossbar',(x,-3.07,1.76),(.84,.06,.055),wood[0],.01)
for x in (-2.43,0,2.43):
 arch('Upper arched window',x,3.40,1.0,1.5,-2.90,.08,wood[1],glass)
 for s in (-1,1):
  box('Teal shutter',(x+s*.83,-3.01,4.06),(.43,.13,1.15),teal,.055)
  for z in (3.67,4.38):box('Shutter strap',(x+s*.83,-3.10,z),(.40,.045,.065),iron,.015)
 box('Upper window sill',(x,-3.10,3.39),(1.40,.34,.17),wood[1],.055)
 box('Vertical sash',(x,-3.08,4.08),(.065,.04,1.21),wood[0],.014)
 box('Horizontal sash',(x,-3.09,4.05),(.83,.04,.06),wood[0],.01)
# broad curved roof structural shell
W=4.24;D=3.16
v=[(x,t*D,roofz(t)-.115) for x in (-W,W) for t in [i/16 for i in range(-16,17)]]
f=[(i,i+1,i+34,i+33) for i in range(32)]
roof=mesh('Swept roof deck',v,f,slate[0]);s=roof.modifiers.new('Roof thickness','SOLIDIFY');s.thickness=.11
# end gable panels
for x in (-3.86,3.86):
 vv=[(x,-2.82,5.27),(x,2.82,5.27)]+[(x,t*2.82,roofz(t*2.82/D)) for t in [1-i/16 for i in range(33)]]
 mesh('Gable plaster',vv,[tuple(range(len(vv)))],cream)
 tube('Curved oak verge',[(x, t*D,roofz(t)+.16) for t in [i/32 for i in range(-32,33)]],.115,wood[1])
# Individual scalloped roof tiles, fitted to curved profile
for side in (-1,1):
 for row in range(11):
  t0=row/11;t1=min(1,(row+1.25)/11)
  for k in range(16):
   x=-W+(k+.5*(row%2))*2*W/16; x0=max(-W,x);x1=min(W,x+2*W/16-.018)
   if x1-x0<.12:continue
   xx=(x0+x1)/2; tw=(x1-x0)/2
   outline=[(x0,t0),(x1,t0),(x1,t1-.025),(xx+tw*.7,t1),(xx,t1+.014),(xx-tw*.7,t1),(x0,t1-.025)]
   verts=[(a,side*b*D,roofz(b)+.16*(abs(a)/W)**4+.035+random.uniform(0,.005)) for a,b in outline]
   o=mesh('Scalloped slate',verts,[tuple(range(7))],random.choice(slate)); mod=o.modifiers.new('Tile thickness','SOLIDIFY');mod.thickness=.055;bev=o.modifiers.new('Slate softened rim','BEVEL');bev.width=.012;bev.segments=1
# ridge, eaves and chimney
tube('Copper ridge',[(x,0,roofz(0)+.18+.16*(abs(x)/W)**4) for x in [-W+i*2*W/30 for i in range(31)]],.10,brass)
for side in (-1,1):tube('Eave oak',[(x,side*D,roofz(1)+.16*(abs(x)/W)**4) for x in [-W+i*2*W/25 for i in range(26)]],.115,wood[1])
box('Chimney masonry',(-2.85,.95,7.73),(.90,.85,2.42),mortar,.07)
for i in range(5):
 z=6.87+i*.44;box('Chimney stacked stone',(-2.85,.95,z),(.99,.94,.42),stone[i%5],.065)
box('Chimney crown',(-2.85,.95,8.98),(1.16,1.12,.23),stone[2],.09)
box('Entry lower step',(0,-3.18,.095),(2.05,.84,.19),stone[2],.07)
box('Entry upper step',(0,-3.05,.22),(1.83,.55,.15),stone[1],.06)
# sign and compass emblem (original motif)
beam('Sign bracket',(3.12,-3.05,4.86),(4.20,-3.05,4.86),.15,.15,iron)
beam('Sign brace',(3.12,-3.05,4.40),(3.92,-3.05,4.86),.07,.07,iron)
for x in (3.68,4.05):tube('Sign chain',[(x,-3.06,4.86),(x,-3.06,4.48)],.035,iron)
bpy.ops.mesh.primitive_cylinder_add(vertices=48,radius=.43,depth=.13,location=(3.865,-3.07,4.05),rotation=(pi/2,0,0));finish(bpy.context.object,teal,.025)
tube('Bronze sign bezel',[(3.865+.43*cos(i*pi/32),-3.16,4.05+.43*sin(i*pi/32)) for i in range(65)],.035,brass)
pts=[(3.865+(.34 if i%2==0 else .12)*cos(i*pi/8),4.05+(.34 if i%2==0 else .12)*sin(i*pi/8)) for i in range(16)]
extrude_xz('Compass emblem',pts,-3.17,.035,brass,.006)
# save editable model then merge evaluated geometry, preserve material slots
pilot = '--porch032b' in sys.argv
name='valdren_stylized_tavern'
if pilot:
 name='tavern032b'
 # Alpendre provisório de Valdren. Telhas em leque e mísulas curvas.
 for side in (-1,1):
  x=1.12*side
  beam('Corbel post',(x,-3,1.66),(x,-3,2.81),.17,.16)
  beam('Outrigger',(x,-2.8,2.69),(x,-3.98,2.69),.14,.16)
  tube('Oak knee',[(x,-3-.88*(1-cos(j*pi/32)),1.82+.87*sin(j*pi/32)) for j in range(17)],.08,wood[1])
  for j in range(5):
   beam('Battens',(0,-2.86-j*.26,3.14),(side*1.45,-2.86-j*.26,2.66),.08,.10,wood[0])
  for i in range(6):
   for j in range(5):
    box('Porch slate',(side*(.13+.25*i),-2.92-j*.256,3.19-.083*i),(.317,.286,.055),slate[(i*3+j)%5],.018,(0,side*.32,0))
  beam('Fascia',(0,-4.09,3.18),(side*1.5,-4.09,2.68),.14,.12,wood[2])
  beam('Gilt inlay',(0,-4.16,3.18),(side*1.5,-4.16,2.68),.024,.022,brass)
  tube('Water leaf',[(side*(.04+.39*sin(t*pi/32)**2),-4.13,2.73+.17*sin(t*pi/16)+.11*sin(t*pi/32)) for t in range(33)],.021,brass)
 beam('Ridge',(0,-2.76,3.24),(0,-4.14,3.24),.15,.15,teal)
 beam('Tie beam',(-1.32,-4,2.66),(1.32,-4,2.66),.12,.13,wood[0])
 for z in (.5,1.58):
  for x in (-.54,-.31,.31,.54):
   bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=6,radius=.036,location=(x,-3.12,z))
   finish(bpy.context.object,brass)

if not pilot: bpy.ops.wm.save_as_mainfile(filepath=str(base/'Blend'/f'{name}.blend'))
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.convert(target='MESH')
bpy.ops.object.select_all(action='SELECT'); bpy.context.view_layer.objects.active=next(o for o in bpy.context.selected_objects if o.type=='MESH')
bpy.ops.object.join(); o=bpy.context.object;o.name=name
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
# ensure consistent face normals
import bmesh
bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free();o.data.update()
def usd(p):
 op=bpy.ops.wm.usd_export
 kw=dict(filepath=str(p),selected_objects_only=True,export_materials=True,generate_preview_surface=True,export_normals=True,export_uvmaps=True,triangulate_meshes=True,convert_orientation=True,export_global_forward_selection='NEGATIVE_Z',export_global_up_selection='Y')
 try: props=op.get_rna_type().properties.keys()
 except KeyError:
  print('USD exporter unavailable in this Blender build; export on macOS 4.5 LTS',flush=True);return
 op(**{k:v for k,v in kw.items() if k in props})
o.data.calc_loop_triangles();print('LOD0 triangles',len(o.data.loop_triangles),flush=True)
usd(base/'Buildings'/f'{name}.usdz')
if not pilot: bpy.ops.export_scene.gltf(filepath=str(base/'WebGLB'/f'{name}.glb'),export_format='GLB',use_selection=True,export_animations=False)
mod=o.modifiers.new('LOD1','DECIMATE');mod.ratio=.48;bpy.ops.object.modifier_apply(modifier=mod.name)
o.data.calc_loop_triangles();print('LOD1 triangles',len(o.data.loop_triangles),flush=True);usd(base/'Buildings'/f'{name}_lod1.usdz')
if not pilot: bpy.ops.export_scene.gltf(filepath=str(base/'WebGLB'/f'{name}_lod1.glb'),export_format='GLB',use_selection=True,export_animations=False)
if pilot: sys.exit(0)
# Render preview from LOD0 source (reopen editable project); studio camera not exported.
bpy.ops.wm.open_mainfile(filepath=str(base/'Blend'/f'{name}.blend'))
sc=bpy.context.scene; sc.render.engine='CYCLES';sc.cycles.samples=24;sc.cycles.use_denoising=False
sc.render.resolution_x=800;sc.render.resolution_y=640;sc.render.resolution_percentage=100
sc.world=bpy.data.worlds.new('Studio');sc.world.use_nodes=True;sc.world.node_tree.nodes['Background'].inputs[0].default_value=(.48,.60,.78,1);sc.world.node_tree.nodes['Background'].inputs[1].default_value=.45
def aim(obj,target):obj.rotation_euler=(Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()
cam=bpy.data.objects.new('Preview Camera',bpy.data.cameras.new('Preview Camera'));sc.collection.objects.link(cam);cam.location=(13,-19,14);aim(cam,(0,0,4.0));cam.data.type='ORTHO';cam.data.ortho_scale=15.5;sc.camera=cam
for n,pos,power,size in [('Key',(-10,-12,15),2400,7),('Fill',(11,-6,11),1300,8),('Rim',(4,9,12),1800,6)]:
 l=bpy.data.lights.new(n,'AREA');l.energy=power;l.shape='DISK';l.size=size;ob=bpy.data.objects.new(n,l);sc.collection.objects.link(ob);ob.location=pos;aim(ob,(0,0,3))
sc.render.film_transparent=False;sc.render.image_settings.file_format='PNG';(root/'Documentation').mkdir(exist_ok=True);sc.render.filepath=str(root/'Documentation'/'Tavern_Blender_Preview.png');bpy.ops.render.render(write_still=True)
