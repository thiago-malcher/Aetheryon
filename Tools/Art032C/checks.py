from mathutils.bvhtree import BVHTree

def check(key):
    # Solo e interseções de triângulos em espaço global. Contato exige revisão humana.
    out=[]
    for frame in [1,6,11,16,21,26,31]:
        bpy.context.scene.frame_set(frame)
        deps=bpy.context.evaluated_depsgraph_get()
        trees={}
        for o in bpy.context.scene.objects:
            if o.type!='MESH':continue
            if not any(k in o.name.lower() for k in ['superhero','capa','sword','_body','_legs','boots','punho','tampo','dorso','bracer','pauldron']):continue
            ev=o.evaluated_get(deps)
            coords=[ev.matrix_world@v.co for v in ev.data.vertices]
            if 'Boots' in o.name:out.append([frame,'sole_z_m',round(min(v.z for v in coords),4)])
            trees[o.name]=BVHTree.FromPolygons(coords,[p.vertices[:] for p in ev.data.polygons])
        for a,x in trees.items():
            for b,y in trees.items():
                if a<b:
                    overlaps=x.overlap(y)
                    if overlaps:out.append([frame,a,b,len(overlaps)])
    (shots.parent/(key+'-contatos.json')).write_text(json.dumps(out,indent=1))
    bpy.context.scene.frame_set(1)
