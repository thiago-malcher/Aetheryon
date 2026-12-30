"""Arte provisória 032B. Executado pelo gerador 027 com AETH_032B=1."""
from math import exp, sin
gold=material('Valdren brushed brass',(.64,.36,.095),.34,.68)
blue=material('Blued spring steel',(.075,.123,.164),.37,.64)
hide=material('Cordovan',(.115,.034,.018),.61)
ink=material('Walnut',(.038,.015,.009),.7)
for o in list(bpy.context.scene.objects):
    if o.type!='MESH': continue
    n=o.name
    def finish(mat):
        o.data.materials.clear()
        o.data.materials.append(mat)
        for f in o.data.polygons: f.material_index=0
    if n=='Human':
        # Escultura local em repouso, conservando UV e pesos.
        inv=o.matrix_world.inverted()
        for v in o.data.vertices:
            p=o.matrix_world@v.co
            x,y,z=p
            if z<1.65 or y>-.115: continue
            def bell(cx,cz,w,h):
                return exp(-((abs(x)-cx)/w)**2-((z-cz)/h)**2)
            p.x*=1+.075*bell(.04,1.71,.038,.035)
            p.y-=.004*bell(0,1.77,.011,.024)+.003*bell(.047,1.782,.018,.012)+.002*bell(0,1.739,.025,.006)
            v.co=inv@p
    if n.startswith('Human.short'):
        inv=o.matrix_world.inverted()
        for v in o.data.vertices:
            p=o.matrix_world@v.co
            t=max(0,(p.z-1.82)/.105)
            p.z+=t*(.018+.004*sin(310*p.x+50*p.y))
            p.x+=.016*t*t
            v.co=inv@p
    if 'eyebrow' in n: finish(ink)
    if n.startswith(('Armor_','HipTasset','KneePoleyn','GuardianFrontTabard')):
        if 'Leather' in n or 'Boots' in n: finish(hide)
        elif 'Gambeson' in n or 'Tabard' in n: finish(fabric)
        else: finish(blue)
        o.data.materials.append(gold)
        o.data.materials.append(hide)
        for f in o.data.polygons:
            x,y,z=o.matrix_world@f.center
            if 'Boots' in n or 'Greaves' in n:
                if .23<z<.38: f.material_index=2
                if .207<z<.227 or .369<z<.39: f.material_index=1
            elif 'Gloves' in n:
                if 1.09<z<1.106: f.material_index=1
            elif 'Tabard' in n:
                if abs(x)>.095 or z<.66: f.material_index=1
            elif 'Gorget' in n:
                if any(abs(z-h)<.011 for h in (1.64,)):
                    f.material_index=1
    if n.startswith(('ChestRivet','GuardianBeltBuckle','CloakClasp','Shield025Bronze','Shield025Ether')): finish(gold)
    if n=='GuardianBelt': finish(hide)
    if n=='GuardianCloak':
        o.data.materials.clear()
        o.data.materials.append(fabric)
        o.data.materials.append(trim)
        for f in o.data.polygons: f.material_index=int(f.center.z<.53)
        for v in o.data.vertices:
            v.co.y+=.014*sin(v.co.x*48)*(1.6-v.co.z)
    if n.startswith('Shield025') and 'Grip' not in n:
        bevel=o.modifiers.new('Rolled edge','BEVEL')
        bevel.width=.004
        bevel.segments=3

# Rosácea facetada de oito raios no peitoral. Mesma referência de osso nos nove clipes.
bpy.context.scene.world=None
assert 'spine_02' in rig.data.bones
verts=[(0,-.238,1.392)]
for i in range(16):
    a=i*math.pi/8
    r=.092 if i%4==0 else (.071 if i%2==0 else .032)
    verts.append((r*math.cos(a),-.212+.012*math.cos(a)**2,1.392+r*math.sin(a)))
mesh=bpy.data.meshes.new('Rosa de Valdren')
mesh.from_pydata(verts,[],[(0,i+1,(i+1)%16+1) for i in range(16)])
mesh.update()
rose=bpy.data.objects.new('ValdrenRose',mesh)
bpy.context.collection.objects.link(rose)
mesh.materials.append(gold)
rose.vertex_groups.new(name='spine_02').add(list(range(17)),1,'REPLACE')
rose.parent=rig
rose.matrix_parent_inverse=rig.matrix_world.inverted()
rose.modifiers.new('Peitoral','ARMATURE').object=rig
print('BASE_TRIANGLES',sum(len(f.vertices)-2 for o in bpy.context.scene.objects if o.type=='MESH' for f in o.data.polygons))

# Variação intercambiável para a mesma mão. O importador pode consolidar
# partes skinned, então o conjunto é composto antes de exportar o clipe.
if os.getenv('AETH_BUCKLER') == '1':
    bronze=material('Hammered bronze',(.47,.22,.055),.36,.62)
    for o in list(bpy.context.scene.objects):
        if o.name.startswith('Shield025') and 'Grip' not in o.name:
            bpy.data.objects.remove(o,do_unlink=True)
    normal=Vector((.56,-.83,0)).normalized()
    right=Vector((0,0,1)).cross(normal)
    center=Vector((.56,-.39,1.105))
    v=[]
    faces=[]
    for k,(radius,depth) in enumerate([(.244,0),(.244,.034),(.219,.046),(.211,.037),(.09,.055),(.079,.07),(.056,.10),(.015,.115)]):
        for i in range(32):
            a=i*math.pi/16
            v.append(center+normal*depth+radius*(math.cos(a)*right+Vector((0,0,math.sin(a)))))
            if k:
                j=(k-1)*32
                b=(i+1)%32
                faces.append((j+i,j+b,j+b+32,j+i+32))
    faces.extend([tuple(reversed(range(32))),tuple(range(224,256))])
    mesh=bpy.data.meshes.new('Broquel')
    mesh.from_pydata(v,[],faces)
    mesh.update()
    obj=bpy.data.objects.new('BroquelValdren',mesh)
    bpy.context.collection.objects.link(obj)
    mesh.materials.append(bronze)
    mesh.materials.append(blue)
    for f in mesh.polygons: f.material_index=int(96<=f.index<128 or f.index==224)
    obj.vertex_groups.new(name='hand_l').add(list(range(len(v))),1,'REPLACE')
    obj.parent=rig
    obj.matrix_parent_inverse=rig.matrix_world.inverted()
    obj.modifiers.new('Mão esquerda','ARMATURE').object=rig
