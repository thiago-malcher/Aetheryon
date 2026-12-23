"""
Aetheryon — Pipeline Automatizado de Modelagem 3D em Blender 4.5 LTS (Python / bpy).
Criador e Diretor: Thiago Malcher.

Fornece utilitários reutilizáveis para:
- Limpeza de cena e unidades métricas
- Materiais PBR Principled BSDF conectados às texturas oficiais (Base Color, Normal, Roughness, Metallic, AO, Emissive)
- Mapeamento UV automatizado (Smart UV / Box projection)
- Modificadores de subdivisão, bevel, decimate (LOD0 / LOD1) e suavização de normais
- Armatures (esqueletos), skinning automático e exportação validada para .blend, .usdz (RealityKit) e .glb (WebGL2)
"""

import os
import math
import bpy
import bmesh
from mathutils import Vector, Euler

PROJECT_ROOT = "/Volumes/Apps/Aetheryon"
ASSETS_ROOT = os.path.join(PROJECT_ROOT, "Assets")
TEXTURES_DIR = os.path.join(ASSETS_ROOT, "Textures")
CC0_TEXTURES_DIR = os.path.join(TEXTURES_DIR, "CC0")
MODELS_DIR = os.path.join(ASSETS_ROOT, "Models")
BLEND_DIR = os.path.join(MODELS_DIR, "Blend")
WEBGLB_DIR = os.path.join(MODELS_DIR, "WebGLB")


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = 'METRIC'
    scene.unit_settings.scale_length = 1.0
    scene.render.fps = 30
    return scene


def ensure_dirs(*paths):
    for p in paths:
        os.makedirs(os.path.dirname(p), exist_ok=True)


def make_pbr_material(
    name,
    texture_set=None,
    base_color=(0.5, 0.5, 0.5, 1.0),
    roughness=0.75,
    metallic=0.05,
    emissive_color=None,
    emissive_strength=0.0,
    uv_scale=(1.0, 1.0),
):
    if name in bpy.data.materials:
        return bpy.data.materials[name]

    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    out.location = (600, 0)

    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (260, 0)
    bsdf.inputs["Base Color"].default_value = base_color
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if emissive_color is not None and emissive_strength > 0:
        bsdf.inputs["Emission Color"].default_value = (*emissive_color[:3], 1.0)
        bsdf.inputs["Emission Strength"].default_value = emissive_strength
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    if texture_set:
        tex_coord = nt.nodes.new("ShaderNodeTexCoord")
        tex_coord.location = (-780, 0)
        mapping = nt.nodes.new("ShaderNodeMapping")
        mapping.location = (-560, 0)
        mapping.inputs["Scale"].default_value = (uv_scale[0], uv_scale[1], 1.0)
        nt.links.new(tex_coord.outputs["UV"], mapping.inputs["Vector"])

        def load_img(suffix, colorspace="sRGB"):
            for base_dir in (CC0_TEXTURES_DIR, TEXTURES_DIR):
                for ext in ("jpg", "png"):
                    path = os.path.join(base_dir, f"{texture_set}_{suffix}.{ext}")
                    if os.path.exists(path):
                        img = bpy.data.images.load(path, check_existing=True)
                        img.colorspace_settings.name = colorspace
                        return img
            return None

        albedo_img = load_img("albedo", "sRGB")
        ao_img = load_img("ao", "Non-Color")
        rough_img = load_img("roughness", "Non-Color")
        metal_img = load_img("metallic", "Non-Color")
        norm_img = load_img("normal", "Non-Color")

        if albedo_img:
            albedo_node = nt.nodes.new("ShaderNodeTexImage")
            albedo_node.image = albedo_img
            albedo_node.location = (-260, 320)
            nt.links.new(mapping.outputs["Vector"], albedo_node.inputs["Vector"])

            if ao_img:
                ao_node = nt.nodes.new("ShaderNodeTexImage")
                ao_node.image = ao_img
                ao_node.location = (-260, 100)
                nt.links.new(mapping.outputs["Vector"], ao_node.inputs["Vector"])

                mix_ao = nt.nodes.new("ShaderNodeMix")
                mix_ao.data_type = 'RGBA'
                mix_ao.blend_type = 'MULTIPLY'
                mix_ao.inputs["Factor"].default_value = 0.65
                mix_ao.location = (20, 260)
                nt.links.new(albedo_node.outputs["Color"], mix_ao.inputs["A"])
                nt.links.new(ao_node.outputs["Color"], mix_ao.inputs["B"])
                nt.links.new(mix_ao.outputs["Result"], bsdf.inputs["Base Color"])
            else:
                nt.links.new(albedo_node.outputs["Color"], bsdf.inputs["Base Color"])

        if rough_img:
            rough_node = nt.nodes.new("ShaderNodeTexImage")
            rough_node.image = rough_img
            rough_node.location = (-260, -140)
            nt.links.new(mapping.outputs["Vector"], rough_node.inputs["Vector"])
            nt.links.new(rough_node.outputs["Color"], bsdf.inputs["Roughness"])

        if metal_img:
            metal_node = nt.nodes.new("ShaderNodeTexImage")
            metal_node.image = metal_img
            metal_node.location = (-260, -360)
            nt.links.new(mapping.outputs["Vector"], metal_node.inputs["Vector"])
            nt.links.new(metal_node.outputs["Color"], bsdf.inputs["Metallic"])

        if norm_img:
            norm_tex = nt.nodes.new("ShaderNodeTexImage")
            norm_tex.image = norm_img
            norm_tex.location = (-260, -580)
            nt.links.new(mapping.outputs["Vector"], norm_tex.inputs["Vector"])
            norm_map = nt.nodes.new("ShaderNodeNormalMap")
            norm_map.inputs["Strength"].default_value = 0.85
            norm_map.location = (20, -540)
            nt.links.new(norm_tex.outputs["Color"], norm_map.inputs["Color"])
            nt.links.new(norm_map.outputs["Normal"], bsdf.inputs["Normal"])

    return mat


def assign_material(obj, mat):
    if obj.data.materials:
        obj.data.materials[0] = mat
    else:
        obj.data.materials.append(mat)


def apply_cubic_uv(obj, scale=0.6):
    """Projeta UVs limpos por caixa (sem distorção) diretamente via bmesh."""
    mesh = obj.data
    bm = bmesh.new()
    bm.from_mesh(mesh)
    uv_layer = bm.loops.layers.uv.verify()
    for face in bm.faces:
        n = face.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in face.loops:
            co = loop.vert.co
            if az >= ax and az >= ay:
                u, v = co.x * scale, co.y * scale
            elif ax >= ay:
                u, v = co.y * scale, co.z * scale
            else:
                u, v = co.x * scale, co.z * scale
            loop[uv_layer].uv = (u, v)
    bm.to_mesh(mesh)
    bm.free()


def add_bevel(obj, width=0.02, segments=2):
    mod = obj.modifiers.new(name="Bevel", type='BEVEL')
    mod.width = width
    mod.segments = segments
    mod.limit_method = 'ANGLE'
    mod.angle_limit = math.radians(32)


def shade_smooth(obj, smooth=True):
    for poly in obj.data.polygons:
        poly.use_smooth = smooth


def create_box(name, size=(1, 1, 1), location=(0, 0, 0), rotation=(0, 0, 0), mat=None, bevel=0.0, uv_scale=0.5):
    mesh = bpy.data.meshes.new(name + "_mesh")
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    bm.to_mesh(mesh)
    bm.free()
    obj.location = location
    obj.rotation_euler = rotation
    if bevel > 0:
        add_bevel(obj, width=bevel, segments=2)
    apply_cubic_uv(obj, scale=uv_scale)
    if mat:
        assign_material(obj, mat)
    return obj


def create_lathe(name, profile, segments=16, location=(0, 0, 0), mat=None, smooth=True, cap_ends=True, uv_scale=1.0):
    """Cria malha torneada suave (colunas, barris, troncos, taças, elmos, copas, cristais)."""
    mesh = bpy.data.meshes.new(name + "_mesh")
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bm = bmesh.new()

    rings = []
    for z, rad in profile:
        r = max(rad, 0.0005)
        ring = []
        for s in range(segments):
            a = (s / segments) * math.tau
            v = bm.verts.new((math.cos(a) * r, math.sin(a) * r, z))
            ring.append(v)
        rings.append(ring)

    for i in range(len(rings) - 1):
        r0, r1 = rings[i], rings[i + 1]
        for s in range(segments):
            sn = (s + 1) % segments
            bm.faces.new((r0[s], r0[sn], r1[sn], r1[s]))

    if cap_ends and len(rings) >= 2:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()

    obj.location = location
    apply_cubic_uv(obj, scale=uv_scale)
    shade_smooth(obj, smooth)
    if mat:
        assign_material(obj, mat)
    return obj


def create_sculpted_sphere(name, radius=(0.5, 0.5, 0.5), location=(0, 0, 0), subdivisions=3, noise_amp=0.0, seed=1, mat=None, smooth=True):
    mesh = bpy.data.meshes.new(name + "_mesh")
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdivisions, radius=1.0)
    for idx, v in enumerate(bm.verts):
        p = v.co
        n = 0.0
        if noise_amp > 0:
            n = (
                math.sin(p.x * 4.3 + seed) * math.cos(p.y * 3.7 - seed * 0.5)
                + math.sin(p.z * 5.1 + seed * 1.3) * 0.5
            ) * noise_amp
        v.co = Vector((
            p.x * radius[0] * (1.0 + n),
            p.y * radius[1] * (1.0 + n),
            p.z * radius[2] * (1.0 + n),
        ))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj.location = location
    apply_cubic_uv(obj, scale=0.8)
    shade_smooth(obj, smooth)
    if mat:
        assign_material(obj, mat)
    return obj


def apply_all_modifiers_on_meshes():
    bpy.ops.object.select_all(action='DESELECT')
    for obj in list(bpy.data.objects):
        if obj.type == 'MESH' and obj.modifiers:
            bpy.context.view_layer.objects.active = obj
            obj.select_set(True)
            for mod in list(obj.modifiers):
                if mod.type == 'ARMATURE':
                    continue
                try:
                    bpy.ops.object.modifier_apply(modifier=mod.name)
                except Exception:
                    pass
            obj.select_set(False)


def export_asset_bundle(
    asset_name,
    category_subdir,
    export_lod1=False,
    lod1_ratio=0.45,
    has_animation=False,
):
    """
    Salva o arquivo-fonte .blend em Assets/Models/Blend/,
    exporta .usdz (RealityKit nativo com texturas embutidas) em Assets/Models/<category_subdir>/,
    exporta .glb (intercâmbio futuro WebGL2) em Assets/Models/WebGLB/,
    e opcionalmente gera LOD1 simplificado (_lod1.usdz).
    """
    apply_all_modifiers_on_meshes()

    blend_path = os.path.join(BLEND_DIR, f"{asset_name}.blend")
    usdz_path = os.path.join(MODELS_DIR, category_subdir, f"{asset_name}.usdz")
    glb_path = os.path.join(WEBGLB_DIR, f"{asset_name}.glb")
    ensure_dirs(blend_path, usdz_path, glb_path)

    # Salva .blend original preservável (com todas as peças separadas e editáveis)
    bpy.ops.wm.save_as_mainfile(filepath=blend_path)

    # Otimização de draw calls: une malhas estáticas em um único objeto multimaterial antes do export USDZ/GLB
    if not has_animation:
        mesh_objs = [o for o in bpy.data.objects if o.type == 'MESH']
        if len(mesh_objs) > 1:
            bpy.ops.object.select_all(action='DESELECT')
            for o in mesh_objs:
                o.select_set(True)
            bpy.context.view_layer.objects.active = mesh_objs[0]
            bpy.ops.object.join()
            bpy.context.view_layer.objects.active.name = asset_name

    # Exporta USDZ nativo para RealityKit (Z-up do Blender -> Y-up automático via USD exporter)
    bpy.ops.wm.usd_export(
        filepath=usdz_path,
        selected_objects_only=False,
        export_animation=has_animation,
        export_materials=True,
        generate_preview_surface=True,
        export_textures=True,
        export_armatures=has_animation,
        export_shapekeys=False,
        export_normals=True,
        export_uvmaps=True,
        triangulate_meshes=True,
        convert_orientation=True,
        export_global_forward_selection='NEGATIVE_Z',
        export_global_up_selection='Y',
    )

    # Exporta GLB de intercâmbio (Three.js / Babylon.js futuro)
    bpy.ops.export_scene.gltf(
        filepath=glb_path,
        export_format='GLB',
        export_texcoords=True,
        export_normals=True,
        export_materials='EXPORT',
        export_animations=has_animation,
        export_skins=has_animation,
        export_yup=True,
    )

    lod1_path = None
    if export_lod1 and not has_animation:
        # Cria versão simplificada LOD1 (Decimate)
        for obj in list(bpy.data.objects):
            if obj.type == 'MESH' and len(obj.data.polygons) > 36:
                mod = obj.modifiers.new(name="LOD1_Decimate", type='DECIMATE')
                mod.ratio = lod1_ratio
        apply_all_modifiers_on_meshes()
        lod1_path = os.path.join(MODELS_DIR, category_subdir, f"{asset_name}_lod1.usdz")
        bpy.ops.wm.usd_export(
            filepath=lod1_path,
            selected_objects_only=False,
            export_animation=False,
            export_materials=True,
            generate_preview_surface=True,
            export_textures=True,
            export_normals=True,
            export_uvmaps=True,
            triangulate_meshes=True,
            convert_orientation=True,
            export_global_forward_selection='NEGATIVE_Z',
            export_global_up_selection='Y',
        )

    tri_count = sum(len(o.data.polygons) for o in bpy.data.objects if o.type == 'MESH')
    print(f"EXPORTED: {asset_name} -> USDZ={os.path.basename(usdz_path)} ({os.path.getsize(usdz_path)//1024}KB) GLB=ok BLEND=ok polys={tri_count}")
    return {"blend": blend_path, "usdz": usdz_path, "glb": glb_path, "lod1": lod1_path}
