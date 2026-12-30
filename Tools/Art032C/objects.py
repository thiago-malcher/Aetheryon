"""Oficina de Valdren, lote provisório. Após -- indicar os nomes dos objetos em choices."""
from pathlib import Path
exec(Path(__file__).with_name('studio.py').read_text())
exec(Path(__file__).with_name('kit.py').read_text())

def stock():
    global iron,copper,stone,water,gold
    iron=material('Ferro patinado',(.038,.063,.076),.81,.48)
    copper=material('Cobre queimado',(.28,.091,.031),.75,.42)
    gold=material('Bronze brunido',(.53,.29,.07),.78,.36)
    stone=material('Calcario de Valdren',(.44,.39,.29),0,.79)
    water=material('Agua',(.016,.154,.185),.15,.225)
def circle(name,r,z,thick,mat):
    pipe(name,[(r*cos(tau*i/48),r*sin(tau*i/48),z) for i in range(48)],thick,mat,True)
def radial(name,number,points,w,mat):
    for j in range(number):
        a=tau*j/number
        pipe(name,[(r*cos(a+turn),r*sin(a+turn),z) for r,z,turn in points],w,mat)

def lamp(arcane):
    lathe('Pe de fundicao',[(0,.001),(0,.186),(.026,.188),(.045,.161),(.059,.142),(.081,.154),(.093,.163),(.11,.001)],iron)
    circle('Aro',.154,.066,.009,gold)
    lathe('Chapeu vazado',[(.47,.001),(.47,.205),(.487,.21),(.503,.18),(.518,.145),(.57,.085),(.615,.058),(.626,.001)],copper,12)
    circle('Beiral',.202,.477,.012,iron)
    pipe('Alca',[(.082*cos(i*tau/32),0,.699+.086*sin(i*tau/32)) for i in range(32)],.012,iron,True)
    if arcane:
        for side in (-1,1):
            radial('Folha forjada',5,[(.147+.054*sin(t*pi/26),.09+.39*t/26,.39*side*sin(t*pi/26)) for t in range(27)],.009,gold)
        for h in [.108,.46]:circle('Selo',.151,h,.009,copper)
        core=material('Vidro de Eter',(.013,.36,.42),.38,.16,1.6)
        body=lathe('Gema lapidada',[(.14,.001),(.212,.074),(.246,.093),(.3,.072),(.404,.018),(.44,.001)],core,9)
        for f in body.data.polygons:f.use_smooth=False
        radial('Filigrana',6,[(.009,.134,0),(.084,.212,.12),(.098,.247,.23),(.076,.309,.39),(.021,.404,.55)],.003,gold)
        for i in range(2):
            ring=lathe('Orbita',[(-.003,.112),(.003,.113)],material('Fio'+str(i),(.11,.85,.76),.12,.23,2),48)
            ring.data.transform(Matrix.Translation((0,0,.265))@Matrix.Rotation((i*2-1)*.57,4,'X'))
    else:
        radial('Montante',6,[(.137,.09,0),(.18,.48,0)],.011,iron)
        lathe('Vidro soprado',[(.098,.134),(.471,.176)],material('Vidro',(.72,.69,.48),0,.16,0,.14),6)
        lathe('Reservatorio',[(.1,.105),(.138,.088),(.16,.039),(.189,.018)],gold)
        for h in [.112,.441]:circle('Aro',.143 if h<.2 else .18,h,.006,gold)
        radial('Grade',6,[(.146,.11,0),(.165,.28,.52),(.181,.44,0)],.004,copper)
def brazier():
    lathe('Cuba',[(.38,.001),(.41,.12),(.48,.247),(.61,.352),(.639,.35),(.639,.31),(.527,.22),(.459,.001)],iron)
    radial('Patas',4,[(.31,.018,0),(.265,.048,0),(.182,.31,0),(.244,.476,0),(.365,.628,0),(.385,.722,0)],.024,copper)
    for r,z in [(.244,.48),(.351,.625),(.215,.248)]:circle('Aro',r,z,.018,gold)
    coal=material('Carvao',(.026,.012,.008),0,.94)
    for i in range(11):
        a=i*2.4
        pipe('Lenha',[(.222*cos(a),.222*sin(a),.57),(.09*sin(a),-.09*cos(a),.69)],.048,coal)
def fountain():
    lathe('Tanque',[(0,.001),(0,1.13),(.087,1.16),(.143,1.05),(.365,1.055),(.395,1.116),(.47,1.119),(.494,1.09),(.492,.936),(.422,.919),(.157,.896),(.157,.001)],stone,32)
    for r,h in [(1.055,.184),(1.064,.33),(.295,.59)]:circle('Friso',r,h,.012,copper)
    lathe('Pilar',[(.18,.378),(.478,.376),(.572,.306),(.67,.196),(.91,.161),(.97,.398),(1.047,.543),(1.123,.539),(1.136,.484),(1.062,.414),(1.062,.001)],stone)
    lathe('Pinha',[(1.072,.12),(1.154,.16),(1.198,.109),(1.312,.08),(1.451,.001)],copper,12)
    for r,h in [(.53,1.06),(.134,1.173)]:circle('Orla',r,h,.014,gold)
    for k in range(2):
        r,z=(.922,.422) if not k else (.481,1.104)
        lathe('Ondas',[(z+.006*sin(i*.78),r*(1-i/84)) for i in range(85)],water,80)
    radial('Queda',8,[(.451+.303*t/24,1.113+.175*t/24-.875*(t/24)**2,0) for t in range(25)],.021,water)
    for i in range(8):
        a=i*tau/8
        for r in [.066,.117]:
            pipe('Espuma',[(.747*cos(a)+r*cos(t*tau/32),.747*sin(a)+r*sin(t*tau/32),.433) for t in range(32)],.004,material('Bolhas',(.287,.693,.61),0,.2),True)
def place(name,xyz=(0,0,0),rot=0,scale=1):
    objs=read(name)
    for o in objs:
        if not o.parent:
            o.matrix_world=Matrix.Translation(xyz)@Matrix.Rotation(rot,4,'Z')@Matrix.Scale(scale,4)@o.matrix_world
    return objs
def house():
    for side in [-1,1]:
        for x in [-2,0,2]:
            if side==-1 and not x:
                place('Wall_Plaster_Door_Round',(0,-2,0))
                place('DoorFrame_Round_WoodDark',(0,-2,0))
                place('Door_2_Round',(-.54,-2.04,0))
            else:
                place('Wall_UnevenBrick_Window_Wide_Round',(x,2*side,0),0 if side<0 else pi)
                place('Window_Wide_Round1',(x,2*side,0),0 if side<0 else pi)
        for y in [-1,1]:place('Wall_UnevenBrick_Straight',(3*side,y,0),pi/2*side)
    roof=place('Roof_RoundTiles_4x4',(0,0,3.24))[0]
    roof.scale.x*=1.32
    lime=material('Cal de concha',(.61,.459,.271),0,.81)
    glass=material('Vitral',(.62,.26,.043),.1,.25,.74)
    oak=material('Carvalho',(.134,.059,.027),0,.75)
    for side in [-1,1]:
        y=side*2.019
        gable=mesh('Oitao',[(-3.08,y,3.06),(3.08,y,3.06),(0,y,6.54)],[(0,1,2)],lime)
        gable.modifiers.new('Parede','SOLIDIFY').thickness=.14
        for x in [-2,0,2]:
            mesh('Vitral',[(x+u,side*1.74,h) for u,h in [(-.66,.99),(.66,.99),(.66,2.7),(-.66,2.7)]],[(0,1,2,3)] if side<0 else [(3,2,1,0)],glass)
        for x in [-2,-1,0,1,2]:
            pipe('Enxaimel',[(x,y*1.05,3.09),(x,y*1.05,6.36-abs(x)*1.1)],.091,oak)
        for sign in [-1,1]:
            pipe('Trave',[(0,y*1.05,3.14),(sign*1.4,y*1.05,4.61)],.082,oak)
        pipe('Frechal',[(-2.68,y*1.05,3.59),(2.68,y*1.05,3.59)],.091,oak)
    place('Prop_Chimney',(1.75,.45,4.15))
    for x in [-2.97,-1.01,1.01,2.97]:
        pipe('Pilar',[(x,-2.11,0),(x,-2.11,3.23)],.109,copper)
        for z in [.22,2.84]:
            pipe('Ferro',[(x,-2.11,z),(x,-2.11,z+.09)],.127,iron)
    for s in [-1,1]:
        pipe('Mao francesa',[(s*(1.02+.87*sin(t*pi/32)),-2.14,2.32+.76*(1-cos(t*pi/32))) for t in range(17)],.065,copper)
def garden():
    place('CommonTree_3',(0,0,0),.37,.614)
    for k in range(13):
        a=k*2.4
        r=.42+.11*k
        place(['Fern_1','Bush_Common_Flowers','Grass_Wispy_Short','Flower_3_Group'][k%4],(r*cos(a),r*sin(a),0),a,.396+.128*sin(k))
def paving():
    for i in range(-5,3):
        for j in range(-4,5):place('Floor_UnevenBrick',(2*i,2*j,-.014),(i+2*j)%4*pi/2)
def blade():
    for o in place('Sword_Bronze'):
        if o.type=='MESH':
            o.data.materials.append(material('Aco',(.34,.44,.49),.83,.28))
            for f in o.data.polygons:
                if f.center.z>.055:f.material_index=1
def grove():
    # Massa de fundo limitada ao estúdio, construída com dois portes de árvore.
    rng=random.Random(32)
    turf=material('Musgo',(.097,.146,.046),0,.93)
    verts=[]
    faces=[]
    for i in range(43):
        for j in range(43):
            x,y=j-21,i-21
            border=max(0,min(1,max(abs(y)-7,-x-7)))
            verts.append((x,y,-.18+border*(.47+.32*sin(.54*x+.78*y))))
            k=i*43+j
            if i*j:faces.append((k-44,k-43,k,k-1))
    mesh('Terraco',verts,faces,turf)
    for i in range(12):
        x,y=(-7.6+rng.uniform(-.8,.8),i*2.15-8) if i<7 else ((i-7)*2.6-6.8,8.3)
        place('CommonTree_'+str(1+i%4),(x,y,0),rng.random()*tau,rng.uniform(.47,.96))
    for i in range(34):
        x,y=(-5.9+rng.uniform(-.85,.45),i*.72-7) if i<20 else (rng.uniform(-4.1,4.1),rng.uniform(1.76,2.34))
        if abs(x)<1.18:continue
        place(['Fern_1','Bush_Common','Grass_Wispy_Short','Bush_Common_Flowers'][i%4],(x,y,0),i,rng.uniform(.24,.63))
def shore():
    for i in range(27):
        y=i*.69-9
        x=.19*sin(y*1.2)+.17*cos(y*2.3)
        place('Rock_Medium_'+str(1+i%3),(x,y,-.2),i*1.34,.36+.08*sin(i))
        if i%2==0:place('Grass_Wispy_Short',(-.31+x,y,0),i,.5)
def stream():
    verts=[]
    faces=[]
    for i in range(149):
        for j in range(56):
            x=j*.13
            y=(i-74)*.169
            verts.append((x,y,.019*sin(7*x+2*y+sin(2*y))+.016*cos(6*y-3*x)+.008*sin(18*y+x)))
            k=i*56+j
            if i*j:faces.append((k-57,k-56,k,k-1))
    o=mesh('Rio',verts,faces,water)
    for f in o.data.polygons:f.use_smooth=True
choices={'jardim':grove,'margem':shore,'rio':stream,'lanterna':lambda:lamp(False),'eter':lambda:lamp(True),'braseiro':brazier,'fonte':fountain,'bau':lambda:place('Chest_Wood'),'barril':lambda:place('Barrel'),'espada':blade,'escudo':lambda:shield(False),'broquel':lambda:shield(True),'casa':house,'bosque':garden,'piso':paving}
for key in sys.argv[sys.argv.index('--')+1:]:
    reset()
    stock()
    choices[key]()
    bpy.context.view_layer.update()
    export(key)
