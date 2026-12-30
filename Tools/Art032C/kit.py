def attach(o,rig,bone,posed=True):
    world=o.matrix_world.copy()
    if posed:
        delta=rig.matrix_world@rig.pose.bones[bone].matrix@rig.data.bones[bone].matrix_local.inverted()@rig.matrix_world.inverted()
        world=delta.inverted()@world
    o.data.transform(world)
    o.parent=rig
    o.matrix_world=Matrix.Identity(4)
    o.vertex_groups.new(name=bone).add(list(range(len(o.data.vertices))),1,'REPLACE')
    o.modifiers.new('Skin','ARMATURE').object=rig

def shield(small):
    iron=material('Ferro azulado',(.049,.079,.1),.88,.46)
    gold=material('Bronze escovado',(.56,.245,.056),.79,.39)
    wood=material('Nogueira',(.145,.057,.021),0,.75)
    leather=material('Couro oleado',(.088,.032,.015),0,.51)
    enamel=material('Esmalte de Valdren',(.018,.136,.16),.22,.3)
    n=64
    def edge(i,s=1,d=0):
        a=i*tau/n
        x=s*sin(a)*(.235 if small else .309*(.87+.21*cos(a)))
        z=s*cos(a)*(.235 if small else .435)
        return (x,-.121+d+.46*x*x,z)
    for layer,(name,mat,d) in enumerate([('Tampo',enamel,0),('Dorso',wood,.036)]):
        verts=[edge(i,scale,d) for scale in (.001,.25,.5,.75,1) for i in range(n)]
        faces=[]
        for i in range(n*4):
            j=i-i%n+(i+1)%n
            face=(i,j,j+n,i+n)
            faces.append(face if layer==0 else face[::-1])
        o=mesh(name,verts,faces,mat)
        for f in o.data.polygons:f.use_smooth=True
    for s,d,r,m in [(1,.017,.025,iron),(.94,-.005,.009,gold),(.85,-.005,.004,gold),(.95,.038,.008,gold)]:
        pipe('Orla',[edge(i,s,d) for i in range(n)],r,m,True)
    for k in range(14):
        x,y,z=edge(k*n/14,.9,-.008)
        pipe('Rebite',[(x,y,z),(x,y-.008,z)],.009,gold)
    for side in [-1,1]:
        pipe('Fixacao',[(0,-.088,side*.101),(0,.0,side*.101)],.02,iron)
        pipe('Travessa',[(-.16,-.07,side*.105),(0,-.079,side*.105),(.16,-.07,side*.105)],.016,wood)
    pipe('Punho',[(0,0,-.115),(0,0,.115)],.018,leather)
    for k in range(9):
        pipe('Costura',[(.019*cos(a*tau/16),.019*sin(a*tau/16),k*.019-.08) for a in range(16)],.002,gold,True)
    for k in range(4):
        a=k*pi/2
        length=.118 if small else (.266 if k%2 else .174)
        def petal(t):
            x=length*(.16+.84*sin(t/2))
            y=length*.17*sin(t)
            return (x*cos(a)-y*sin(a),-.135,x*sin(a)+y*cos(a))
        pipe('Folha',[petal(tau*i/32) for i in range(33)],.007,gold)
    o=lathe('Umbo',[(0,.082),(.016,.08),(.028,.06),(.052,.043),(.063,.001)],gold)
    o.data.transform(Matrix.Translation((0,-.137,0))@Matrix.Rotation(pi/2,4,'X'))

def equip(key,rig):
    def palm(side):
        return rig.matrix_world@rig.pose.bones['middle_01_'+side].head
    before=set(bpy.context.scene.objects)
    if key!='C':shield(key=='B')
    for o in set(bpy.context.scene.objects)-before:
        o.data.transform(Matrix.Translation(palm('l')+Vector((.025,-.025,-.029)))@Matrix.Rotation(.28,4,'Z'))
        attach(o,rig,'hand_l')
    for o in read('Sword_Bronze'):
        if o.type!='MESH':continue
        o.data.materials.append(material('Aço temperado',(.34,.44,.49),.83,.28))
        for f in o.data.polygons:
            if f.center.z>.055:f.material_index=1
        direction=Vector((-.24,-.87,-.42)).normalized()
        o.matrix_world=Matrix.Translation(palm('r')+Vector((.005,.02,-.02)))@direction.to_track_quat('Z','Y').to_matrix().to_4x4()@Matrix.Translation((0,0,.11))
        attach(o,rig,'hand_r')
    if key!='B':
        verts=[]
        faces=[]
        for j in range(23):
            t=j/22
            for i in range(31):
                u=i/15-1
                verts.append((u*(.176+.16*t),.154+.225*t-.102*u*u*(1-t)+(.009+.019*t)*sin(u*17),1.52-.925*t+.036*u*u*t))
                k=j*31+i
                if i and j: faces.append((k-32,k-31,k,k-1))
        cape=mesh('Capa',verts,faces,material('La de turfa',(.023,.085,.106) if key=='A' else (.21,.035,.018),0,.9))
        cape.data.materials.append(material('Galão',(.49,.29,.07),0,.75))
        for f in cape.data.polygons:
            f.use_smooth=True
            f.material_index=int(f.index%30 in [1,28] or f.index//30==20)
        attach(cape,rig,'spine_03',False)
        cape.modifiers.new('Bainha','SOLIDIFY').thickness=.005
