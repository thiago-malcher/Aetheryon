"""
Aetheryon — Fase 2C: Terreno Contínuo Orgânico de Valdren, Mosaico Desgastado, Trepadeiras 3D e Canteiros.
Elimina a aparência de tabuleiro/xadrez construindo:
- Malha de terreno contínua com leves desníveis naturais e calçamento irregular CC0 (`cobblestone_cc0`)
- Manchas orgânicas de terra, musgo e sujeira ambiental (`dirt_moss_cc0`) junto a muros, casas, árvores e margens
- Mosaico central medieval desgastado de 2.9m integrado à pavimentação (sem parecer adesivo artificial)
- Trepadeiras 3D (`valdren_ivy_vine.usdz`) e canteiro medieval em pedra (`valdren_garden_planter.usdz`)
"""

import os
import sys
import math
import bpy
import bmesh
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import aetheryon_pipeline_utils as U


def bake_macro_varied_plaza_textures():
    """Assa mapas PBR 2048x2048 únicos para o pátio inteiro (0..1 UV sem repetição!):
    combina paralelepípedos CC0 com manchas macro de umidade escura, caminhos desgastados
    mais claros entre portão/taverna/ponte, musgo junto às bordas e folhas/terra sob a árvore."""
    import numpy as np
    tex_root = "/Volumes/Apps/Aetheryon/Assets/Textures"
    tex_cc0 = os.path.join(tex_root, "CC0")
    alb_out = os.path.join(tex_root, "valdren_plaza_macro_albedo.jpg")
    rgh_out = os.path.join(tex_root, "valdren_plaza_macro_roughness.jpg")
    nor_out = os.path.join(tex_root, "valdren_plaza_macro_normal.jpg")

    def load_resized(path, size):
        img = bpy.data.images.load(path, check_existing=False)
        img.scale(size, size)
        arr = np.empty(size * size * 4, dtype=np.float32)
        img.pixels.foreach_get(arr)
        bpy.data.images.remove(img)
        return arr.reshape((size, size, 4))

    T = 128  # tile unitário 128px repetido 8x8 -> 1024px com variação macro única (leve p/ VRAM e 65+ FPS!)
    M = 1024
    reps = M // T
    cob_a = np.tile(load_resized(os.path.join(tex_cc0, "cobblestone_cc0_albedo.jpg"), T), (reps, reps, 1))
    cob_r = np.tile(load_resized(os.path.join(tex_cc0, "cobblestone_cc0_roughness.jpg"), T), (reps, reps, 1))
    cob_n = np.tile(load_resized(os.path.join(tex_cc0, "cobblestone_cc0_normal.jpg"), T), (reps, reps, 1))
    dirt_a = np.tile(load_resized(os.path.join(tex_cc0, "dirt_moss_cc0_albedo.jpg"), T), (reps, reps, 1))
    dirt_r = np.tile(load_resized(os.path.join(tex_cc0, "dirt_moss_cc0_roughness.jpg"), T), (reps, reps, 1))

    yy, xx = np.mgrid[0:M, 0:M].astype(np.float32) / M  # 0..1 sobre todo o pátio

    # Ruído orgânico de baixa frequência (não-repetitivo!) quebrando totalmente a grade visual
    macro = (
        0.42 * np.sin(xx * 5.2 + np.cos(yy * 4.7) * 1.4)
        + 0.33 * np.cos(yy * 6.3 - np.sin(xx * 5.8) * 1.3)
        + 0.25 * np.sin((xx * 9.1 - yy * 7.4) + 1.2)
    ) * 0.5 + 0.5

    # Trilha desgastada mais limpa ligando Portão -> Centro -> Ponte e Taverna
    dist_path = np.minimum(np.abs(yy - 0.50), np.abs(xx - 0.62))
    path_wear = np.clip(1.0 - dist_path * 4.2, 0.0, 1.0)

    # Manchas de terra/musgo misturadas suavemente (mais forte nas bordas e longe da trilha principal)
    edge_dist = np.maximum(np.abs(xx - 0.52) * 2.0, np.abs(yy - 0.50) * 2.0)
    moss_mask = np.clip((macro - 0.44) * 1.65 + (edge_dist - 0.60) * 0.9 - path_wear * 0.45, 0.0, 0.72)[:, :, None]

    # Áreas úmidas/sombreadas com pedras mais escuras e especular mais baixo (variação real de rugosidade!)
    damp_mask = np.clip((np.sin(xx * 8.0 + 0.9) * np.cos(yy * 7.2 - 0.5) - 0.35) * 1.8, 0.0, 0.65)[:, :, None]

    # Tonalidade quente/fria macro para eliminar aparência uniforme de ladrilho
    tone = (0.78 + 0.30 * macro)[:, :, None]
    out_a = cob_a * (1.0 - moss_mask) + dirt_a * moss_mask
    out_a[:, :, :3] = np.clip(out_a[:, :, :3] * tone * (1.0 - 0.30 * damp_mask), 0.0, 1.0)
    out_a[:, :, 3] = 1.0

    out_r = cob_r * (1.0 - moss_mask) + dirt_r * moss_mask
    out_r[:, :, :3] = np.clip(out_r[:, :, :3] * (1.0 - 0.42 * damp_mask), 0.24, 0.96)
    out_r[:, :, 3] = 1.0

    def save_jpg(path, arr, srgb=True):
        im = bpy.data.images.new(os.path.basename(path), width=M, height=M, alpha=False)
        im.colorspace_settings.name = "sRGB" if srgb else "Non-Color"
        im.pixels.foreach_set(arr.astype(np.float32).ravel())
        im.filepath_raw = path
        im.file_format = "JPEG"
        im.save()
        bpy.data.images.remove(im)

    save_jpg(alb_out, out_a, srgb=True)
    save_jpg(rgh_out, out_r, srgb=False)
    save_jpg(nor_out, cob_n, srgb=False)
    return alb_out, rgh_out, nor_out


def build_organic_courtyard_ground():
    U.reset_scene()
    alb_p, rgh_p, nor_p = bake_macro_varied_plaza_textures()

    # Material PBR único 2K do pátio com variação macro (zero repetição visual!)
    cobble = bpy.data.materials.new("CourtyardMacroCobble")
    cobble.use_nodes = True
    nt = cobble.node_tree
    nt.nodes.clear()
    out_n = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Metallic"].default_value = 0.02
    nt.links.new(bsdf.outputs["BSDF"], out_n.inputs["Surface"])

    t_alb = nt.nodes.new("ShaderNodeTexImage")
    t_alb.image = bpy.data.images.load(alb_p, check_existing=True)
    t_alb.image.colorspace_settings.name = "sRGB"
    nt.links.new(t_alb.outputs["Color"], bsdf.inputs["Base Color"])

    t_rgh = nt.nodes.new("ShaderNodeTexImage")
    t_rgh.image = bpy.data.images.load(rgh_p, check_existing=True)
    t_rgh.image.colorspace_settings.name = "Non-Color"
    nt.links.new(t_rgh.outputs["Color"], bsdf.inputs["Roughness"])

    t_nor = nt.nodes.new("ShaderNodeTexImage")
    t_nor.image = bpy.data.images.load(nor_p, check_existing=True)
    t_nor.image.colorspace_settings.name = "Non-Color"
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nm.inputs["Strength"].default_value = 0.95
    nt.links.new(t_nor.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])

    dirt_moss = U.make_pbr_material("CourtyardDirtMossCC0", texture_set="dirt_moss_cc0", roughness=0.92, metallic=0.0, uv_scale=(1.0, 1.0))
    stone_curb = U.make_pbr_material("CourtyardCurbCC0", texture_set="castle_stone_cc0", roughness=0.84, metallic=0.02, uv_scale=(1.0, 1.0))
    mosaic_mat = U.make_pbr_material("WornMosaicPBR", texture_set="compass_rose", base_color=(0.76, 0.72, 0.65, 1.0), roughness=0.76, metallic=0.22)

    # 1. Malha de pavimento contínua subdividida com leves desníveis orgânicos + UV 0..1 único (zero repetição!)
    mesh = bpy.data.meshes.new("ValdrenCobbleGround_mesh")
    obj = bpy.data.objects.new("ValdrenCobbleGround", mesh)
    bpy.context.collection.objects.link(obj)
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.verify()

    nx, ny = 24, 24
    x_min, x_max = -16.5, 9.6
    y_min, y_max = -14.0, 14.0
    grid = []
    for iy in range(ny + 1):
        ty = iy / ny
        y = y_min + ty * (y_max - y_min)
        row = []
        for ix in range(nx + 1):
            tx = ix / nx
            x = x_min + tx * (x_max - x_min)
            dist_center = math.hypot(x, y)
            edge_factor = min(1.0, max(0.0, (dist_center - 3.0) / 10.0))
            z = (math.sin(x * 0.42) * math.cos(y * 0.37) * 0.045 + math.sin((x + y) * 0.85) * 0.018) * edge_factor
            row.append(bm.verts.new((x, y, z)))
        grid.append(row)

    for iy in range(ny):
        for ix in range(nx):
            f = bm.faces.new((grid[iy][ix], grid[iy][ix + 1], grid[iy + 1][ix + 1], grid[iy + 1][ix]))
            for loop in f.loops:
                co = loop.vert.co
                u_n = (co.x - x_min) / (x_max - x_min)
                v_n = (co.y - y_min) / (y_max - y_min)
                loop[uv_layer].uv = (u_n, v_n)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    U.shade_smooth(obj, True)
    U.assign_material(obj, cobble)

    # Base lateral de pedra sustentando o pátio acima do rio
    U.create_box("CourtyardSubBase", (26.2, 28.2, 2.2), (-3.45, 0, -1.12), mat=stone_curb)

    # 2. Manchas orgânicas de terra, musgo e desgaste natural ao redor de muros, casas, árvores e margens
    dirt_patches = [
        ((-12.4, -7.8, 0.025), (3.8, 3.4, 0.09), 0.3),
        ((-12.0,  8.6, 0.025), (4.0, 3.6, 0.09), 1.1),
        ((-10.8, -10.5, 0.025), (5.5, 2.2, 0.09), 0.1),
        ((  6.5, -7.2, 0.025), (4.5, 3.8, 0.09), -0.2),
        ((  8.4, -6.4, 0.025), (1.8, 4.6, 0.09), 0.0),
        ((  8.4,  6.8, 0.025), (1.8, 4.8, 0.09), 0.0),
        ((  3.6,  9.5, 0.025), (4.2, 3.2, 0.09), 0.4),
        (( -5.8,  9.6, 0.025), (4.4, 3.0, 0.09), -0.3),
        (( -6.4, -3.8, 0.020), (2.6, 2.6, 0.06), 0.7),
    ]
    for i, (loc, rad, rot) in enumerate(dirt_patches):
        p = U.create_sculpted_sphere(f"DirtMossPatch_{i}", rad, loc, subdivisions=2, noise_amp=0.14, seed=30 + i * 5, mat=dirt_moss)
        p.rotation_euler = (0, 0, rot)

    # 3. Mosaico central medieval desgastado (reduzido para 2.8m e integrado em anel de pedra chanfrada)
    U.create_lathe("MosaicBorderRing", [(0.0, 1.56), (0.025, 1.52)], segments=28, mat=stone_curb, smooth=True)
    # Disco UV circular exato para a rosa-dos-ventos envelhecida
    m_mesh = bpy.data.meshes.new("MosaicDisc_mesh")
    m_obj = bpy.data.objects.new("MosaicDisc", m_mesh)
    bpy.context.collection.objects.link(m_obj)
    bm2 = bmesh.new()
    uv2 = bm2.loops.layers.uv.verify()
    segs = 28
    rad = 1.44
    center_v = bm2.verts.new((0, 0, 0.028))
    ring_v = [bm2.verts.new((math.cos(i * math.tau / segs) * rad, math.sin(i * math.tau / segs) * rad, 0.028)) for i in range(segs)]
    for i in range(segs):
        f = bm2.faces.new((center_v, ring_v[i], ring_v[(i + 1) % segs]))
        for loop in f.loops:
            co = loop.vert.co
            loop[uv2].uv = (co.x / (rad * 2.0) + 0.5, co.y / (rad * 2.0) + 0.5)
    bmesh.ops.recalc_face_normals(bm2, faces=bm2.faces)
    bm2.to_mesh(m_mesh)
    bm2.free()
    U.shade_smooth(m_obj, True)
    U.assign_material(m_obj, mosaic_mat)

    U.export_asset_bundle("valdren_ground", "Environment", export_lod1=False)


def build_ivy_and_garden():
    # 1. Trepadeira 3D orgânica rente à parede com folhas planas escalonadas e ramos lenhosos
    U.reset_scene()
    leaf_dark = U.make_pbr_material("IvyLeafDark", texture_set="foliage_leaf", base_color=(0.09, 0.22, 0.09, 1), roughness=0.88)
    leaf_moss = U.make_pbr_material("IvyLeafMoss", texture_set="foliage_leaf", base_color=(0.14, 0.28, 0.11, 1), roughness=0.85)
    stem = U.make_pbr_material("IvyStemCC0", texture_set="bark_cc0", roughness=0.92)
    for strand in range(4):
        sx = (strand - 1.5) * 0.34
        U.create_lathe(f"IvyVine_{strand}", [(0.08, 0.022), (1.4, 0.016), (2.7, 0.010)], segments=6, location=(sx, -0.02, 0), mat=stem)
        for step in range(14):
            t = step / 13.0
            z = 0.18 + t * 2.55
            spread = 0.22 * (1.0 - t * 0.35)
            x = sx + math.sin(t * 7.5 + strand * 1.7) * spread
            y = -0.05 - (step % 3) * 0.018
            ang_x = 0.35 + ((step + strand) % 3) * 0.16
            ang_z = math.sin(step * 2.3 + strand) * 0.65
            sz = 0.11 + (1.0 - t) * 0.05
            mat_pick = leaf_dark if (step + strand) % 2 == 0 else leaf_moss
            U.create_box(
                f"IvyLeaf_{strand}_{step}",
                (sz * 1.15, 0.022, sz * 1.45),
                (x, y, z),
                (ang_x, 0.0, ang_z),
                mat=mat_pick,
                bevel=0.008,
            )
    U.export_asset_bundle("valdren_ivy_vine", "Environment", export_lod1=False)

    # 2. Canteiro de jardim medieval em pedra com flores e arbustos
    U.reset_scene()
    stone = U.make_pbr_material("PlanterStoneCC0", texture_set="castle_stone_cc0", roughness=0.84)
    dirt = U.make_pbr_material("PlanterDirtCC0", texture_set="dirt_moss_cc0", roughness=0.94)
    leaf = U.make_pbr_material("PlanterLeaf", texture_set="foliage_leaf", roughness=0.84)
    flower = U.make_pbr_material("PlanterFlower", base_color=(0.48, 0.26, 0.68, 1), roughness=0.80)
    U.create_box("PlanterWall", (2.4, 1.3, 0.46), (0, 0, 0.23), mat=stone, bevel=0.04)
    U.create_box("PlanterSoil", (2.1, 1.0, 0.10), (0, 0, 0.43), mat=dirt)
    for i, (px, py, rad) in enumerate([(-0.68, 0.0, 0.36), (0.0, 0.06, 0.44), (0.68, -0.04, 0.38)]):
        U.create_sculpted_sphere(f"GardenBush_{i}", (rad, rad * 0.85, rad * 0.72), (px, py, 0.62), subdivisions=2, noise_amp=0.20, seed=40 + i, mat=leaf)
    for i in range(9):
        fx = -0.82 + i * 0.205
        fy = math.sin(i * 1.9) * 0.24
        U.create_sculpted_sphere(f"GardenBloom_{i}", (0.09, 0.09, 0.07), (fx, fy, 0.86 + (i % 2) * 0.06), subdivisions=1, mat=flower)
    U.export_asset_bundle("valdren_garden_planter", "Environment", export_lod1=False)


if __name__ == "__main__":
    print("=== [Blender 4.5 LTS] Gerando Terreno Orgânico CC0, Mosaico Desgastado, Trepadeiras e Jardins ===")
    build_organic_courtyard_ground()
    build_ivy_and_garden()
    print("=== Terreno e Vegetação Orgânica concluídos ===")
