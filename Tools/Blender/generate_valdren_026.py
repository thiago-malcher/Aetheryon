"""Modelos arquitetônicos originais — Aetheryon 026. Blender 4.3+, escala em metros."""
import bpy, pathlib, sys, math, random, json
from mathutils import Vector
from math import sin,cos,pi
ROOT=pathlib.Path(sys.argv[sys.argv.index('--')+1])
MODELS=ROOT/'Assets/Models'; BLEND=MODELS/'Blend026'; GLB=MODELS/'WebGLB026'
for p in (BLEND,GLB,ROOT/'Documentation'):p.mkdir(parents=True,exist_ok=True)
rng=random.Random(260)
manifest={}
def material(n,c,r=.72,m=0,e=0):
    a=bpy.data.materials.new(n);a.use_nodes=True;a.diffuse_color=(*c,1)
    p=a.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*c,1);p.inputs['Roughness'].default_value=r;p.inputs['Metallic'].default_value=m
    if e:p.inputs['Emission Color'].default_value=(*c,1);p.inputs['Emission Strength'].default_value=e
    return a
def setup():
    global stone,wood,roof,roofRed,plaster,mortar,iron,brass,glass,teal,cream,red,water,ether,leaf,flower,fire
    bpy.ops.wm.read_factory_settings(use_empty=True)
    stone=[material('Sandstone '+str(i),c) for i,c in enumerate([(.37,.30,.22),(.48,.40,.30),(.55,.46,.34),(.44,.37,.29),(.61,.52,.38)])]
    wood=[material('Oak '+str(i),c) for i,c in enumerate([(.17,.075,.032),(.25,.115,.047),(.32,.155,.064)])]
    roof=[material('Petrol slate '+str(i),c,.65) for i,c in enumerate([(.032,.12,.17),(.045,.18,.235),(.06,.22,.28),(.075,.245,.30)])]
    roofRed=[material('Terracotta '+str(i),c) for i,c in enumerate([(.29,.10,.055),(.38,.14,.065),(.46,.19,.08),(.33,.12,.06)])]
    plaster=material('Lime plaster',(.71,.56,.37));mortar=material('Joint mortar',(.24,.20,.16))
    iron=material('Forged iron',(.07,.085,.09),.46,.6);brass=material('Weathered bronze',(.45,.26,.07),.42,.58)
    glass=material('Honey glass',(.66,.32,.075),.35,0,.24);teal=material('Petrol paint',(.045,.24,.25))
    cream=material('Linen cream',(.72,.57,.34));red=material('Wine dyed linen',(.36,.085,.062))
    water=material('Fountain water',(.025,.24,.27),.22,.17);ether=material('Ether',(.045,.63,.65),.22,.08,.7)
    leaf=[material('Herb '+str(i),c) for i,c in enumerate([(.075,.22,.065),(.14,.32,.07),(.25,.40,.10)])]
    flower=material('Wild rose',(.61,.18,.18));fire=material('Forge ember',(.9,.25,.035),.5,0,1.0)
def finish(o,m,b=0):
    o.data.materials.append(m)
    if b:
        mod=o.modifiers.new('Edge highlights','BEVEL');mod.width=b;mod.segments=2
        mod=o.modifiers.new('Surface normals','WEIGHTED_NORMAL')
    return o
def box(n,p,s,m,b=.035):
    bpy.ops.mesh.primitive_cube_add(size=1,location=p);o=bpy.context.object;o.name=n;o.dimensions=s;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    return finish(o,m,b)
def mesh(n,vs,fs,m):
    me=bpy.data.meshes.new(n);me.from_pydata(vs,[],fs);me.update();o=bpy.data.objects.new(n,me);bpy.context.collection.objects.link(o)
    return finish(o,m)
def beam(n,a,b,w,d,m):
    a,b=Vector(a),Vector(b);o=box(n,(a+b)/2,(w,d,(b-a).length),m,min(w,d)*.18);o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler();return o
def tube(n,pts,r,m):
    c=bpy.data.curves.new(n,'CURVE');c.dimensions='3D';c.bevel_depth=r;c.bevel_resolution=2;s=c.splines.new('POLY');s.points.add(len(pts)-1)
    for p,v in zip(s.points,pts):p.co=(*v,1)
    o=bpy.data.objects.new(n,c);bpy.context.collection.objects.link(o);o.data.materials.append(m);return o
def lathe(n,profile,m,N=24,p=(0,0,0)):
    vs=[(p[0]+r*cos(i*2*pi/N),p[1]+r*sin(i*2*pi/N),p[2]+z) for z,r in profile for i in range(N)]
    fs=[(j*N+i,j*N+(i+1)%N,(j+1)*N+(i+1)%N,(j+1)*N+i) for j in range(len(profile)-1) for i in range(N)]
    o=mesh(n,vs,fs,m)
    for f in o.data.polygons:f.use_smooth=True
    return o
def prism(n,poly,y,d,m,b=.015):
    N=len(poly);v=[(x,y-dz,z) for dz in (0,d) for x,z in poly]
    o=mesh(n,v,[tuple(reversed(range(N))),tuple(range(N,2*N))]+[(i,(i+1)%N,(i+1)%N+N,i+N) for i in range(N)],m)
    if b: mod=o.modifiers.new('Rounded stone','BEVEL');mod.width=b;mod.segments=2
    return o
def arch(n,x,z,w,h,y,inside):
    r=w/2;sp=z+h-r
    pts=[(x-r,z),(x+r,z)]+[(x+r*cos(i*pi/12),sp+r*sin(i*pi/12)) for i in range(13)]
    prism(n+' inset',pts,y,.06,inside)
    for i in range(12):
        a=i*pi/12;b=(i+1)*pi/12
        prism(n+' carved arch',[(x+r*cos(a),sp+r*sin(a)),(x+(r+.13)*cos(a),sp+(r+.13)*sin(a)),(x+(r+.13)*cos(b),sp+(r+.13)*sin(b)),(x+r*cos(b),sp+r*sin(b))],y+.015,.16,stone[(i+2)%len(stone)])
    for sign in (-1,1):
        box(n+' jamb',(x+sign*(r+.065),y-.075,(z+sp)/2),(.13,.18,sp-z),stone[2],.025)
def tile_roof(w,d,eave,rise,mats):
    W=w/2;D=d/2
    def H(t):return eave+rise*(1-abs(t)**.84)+.10*abs(t)**6
    v=[(x,t*D,H(t)-.115) for x in (-W,W) for t in [i/14 for i in range(-14,15)]]
    o=mesh('Roof deck',v,[(i,i+1,i+30,i+29) for i in range(28)],mats[0]);mod=o.modifiers.new('Deck','SOLIDIFY');mod.thickness=.11
    for sign in (-1,1):
        for j in range(9):
            t0=j/9;t1=min(1.035,(j+1.25)/9)
            N=round(w/.43)
            for k in range(N):
                a=-W+(k+.5*(j%2))*w/N;b=min(W,a+w/N-.012)
                if b-a<.07:continue
                mid=(a+b)/2
                outline=[(a,t0),(b,t0),(b,t1-.025),(mid+(b-a)*.22,t1),(mid-(b-a)*.22,t1),(a,t1-.025)]
                vv=[(x,sign*t*D,H(t)+.035+rng.uniform(-.003,.008)) for x,t in outline]
                o=mesh('Overlapping slate',vv,[tuple(range(6))],rng.choice(mats))
                sol=o.modifiers.new('Tile thickness','SOLIDIFY');sol.thickness=.045
                sol=o.modifiers.new('Soft rim','BEVEL');sol.width=.009;sol.segments=1
        tube('Oak eave',[(x,sign*D,H(1)) for x in (-W,W)],.09,wood[1])
    tube('Ridge cap',[(x,0,H(0)+.10) for x in (-W,W)],.105,mats[0])
    for sign in (-1,1):
        tube('Curving verge',[(sign*W,t*D,H(t)) for t in [i/20 for i in range(-20,21)]],.085,wood[0])
def masonry_wall(x0,x1,y,zmax,depth=.20):
    for row in range(math.ceil(zmax/.35)):
        z=.17+row*.35
        if z>zmax:break
        x=x0
        while x<x1-.05:
            b=min(x1,x+rng.uniform(.43,.78))
            box('Hewn jointed stone',((x+b)/2,y,z),(b-x-.018,depth,.325),rng.choice(stone),.04);x=b
def chimney(x,y,z,h):
    box('Chimney core',(x,y,z+h/2),(.66,.66,h),mortar,.03)
    for j in range(round(h/.34)):
        for side in (-1,1):
            box('Chimney course',(x,y+side*.35,z+.17+j*.34),(.70,.15,.31),rng.choice(stone),.025)
            box('Chimney quoin',(x+side*.34,y,z+.17+j*.34),(.15,.70,.31),rng.choice(stone),.025)
    box('Chimney crown',(x,y,z+h),(.90,.88,.19),stone[2],.065)
def bloom(x,y,z):
    for i in range(8):
        a=i*2*pi/8;r=.10+rng.random()*.12
        end=(x+cos(a)*r,y+sin(a)*r,z+.22+rng.random()*.14)
        beam('Flower stem',(x,y,z),end,.025,.025,leaf[0])
        lathe('Hollyhock',[(0,.035),(.06,.075),(.10,.03)],flower,7,end)
def house():
    setup()
    box('Raised foundation',(0,0,.49),(5.1,4.5,.98),mortar,.07)
    for y in (-2.28,2.28):masonry_wall(-2.54,2.54,y,.99)
    for x in (-2.54,2.54):
        for row in range(3):
            for i in range(7):box('Side stone',(x,-1.92+i*.64,.17+row*.35),(.21,.615,.32),rng.choice(stone),.04)
    box('Lower plaster',(0,0,1.94),(4.90,4.30,1.94),plaster,.085)
    box('Jetty upper volume',(0,0,3.65),(5.29,4.60,1.60),plaster,.09)
    for sign in (-1,1):
        y=sign*2.34
        for z in (1.03,2.96,4.43):box('Oak belt',(0,y,z),(5.42,.20,.20),wood[0],.045)
        for x in (-2.55,-.88,.88,2.55):box('Hand hewn post',(x,y,2.73),(.19,.18,3.46),wood[1],.045)
        for x,sg in ((-2.49,1),(2.49,-1)):
            beam('Diagonal brace',(x,y,3.03),(x+sg*.76,y,3.88),.15,.19,wood[0])
        for x in (-2.0,-.66,.66,2.0):beam('Jetty support',(x,sign*2.15,2.6),(x,sign*2.42,2.99),.19,.19,wood[0])
    for sign in (-1,1):
        x=sign*2.64
        for z in (1.03,2.96,4.43):box('Side belt',(x,0,z),(.23,4.68,.19),wood[0],.04)
        for y in (-2.21,0,2.21):box('Side post',(x,y,2.73),(.19,.19,3.40),wood[1],.04)
        beam('Side diagonal',(x,-2.1,3.05),(x,-.1,4.33),.16,.19,wood[0])
        vs=[(x,-2.3,4.42),(x,2.3,4.42),(x,0,6.48)];mesh('Gable plaster',vs,[(0,1,2)],plaster)
    arch('Entry',-1.0,.13,1.1,2.10,-2.36,wood[0])
    for xx in (-1.37,-1.1,-.83,-.57):box('Door planks',(xx,-2.49,1.03),(.025,.018,1.55),wood[2],.002)
    for z in (.55,1.5):box('Door iron strap',(-1,-2.50,z),(.84,.04,.07),iron,.015)
    box('Step',(-1,-2.62,.09),(1.6,.60,.18),stone[1],.045)
    for x,z in [(1.12,1.35),(-1.22,3.15),(1.22,3.15)]:
        arch('Amber window',x,z,.91,1.02,-2.37,glass)
        box('Vertical muntin',(x,-2.49,z+.48),(.06,.055,.86),wood[0],.01)
        box('Horizontal muntin',(x,-2.49,z+.50),(.74,.06,.055),wood[0],.008)
        box('Flower trough',(x,-2.53,z-.05),(1.12,.37,.20),wood[2],.03)
        for fx in (-.36,-.12,.12,.36): bloom(x+fx,-2.55,z+.01)
    tile_roof(6.1,5.45,4.43,2.06,roof)
    chimney(1.78,1.05,5.4,1.62)
def smithy():
    setup()
    box('Forge slab',(0,0,.14),(5.35,4.42,.28),stone[1],.07)
    box('Back wall core',(0,1.98,1.76),(5.10,.40,3.0),mortar,.04);masonry_wall(-2.55,2.55,1.72,3.10)
    for x in (-2.35,2.35):
        for y in (-1.83,1.83):
            box('Heavy oak pillar',(x,y,1.73),(.29,.29,3.16),wood[0],.07)
            box('Pillar foot',(x,y,.35),(.43,.43,.40),stone[2],.05)
            beam('Diagonal corbel',(x,y,2.50),(x*.70,y,3.15),.20,.20,wood[1])
        box('Side longitudinal beam',(x,0,3.27),(.25,4.22,.28),wood[1],.04)
    box('Front lintel',(0,-1.83,3.28),(5.06,.32,.29),wood[0],.06)
    box('Forge stone hearth',(-1.1,.94,.78),(1.65,1.55,1.12),mortar,.05)
    for i in range(3):
        for j in range(3):box('Hearth stones',(-1.83+j*.48,.13,.40+i*.31),(.45,.18,.29),rng.choice(stone),.035)
    lathe('Iron fire basin',[(1.3,.59),(1.42,.66),(1.51,.60)],iron,16,(-1.1,.90,0))
    for i in range(18):
        a=rng.random()*2*pi;r=rng.uniform(.08,.51)
        lathe('Glowing coals',[(0,.05),(.10,.09),(.16,.035)],fire,5,(-1.1+r*cos(a),.90+r*sin(a),1.42))
    lathe('Forge hood',[(1.96,.84),(2.17,.82),(2.88,.42),(3.42,.38)],iron,12,(-1.1,1.01,0))
    chimney(-1.1,1.03,3.36,2.50)
    lathe('Anvil stump',[(.29,.38),(.37,.43),(1.05,.34),(1.12,.40)],wood[1],12,(1.25,-.64,0))
    prism('Anvil silhouette',[(.65,1.12),(1.85,1.12),(1.77,1.31),(1.48,1.36),(1.48,1.53),(.80,1.53),(.63,1.38),(.34,1.36)],-.40,.45,iron,.045)
    box('Workbench',(1.38,1.25,1.00),(1.75,.64,.16),wood[2],.05)
    for x in (.66,2.08):
        box('Bench legs',(x,1.25,.61),(.16,.50,.73),wood[0],.03)
    for i in range(3):beam('Hanging blacksmith tool',(1.0+i*.30,1.62,1.47),(1.10+i*.30,1.62,1.91),.065,.060,iron)
    tile_roof(6.02,5.10,3.34,1.90,roofRed)
def market(is_red):
    setup();cloth=[red,cream] if is_red else [teal,cream]
    for x in (-1.65,1.65):
        for y in (-1.08,1.08):
            box('Market oak post',(x,y,1.34),(.15,.15,2.68),wood[0],.035)
            beam('Diagonal brace',(x,y,2.20),(x*.75,y,2.57),.095,.11,wood[1])
        box('Canopy support',(x,0,2.63),(.13,2.43,.15),wood[1],.025)
    box('Counter frame',(0,-.27,.47),(3.35,1.28,.91),wood[0],.04)
    for i in range(13):box('Independent planks',(-1.56+i*.26,-.95,.46),(.24,.08,.79),wood[i%3],.013)
    box('Counter top',(0,-.28,1.0),(3.67,1.43,.15),wood[2],.048)
    # lona curva, faixas reais e abas pendentes em vieiras.
    N=10;W=3.94;D=2.94
    def z(t):return 2.58+.37*sin(pi*t)+.15*t
    for i in range(N):
        a=-W/2+i*W/N;b=a+W/N
        vs=[(x,-D/2+t*D,z(t)) for x in (a,b) for t in [j/12 for j in range(13)]]
        o=mesh('Canvas coloured stripe',vs,[(j,j+1,j+14,j+13) for j in range(12)],cloth[i%2]);m=o.modifiers.new('Linen thickness','SOLIDIFY');m.thickness=.012
        pts=[(a,2.58),(b,2.58),(b,2.42),((a+b)/2,2.34),(a,2.42)]
        prism('Scalloped valance',pts,-D/2,.012,cloth[i%2],.005)
    for i in range(7):
        x=-1.27+i*.42
        if is_red:
            lathe('Ceramic jar',[(0,.10),(.025,.15),(.22,.17),(.29,.12),(.32,.13)],wood[2] if i%2 else cream,16,(x,-.39,1.08))
            lathe('Jar lid',[(.32,.14),(.35,.13),(.39,.05)],brass,12,(x,-.39,1.08))
        else:
            lathe('Alchemy bottle',[(0,.08),(.04,.13),(.23,.13),(.33,.055),(.41,.05),(.43,.08)],ether if i%2==0 else glass,12,(x,-.38,1.08))
            lathe('Bottle stopper',[(.43,.058),(.49,.055)],wood[1],10,(x,-.38,1.08))
def fountain():
    setup()
    lathe('Hewn basin plinth',[(0,0),(0,1.96),(.13,2.12),(.26,2.03),(.46,1.90),(.56,2.00),(.68,2.04),(.76,1.96),(.76,1.76),(.58,1.73),(.32,1.65),(.32,0)],stone[1],32)
    for i in range(16):
        a=i*2*pi/16; b=a+2*pi/16-.018
        v=[(r*cos(t),r*sin(t),z) for z in (.47,.67) for r in (1.93,2.04) for t in (a,b)]
        mesh('Individual rim segment',v,[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)],rng.choice(stone))
    lathe('Water basin',[(.57,0),(.57,1.75)],water,48)
    lathe('Sculpted fountain column',[(.56,.56),(.69,.55),(.77,.39),(1.04,.28),(1.31,.28),(1.45,.40),(1.54,.68),(1.64,.72),(1.71,.61),(1.71,.42),(1.54,.30),(1.54,0)],stone[2],24)
    lathe('Upper water',[(1.63,0),(1.63,.57)],water,32)
    lathe('Crystal socket',[(1.7,.34),(1.82,.39),(1.91,.24)],brass,12)
    lathe('Floating crystal',[(1.93,0),(2.14,.22),(2.42,.29),(2.77,0)],ether,6)
    for a in (0,pi/2,pi,pi*1.5):
        tube('Water stream',[(cos(a)*(.59+t*.58),sin(a)*(.59+t*.58),1.65-.99*t*t) for t in [i/18 for i in range(19)]],.024,water)
def lantern():
    setup()
    lathe('Lantern foundation',[(0,.46),(.14,.46),(.22,.38),(.35,.34),(.44,.30)],stone[1],12)
    lathe('Carved column',[(.44,.27),(.6,.30),(1.82,.24),(1.95,.34),(2.06,.40),(2.14,.37)],stone[2],8)
    for i in range(4):
        a=pi/4+i*pi/2;x=.23*cos(a);y=.23*sin(a)
        beam('Bronze cage strut',(x,y,2.13),(x,y,2.91),.045,.045,brass)
    lathe('Cage base',[(2.08,.23),(2.17,.31),(2.22,.27)],iron,8)
    lathe('Ether lantern jewel',[(2.22,0),(2.38,.17),(2.67,.20),(2.84,0)],ether,6)
    lathe('Curved copper hood',[(2.83,.32),(2.94,.37),(3.01,.27),(3.19,.12),(3.26,0)],brass,8)
    lathe('Finial',[(3.18,.055),(3.31,.08),(3.40,0)],brass,8)
def gatehouse():
    setup()
    for cx in (-3.60,3.60):
        lathe('Tower drum',[(0,1.70),(.25,1.80),(.49,1.66),(5.38,1.53),(5.70,1.78),(6.02,1.74)],mortar,24,(cx,0,0))
        for j in range(16):
            r=1.68-j*.009; z=.20+j*.345
            for k in range(16):
                a=(k+.5*(j%2))*pi/8
                o=box('Tower voussoir',(cx+r*cos(a),r*sin(a),z),(.65,.21,.316),rng.choice(stone),.04)
                o.rotation_euler.z=a+pi/2
        lathe('Tower parapet cornice',[(5.38,1.53),(5.55,1.76),(5.78,1.81),(5.96,1.70)],stone[2],24,(cx,0,0))
        for k in range(8):
            a=k*pi/4
            o=box('Merlon',(cx+1.54*cos(a),1.54*sin(a),6.24),(.78,.45,.58),stone[2],.06);o.rotation_euler.z=a+pi/2
        lathe('Curved tower slate roof',[(6.27,1.61),(6.70,1.76),(7.4,1.07),(8.32,.38),(8.72,.04)],roof[1],24,(cx,0,0))
        for z,r in [(6.75,1.70),(7.14,1.35),(7.55,.93),(7.97,.56)]:lathe('Roof circular seam',[(z,r),(z+.07,r*.98)],roof[0],24,(cx,0,0))
        lathe('Bronze finial',[(8.65,.065),(8.9,.14),(9.05,0)],brass,12,(cx,0,0))
        arch('Arrow slit',cx,3.22,.35,1.15,-1.68,iron)
    # True opening, voussoirs and portcullis, no solid box across opening.
    for side in (-1,1):
        x=side*2.20
        box('Gate pier',(x,0,1.53),(.74,2.50,3.06),stone[1],.09)
        for j in range(8):box('Jamb course',(x,-1.30,.22+j*.35),(.83,.17,.33),rng.choice(stone),.045)
    for i in range(14):
        a=i*pi/14;b=(i+1)*pi/14;ri=1.85;ro=2.36;z=3.04
        poly=[(ri*cos(a),z+ri*sin(a)),(ro*cos(a),z+ro*sin(a)),(ro*cos(b),z+ro*sin(b)),(ri*cos(b),z+ri*sin(b))]
        prism('Gate arch blocks',poly,1.22,2.44,stone[i%len(stone)],.03)
    box('Walkway above arch',(0,0,5.61),(5.48,2.50,.41),stone[2],.065)
    for x in (-2.10,-.70,.70,2.10):box('Gate crest merlon',(x,-1.10,6.03),(.80,.50,.64),stone[2],.045)
    for i in range(9):
        x=-1.65+i*.4125;top=3.04+math.sqrt(max(0,1.85**2-x*x))
        beam('Portcullis vertical',(x,-.07,.15),(x,-.07,top),.08,.085,iron)
    for z in (.75,1.60,2.45,3.05):beam('Portcullis cross',(-1.72,-.07,z),(1.72,-.07,z),.075,.085,iron)
def bridge():
    setup()
    # Superfície transitável continua y=0 no RealityKit.
    box('Bridge base',(0,0,-.31),(11.15,4.92,.50),mortar,.045)
    for j in range(13):
        y=-2.24+j*.37
        for i in range(22):
            x=-5.29+i*.49
            box('Bridge deck pavers',(x,y,-.045),(.475,.352,.09),rng.choice(stone),.017)
    for sign in (-1,1):
        y=sign*2.38
        for j in range(3):
            for i in range(18):
                x=-5.27+i*.62
                box('Bridge parapet masonry',(x,y,.16+j*.30),(.60,.44,.286),rng.choice(stone),.04)
        for i in range(12):box('Bridge coping',(-5.06+i*.92,y,.99),(.90,.61,.16),stone[2],.045)
    for x in (-3.65,0,3.65):
        box('Pier core',(x,0,-1.48),(1.12,5.0,2.42),stone[0],.08)
        for sign in (-1,1):
            o=box('Pier buttress',(x,sign*2.62,-1.42),(.84,.75,2.12),stone[1],.05);o.rotation_euler.z=pi/4
    for cx in (-1.83,1.83):
        for i in range(12):
            a=i*pi/12;b=(i+1)*pi/12;ri=1.27;ro=1.59; z=-1.77
            poly=[(cx+ri*cos(a),z+ri*sin(a)),(cx+ro*cos(a),z+ro*sin(a)),(cx+ro*cos(b),z+ro*sin(b)),(cx+ri*cos(b),z+ri*sin(b))]
            prism('Bridge arch',poly,2.46,4.92,stone[i%len(stone)],.023)
def export(name):
    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND/(name+'.blend')))
    bpy.ops.object.select_all(action='SELECT');bpy.context.view_layer.objects.active=next(o for o in bpy.context.selected_objects if o.type=='MESH');bpy.ops.object.convert(target='MESH')
    bpy.ops.object.select_all(action='SELECT');bpy.context.view_layer.objects.active=next(o for o in bpy.context.selected_objects if o.type=='MESH')
    bpy.ops.object.join();o=bpy.context.object;o.name=name
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    import bmesh
    bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free()
    o.data.calc_loop_triangles();n0=len(o.data.loop_triangles)
    bpy.ops.export_scene.gltf(filepath=str(GLB/(name+'.glb')),export_format='GLB',use_selection=True,export_animations=False)
    mod=o.modifiers.new('LOD1','DECIMATE');mod.ratio=.52;bpy.ops.object.modifier_apply(modifier=mod.name)
    o.data.calc_loop_triangles();n1=len(o.data.loop_triangles)
    bpy.ops.export_scene.gltf(filepath=str(GLB/(name+'_lod1.glb')),export_format='GLB',use_selection=True,export_animations=False)
    manifest[name]={'lod0_triangles':n0,'lod1_triangles':n1};print('ASSET',name,n0,n1,flush=True)
for name,fn in [('valdren_026_house',house),('valdren_026_smithy',smithy),('valdren_026_market_teal',lambda:market(False)),('valdren_026_market_red',lambda:market(True)),('valdren_026_fountain',fountain),('valdren_026_lantern',lantern),('valdren_026_gatehouse',gatehouse),('valdren_026_bridge',bridge)]:
    if len(sys.argv[sys.argv.index('--')+1:]) == 1 or name in sys.argv[sys.argv.index('--')+2:]:
        fn();export(name)
if (ROOT/'Documentation/ASSETS_026.json').exists():
    old=json.loads((ROOT/'Documentation/ASSETS_026.json').read_text());old.update(manifest);manifest=old
(ROOT/'Documentation/ASSETS_026.json').write_text(json.dumps(manifest,indent=2))
