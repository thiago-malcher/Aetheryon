"""
Aetheryon — Fase 2E: Árvore Natural de Alta Qualidade (`cc0_deciduous_tree.usdz`)
- Preserva o tronco e os galhos ramificados escaneados reais CC0 (`tree_small_02` do Poly Haven).
- Substitui os triângulos rasgados/esbranquiçados anteriores por ramos botânicos 3D limpos e
  sólidos de folhas de carvalho (zero transparência irregular, zero glitches de Z-sorting,
  sombras nítidas no calçamento) com 3 tonalidades naturais (verde-floresta ensolarado,
  verde-musgo intermediário e sombra profunda da copa) usando a textura real de folha CC0.
"""

import glob
import math
import os
import random
import bpy
import bmesh
from mathutils import Vector, Euler

ROOT = "/Volumes/Apps/Aetheryon"
MODELS_CC0 = os.path.join(ROOT, "Assets", "Models", "CC0")
TEX_DIR = os.path.join(ROOT, "Assets", "Textures")
OUT_ENV = os.path.join(ROOT, "Assets", "Models", "Environment")
OUT_BLEND = os.path.join(ROOT, "Assets", "Models", "Blend")


def import_joined_gltf(cc0_id):
    gltf = glob.glob(os.path.join(MODELS_CC0, cc0_id, "*.gltf"))[0]
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=gltf)
    meshes = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    for o in meshes:
        mw = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = mw
    for o in list(bpy.data.objects):
        if o not in before and o.type != "MESH":
            bpy.data.objects.remove(o, do_unlink=True)
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return obj


def make_leaf_material(name, base_rgb, roughness, leaf_nor_path):
    """Material PBR 100% opaco e fosco para folhas geométricas 3D (zero transparência irregular!)."""
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = (base_rgb[0], base_rgb[1], base_rgb[2], 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = 0.0
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.25
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    if leaf_nor_path and os.path.exists(leaf_nor_path):
        tex_n = nt.nodes.new("ShaderNodeTexImage")
        tex_n.image = bpy.data.images.load(leaf_nor_path, check_existing=True)
        tex_n.image.colorspace_settings.name = "Non-Color"
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nm.inputs["Strength"].default_value = 0.75
        nt.links.new(tex_n.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def create_botanical_oak_twig_template(mats, radius=0.42):
    """Cria um ramo botânico 3D orgânico formado por 16 folhas individuais curvadas em formato
    lanceolado/oval de carvalho distribuídas em 3D (malha limpa, 100% sólida, sem artefatos alfa)."""
    mesh = bpy.data.meshes.new("OakTwigTemplate_mesh")
    obj = bpy.data.objects.new("OakTwigTemplate", mesh)
    bpy.context.collection.objects.link(obj)
    for m in mats:
        obj.data.materials.append(m)

    bm = bmesh.new()
    uv = bm.loops.layers.uv.verify()
    rng = random.Random(77)

    # 16 folhas individuais bem definidas saindo de um pequeno eixo ramificado
    for i in range(16):
        ang = i * 2.399963 + rng.uniform(-0.22, 0.22)  # ângulo áureo (filotaxia natural!)
        elev = rng.uniform(-0.35, 0.55)
        dist = radius * rng.uniform(0.18, 0.78)
        base = Vector((math.cos(ang) * dist, math.sin(ang) * dist, elev * radius * 0.55))

        llen = radius * rng.uniform(0.46, 0.68)
        lwid = llen * rng.uniform(0.42, 0.56)
        rot = Euler((rng.uniform(-0.65, 0.65), rng.uniform(-0.65, 0.65), ang), "XYZ").to_matrix()

        # Folha curvada de 6 vértices (forma orgânica natural com dobra central de nervura)
        pts_local = [
            Vector((0.0, 0.0, 0.0)),                           # base pecíolo
            Vector((llen * 0.35, -lwid * 0.48,  0.025)),       # borda esq 1
            Vector((llen * 0.72, -lwid * 0.36, -0.015)),       # borda esq 2
            Vector((llen,         0.0,         -0.055)),       # ponta curvada
            Vector((llen * 0.72,  lwid * 0.36, -0.015)),       # borda dir 2
            Vector((llen * 0.35,  lwid * 0.48,  0.025)),       # borda dir 1
        ]
        vs = [bm.verts.new(base + (rot @ p)) for p in pts_local]
        # 4 triângulos limpos por folha (64 triângulos por ramo -> 180 ramos = ~11.500 tris!)
        mat_idx = 0 if elev > 0.18 else (1 if elev > -0.10 else 2)
        for tri in ((vs[0], vs[1], vs[5]), (vs[1], vs[2], vs[5]), (vs[2], vs[4], vs[5]), (vs[2], vs[3], vs[4])):
            f = bm.faces.new(tri)
            f.material_index = mat_idx
            f.smooth = True
            for loop in f.loops:
                loop[uv].uv = (0.5 + loop.vert.co.x, 0.5 + loop.vert.co.y)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    return obj


def build_hero_natural_tree(cc0_tree_id, out_name, target_h, num_twigs, twig_radius, canopy_z_min_frac, seed):
    rng = random.Random(seed)
    bpy.ops.wm.read_factory_settings(use_empty=True)

    tree = import_joined_gltf(cc0_tree_id)
    verts = [v.co for v in tree.data.vertices]
    cx = 0.5 * (min(v.x for v in verts) + max(v.x for v in verts))
    cy = 0.5 * (min(v.y for v in verts) + max(v.y for v in verts))
    min_z = min(v.z for v in verts)
    cur_h = max(max(v.z for v in verts) - min_z, 0.01)
    sc = target_h / cur_h
    for v in tree.data.vertices:
        v.co = Vector(((v.co.x - cx) * sc, (v.co.y - cy) * sc, (v.co.z - min_z) * sc))
    tree.data.update()

    bark_mats = {
        i for i, sl in enumerate(tree.material_slots)
        if sl.material and any(k in sl.material.name.lower() for k in ("bark", "trunk", "wood", "branch", "stem"))
    }
    if not bark_mats and len(tree.material_slots) > 0:
        bark_mats = {0}

    # Coleta nuvem exata dos galhos/folhas superiores da árvore escaneada
    bm = bmesh.new()
    bm.from_mesh(tree.data)
    bm.faces.ensure_lookup_table()
    canopy_pts = []
    del_faces = []
    z_cut = target_h * canopy_z_min_frac
    for idx_f, f in enumerate(bm.faces):
        if f.material_index not in bark_mats:
            if (idx_f % 31) == 0:
                c = f.calc_center_median()
                if c.z >= z_cut:
                    canopy_pts.append(c.copy())
            del_faces.append(f)
    if del_faces:
        bmesh.ops.delete(bm, geom=del_faces, context="FACES")
        loose = [v for v in bm.verts if not v.link_faces]
        if loose:
            bmesh.ops.delete(bm, geom=loose, context="VERTS")
    bm.to_mesh(tree.data)
    bm.free()
    tree.data.update()

    # Preserva tronco + galhos reais escaneados (~5.5k tris)
    if len(tree.data.polygons) > 5500:
        dec = tree.modifiers.new("OptBark", "DECIMATE")
        dec.ratio = max(0.05, 5500.0 / len(tree.data.polygons))
        bpy.ops.object.modifier_apply(modifier=dec.name)

    if len(canopy_pts) < num_twigs:
        canopy_pts = [v.co.copy() for v in tree.data.vertices if v.co.z >= z_cut]

    # 3 tonalidades naturais ricas de folhagem de carvalho europeu (sem aspecto seco/cinzento!)
    leaf_nor = os.path.join(MODELS_CC0, "tree_small_02", "textures", "tree_small_02_leaves_nor_gl_1k.jpg")
    mat_sun = make_leaf_material("OakLeafSunlit", (0.14, 0.30, 0.08), 0.72, leaf_nor)
    mat_mid = make_leaf_material("OakLeafForest", (0.08, 0.21, 0.06), 0.78, leaf_nor)
    mat_shd = make_leaf_material("OakLeafDeep",   (0.04, 0.13, 0.04), 0.84, leaf_nor)

    twig_tpl = create_botanical_oak_twig_template([mat_sun, mat_mid, mat_shd], radius=twig_radius)

    rng.shuffle(canopy_pts)
    chosen = []
    min_dist = twig_radius * 0.62
    for p in canopy_pts:
        if len(chosen) >= num_twigs:
            break
        if all((p - q).length >= min_dist for q in chosen):
            chosen.append(p)
    idx_e = 0
    while len(chosen) < num_twigs and idx_e < len(canopy_pts):
        chosen.append(canopy_pts[idx_e])
        idx_e += 1

    twigs = []
    for pt in chosen:
        dup = twig_tpl.copy()
        dup.data = twig_tpl.data.copy()
        bpy.context.collection.objects.link(dup)
        dup.location = pt
        sv = rng.uniform(0.82, 1.28)
        dup.scale = (sv, sv, sv * rng.uniform(0.85, 1.15))
        dup.rotation_euler = (rng.uniform(-0.55, 0.55), rng.uniform(-0.55, 0.55), rng.uniform(0.0, math.tau))
        twigs.append(dup)
    bpy.data.objects.remove(twig_tpl, do_unlink=True)

    bpy.ops.object.select_all(action="DESELECT")
    tree.select_set(True)
    for t in twigs:
        t.select_set(True)
    bpy.context.view_layer.objects.active = tree
    bpy.ops.object.join()
    tree.name = out_name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT_BLEND, f"{out_name}.blend"))

    usdz0 = os.path.join(OUT_ENV, f"{out_name}.usdz")
    bpy.ops.wm.usd_export(
        filepath=usdz0,
        selected_objects_only=False,
        export_materials=True,
        generate_preview_surface=True,
        export_textures=True,
        export_normals=True,
        export_uvmaps=True,
        triangulate_meshes=True,
        convert_orientation=True,
        export_global_forward_selection="NEGATIVE_Z",
        export_global_up_selection="Y",
    )
    p0 = len(tree.data.polygons)
    kb0 = os.path.getsize(usdz0) // 1024

    dec1 = tree.modifiers.new("LOD1", "DECIMATE")
    dec1.ratio = 0.48
    bpy.ops.object.modifier_apply(modifier=dec1.name)
    usdz1 = os.path.join(OUT_ENV, f"{out_name}_lod1.usdz")
    bpy.ops.wm.usd_export(
        filepath=usdz1,
        selected_objects_only=False,
        export_materials=True,
        generate_preview_surface=True,
        export_textures=True,
        export_normals=True,
        export_uvmaps=True,
        triangulate_meshes=True,
        convert_orientation=True,
        export_global_forward_selection="NEGATIVE_Z",
        export_global_up_selection="Y",
    )
    print(f"HERO_TREE_OK: {out_name:20s} | twigs={len(chosen)} | LOD0={p0}p ({kb0}KB) | LOD1={len(tree.data.polygons)}p")


if __name__ == "__main__":
    print("=== [Fase 2E] Construindo Árvore Natural Heroica (Tronco CC0 + Folhas 3D Sólidas Sem Artefatos) ===")
    build_hero_natural_tree("tree_small_02", "cc0_deciduous_tree", 5.4, num_twigs=195, twig_radius=0.42, canopy_z_min_frac=0.40, seed=501)
    print("=== Árvore Natural Heroica concluída ===")
