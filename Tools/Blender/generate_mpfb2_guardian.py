"""
Aetheryon — Fase 2D (v0.2.3): Guardião Anatômico Real com MPFB2 + Armadura Medieval Forjada
Ajustada ao Corpo + Capa em Lã CC0 + Armas 3D Reais CC0 (antique_estoc e kite_shield).

- Abandona 100% primitivas geométricas para corpo/rosto/membros.
- Utiliza malha humana anatômica real do MPFB2 (19k vértices, rosto, mãos com 5 dedos),
  pele humana realista (MAKESKIN), olhos, sobrancelhas, cílios e cabelo do pacote CC0 oficial.
- Armadura medieval extraída e esculpida diretamente sobre a anatomia do MPFB2 com pesos de
  deformação preservados no esqueleto `game_engine` (53 ossos) — ajuste anatômico perfeito.
- Textura PBR dedicada de aço medieval forjado/escovado liso (sem chapa industrial).
- Renderiza captura diagnóstica isolada no Blender (`guardian_blender_v0.2.3.png`) usando
  `valdren_day_cc0.hdr` para comparação direta lado a lado com o RealityKit.
"""

import glob
import math
import os
import sys
import bpy
import bmesh
import numpy as np
from mathutils import Vector, Matrix, Euler

ROOT = "/Volumes/Apps/Aetheryon"
TEX_DIR = os.path.join(ROOT, "Assets", "Textures")
TEX_CC0 = os.path.join(TEX_DIR, "CC0")
MODELS_CC0 = os.path.join(ROOT, "Assets", "Models", "CC0")
OUT_CHARS = os.path.join(ROOT, "Assets", "Models", "Characters")
OUT_BLEND = os.path.join(ROOT, "Assets", "Models", "Blend")
OUT_WEBGLB = os.path.join(ROOT, "Assets", "Models", "WebGLB")
CAPTURES_DIR = os.path.join(ROOT, "Documentation", "Captures")
HDRI_DAY = os.path.join(ROOT, "Assets", "Lighting", "valdren_day_cc0.hdr")

for d in (TEX_DIR, OUT_CHARS, OUT_BLEND, OUT_WEBGLB, CAPTURES_DIR):
    os.makedirs(d, exist_ok=True)


def save_np_image(filepath, arr_rgba, is_srgb=True):
    """Salva array float32 (H, W, 4) [0..1] como PNG usando bpy.data.images."""
    h, w, _ = arr_rgba.shape
    img = bpy.data.images.new(os.path.basename(filepath), width=w, height=h, alpha=True)
    img.colorspace_settings.name = "sRGB" if is_srgb else "Non-Color"
    img.pixels.foreach_set(arr_rgba.astype(np.float32).ravel())
    img.filepath_raw = filepath
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def generate_clean_medieval_steel_and_gambeson_textures():
    """Gera texturas PBR 1024x1024 de aço medieval forjado/escovado liso (sem padrão industrial)
    e tecido acolchoado (gambeson) medieval escuro."""
    steel_alb = os.path.join(TEX_DIR, "forged_armor_steel_albedo.png")
    steel_nor = os.path.join(TEX_DIR, "forged_armor_steel_normal.png")
    steel_rgh = os.path.join(TEX_DIR, "forged_armor_steel_roughness.png")
    gamb_alb = os.path.join(TEX_DIR, "gambeson_dark_albedo.png")
    gamb_nor = os.path.join(TEX_DIR, "gambeson_dark_normal.png")
    gamb_rgh = os.path.join(TEX_DIR, "gambeson_dark_roughness.png")

    if all(os.path.exists(p) for p in (steel_alb, steel_nor, steel_rgh, gamb_alb, gamb_nor, gamb_rgh, os.path.join(TEX_DIR, "valdren_wool_teal_albedo.png"))) and False:
        return

    rng = np.random.default_rng(2026)
    N = 512
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32) / N

    # --- 1. Aço medieval temperado LISO e orgânico (zero grade senoidal repetitiva!) ---
    # Ruído orgânico de baixa frequência (2D FFT-like via múltiplas oitavas suaves não-alinhadas)
    forge_var = (
        0.40 * np.sin((xx * 1.7 + yy * 2.3) * math.tau + 0.4)
        + 0.35 * np.cos((xx * 2.9 - yy * 1.9) * math.tau + 1.1)
        + 0.25 * np.sin((xx * 4.3 + yy * 3.7) * math.tau + 2.2)
    ) * 0.5 + 0.5

    # Micro-grão isotrópico sutil (sem linhas ou quadrados periódicos)
    grain = rng.normal(0.0, 1.0, (N, N)).astype(np.float32)
    grain_smooth = 0.25 * (grain + np.roll(grain, 1, axis=0) + np.roll(grain, 1, axis=1) + np.roll(grain, -1, axis=0))
    grain_smooth = np.clip(grain_smooth * 0.12 + 0.5, 0.0, 1.0)

    # Alguns riscos finos aleatórios de batalha
    scratches = np.clip((rng.uniform(0.0, 1.0, (N, N)).astype(np.float32) - 0.992) * 55.0, 0.0, 1.0)
    for s in (1, 2, 3):
        scratches = np.maximum(scratches, np.roll(np.roll(scratches, s, axis=0), s * 2, axis=1) * 0.68)

    # Albedo aço prata-escuro temperado liso (#7A828E)
    val = 0.46 + 0.06 * forge_var + 0.04 * (grain_smooth - 0.5) + 0.14 * scratches
    alb = np.ones((N, N, 4), dtype=np.float32)
    alb[:, :, 0] = np.clip(val * 0.95, 0.0, 1.0)
    alb[:, :, 1] = np.clip(val * 0.98, 0.0, 1.0)
    alb[:, :, 2] = np.clip(val * 1.04, 0.0, 1.0)
    save_np_image(steel_alb, alb, is_srgb=True)

    # Roughness acetinado realista de armadura medieval (0.34 .. 0.50)
    rgh_v = np.clip(0.38 + 0.08 * (1.0 - forge_var) - 0.10 * scratches, 0.28, 0.54)
    rgh = np.ones((N, N, 4), dtype=np.float32)
    rgh[:, :, 0] = rgh[:, :, 1] = rgh[:, :, 2] = rgh_v
    save_np_image(steel_rgh, rgh, is_srgb=False)

    # Normal map ultra-sutil (apenas micro-riscos e variação suave, zero textura quadriculada)
    hmap = 0.008 * forge_var - 0.022 * scratches
    dx = (np.roll(hmap, -1, axis=1) - np.roll(hmap, 1, axis=1)) * 12.0
    dy = (np.roll(hmap, -1, axis=0) - np.roll(hmap, 1, axis=0)) * 12.0
    nz = np.ones_like(dx)
    inv = 1.0 / np.sqrt(dx * dx + dy * dy + nz * nz)
    nor = np.ones((N, N, 4), dtype=np.float32)
    nor[:, :, 0] = (-dx * inv) * 0.5 + 0.5
    nor[:, :, 1] = (dy * inv) * 0.5 + 0.5
    nor[:, :, 2] = (nz * inv) * 0.5 + 0.5
    save_np_image(steel_nor, nor, is_srgb=False)

    # --- 2. Gambeson medieval acolchoado escuro (losangos de costura) ---
    u = (xx + yy) * 18.0
    v = (xx - yy) * 18.0
    quilt = np.minimum(np.abs(np.sin(u * math.pi)), np.abs(np.sin(v * math.pi)))
    quilt = np.power(np.clip(quilt, 0.0, 1.0), 0.42)
    weave = 0.5 + 0.5 * np.sin(xx * math.tau * 96.0) * np.sin(yy * math.tau * 96.0)

    gv = 0.11 + 0.06 * quilt + 0.015 * weave
    galb = np.ones((N, N, 4), dtype=np.float32)
    galb[:, :, 0] = gv * 0.92
    galb[:, :, 1] = gv * 0.98
    galb[:, :, 2] = gv * 1.06
    save_np_image(gamb_alb, galb, is_srgb=True)

    grgh_v = np.clip(0.76 + 0.14 * (1.0 - quilt), 0.65, 0.95)
    grgh = np.ones((N, N, 4), dtype=np.float32)
    grgh[:, :, 0] = grgh[:, :, 1] = grgh[:, :, 2] = grgh_v
    save_np_image(gamb_rgh, grgh, is_srgb=False)

    gh = 0.06 * quilt + 0.008 * weave
    gdx = (np.roll(gh, -1, axis=1) - np.roll(gh, 1, axis=1)) * 14.0
    gdy = (np.roll(gh, -1, axis=0) - np.roll(gh, 1, axis=0)) * 14.0
    ginv = 1.0 / np.sqrt(gdx * gdx + gdy * gdy + 1.0)
    gnor = np.ones((N, N, 4), dtype=np.float32)
    gnor[:, :, 0] = (-gdx * ginv) * 0.5 + 0.5
    gnor[:, :, 1] = (gdy * ginv) * 0.5 + 0.5
    gnor[:, :, 2] = (1.0 * ginv) * 0.5 + 0.5
    save_np_image(gamb_nor, gnor, is_srgb=False)
    # --- 3. Lã pesada azul-petróleo de Valdren (a partir da luminância da wool_cc0 CC0) ---
    teal_wool_alb = os.path.join(TEX_DIR, "valdren_wool_teal_albedo.png")
    wool_src = os.path.join(TEX_CC0, "wool_cc0_albedo.jpg")
    if os.path.exists(wool_src):
        src_img = bpy.data.images.load(wool_src, check_existing=True)
        w_s, h_s = src_img.size
        pix = np.empty(w_s * h_s * 4, dtype=np.float32)
        src_img.pixels.foreach_get(pix)
        pix = pix.reshape((h_s, w_s, 4))
        lum = np.clip(0.299 * pix[:, :, 0] + 0.587 * pix[:, :, 1] + 0.114 * pix[:, :, 2], 0.0, 1.0)
        # Normaliza contraste do tecido e aplica azul-petróleo real de Valdren (#0C4F57)
        lum_norm = np.clip(0.55 + (lum - lum.mean()) * 1.4, 0.25, 1.15)
        out_w = np.ones_like(pix)
        out_w[:, :, 0] = np.clip(lum_norm * 0.06, 0.0, 1.0)
        out_w[:, :, 1] = np.clip(lum_norm * 0.34, 0.0, 1.0)
        out_w[:, :, 2] = np.clip(lum_norm * 0.39, 0.0, 1.0)
        save_np_image(teal_wool_alb, out_w, is_srgb=True)
        bpy.data.images.remove(src_img)
    print("GENERATED_CLEAN_STEEL_GAMBESON_AND_TEAL_WOOL_PBR_OK")


def load_img(path, colorspace="sRGB"):
    img = bpy.data.images.load(path, check_existing=True)
    try:
        img.colorspace_settings.name = colorspace
    except Exception:
        pass
    return img


def make_pbr_mat(name, albedo_path=None, normal_path=None, rough_path=None,
                 tint=(1, 1, 1, 1), metallic=0.0, roughness=0.5, uv_scale=(1.0, 1.0), normal_strength=0.8):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = tint
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    tc = nt.nodes.new("ShaderNodeTexCoord")
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (uv_scale[0], uv_scale[1], 1.0)
    nt.links.new(tc.outputs["UV"], mp.inputs["Vector"])

    if albedo_path and os.path.exists(albedo_path):
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = load_img(albedo_path, "sRGB")
        nt.links.new(mp.outputs["Vector"], tex.inputs["Vector"])
        if tint != (1, 1, 1, 1):
            mix = nt.nodes.new("ShaderNodeMix")
            mix.data_type = "RGBA"
            mix.blend_type = "MULTIPLY"
            mix.inputs["Factor"].default_value = 1.0
            mix.inputs["B"].default_value = tint
            nt.links.new(tex.outputs["Color"], mix.inputs["A"])
            nt.links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])
        else:
            nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])

    if rough_path and os.path.exists(rough_path):
        tex_r = nt.nodes.new("ShaderNodeTexImage")
        tex_r.image = load_img(rough_path, "Non-Color")
        nt.links.new(mp.outputs["Vector"], tex_r.inputs["Vector"])
        nt.links.new(tex_r.outputs["Color"], bsdf.inputs["Roughness"])

    if normal_path and os.path.exists(normal_path):
        tex_n = nt.nodes.new("ShaderNodeTexImage")
        tex_n.image = load_img(normal_path, "Non-Color")
        nt.links.new(mp.outputs["Vector"], tex_n.inputs["Vector"])
        nmap = nt.nodes.new("ShaderNodeNormalMap")
        nmap.inputs["Strength"].default_value = normal_strength
        nt.links.new(tex_n.outputs["Color"], nmap.inputs["Color"])
        nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])

    return mat


def simplify_mpfb_material_for_usdz(obj, tint=None, roughness=None, is_alpha_cutout=False):
    """Garante que os materiais do MPFB2 (pele, olhos, sobrancelhas, cabelo) usem
    Principled BSDF puro com imagens diretas para máxima fidelidade na exportação USDZ -> RealityKit."""
    for slot in obj.material_slots:
        mat = slot.material
        if not mat or not mat.use_nodes:
            continue
        nt = mat.node_tree
        # Encontra primeira textura de cor difusa no grafo do material MPFB2
        diff_img = None
        norm_img = None
        for node in nt.nodes:
            if node.type == "TEX_IMAGE" and node.image:
                nlow = (node.name + " " + node.image.name).lower()
                if "norm" in nlow or "bump" in nlow:
                    norm_img = node.image
                elif diff_img is None:
                    diff_img = node.image
        if diff_img is None:
            continue
        nt.nodes.clear()
        out = nt.nodes.new("ShaderNodeOutputMaterial")
        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = diff_img
        try:
            diff_img.colorspace_settings.name = "sRGB"
        except Exception:
            pass
        if tint is not None:
            mix = nt.nodes.new("ShaderNodeMix")
            mix.data_type = "RGBA"
            mix.blend_type = "MULTIPLY"
            mix.inputs["Factor"].default_value = 1.0
            mix.inputs["B"].default_value = tint
            nt.links.new(tex.outputs["Color"], mix.inputs["A"])
            nt.links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])
        else:
            nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])

        if is_alpha_cutout:
            nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
            mat.blend_method = "CLIP" if hasattr(mat, "blend_method") else "OPAQUE"

        if roughness is not None:
            bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = 0.0
        if "Specular IOR Level" in bsdf.inputs:
            bsdf.inputs["Specular IOR Level"].default_value = 0.35

        if norm_img is not None:
            tn = nt.nodes.new("ShaderNodeTexImage")
            tn.image = norm_img
            try:
                norm_img.colorspace_settings.name = "Non-Color"
            except Exception:
                pass
            nm = nt.nodes.new("ShaderNodeNormalMap")
            nm.inputs["Strength"].default_value = 0.6
            nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
            nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])


def delete_helper_verts(human):
    """Remove vértices auxiliares do MakeHuman (HelperGeometry, JointCubes) mantendo apenas o corpo humano real."""
    for mod in list(human.modifiers):
        if mod.type == "MASK":
            human.modifiers.remove(mod)

    helper_groups = {
        g.index for g in human.vertex_groups
        if g.name in ("HelperGeometry", "JointCubes") or g.name.startswith("helper-") or g.name.startswith("joint-")
    }
    bm = bmesh.new()
    bm.from_mesh(human.data)
    deform = bm.verts.layers.deform.active
    to_del = []
    if deform:
        for v in bm.verts:
            d = v[deform]
            if any(gi in d and d[gi] > 0.1 for gi in helper_groups):
                to_del.append(v)
    if to_del:
        bmesh.ops.delete(bm, geom=to_del, context="VERTS")
    bm.to_mesh(human.data)
    bm.free()
    human.data.update()


def extract_armor_shell(name, source_human, rig, bone_names, mat, offset=0.012, thickness=0.012,
                        z_min=None, z_max=None, y_max=None, x_abs_min=None, smooth_iters=3,
                        keel_strength=0.0):
    """Duplica a malha anatômica real do MPFB2 (mantendo pesos exatos do esqueleto game_engine),
    mantém apenas os polígonos pertencentes aos ossos especificados, expande anatomicamente
    para fora e aplica Solidify + escultura sutil — ajuste perfeito de armadura medieval."""
    mesh_copy = source_human.data.copy()
    obj = bpy.data.objects.new(name, mesh_copy)
    bpy.context.collection.objects.link(obj)
    obj.matrix_world = source_human.matrix_world.copy()
    if obj.data.shape_keys:
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.shape_key_remove(all=True, apply_mix=True)
    # Copia vertex groups exatamente com mesmos índices
    for vg in source_human.vertex_groups:
        obj.vertex_groups.new(name=vg.name)

    target_gids = {obj.vertex_groups[b].index for b in bone_names if b in obj.vertex_groups}

    bm = bmesh.new()
    bm.from_mesh(mesh_copy)
    deform = bm.verts.layers.deform.active
    keep_verts = set()
    for v in bm.verts:
        co = v.co
        if z_min is not None and co.z < z_min:
            continue
        if z_max is not None and co.z > z_max:
            continue
        if y_max is not None and co.y > y_max:
            continue
        if x_abs_min is not None and abs(co.x) < x_abs_min:
            continue
        if deform:
            w_sum = sum(v[deform].get(gid, 0.0) for gid in target_gids)
            if w_sum >= 0.35:
                keep_verts.add(v)

    # Expande 1 anel de vizinhos para bordas suaves
    del_verts = [v for v in bm.verts if v not in keep_verts]
    if del_verts:
        bmesh.ops.delete(bm, geom=del_verts, context="VERTS")

    # Remove faces isoladas ou ilhas minúsculas
    bm.verts.ensure_lookup_table()
    bm.normal_update()

    # Expande ao longo da normal anatômica + crista medieval (keel) na couraça
    for v in bm.verts:
        v.co += v.normal * offset
        if keel_strength > 0.0 and v.co.y < -0.02:
            # Crista frontal sutil de couraça medieval gótica
            ridge = math.exp(-((v.co.x / 0.11) ** 2))
            v.co.y -= keel_strength * ridge

    if smooth_iters > 0:
        # Suavização especial mais forte nas bordas livres para eliminar serrilhado de recorte
        boundary_v = [v for v in bm.verts if v.is_boundary]
        for _ in range(smooth_iters + 3):
            if boundary_v:
                bmesh.ops.smooth_vert(bm, verts=boundary_v, factor=0.55, use_axis_x=True, use_axis_y=True, use_axis_z=True)
        for _ in range(smooth_iters):
            bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=0.38, use_axis_x=True, use_axis_y=True, use_axis_z=True)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh_copy)
    bm.free()
    mesh_copy.update()

    # Suaviza shading
    for p in mesh_copy.polygons:
        p.use_smooth = True

    # Aplica Solidify (espessura real de placa de aço) antes do skinning final
    if thickness > 0.0:
        sol = obj.modifiers.new("Solidify", "SOLIDIFY")
        sol.thickness = thickness
        sol.offset = 1.0
        sol.use_rim = True
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=sol.name)

    # UV projection limpa para texturas PBR de aço/couro
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.cube_project(cube_size=0.45)
    bpy.ops.object.mode_set(mode="OBJECT")

    obj.data.materials.clear()
    obj.data.materials.append(mat)

    obj.parent = rig
    arm_mod = obj.modifiers.new("Armature", "ARMATURE")
    arm_mod.object = rig
    return obj


def create_draped_cape_and_tabard(rig, human_dims, mat_wool, mat_gold, mat_leather, mat_steel):
    """Cria gorgerim de aço, capa medieval drapeada em lã azul-petróleo, broches nos ombros,
    cinturão em couro CC0 com tassets laterais de aço e tabardo frontal."""
    h = human_dims[2]
    created = []

    # 0. Gorgerim (colarinho medieval em aço forjado) posicionado exatamente na base do osso neck_01
    neck_bone = rig.data.bones["neck_01"]
    neck_base = rig.matrix_world @ neck_bone.head_local
    gor_z = neck_base.z
    gor_y = neck_base.y
    bm_g = bmesh.new()
    segs_g = 32
    rings = [
        (gor_z - 0.11, 0.225, 0.160),
        (gor_z - 0.06, 0.175, 0.132),
        (gor_z - 0.01, 0.112, 0.102),
        (gor_z + 0.035, 0.094, 0.090),
    ]
    g_rings = []
    for rz, rx_g, ry_g in rings:
        g_rings.append([bm_g.verts.new((math.cos(i * math.tau / segs_g) * rx_g, math.sin(i * math.tau / segs_g) * ry_g + gor_y, rz)) for i in range(segs_g)])
    uv_g = bm_g.loops.layers.uv.verify()
    for ri in range(len(g_rings) - 1):
        for i in range(segs_g):
            j = (i + 1) % segs_g
            f = bm_g.faces.new((g_rings[ri][i], g_rings[ri][j], g_rings[ri + 1][j], g_rings[ri + 1][i]))
            f.smooth = True
            for loop in f.loops:
                loop[uv_g].uv = (i / segs_g * 2.0, ri / 3.0)
    bmesh.ops.recalc_face_normals(bm_g, faces=bm_g.faces)
    gor_mesh = bpy.data.meshes.new("Armor_Gorget_mesh")
    bm_g.to_mesh(gor_mesh)
    bm_g.free()
    gor_obj = bpy.data.objects.new("Armor_Gorget", gor_mesh)
    bpy.context.collection.objects.link(gor_obj)
    sol_g = gor_obj.modifiers.new("Solidify", "SOLIDIFY")
    sol_g.thickness = 0.014
    sol_g.offset = 1.0
    bpy.ops.object.select_all(action="DESELECT")
    gor_obj.select_set(True)
    bpy.context.view_layer.objects.active = gor_obj
    bpy.ops.object.modifier_apply(modifier=sol_g.name)
    # Aplica cubo UV + normais limpas APÓS o Solidify para que o aço forjado brilhe igual no Blender e no RealityKit!
    bpy.ops.object.select_all(action="DESELECT")
    gor_obj.select_set(True)
    bpy.context.view_layer.objects.active = gor_obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.uv.cube_project(cube_size=0.45)
    bpy.ops.object.mode_set(mode="OBJECT")
    for p in gor_obj.data.polygons:
        p.use_smooth = True
    gor_obj.data.materials.append(mat_steel)
    vg_gor = gor_obj.vertex_groups.new(name="spine_03")
    vg_gor.add(list(range(len(gor_obj.data.vertices))), 1.0, "REPLACE")
    gor_obj.parent = rig
    gor_obj.modifiers.new("Armature", "ARMATURE").object = rig
    created.append(gor_obj)

    # 1. Capa drapeada em tecido pesado (caimento orgânico desde os ombros até as panturrilhas)
    cape_mesh = bpy.data.meshes.new("GuardianCloak_mesh")
    cape_obj = bpy.data.objects.new("GuardianCloak", cape_mesh)
    bpy.context.collection.objects.link(cape_obj)
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.verify()
    rows, cols = 18, 14
    grid = []
    z_top = h * 0.825
    z_bot = h * 0.16
    for r in range(rows + 1):
        t = r / rows
        z = z_top - t * (z_top - z_bot)
        w = 0.44 + t * 0.40
        # Começa bem atrás das escápulas (y = +0.165) e flui suavemente para trás (+0.34)
        y_base = 0.165 + t * 0.18 + math.sin(t * math.pi) * 0.04
        row = []
        for c in range(cols + 1):
            u = (c / cols) * 2.0 - 1.0
            # Dobras verticais orgânicas assimétricas de lã pesada
            pleat = (math.cos(u * math.pi * 3.5) * 0.032 + math.sin(u * math.pi * 6.0) * 0.010) * (0.20 + 0.80 * t)
            wrap = (u * u) * 0.095 * (1.0 - t * 0.55)
            v = bm.verts.new((u * w * 0.5, y_base - wrap + pleat, z))
            row.append(v)
        grid.append(row)
    for r in range(rows):
        for c in range(cols):
            f = bm.faces.new((grid[r][c], grid[r][c + 1], grid[r + 1][c + 1], grid[r + 1][c]))
            f.smooth = True
            for loop in f.loops:
                co = loop.vert.co
                loop[uv_layer].uv = (co.x * 2.2 + 0.5, co.z * 2.2)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(cape_mesh)
    bm.free()

    sol = cape_obj.modifiers.new("Solidify", "SOLIDIFY")
    sol.thickness = 0.014
    bpy.ops.object.select_all(action="DESELECT")
    cape_obj.select_set(True)
    bpy.context.view_layer.objects.active = cape_obj
    bpy.ops.object.modifier_apply(modifier=sol.name)

    cape_obj.data.materials.append(mat_wool)
    # Pesos suaves: topo preso a spine_03, meio spine_02/spine_01, base pelvis
    vg_s3 = cape_obj.vertex_groups.new(name="spine_03")
    vg_s2 = cape_obj.vertex_groups.new(name="spine_02")
    vg_pel = cape_obj.vertex_groups.new(name="pelvis")
    for v in cape_obj.data.vertices:
        t = np.clip((z_top - v.co.z) / max(z_top - z_bot, 0.01), 0.0, 1.0)
        if t < 0.35:
            vg_s3.add([v.index], 1.0 - t, "REPLACE")
            vg_s2.add([v.index], t, "REPLACE")
        elif t < 0.70:
            k = (t - 0.35) / 0.35
            vg_s2.add([v.index], 1.0 - k * 0.6, "REPLACE")
            vg_pel.add([v.index], k * 0.6, "REPLACE")
        else:
            vg_pel.add([v.index], 0.85, "REPLACE")
            vg_s2.add([v.index], 0.15, "REPLACE")
    cape_obj.parent = rig
    cape_obj.modifiers.new("Armature", "ARMATURE").object = rig
    created.append(cape_obj)

    # 2. Cinturão de couro largo + fivela dourada + tabardo curto frontal em lã azul-petróleo
    belt_z = h * 0.565
    bm_b = bmesh.new()
    segs = 28
    rx, ry = 0.195, 0.155
    ring_lo = [bm_b.verts.new((math.cos(i * math.tau / segs) * rx, math.sin(i * math.tau / segs) * ry, belt_z - 0.042)) for i in range(segs)]
    ring_hi = [bm_b.verts.new((math.cos(i * math.tau / segs) * rx * 0.98, math.sin(i * math.tau / segs) * ry * 0.98, belt_z + 0.042)) for i in range(segs)]
    uv_b = bm_b.loops.layers.uv.verify()
    for i in range(segs):
        j = (i + 1) % segs
        f = bm_b.faces.new((ring_lo[i], ring_lo[j], ring_hi[j], ring_hi[i]))
        f.smooth = True
        for loop in f.loops:
            loop[uv_b].uv = (i / segs * 4.0, (loop.vert.co.z - belt_z) * 8.0)
    bmesh.ops.recalc_face_normals(bm_b, faces=bm_b.faces)
    belt_mesh = bpy.data.meshes.new("GuardianBelt_mesh")
    bm_b.to_mesh(belt_mesh)
    bm_b.free()
    belt_obj = bpy.data.objects.new("GuardianBelt", belt_mesh)
    bpy.context.collection.objects.link(belt_obj)
    sol_b = belt_obj.modifiers.new("Solidify", "SOLIDIFY")
    sol_b.thickness = 0.018
    sol_b.offset = 1.0
    bpy.ops.object.select_all(action="DESELECT")
    belt_obj.select_set(True)
    bpy.context.view_layer.objects.active = belt_obj
    bpy.ops.object.modifier_apply(modifier=sol_b.name)
    belt_obj.data.materials.append(mat_leather)
    vg_b = belt_obj.vertex_groups.new(name="pelvis")
    vg_b.add(list(range(len(belt_obj.data.vertices))), 1.0, "REPLACE")
    belt_obj.parent = rig
    belt_obj.modifiers.new("Armature", "ARMATURE").object = rig
    created.append(belt_obj)

    # Fivela dourada + broches dos ombros
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, -(ry + 0.018), belt_z))
    buckle = bpy.context.active_object
    buckle.name = "GuardianBeltBuckle"
    buckle.scale = (0.085, 0.025, 0.092)
    bpy.ops.object.transform_apply(scale=True)
    bev = buckle.modifiers.new("Bevel", "BEVEL")
    bev.width = 0.008
    bev.segments = 2
    bpy.ops.object.modifier_apply(modifier=bev.name)
    buckle.data.materials.append(mat_gold)
    vg_bk = buckle.vertex_groups.new(name="pelvis")
    vg_bk.add(list(range(len(buckle.data.vertices))), 1.0, "REPLACE")
    buckle.parent = rig
    buckle.modifiers.new("Armature", "ARMATURE").object = rig
    created.append(buckle)

    # Tabardo frontal discreto (apenas painel frontal caindo do cinturão até os joelhos, sem envolver pernas)
    tab_mesh = bpy.data.meshes.new("GuardianFrontTabard_mesh")
    tab_obj = bpy.data.objects.new("GuardianFrontTabard", tab_mesh)
    bpy.context.collection.objects.link(tab_obj)
    bm_t = bmesh.new()
    uv_t = bm_t.loops.layers.uv.verify()
    tr, tc_n = 10, 6
    tgrid = []
    for r in range(tr + 1):
        t = r / tr
        z = (belt_z - 0.03) - t * 0.44
        w = 0.17 + t * 0.05
        y = -(ry + 0.020) - t * 0.045
        row = []
        for c in range(tc_n + 1):
            u = (c / tc_n) * 2.0 - 1.0
            curve = (u * u) * 0.022
            pleat = math.cos(u * math.pi * 2.0) * 0.008 * t
            row.append(bm_t.verts.new((u * w * 0.5, y + curve - pleat, z)))
        tgrid.append(row)
    for r in range(tr):
        for c in range(tc_n):
            f = bm_t.faces.new((tgrid[r][c], tgrid[r + 1][c], tgrid[r + 1][c + 1], tgrid[r][c + 1]))
            f.smooth = True
            for loop in f.loops:
                loop[uv_t].uv = (loop.vert.co.x * 3.0 + 0.5, loop.vert.co.z * 3.0)
    bmesh.ops.recalc_face_normals(bm_t, faces=bm_t.faces)
    bm_t.to_mesh(tab_mesh)
    bm_t.free()
    sol_t = tab_obj.modifiers.new("Solidify", "SOLIDIFY")
    sol_t.thickness = 0.009
    bpy.ops.object.select_all(action="DESELECT")
    tab_obj.select_set(True)
    bpy.context.view_layer.objects.active = tab_obj
    bpy.ops.object.modifier_apply(modifier=sol_t.name)
    tab_obj.data.materials.append(mat_wool)
    vg_t = tab_obj.vertex_groups.new(name="pelvis")
    vg_t.add(list(range(len(tab_obj.data.vertices))), 1.0, "REPLACE")
    tab_obj.parent = rig
    tab_obj.modifiers.new("Armature", "ARMATURE").object = rig
    created.append(tab_obj)

    # 3. Frisos em bronze envelhecido + rebites 3D na couraça, broches de capa e tassets articulados nos quadris!
    def add_rigged_part(name_p, mesh_fn, bone_name, mat_p):
        obj_p = mesh_fn()
        obj_p.name = name_p
        obj_p.data.materials.clear()
        obj_p.data.materials.append(mat_p)
        vg_p = obj_p.vertex_groups.new(name=bone_name)
        vg_p.add(list(range(len(obj_p.data.vertices))), 1.0, "REPLACE")
        obj_p.parent = rig
        obj_p.modifiers.new("Armature", "ARMATURE").object = rig
        created.append(obj_p)
        return obj_p

    # Broches dourados prendendo a capa sobre a clavícula + friso metálico na gola do gorgerim
    for side_s, sx_s in (("L", 1.0), ("R", -1.0)):
        def make_clasp(sx=sx_s):
            bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.028, depth=0.016, location=(sx * 0.145, -0.092, gor_z - 0.042), rotation=(math.radians(72), 0, sx * -0.25))
            return bpy.context.active_object
        add_rigged_part(f"CloakClasp_{side_s}", make_clasp, "spine_03", mat_gold)

        # Tassets articulados (3 lâminas curvas de aço com borda em bronze protegendo os quadris/coxas!)
        for ti in range(3):
            tz = belt_z - 0.095 - ti * 0.095
            tw = 0.155 - ti * 0.014
            def make_tasset(sx=sx_s, z0=tz, w0=tw):
                bpy.ops.mesh.primitive_cube_add(size=1.0, location=(sx * 0.178, -0.068 + ti * 0.008, z0), rotation=(0.08, sx * -0.14, sx * 0.42))
                ob = bpy.context.active_object
                ob.scale = (w0, 0.024, 0.084)
                bpy.ops.object.transform_apply(scale=True)
                bv = ob.modifiers.new("Bevel", "BEVEL")
                bv.width = 0.006
                bv.segments = 2
                bpy.ops.object.modifier_apply(modifier=bv.name)
                bpy.ops.object.mode_set(mode="EDIT")
                bpy.ops.mesh.select_all(action="SELECT")
                bpy.ops.uv.cube_project(cube_size=0.45)
                bpy.ops.object.mode_set(mode="OBJECT")
                return ob
            add_rigged_part(f"HipTasset_{side_s}_{ti}", make_tasset, "thigh_l" if sx_s > 0 else "thigh_r", mat_steel)

        # Joelheiras esculpidas (poleyns) com rebite em bronze
        knee_b = rig.data.bones["calf_l" if sx_s > 0 else "calf_r"]
        knee_pos = rig.matrix_world @ knee_b.head_local
        def make_poleyn(kp=knee_pos):
            bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=8, radius=0.072, location=(kp.x, kp.y - 0.055, kp.z + 0.01))
            ob = bpy.context.active_object
            ob.scale = (0.95, 0.65, 1.15)
            bpy.ops.object.transform_apply(scale=True)
            for p in ob.data.polygons:
                p.use_smooth = True
            bpy.ops.object.mode_set(mode="EDIT")
            bpy.ops.mesh.select_all(action="SELECT")
            bpy.ops.uv.cube_project(cube_size=0.45)
            bpy.ops.object.mode_set(mode="OBJECT")
            return ob
        add_rigged_part(f"KneePoleyn_{side_s}", make_poleyn, "calf_l" if sx_s > 0 else "calf_r", mat_steel)

    # Friso central em bronze + rebites na frente da couraça
    for ri in range(5):
        rz = belt_z + 0.10 + ri * 0.085
        def make_rivet(z0=rz):
            bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=6, radius=0.010, location=(0.0, -0.172, z0))
            return bpy.context.active_object
        add_rigged_part(f"ChestRivet_{ri}", make_rivet, "spine_02", mat_gold)

    return created


def attach_cc0_weapons(rig):
    """Importa e acopla os modelos 3D reais CC0 do Poly Haven (`antique_estoc` e `kite_shield`)
    com matrizes mundiais aplicadas e alinhados exatamente aos ossos `hand_r` e `lowerarm_l`."""
    attached = []

    # 1. Espada medieval real (antique_estoc CC0) acoplada à mão direita (`hand_r`)
    estoc_gltf = glob.glob(os.path.join(MODELS_CC0, "antique_estoc", "*.gltf"))[0]
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=estoc_gltf)
    new_objs = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    # Assa a matriz mundial em cada malha antes de limpar parentesco glTF
    for o in new_objs:
        mw = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = mw
    bpy.ops.object.select_all(action="DESELECT")
    for o in new_objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = new_objs[0]
    if len(new_objs) > 1:
        bpy.ops.object.join()
    sword = bpy.context.view_layer.objects.active
    sword.name = "GuardianEstocSword"
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    dec = sword.modifiers.new("Decimate", "DECIMATE")
    dec.ratio = 0.35
    bpy.ops.object.modifier_apply(modifier=dec.name)

    # Identifica eixo principal da lâmina (maior extensão)
    verts = [v.co.copy() for v in sword.data.vertices]
    mins = Vector((min(v.x for v in verts), min(v.y for v in verts), min(v.z for v in verts)))
    maxs = Vector((max(v.x for v in verts), max(v.y for v in verts), max(v.z for v in verts)))
    spans = maxs - mins
    major_axis = int(np.argmax([spans.x, spans.y, spans.z]))
    length = max(spans[major_axis], 0.01)

    # Centraliza e move eixo maior para +Y (guarda perto da origem, ponta em +Y)
    center = (mins + maxs) * 0.5
    # Checa qual metade tem guarda mais larga
    lo_w = max((abs(v.x - center.x) + abs(v.z - center.z) for v in verts if v[major_axis] < mins[major_axis] + length * 0.30), default=0)
    hi_w = max((abs(v.x - center.x) + abs(v.z - center.z) for v in verts if v[major_axis] > maxs[major_axis] - length * 0.30), default=0)
    flip = hi_w > lo_w
    grip_coord = (maxs[major_axis] - length * 0.14) if flip else (mins[major_axis] + length * 0.14)
    scale_factor = 1.04 / length

    for v in sword.data.vertices:
        p = v.co - center
        if major_axis == 0:
            p = Vector((p.z, p.x, p.y))
        elif major_axis == 2:
            p = Vector((p.x, p.z, -p.y))
        # Agora eixo da espada é Y; desloca punho para 0
        p.y = (v.co[major_axis] - grip_coord) * (-1.0 if flip else 1.0)
        p *= scale_factor
        # Em A-pose do MPFB2, braço direito já está inclinado ~48° para baixo:
        # Apontar a lâmina suavemente para frente e para baixo ao lado da coxa direita
        rot_sw = Euler((math.radians(-26.0), math.radians(10.0), math.radians(188.0)), "XYZ").to_matrix()
        v.co = rot_sw @ p
    sword.data.update()

    bone_hr = rig.data.bones["hand_r"]
    hand_pos = rig.matrix_world @ ((bone_hr.head_local + bone_hr.tail_local) * 0.5)
    sword.location = hand_pos + Vector((0.0, -0.02, -0.02))
    bpy.ops.object.select_all(action="DESELECT")
    sword.select_set(True)
    bpy.context.view_layer.objects.active = sword
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    vg_sw = sword.vertex_groups.new(name="hand_r")
    vg_sw.add(list(range(len(sword.data.vertices))), 1.0, "REPLACE")
    sword.parent = rig
    sword.modifiers.new("Armature", "ARMATURE").object = rig
    attached.append(sword)

    # 2. Escudo medieval real (kite_shield CC0) personalizado em azul-petróleo de Valdren em `lowerarm_l`
    shield_gltf = glob.glob(os.path.join(MODELS_CC0, "kite_shield", "*.gltf"))[0]
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=shield_gltf)
    sh_objs = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    for o in sh_objs:
        mw = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = mw
    bpy.ops.object.select_all(action="DESELECT")
    for o in sh_objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = sh_objs[0]
    if len(sh_objs) > 1:
        bpy.ops.object.join()
    shield = bpy.context.view_layer.objects.active
    shield.name = "GuardianValdrenShield"
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    dec_s = shield.modifiers.new("Decimate", "DECIMATE")
    dec_s.ratio = 0.35
    bpy.ops.object.modifier_apply(modifier=dec_s.name)

    # Pré-assa textura azul-petróleo medieval de Valdren em PNG direto (evita nós RGBToBW/Mix que o exportador USDZ descarta!)
    shield_teal_png = os.path.join(TEX_DIR, "valdren_shield_body_albedo.png")
    for slot in shield.material_slots:
        mat = slot.material
        if mat and mat.use_nodes and "body" in mat.name.lower():
            nt = mat.node_tree
            bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
            if bsdf and bsdf.inputs["Base Color"].is_linked:
                tex_node = bsdf.inputs["Base Color"].links[0].from_node
                if tex_node.type == "TEX_IMAGE" and tex_node.image:
                    src_img = tex_node.image
                    ws, hs = src_img.size
                    pix = np.empty(ws * hs * 4, dtype=np.float32)
                    src_img.pixels.foreach_get(pix)
                    pix = pix.reshape((hs, ws, 4))
                    lum = np.clip(0.299 * pix[:, :, 0] + 0.587 * pix[:, :, 1] + 0.114 * pix[:, :, 2], 0.0, 1.0)
                    # Preserva desgaste de madeira/tinta descascada com tom azul-petróleo escuro real de Valdren
                    out_s = np.ones_like(pix)
                    out_s[:, :, 0] = np.clip(lum * 0.11, 0.0, 1.0)
                    out_s[:, :, 1] = np.clip(lum * 0.44, 0.0, 1.0)
                    out_s[:, :, 2] = np.clip(lum * 0.49, 0.0, 1.0)
                    save_np_image(shield_teal_png, out_s, is_srgb=True)
                    tex_node.image = load_img(shield_teal_png, "sRGB")

    sverts = [v.co for v in shield.data.vertices]
    c_x = 0.5 * (min(v.x for v in sverts) + max(v.x for v in sverts))
    c_y = 0.5 * (min(v.y for v in sverts) + max(v.y for v in sverts))
    c_z = 0.5 * (min(v.z for v in sverts) + max(v.z for v in sverts))
    sh_h = max(max(v.z for v in sverts) - min(v.z for v in sverts), 0.01)
    sh_scale = 0.82 / sh_h
    # Em A-pose, antebraço esquerdo já está abaixado: posiciona escudo verticalmente no lado EXTERNO,
    # com a face blindada azul-petróleo voltada para fora e ligeiramente para frente!
    rot_m = Euler((math.radians(8.0), math.radians(14.0), math.radians(52.0)), "XYZ").to_matrix()
    for v in shield.data.vertices:
        p = (v.co - Vector((c_x, c_y, c_z))) * sh_scale
        v.co = rot_m @ p
    shield.data.update()

    bone_ll = rig.data.bones["lowerarm_l"]
    arm_mid = rig.matrix_world @ ((bone_ll.head_local + bone_ll.tail_local) * 0.55)
    shield.location = arm_mid + Vector((0.08, -0.02, -0.02))
    bpy.ops.object.select_all(action="DESELECT")
    shield.select_set(True)
    bpy.context.view_layer.objects.active = shield
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    vg_sh = shield.vertex_groups.new(name="lowerarm_l")
    vg_sh.add(list(range(len(shield.data.vertices))), 1.0, "REPLACE")
    shield.parent = rig
    shield.modifiers.new("Armature", "ARMATURE").object = rig
    attached.append(shield)

    for o in list(bpy.data.objects):
        if o.type == "EMPTY":
            bpy.data.objects.remove(o, do_unlink=True)

    return attached


def pose_bone_world_delta(rig, bone_name, euler_xyz):
    pb = rig.pose.bones.get(bone_name)
    if not pb:
        return
    pb.rotation_mode = "XYZ"
    pb.rotation_euler = euler_xyz


def clear_pose(rig):
    if rig.animation_data:
        rig.animation_data_clear()
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="POSE")
    for pb in rig.pose.bones:
        pb.rotation_mode = "XYZ"
        pb.location = (0, 0, 0)
        pb.rotation_euler = (0, 0, 0)
        pb.scale = (1, 1, 1)


def apply_hero_base_stance(rig, overrides=None, pelvis_dz=0.0):
    """Aplica postura heroica natural (braços baixos saindo da T-pose, dedos fechados na espada,
    postura firme de guarda medieval)."""
    # O rig game_engine do MPFB2 já inicia em A-pose (~48° abaixado): ajustes suaves colocam
    # braços firmes ao lado do corpo, escudo à esquerda e espada pronta à direita!
    base = {
        "upperarm_l": (0.04, 0.0, -0.26),
        "lowerarm_l": (-0.12, 0.0, 0.0),
        "upperarm_r": (0.04, 0.0, 0.28),
        "lowerarm_r": (-0.08, 0.0, 0.0),
        "hand_r": (0.0, 0.0, 0.0),
        "thigh_l": (-0.04, 0.0, -0.05),
        "thigh_r": (0.04, 0.0, 0.05),
        "calf_l": (0.06, 0.0, 0.0),
        "calf_r": (0.05, 0.0, 0.0),
        "spine_01": (0.02, 0.0, 0.0),
        "spine_02": (0.02, 0.0, 0.0),
        "head": (-0.03, 0.0, 0.0),
    }
    # Dedos da mão direita naturalmente fechados em torno do punho da espada
    for finger in ("index", "middle", "ring", "pinky"):
        base[f"{finger}_01_r"] = (0.75, 0.0, 0.0)
        base[f"{finger}_02_r"] = (0.85, 0.0, 0.0)
        base[f"{finger}_03_r"] = (0.55, 0.0, 0.0)
        base[f"{finger}_01_l"] = (0.65, 0.0, 0.0)
        base[f"{finger}_02_l"] = (0.75, 0.0, 0.0)
    base["thumb_01_r"] = (0.35, 0.0, 0.35)
    base["thumb_02_r"] = (0.45, 0.0, 0.0)

    if overrides:
        for k, v in overrides.items():
            if k in base:
                base[k] = (base[k][0] + v[0], base[k][1] + v[1], base[k][2] + v[2])
            else:
                base[k] = v

    for bname, rot in base.items():
        pose_bone_world_delta(rig, bname, rot)

    pel = rig.pose.bones.get("pelvis")
    if pel:
        pel.location = (0.0, pelvis_dz, 0.0)


def key_pose(rig, frame, overrides=None, pelvis_dz=0.0):
    bpy.context.scene.frame_set(frame)
    apply_hero_base_stance(rig, overrides=overrides, pelvis_dz=pelvis_dz)
    for pb in rig.pose.bones:
        pb.keyframe_insert(data_path="rotation_euler", frame=frame)
    if "pelvis" in rig.pose.bones:
        rig.pose.bones["pelvis"].keyframe_insert(data_path="location", frame=frame)


def render_blender_diagnostic(rig, out_png):
    """Renderiza o Guardião isolado no Blender (EEVEE Next + HDRI CC0 diurno) para diagnóstico
    lado a lado com o RealityKit usando enquadramento 3/4 frontal equivalente."""
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE_NEXT"
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 1080
    scene.render.film_transparent = False
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.exposure = -0.35

    # World com o mesmo HDRI CC0 usado no RealityKit
    world = bpy.data.worlds.new("DiagnosticWorld")
    scene.world = world
    world.use_nodes = True
    wnt = world.node_tree
    wnt.nodes.clear()
    wout = wnt.nodes.new("ShaderNodeOutputWorld")
    bg = wnt.nodes.new("ShaderNodeBackground")
    bg.inputs["Strength"].default_value = 0.65
    wnt.links.new(bg.outputs["Background"], wout.inputs["Surface"])
    if os.path.exists(HDRI_DAY):
        env = wnt.nodes.new("ShaderNodeTexEnvironment")
        env.image = load_img(HDRI_DAY, "Linear Rec.709")
        wnt.links.new(env.outputs["Color"], bg.inputs["Color"])

    # Sol direcional equivalente ao RealityKit
    sun_d = bpy.data.lights.new("DiagSun", type="SUN")
    sun_d.energy = 3.2
    sun_d.color = (1.0, 0.94, 0.85)
    sun_o = bpy.data.objects.new("DiagSun", sun_d)
    bpy.context.collection.objects.link(sun_o)
    sun_o.rotation_euler = (math.radians(46), math.radians(-18), math.radians(-35))

    # Piso neutro em paralelepípedos CC0 para contato de sombra
    bpy.ops.mesh.primitive_plane_add(size=8.0, location=(0, 0, 0))
    floor = bpy.context.active_object
    floor.name = "DiagFloor"
    floor.data.materials.append(make_pbr_mat(
        "DiagFloorCobble",
        albedo_path=os.path.join(TEX_CC0, "cobblestone_cc0_albedo.jpg"),
        normal_path=os.path.join(TEX_CC0, "cobblestone_cc0_normal.jpg"),
        rough_path=os.path.join(TEX_CC0, "cobblestone_cc0_roughness.jpg"),
        uv_scale=(3.0, 3.0),
    ))

    # Câmera 3/4 frontal enquadrando o Guardião inteiro (da cabeça às botas no calçamento)
    cam_d = bpy.data.cameras.new("DiagCam")
    cam_d.lens = 58.0
    cam_o = bpy.data.objects.new("DiagCam", cam_d)
    bpy.context.collection.objects.link(cam_o)
    cam_o.location = Vector((1.28, -4.15, 1.52))
    direction = Vector((0.0, 0.0, 0.98)) - cam_o.location
    cam_o.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam_o

    scene.frame_set(1)
    scene.render.filepath = out_png
    bpy.ops.render.render(write_still=True)
    print(f"BLENDER_DIAG_RENDER_OK: {out_png}")

    # Remove objetos temporários de diagnóstico antes do export USDZ
    for tmp in (sun_o, floor, cam_o):
        bpy.data.objects.remove(tmp, do_unlink=True)


def export_usdz_clip(clip_name, end_frame, is_base=False):
    if bpy.context.active_object and bpy.context.active_object.mode != "OBJECT":
        bpy.ops.object.mode_set(mode="OBJECT")
    scene = bpy.context.scene
    scene.frame_start = 1
    scene.frame_end = end_frame
    usdz_path = os.path.join(OUT_CHARS, f"{clip_name}.usdz")
    bpy.ops.wm.usd_export(
        filepath=usdz_path,
        selected_objects_only=False,
        export_animation=True,
        export_materials=is_base,
        generate_preview_surface=is_base,
        export_textures=is_base,
        export_armatures=True,
        export_normals=True,
        export_uvmaps=is_base,
        triangulate_meshes=True,
        convert_orientation=True,
        export_global_forward_selection="NEGATIVE_Z",
        export_global_up_selection="Y",
    )
    if is_base:
        glb_path = os.path.join(OUT_WEBGLB, f"{clip_name}.glb")
        bpy.ops.export_scene.gltf(filepath=glb_path, export_format="GLB", export_animations=True)
    kb = os.path.getsize(usdz_path) // 1024
    print(f"MPFB2_CLIP_EXPORTED: {clip_name}.usdz ({kb}KB, frames=1..{end_frame})")


def main():
    print("=== [Blender 4.5 LTS + MPFB2] Construindo Guardião Anatômico Semirrealista (v0.2.3) ===")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.preferences.addon_enable(module="bl_ext.user_default.mpfb")

    generate_clean_medieval_steel_and_gambeson_textures()

    from bl_ext.user_default.mpfb.services.humanservice import HumanService
    from bl_ext.user_default.mpfb.services.assetservice import AssetService
    from bl_ext.user_default.mpfb.services.targetservice import TargetService
    from bl_ext.user_default.mpfb.entities.objectproperties import HumanObjectProperties

    # 1. Cria humano anatômico adulto masculino via MPFB2 (19.158 vértices, topologia limpa)
    human = HumanService.create_human(
        mask_helpers=True,
        detailed_helpers=True,
        extra_vertex_groups=True,
        feet_on_ground=True,
        scale=0.1,
    )

    # Personaliza proporções heroicas masculinas de cavaleiro adulto (~32 anos, atlético, ~1.83m)
    HumanObjectProperties.set_value("gender", 1.0, entity_reference=human)
    HumanObjectProperties.set_value("age", 0.54, entity_reference=human)
    HumanObjectProperties.set_value("muscle", 0.72, entity_reference=human)
    HumanObjectProperties.set_value("weight", 0.48, entity_reference=human)
    HumanObjectProperties.set_value("height", 0.65, entity_reference=human)
    HumanObjectProperties.set_value("caucasian", 0.80, entity_reference=human)
    HumanObjectProperties.set_value("asian", 0.10, entity_reference=human)
    HumanObjectProperties.set_value("african", 0.10, entity_reference=human)
    TargetService.reapply_all_details(human)

    # 2. Aplica pele humana realista (MAKESKIN = Principled BSDF puro p/ USDZ!)
    skins = {p.stem: str(p) for p in AssetService.list_mhmat_assets("skins")}
    skin_file = skins.get("middleage_caucasian_male") or skins.get("young_caucasian_male") or next(iter(skins.values()))
    HumanService.set_character_skin(skin_file, human, skin_type="MAKESKIN", material_instances=False)

    # 3. Adiciona esqueleto game_engine (53 ossos + pesos prontos) ANTES dos anexos MPFB2
    rig = HumanService.add_builtin_rig(human, "game_engine", import_weights=True)

    # 4. Anexa olhos, sobrancelhas, cílios e cabelo masculino medieval do pacote CC0 oficial
    def pick_asset(cat, preferred):
        items = {p.stem: str(p) for p in AssetService.list_mhclo_assets(cat)}
        for pref in preferred:
            if pref in items:
                return items[pref]
        return next(iter(items.values()))

    eyes_obj = HumanService.add_mhclo_asset(
        pick_asset("eyes", ["low-poly", "high-poly"]), human,
        asset_type="Eyes", subdiv_levels=0, material_type="MAKESKIN", set_up_rigging=True, interpolate_weights=True,
    )
    brows_obj = HumanService.add_mhclo_asset(
        pick_asset("eyebrows", ["eyebrow004", "eyebrow003", "eyebrow001"]), human,
        asset_type="Eyebrows", subdiv_levels=0, material_type="MAKESKIN", set_up_rigging=True, interpolate_weights=True,
    )
    hair_obj = HumanService.add_mhclo_asset(
        pick_asset("hair", ["short04", "short02", "short01"]), human,
        asset_type="Hair", subdiv_levels=0, material_type="MAKESKIN", set_up_rigging=True, interpolate_weights=True,
    )
    boots_obj = HumanService.add_mhclo_asset(
        pick_asset("clothes", ["shoes04", "shoes02", "shoes03", "shoes01"]), human,
        asset_type="Clothes", subdiv_levels=0, material_type="MAKESKIN", set_up_rigging=True, interpolate_weights=True,
    )

    # 5. Aplica os shape keys de anatomia masculina na malha base e limpa helpers invisíveis
    for obj_sk in (human, eyes_obj, brows_obj, hair_obj, boots_obj):
        if obj_sk and obj_sk.data.shape_keys:
            bpy.ops.object.select_all(action="DESELECT")
            obj_sk.select_set(True)
            bpy.context.view_layer.objects.active = obj_sk
            bpy.ops.object.shape_key_remove(all=True, apply_mix=True)
    delete_helper_verts(human)
    simplify_mpfb_material_for_usdz(human, roughness=0.58, is_alpha_cutout=False)
    simplify_mpfb_material_for_usdz(eyes_obj, roughness=0.14, is_alpha_cutout=False)
    simplify_mpfb_material_for_usdz(brows_obj, tint=(0.24, 0.16, 0.11, 1.0), roughness=0.75, is_alpha_cutout=True)
    simplify_mpfb_material_for_usdz(hair_obj, tint=(0.22, 0.15, 0.10, 1.0), roughness=0.68, is_alpha_cutout=True)

    # 6. Materiais PBR da Armadura (aço medieval forjado liso, gambeson, couro CC0, lã CC0, ouro envelhecido)
    mat_steel = make_pbr_mat(
        "GuardianForgedSteel",
        albedo_path=os.path.join(TEX_DIR, "forged_armor_steel_albedo.png"),
        normal_path=os.path.join(TEX_DIR, "forged_armor_steel_normal.png"),
        rough_path=os.path.join(TEX_DIR, "forged_armor_steel_roughness.png"),
        metallic=0.84,
        roughness=0.44,
        uv_scale=(2.2, 2.2),
        normal_strength=0.90,
    )
    mat_gambeson = make_pbr_mat(
        "GuardianGambeson",
        albedo_path=os.path.join(TEX_DIR, "gambeson_dark_albedo.png"),
        normal_path=os.path.join(TEX_DIR, "gambeson_dark_normal.png"),
        rough_path=os.path.join(TEX_DIR, "gambeson_dark_roughness.png"),
        metallic=0.06,
        roughness=0.84,
        uv_scale=(3.5, 3.5),
        normal_strength=0.85,
    )
    mat_leather = make_pbr_mat(
        "GuardianLeatherCC0",
        albedo_path=os.path.join(TEX_CC0, "leather_cc0_albedo.jpg"),
        normal_path=os.path.join(TEX_CC0, "leather_cc0_normal.jpg"),
        rough_path=os.path.join(TEX_CC0, "leather_cc0_roughness.jpg"),
        tint=(0.55, 0.42, 0.34, 1.0),
        metallic=0.04,
        roughness=0.68,
        uv_scale=(2.4, 2.4),
        normal_strength=0.75,
    )
    mat_wool = make_pbr_mat(
        "GuardianWoolTealCC0",
        albedo_path=os.path.join(TEX_DIR, "valdren_wool_teal_albedo.png"),
        normal_path=os.path.join(TEX_CC0, "wool_cc0_normal.jpg"),
        rough_path=os.path.join(TEX_CC0, "wool_cc0_roughness.jpg"),
        tint=(1.0, 1.0, 1.0, 1.0),
        metallic=0.0,
        roughness=0.90,
        uv_scale=(2.8, 2.8),
        normal_strength=0.80,
    )
    mat_gold = make_pbr_mat(
        "GuardianAgedBronze",
        tint=(0.74, 0.58, 0.28, 1.0),
        metallic=0.86,
        roughness=0.34,
    )

    h = human.dimensions.z
    print(f"MPFB2_HUMAN_READY: height={h:.3f}m verts={len(human.data.vertices)}")

    # 7. Armadura medieval anatômica extraída diretamente sobre a malha do MPFB2 (zero primitivas!)
    extract_armor_shell(
        "Armor_Gambeson", human, rig,
        ["pelvis", "spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r",
         "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "thigh_l", "thigh_r", "calf_l", "calf_r"],
        mat_gambeson, offset=0.005, thickness=0.006, z_min=h * 0.12, z_max=h * 0.84, smooth_iters=2,
    )
    extract_armor_shell(
        "Armor_Cuirass", human, rig,
        ["spine_01", "spine_02", "spine_03"],
        mat_steel, offset=0.015, thickness=0.014, z_min=h * 0.56, z_max=h * 0.825, smooth_iters=4, keel_strength=0.024,
    )
    extract_armor_shell(
        "Armor_Pauldrons", human, rig,
        ["clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r"],
        mat_steel, offset=0.022, thickness=0.014, z_min=h * 0.72, z_max=h * 0.86, x_abs_min=0.14, smooth_iters=4,
    )
    extract_armor_shell(
        "Armor_Vambraces", human, rig,
        ["lowerarm_l", "lowerarm_r"],
        mat_steel, offset=0.013, thickness=0.011, smooth_iters=3,
    )
    extract_armor_shell(
        "Armor_LeatherGloves", human, rig,
        ["hand_l", "hand_r",
         "index_01_l", "index_02_l", "index_03_l", "middle_01_l", "middle_02_l", "middle_03_l",
         "ring_01_l", "ring_02_l", "ring_03_l", "pinky_01_l", "pinky_02_l", "pinky_03_l",
         "thumb_01_l", "thumb_02_l", "thumb_03_l",
         "index_01_r", "index_02_r", "index_03_r", "middle_01_r", "middle_02_r", "middle_03_r",
         "ring_01_r", "ring_02_r", "ring_03_r", "pinky_01_r", "pinky_02_r", "pinky_03_r",
         "thumb_01_r", "thumb_02_r", "thumb_03_r"],
        mat_leather, offset=0.004, thickness=0.004, smooth_iters=1,
    )
    extract_armor_shell(
        "Armor_Greaves", human, rig,
        ["calf_l", "calf_r"],
        mat_steel, offset=0.015, thickness=0.012, z_min=h * 0.13, z_max=h * 0.34, smooth_iters=4,
    )
    # Aplica couro medieval CC0 nas botas reais do MakeHuman (bico fechado e sola sólida, sem dedos)
    if boots_obj:
        boots_obj.name = "Armor_MedievalBoots"
        boots_obj.data.materials.clear()
        boots_obj.data.materials.append(mat_leather)
        bpy.ops.object.select_all(action="DESELECT")
        boots_obj.select_set(True)
        bpy.context.view_layer.objects.active = boots_obj
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.cube_project(cube_size=0.45)
        bpy.ops.object.mode_set(mode="OBJECT")

    # Otimiza contagem de polígonos das camadas de armadura mantendo silhueta limpa e 60+ FPS no RealityKit
    for o_dec in list(bpy.data.objects):
        if o_dec.type == "MESH" and o_dec.name.startswith("Armor_") and len(o_dec.data.polygons) > 3500:
            arm_m = next((m for m in o_dec.modifiers if m.type == "ARMATURE"), None)
            if arm_m:
                o_dec.modifiers.remove(arm_m)
            d_m = o_dec.modifiers.new("OptDec", "DECIMATE")
            d_m.ratio = 0.45
            bpy.ops.object.select_all(action="DESELECT")
            o_dec.select_set(True)
            bpy.context.view_layer.objects.active = o_dec
            bpy.ops.object.modifier_apply(modifier=d_m.name)
            o_dec.modifiers.new("Armature", "ARMATURE").object = rig

    # 8. Gorgerim + Capa drapeada em lã azul-petróleo CC0 + cinturão + fivela + tabardo frontal
    create_draped_cape_and_tabard(rig, human.dimensions, mat_wool, mat_gold, mat_leather, mat_steel)

    # 9. Armas 3D reais CC0 (antique_estoc e kite_shield) acopladas ao esqueleto
    attach_cc0_weapons(rig)

    # Salva arquivo-fonte .blend editável antes de gerar as animações finais
    bpy.context.scene.render.fps = 30

    # --- Animação 1: REPOUSO (frames 1..60) ---
    clear_pose(rig)
    key_pose(rig, 1,  {"spine_02": (0.00, 0, 0), "head": (0.0, 0, 0.04)}, pelvis_dz=0.0)
    key_pose(rig, 30, {"spine_02": (0.03, 0, 0), "upperarm_l": (0.02, 0, 0.03), "upperarm_r": (0.02, 0, -0.03), "head": (0.01, 0, -0.04)}, pelvis_dz=0.008)
    key_pose(rig, 60, {"spine_02": (0.00, 0, 0), "head": (0.0, 0, 0.04)}, pelvis_dz=0.0)

    # Renderiza captura diagnóstica oficial no Blender (frame 1 de Repouso) ANTES de exportar USDZ
    render_blender_diagnostic(rig, os.path.join(CAPTURES_DIR, "guardian_blender_v0.2.3.png"))

    # Salva .blend editável definitivo
    blend_path = os.path.join(OUT_BLEND, "guardian_mpfb2.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend_path)
    export_usdz_clip("guardian_mpfb2_idle", 60, is_base=True)

    # --- Animação 2: CAMINHADA NATURAL (frames 1..30) ---
    clear_pose(rig)
    key_pose(rig, 1,  {"thigh_l": (0.38, 0, 0), "calf_l": (-0.12, 0, 0), "thigh_r": (-0.34, 0, 0), "calf_r": (0.28, 0, 0), "upperarm_l": (-0.18, 0, 0), "upperarm_r": (0.22, 0, 0), "spine_02": (0.05, 0.07, 0)}, pelvis_dz=-0.015)
    key_pose(rig, 8,  {"thigh_l": (0.05, 0, 0), "calf_l": (0.08, 0, 0), "thigh_r": (0.02, 0, 0), "calf_r": (0.38, 0, 0), "spine_02": (0.04, 0.0, 0)}, pelvis_dz=0.022)
    key_pose(rig, 15, {"thigh_l": (-0.34, 0, 0), "calf_l": (0.28, 0, 0), "thigh_r": (0.38, 0, 0), "calf_r": (-0.12, 0, 0), "upperarm_l": (0.20, 0, 0), "upperarm_r": (-0.22, 0, 0), "spine_02": (0.05, -0.07, 0)}, pelvis_dz=-0.015)
    key_pose(rig, 23, {"thigh_l": (0.02, 0, 0), "calf_l": (0.38, 0, 0), "thigh_r": (0.05, 0, 0), "calf_r": (0.08, 0, 0), "spine_02": (0.04, 0.0, 0)}, pelvis_dz=0.022)
    key_pose(rig, 30, {"thigh_l": (0.38, 0, 0), "calf_l": (-0.12, 0, 0), "thigh_r": (-0.34, 0, 0), "calf_r": (0.28, 0, 0), "upperarm_l": (-0.18, 0, 0), "upperarm_r": (0.22, 0, 0), "spine_02": (0.05, 0.07, 0)}, pelvis_dz=-0.015)
    export_usdz_clip("guardian_mpfb2_walk", 30, is_base=False)

    # --- Animação 3: CORRIDA (frames 1..20) ---
    clear_pose(rig)
    key_pose(rig, 1,  {"thigh_l": (0.64, 0, 0), "calf_l": (0.18, 0, 0), "thigh_r": (-0.54, 0, 0), "calf_r": (0.68, 0, 0), "upperarm_l": (-0.34, 0, 0), "upperarm_r": (0.40, 0, 0), "spine_01": (0.12, 0, 0), "spine_02": (0.10, 0.12, 0)}, pelvis_dz=-0.03)
    key_pose(rig, 6,  {"thigh_l": (0.08, 0, 0), "calf_l": (0.25, 0, 0), "thigh_r": (0.10, 0, 0), "calf_r": (0.72, 0, 0), "spine_01": (0.12, 0, 0)}, pelvis_dz=0.045)
    key_pose(rig, 11, {"thigh_l": (-0.54, 0, 0), "calf_l": (0.68, 0, 0), "thigh_r": (0.64, 0, 0), "calf_r": (0.18, 0, 0), "upperarm_l": (0.34, 0, 0), "upperarm_r": (-0.38, 0, 0), "spine_01": (0.12, 0, 0), "spine_02": (0.10, -0.12, 0)}, pelvis_dz=-0.03)
    key_pose(rig, 16, {"thigh_l": (0.10, 0, 0), "calf_l": (0.72, 0, 0), "thigh_r": (0.08, 0, 0), "calf_r": (0.25, 0, 0), "spine_01": (0.12, 0, 0)}, pelvis_dz=0.045)
    key_pose(rig, 20, {"thigh_l": (0.64, 0, 0), "calf_l": (0.18, 0, 0), "thigh_r": (-0.54, 0, 0), "calf_r": (0.68, 0, 0), "upperarm_l": (-0.34, 0, 0), "upperarm_r": (0.40, 0, 0), "spine_01": (0.12, 0, 0), "spine_02": (0.10, 0.12, 0)}, pelvis_dz=-0.03)
    export_usdz_clip("guardian_mpfb2_run", 20, is_base=False)

    # --- Animação 4: ATAQUE (frames 1..20) ---
    clear_pose(rig)
    key_pose(rig, 1)
    key_pose(rig, 6,  {"spine_02": (-0.06, -0.35, 0), "upperarm_r": (-0.85, 0.35, -0.45), "lowerarm_r": (0.45, 0, 0.25), "upperarm_l": (0.25, 0, 0.20)})
    key_pose(rig, 12, {"spine_02": (0.14, 0.42, 0), "upperarm_r": (0.95, -0.35, -0.25), "lowerarm_r": (-0.15, 0, -0.10), "upperarm_l": (-0.10, 0, 0.10)})
    key_pose(rig, 20)
    export_usdz_clip("guardian_mpfb2_attack", 20, is_base=False)

    # --- Animação 5: DEFESA COM ESCUDO (frames 1..22) ---
    clear_pose(rig)
    key_pose(rig, 1)
    key_pose(rig, 7,  {"spine_02": (0.08, 0.28, 0), "upperarm_l": (0.55, 0.25, 0.45), "lowerarm_l": (0.55, 0, 0.35), "upperarm_r": (-0.25, 0, 0.10)}, pelvis_dz=-0.03)
    key_pose(rig, 15, {"spine_02": (0.08, 0.28, 0), "upperarm_l": (0.55, 0.25, 0.45), "lowerarm_l": (0.55, 0, 0.35), "upperarm_r": (-0.25, 0, 0.10)}, pelvis_dz=-0.03)
    key_pose(rig, 22)
    export_usdz_clip("guardian_mpfb2_block", 22, is_base=False)

    print("=== Guardião MPFB2 (Blender render + 5 clipes USDZ) concluído com sucesso ===")


if __name__ == "__main__":
    main()
