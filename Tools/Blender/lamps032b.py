"""Propostas originais provisórias para o alpendre e a cabeceira da ponte."""
import bpy
from pathlib import Path
from math import sin,cos,tau
from mathutils import Vector
root=Path.cwd()
bpy.ops.wm.read_factory_settings(use_empty=True)
def mat(name,c,metal=0,glow=0,alpha=1):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF')
    for key,value in [('Base Color',(*c,1)),('Metallic',metal),('Roughness',.34),('Emission Color',(*c,1)),('Emission Strength',glow),('Alpha',alpha)]:
        p.inputs[key].default_value=value
    return m
brass=mat('Bronze',(.54,.25,.053),.78)
iron=mat('Ferro',(.055,.082,.087),.8)
glass=mat('Vidro',(.96,.67,.25),0,0,.16)
fire=mat('Chama',(1,.23,.012),0,6)
ether=mat('Eter',(.015,.72,.64),0,3)
def surface(material,rows):
    start=len(vertices)
    for j,row in enumerate(rows):
        n=len(row)
        vertices.extend(row)
        if j:
            for i in range(n):
                k=start+n*j+i
                l=start+n*j+(i+1)%n
                faces.append((k-n,l-n,l,k))
                materials.append(material)
def turn(m,profile,n=32,bend=0):
    surface(m,[[(r*cos(tau*i/n)+bend*(h-profile[0][0])**2,r*sin(tau*i/n),h) for i in range(n)] for h,r in profile])
for magic,name,z in [(False,'pavio',1.62),(True,'gota',2.95)]:
    vertices,faces,materials=[],[],[]
    turn(iron,[(-z,0),(-z,.19),(.09-z,.19),(.13-z,.13),(.35-z,.106),(.44-z,.065),(-.55,.045),(-.46,.082),(-.39,.074),(-.29,.19),(-.26,0)])
    for h,r in [(.12-z,.154),(.4-z,.09),(-.48,.084),(-.32,.18),(-.255,.224),(.269,.258),(.418,.073)]:
        turn(brass,[(h-.022,r*.8),(h-.015,r),(h+.012,r),(h+.022,.7*r)])
    turn(iron,[(-.31,0),(-.3,.205),(-.26,.23),(-.235,.21),(-.23,0)])
    turn(iron,[(.24,0),(.24,.28),(.27,.28),(.29,.23),(.33,.14),(.395,.07),(.47,.04),(.56,0)])
    for i in range(6):
        rows=[]
        for j in range(25):
            t=j/24
            a=tau*i/6+(.45*sin(t*tau) if magic else 0)
            r=.185+.059*t+(.082*sin(t*tau/2) if magic else 0)
            rows.append([((r+.017*cos(b))*cos(a)-.013*sin(b)*sin(a),(r+.017*cos(b))*sin(a)+.013*sin(b)*cos(a),t*.52-.25) for b in [k*tau/8 for k in range(8)]])
        surface(brass if magic else iron,rows)
    if magic:
        turn(ether,[(-.19,0),(-.14,.085),(-.085,.115),(-.035,.119),(.025,.102),(.103,.05),(.206,0)])
    else:
        turn(glass,[(-.23,.176),(.24,.23)],6)
        turn(brass,[(-.23,.11),(-.16,.085),(-.14,.027),(-.116,.018),(-.116,0)])
        turn(fire,[(-.12,0),(-.105,.048),(-.065,.071),(-.03,.073),(.035,.052),(.095,.026),(.17,0)],bend=.65)
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata([(x,y,h+z) for x,y,h in vertices],[],faces)
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    for m in dict.fromkeys(materials): mesh.materials.append(m)
    for f,m in zip(mesh.polygons,materials):
        f.material_index=mesh.materials.find(m.name)
        f.use_smooth=m!=glass
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.ops.wm.usd_export(filepath=str(root/f'Assets/Models/Art032/{name}032b.usdz'),selected_objects_only=True,convert_orientation=True,export_global_forward_selection='NEGATIVE_Z',export_global_up_selection='Y',triangulate_meshes=True)
    obj.location=(.42 if magic else -.42,0,-z)
scene=bpy.context.scene
scene.world=bpy.data.worlds.new('Sky')
scene.world.color=(.115,.16,.21)
bpy.ops.object.light_add(type='AREA',location=(-1,-2,2))
bpy.context.object.data.energy=285
bpy.context.object.data.size=2
bpy.ops.object.camera_add(location=(.35,-2.7,.18))
scene.camera=bpy.context.object
scene.camera.rotation_euler=(-scene.camera.location).to_track_quat('-Z','Y').to_euler()
scene.render.engine='CYCLES'
scene.cycles.samples=8
scene.render.filepath=str(root/'Documentation/Captures/F032B/lanternas-blender.png')
bpy.ops.render.render(write_still=True)
