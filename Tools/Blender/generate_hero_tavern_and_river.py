"""
Aetheryon — Fase 2D (v0.2.3): Construção Arquitetônica 3D Heroica da Área-Padrão de Valdren
1. Taverna Heroica de Valdren (`valdren_hero_tavern.usdz`):
   - Abandona caixas simples com textura colada!
   - Integra a porta medieval 3D real CC0 (`large_castle_door`) embutida em arco de pedra esculpido com degraus.
   - Cunhais de pedra 3D salientes nos cantos, embasamento rústico chanfrado e friso de pedra entre pavimentos.
   - Enxaimel tridimensional real com vigas de carvalho protuberantes, mãos-francesas diagonais e mísulas no beiral.
   - Janelas 3D profundamente recuadas com peitoris de pedra, caixilhos moldurados, venezianas de madeira com dobradiças de ferro e vidro emplumbado quente.
   - Telhado 3D com fiadas sobrepostas de telhas de ardósia em relevo real, cumeeira chanfrada, caibros expostos, lucarna (dormer) com telhadinho próprio, chaminé de pedra esculpida e placa de ferro forjado suspensa!
2. Trecho de Rio Natural em Camadas (`valdren_natural_river.usdz`):
   - Leito rochoso esculpido com desnível central (mais profundo no centro, raso nas margens).
   - Superfície d'água com relevo ondulado translúcido + espuma suave junto às margens e pedras.
"""

import glob
import math
import os
import sys
import bpy
import bmesh
from mathutils import Vector, Euler

sys.path.insert(0, os.path.dirname(__file__))
import aetheryon_pipeline_utils as U

ROOT = "/Volumes/Apps/Aetheryon"
MODELS_CC0 = os.path.join(ROOT, "Assets", "Models", "CC0")
OUT_BLDG = os.path.join(ROOT, "Assets", "Models", "Buildings")
OUT_ENV = os.path.join(ROOT, "Assets", "Models", "Environment")
OUT_BLEND = os.path.join(ROOT, "Assets", "Models", "Blend")


def build_hero_medieval_tavern():
    U.reset_scene()

    stone = U.make_pbr_material("HeroStoneCC0", texture_set="castle_stone_cc0", roughness=0.84, uv_scale=(2.2, 2.2))
    stone_quoin = U.make_pbr_material("HeroQuoinStoneCC0", texture_set="castle_stone_cc0", base_color=(0.76, 0.74, 0.70, 1.0), roughness=0.82, uv_scale=(1.4, 1.4))
    plaster = U.make_pbr_material("HeroPlasterCC0", texture_set="plaster_cc0", base_color=(0.86, 0.83, 0.77, 1.0), roughness=0.88, uv_scale=(2.0, 2.0))
    wood = U.make_pbr_material("HeroTimberCC0", texture_set="aged_wood_cc0", base_color=(0.48, 0.36, 0.26, 1.0), roughness=0.78, uv_scale=(2.0, 2.0))
    wood_shutter = U.make_pbr_material("HeroShutterWood", texture_set="aged_wood_cc0", base_color=(0.24, 0.34, 0.33, 1.0), roughness=0.76, uv_scale=(1.5, 1.5))
    slate = U.make_pbr_material("HeroSlateCC0", texture_set="roof_slate_cc0", base_color=(0.56, 0.59, 0.63, 1.0), roughness=0.72, uv_scale=(2.6, 2.6))
    iron = U.make_pbr_material("HeroWroughtIron", base_color=(0.14, 0.15, 0.17, 1.0), roughness=0.45, metallic=0.84)
    glass_warm = U.make_pbr_material(
        "HeroTavernWindowGlow",
        base_color=(1.0, 0.80, 0.48, 1.0),
        roughness=0.18,
        metallic=0.05,
        emissive_color=(1.0, 0.72, 0.32),
        emissive_strength=1.15,
    )
    ether_sign = U.make_pbr_material(
        "HeroSignEmblem",
        base_color=(0.06, 0.68, 0.74, 1.0),
        roughness=0.25,
        emissive_color=(0.08, 0.78, 0.84),
        emissive_strength=1.5,
    )

    W, D = 7.4, 5.4
    H1 = 2.95  # Pavimento térreo em pedra
    H2 = 2.65  # Pavimento superior em enxaimel saliente (jetty!)
    H_WALL = H1 + H2

    # 1. Embasamento rústico chanfrado em pedra + degraus da entrada
    U.create_box("PlinthBase", (W + 0.34, D + 0.34, 0.52), (0, 0, 0.26), mat=stone_quoin, bevel=0.05)
    U.create_box("GroundFloorStone", (W, D, H1), (0, 0, H1 * 0.5), mat=stone, bevel=0.03)
    # Degraus de pedra esculpidos diante da porta
    U.create_box("EntryStep1", (2.35, 0.82, 0.16), (0.0, -(D * 0.5 + 0.38), 0.08), mat=stone_quoin, bevel=0.025)
    U.create_box("EntryStep2", (2.05, 0.48, 0.16), (0.0, -(D * 0.5 + 0.20), 0.24), mat=stone_quoin, bevel=0.025)

    # 2. Cunhais de pedra 3D individuais alternados nos 4 cantos do térreo (relevo arquitetônico real!)
    for sx in (-1, 1):
        for sy in (-1, 1):
            for k in range(6):
                qz = 0.56 + k * 0.40
                qw = 0.52 if k % 2 == 0 else 0.34
                qd = 0.34 if k % 2 == 0 else 0.52
                U.create_box(
                    f"Quoin_{sx}_{sy}_{k}",
                    (qw, qd, 0.36),
                    (sx * (W * 0.5 - qw * 0.5 + 0.07), sy * (D * 0.5 - qd * 0.5 + 0.07), qz),
                    mat=stone_quoin,
                    bevel=0.025,
                )

    # 3. Pavimento superior em balanço medieval (jetty +0.26m para fora!) sustentado por mísulas de carvalho 3D
    W2, D2 = W + 0.44, D + 0.44
    U.create_box("UpperPlasterBody", (W2, D2, H2), (0, 0, H1 + H2 * 0.5), mat=plaster, bevel=0.02)
    # Viga horizontal de transição (bressummer) + mísulas de carvalho sob o balanço
    for sy in (-1, 1):
        U.create_box(f"JettyBeamY_{sy}", (W2 + 0.14, 0.22, 0.24), (0, sy * (D2 * 0.5 + 0.02), H1 + 0.04), mat=wood, bevel=0.02)
        for bx in (-3.2, -1.9, -0.65, 0.65, 1.9, 3.2):
            U.create_box(f"Corbel_{sy}_{bx}", (0.18, 0.38, 0.34), (bx, sy * (D * 0.5 + 0.09), H1 - 0.16), (sy * 0.42, 0, 0), mat=wood, bevel=0.015)
    for sx in (-1, 1):
        U.create_box(f"JettyBeamX_{sx}", (0.22, D2 + 0.14, 0.24), (sx * (W2 * 0.5 + 0.02), 0, H1 + 0.04), mat=wood, bevel=0.02)

    # 4. Estrutura completa de Enxaimel 3D protuberante (+0.10m de relevo real!) com mãos-francesas diagonais
    for sy in (-1, 1):
        fy = sy * (D2 * 0.5 + 0.04)
        U.create_box(f"TopPlate_{sy}", (W2 + 0.14, 0.20, 0.22), (0, fy, H_WALL - 0.08), mat=wood, bevel=0.015)
        U.create_box(f"MidRail_{sy}", (W2 + 0.10, 0.14, 0.15), (0, fy, H1 + H2 * 0.46), mat=wood, bevel=0.012)
        for px in (-3.82, -1.95, 0.0, 1.95, 3.82):
            U.create_box(f"Post_{sy}_{px}", (0.20, 0.18, H2), (px, fy, H1 + H2 * 0.5), mat=wood, bevel=0.015)
        # Mãos-francesas diagonais clássicas nas extremidades
        for sx_b in (-1, 1):
            U.create_box(
                f"DiagBrace_{sy}_{sx_b}",
                (0.14, 0.15, 1.25),
                (sx_b * 3.35, fy, H1 + 0.65),
                (0, sx_b * 0.62, 0),
                mat=wood,
                bevel=0.012,
            )
    for sx in (-1, 1):
        fx = sx * (W2 * 0.5 + 0.04)
        U.create_box(f"SideTop_{sx}", (0.20, D2 + 0.14, 0.22), (fx, 0, H_WALL - 0.08), mat=wood, bevel=0.015)
        for py in (-2.82, -1.0, 1.0, 2.82):
            U.create_box(f"SidePost_{sx}_{py}", (0.18, 0.20, H2), (fx, py, H1 + H2 * 0.5), mat=wood, bevel=0.015)

    # 5. Porta Medieval 3D Real CC0 (`large_castle_door`) embutida em arco de pedra esculpido na fachada frontal (-Y)
    door_y = -(D * 0.5)
    # Moldura em arco de pedra com pilares e aduelas salientes
    U.create_box("DoorPillarL", (0.32, 0.36, 2.15), (-0.88, door_y - 0.08, 1.28), mat=stone_quoin, bevel=0.03)
    U.create_box("DoorPillarR", (0.32, 0.36, 2.15), ( 0.88, door_y - 0.08, 1.28), mat=stone_quoin, bevel=0.03)
    for ai in range(7):
        ang = math.radians(-68 + ai * 22.6)
        ax = math.sin(ang) * 0.86
        az = 2.12 + math.cos(ang) * 0.48
        U.create_box(f"DoorVoussoir_{ai}", (0.26, 0.38, 0.32), (ax, door_y - 0.09, az), (0, ang, 0), mat=stone_quoin, bevel=0.022)

    door_gltfs = glob.glob(os.path.join(MODELS_CC0, "large_castle_door", "*.gltf"))
    if door_gltfs:
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=door_gltfs[0])
        d_objs = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
        for o in d_objs:
            mw = o.matrix_world.copy()
            o.parent = None
            o.matrix_world = mw
        for o in list(bpy.data.objects):
            if o not in before and o.type != "MESH":
                bpy.data.objects.remove(o, do_unlink=True)
        bpy.ops.object.select_all(action="DESELECT")
        for o in d_objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = d_objs[0]
        if len(d_objs) > 1:
            bpy.ops.object.join()
        door = bpy.context.view_layer.objects.active
        door.name = "HeroCastleDoorCC0"
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        dec_d = door.modifiers.new("OptDoor", "DECIMATE")
        dec_d.ratio = 0.25
        bpy.ops.object.modifier_apply(modifier=dec_d.name)
        dverts = [v.co for v in door.data.vertices]
        dcx = 0.5 * (min(v.x for v in dverts) + max(v.x for v in dverts))
        dcy = 0.5 * (min(v.y for v in dverts) + max(v.y for v in dverts))
        dminz = min(v.z for v in dverts)
        dh = max(max(v.z for v in dverts) - dminz, 0.01)
        dw = max(max(v.x for v in dverts) - min(v.x for v in dverts), 0.01)
        sx_d = 1.52 / dw
        sz_d = 2.28 / dh
        for v in door.data.vertices:
            v.co = Vector(((v.co.x - dcx) * sx_d, (v.co.y - dcy) * 0.35 + (door_y - 0.04), (v.co.z - dminz) * sz_d + 0.30))
        door.data.update()

    # Alpendre medieval esculpido sobre a entrada (colunas de carvalho, mãos-francesas e telhadinho de ardósia)
    for sx_p in (-1.22, 1.22):
        U.create_box(f"PorchBase_{sx_p}", (0.34, 0.34, 0.38), (sx_p, door_y - 1.15, 0.19), mat=stone_quoin, bevel=0.03)
        U.create_box(f"PorchPost_{sx_p}", (0.18, 0.18, 2.38), (sx_p, door_y - 1.15, 1.54), mat=wood, bevel=0.015)
        U.create_box(f"PorchBrace_{sx_p}", (0.12, 0.12, 0.72), (sx_p, door_y - 0.85, 2.48), (0.72, 0, 0), mat=wood, bevel=0.01)
    U.create_box("PorchHeader", (2.78, 0.20, 0.20), (0, door_y - 1.15, 2.74), mat=wood, bevel=0.015)
    # Fiadas de telhas 3D no alpendre
    for r_i in range(4):
        t = r_i / 3.0
        U.create_box(
            f"PorchTileRow_{r_i}",
            (2.96, 0.44, 0.055),
            (0, door_y - 0.22 - t * 1.05, 3.08 - t * 0.36),
            (0.34, 0, 0),
            mat=slate,
            bevel=0.01,
        )

    # 6. Janelas 3D Profundamente Recuadas com Peitoril, Caixilhos e Venezianas Abertas (Térreo + Superior!)
    def add_recessed_window(tag, wx, wy, wz, w_w=1.08, w_h=1.18, is_front=True):
        sign = -1.0 if is_front else 1.0
        # Caixa externa moldurada em carvalho (profundidade 0.22m!)
        U.create_box(f"WinSill_{tag}", (w_w + 0.28, 0.28, 0.12), (wx, wy + sign * 0.09, wz - w_h * 0.5 - 0.05), mat=stone_quoin, bevel=0.02)
        U.create_box(f"WinLintel_{tag}", (w_w + 0.24, 0.22, 0.14), (wx, wy + sign * 0.06, wz + w_h * 0.5 + 0.05), mat=wood, bevel=0.015)
        U.create_box(f"WinJambL_{tag}", (0.11, 0.20, w_h), (wx - w_w * 0.5 - 0.04, wy + sign * 0.05, wz), mat=wood, bevel=0.01)
        U.create_box(f"WinJambR_{tag}", (0.11, 0.20, w_h), (wx + w_w * 0.5 + 0.04, wy + sign * 0.05, wz), mat=wood, bevel=0.01)
        # Vidro quente recuado atrás dos caixilhos
        U.create_box(f"WinGlass_{tag}", (w_w - 0.06, 0.04, w_h - 0.06), (wx, wy + sign * 0.01, wz), mat=glass_warm)
        # Grade de caixilhos em cruz + travessas
        U.create_box(f"WinMulV_{tag}", (0.055, 0.09, w_h - 0.04), (wx, wy + sign * 0.05, wz), mat=wood)
        U.create_box(f"WinMulH_{tag}", (w_w - 0.04, 0.09, 0.055), (wx, wy + sign * 0.05, wz + 0.05), mat=wood)
        # Venezianas abertas dos dois lados com dobradiças em ferro forjado!
        sh_w = w_w * 0.44
        for sx_sh in (-1, 1):
            sh_x = wx + sx_sh * (w_w * 0.5 + sh_w * 0.5 + 0.09)
            U.create_box(f"Shutter_{tag}_{sx_sh}", (sh_w, 0.055, w_h - 0.04), (sh_x, wy + sign * 0.09, wz), (0, 0, sx_sh * sign * 0.18), mat=wood_shutter, bevel=0.01)
            for hz in (-0.34, 0.34):
                U.create_box(f"Hinge_{tag}_{sx_sh}_{hz}", (sh_w * 0.72, 0.072, 0.045), (sh_x - sx_sh * 0.05, wy + sign * 0.095, wz + hz), mat=iron)

    # 2 janelas térreo flanqueando o alpendre
    add_recessed_window("GF_L", -2.35, -D * 0.5, 1.62, 1.05, 1.15, True)
    add_recessed_window("GF_R",  2.35, -D * 0.5, 1.62, 1.05, 1.15, True)
    # 3 janelas pavimento superior em balanço
    add_recessed_window("UF_L", -2.75, -D2 * 0.5, H1 + 1.38, 1.08, 1.18, True)
    add_recessed_window("UF_C",  0.00, -D2 * 0.5, H1 + 1.38, 1.16, 1.24, True)
    add_recessed_window("UF_R",  2.75, -D2 * 0.5, H1 + 1.38, 1.08, 1.18, True)

    # 7. Telhado 3D com Fiadas Sobrepostas de Telhas de Ardósia, Caibros Expostos e Lucarna (Dormer)!
    roof_h = 3.10
    ov_x = 0.62
    ov_y = 0.68
    half_d = D2 * 0.5 + ov_y
    slope_len = math.hypot(half_d, roof_h)
    slope_ang = math.atan2(roof_h, half_d)

    # Empenas (triângulos laterais em reboco + vigas)
    g_mesh = bpy.data.meshes.new("RoofGableCore_mesh")
    g_obj = bpy.data.objects.new("RoofGableCore", g_mesh)
    bpy.context.collection.objects.link(g_obj)
    bm_g = bmesh.new()
    hw, hd = (W2 + 0.06) * 0.5, (D2 + 0.06) * 0.5
    v0 = bm_g.verts.new((-hw, -hd, H_WALL))
    v1 = bm_g.verts.new((-hw,  hd, H_WALL))
    v2 = bm_g.verts.new((-hw,  0.0, H_WALL + roof_h))
    v3 = bm_g.verts.new(( hw, -hd, H_WALL))
    v4 = bm_g.verts.new(( hw,  hd, H_WALL))
    v5 = bm_g.verts.new(( hw,  0.0, H_WALL + roof_h))
    bm_g.faces.new((v0, v1, v2))
    bm_g.faces.new((v4, v3, v5))
    bm_g.faces.new((v0, v3, v5, v2))
    bm_g.faces.new((v1, v2, v5, v4))
    bm_g.faces.new((v0, v1, v4, v3))
    bmesh.ops.recalc_face_normals(bm_g, faces=bm_g.faces)
    bm_g.to_mesh(g_mesh)
    bm_g.free()
    U.apply_cubic_uv(g_obj, scale=0.45)
    U.assign_material(g_obj, plaster)
    # Laje estrutural escura sob o telhado (impede qualquer fresta de luz entre as fiadas de telhas 3D)
    for sy in (-1, 1):
        U.create_box(
            f"RoofDeck_{sy}",
            (W2 + ov_x * 2.0 - 0.08, slope_len, 0.10),
            (0, sy * half_d * 0.5, H_WALL + roof_h * 0.5),
            (-sy * slope_ang, 0, 0),
            mat=slate,
        )

    # 10 fiadas 3D escalonadas e sobrepostas de telhas de ardósia com ângulo correto (-sy * slope_ang!)
    n_courses = 10
    course_len = (slope_len / n_courses) * 1.28
    for sy in (-1, 1):
        for ci in range(n_courses):
            t = (ci + 0.5) / n_courses
            cy = sy * (half_d * (1.0 - t))
            cz = H_WALL + roof_h * t + 0.09
            U.create_box(
                f"SlateCourse_{sy}_{ci}",
                (W2 + ov_x * 2.0, course_len, 0.068),
                (0, cy, cz),
                (-sy * (slope_ang - 0.05), 0, 0),
                mat=slate,
                bevel=0.012,
            )
        # Caibros de carvalho expostos sob o beiral
        for rx_i in range(9):
            rx = -(W2 * 0.5 + 0.35) + rx_i * ((W2 + 0.70) / 8.0)
            U.create_box(f"Rafter_{sy}_{rx_i}", (0.11, 0.85, 0.14), (rx, sy * (half_d - 0.28), H_WALL - 0.02), (-sy * slope_ang, 0, 0), mat=wood, bevel=0.01)

    # Cumeeira esculpida em ardósia + empenas laterais em carvalho (bargeboards alinhados ao caimento!)
    U.create_box("RidgeCap", (W2 + ov_x * 2.0 + 0.14, 0.36, 0.24), (0, 0, H_WALL + roof_h + 0.16), mat=slate, bevel=0.04)
    for sx_b in (-1, 1):
        bx = sx_b * (W2 * 0.5 + ov_x - 0.04)
        for sy_b in (-1, 1):
            U.create_box(
                f"Bargeboard_{sx_b}_{sy_b}",
                (0.14, slope_len + 0.10, 0.24),
                (bx, sy_b * half_d * 0.5, H_WALL + roof_h * 0.5 + 0.06),
                (-sy_b * slope_ang, 0, 0),
                mat=wood,
                bevel=0.015,
            )

    # Lucarna (Dormer) 3D no centro do telhado frontal (-Y)
    dorm_y = -(half_d * 0.48)
    dorm_z = H_WALL + roof_h * 0.44
    U.create_box("DormerBody", (1.65, 1.55, 1.38), (0, dorm_y + 0.35, dorm_z + 0.45), mat=plaster, bevel=0.02)
    U.create_box("DormerGlass", (0.94, 0.06, 0.88), (0, dorm_y - 0.41, dorm_z + 0.45), mat=glass_warm)
    U.create_box("DormerFrameV", (0.06, 0.10, 0.90), (0, dorm_y - 0.42, dorm_z + 0.45), mat=wood)
    U.create_box("DormerFrameH", (0.96, 0.10, 0.06), (0, dorm_y - 0.42, dorm_z + 0.45), mat=wood)
    for sx_d in (-1, 1):
        U.create_box(f"DormerRoof_{sx_d}", (1.18, 1.88, 0.09), (sx_d * 0.52, dorm_y + 0.32, dorm_z + 1.36), (0, sx_d * 0.58, 0), mat=slate, bevel=0.015)

    # 8. Chaminé de pedra esculpida com capitel + potes de barro + Placa suspensa em ferro forjado
    U.create_box("ChimneyShaft", (1.02, 0.98, 3.15), (2.55, 1.15, H_WALL + 2.15), mat=stone, bevel=0.04)
    U.create_box("ChimneyCap", (1.26, 1.22, 0.24), (2.55, 1.15, H_WALL + 3.74), mat=stone_quoin, bevel=0.03)
    U.create_lathe("ChimneyPot1", [(0.0, 0.16), (0.36, 0.13), (0.42, 0.16)], segments=10, location=(2.32, 1.15, H_WALL + 3.84), mat=stone_quoin)
    U.create_lathe("ChimneyPot2", [(0.0, 0.16), (0.36, 0.13), (0.42, 0.16)], segments=10, location=(2.78, 1.15, H_WALL + 3.84), mat=stone_quoin)

    # Suporte em ferro forjado + placa pendurada da Taverna da Rosa de Éter
    U.create_box("SignBracketArm", (0.08, 1.25, 0.08), (1.72, door_y - 0.68, 3.25), mat=iron)
    U.create_box("SignBracketDiag", (0.06, 0.95, 0.06), (1.72, door_y - 0.45, 2.95), (0.68, 0, 0), mat=iron)
    U.create_box("SignBoard", (0.10, 0.88, 0.72), (1.72, door_y - 0.92, 2.75), mat=wood, bevel=0.02)
    U.create_box("SignEtherGem", (0.13, 0.28, 0.28), (1.72, door_y - 0.92, 2.75), (math.pi * 0.25, 0, 0), mat=ether_sign, bevel=0.01)

    U.export_asset_bundle("valdren_hero_tavern", "Buildings", export_lod1=True, lod1_ratio=0.45)


def build_natural_river_section():
    """Cria um trecho de rio natural em camadas: leito rochoso esculpido mais fundo no centro,
    seixos/margens naturais, superfície d'água translúcida ondulada com brilho físico e espuma de margem."""
    U.reset_scene()

    bed_mat = U.make_pbr_material("RiverBedDarkStone", texture_set="rock_cc0", base_color=(0.24, 0.29, 0.28, 1.0), roughness=0.92, uv_scale=(4.0, 10.0))
    bank_mat = U.make_pbr_material("RiverBankMoss", texture_set="dirt_moss_cc0", base_color=(0.56, 0.62, 0.50, 1.0), roughness=0.90, uv_scale=(3.0, 9.0))
    water_mat = U.make_pbr_material(
        "RiverWaterNatural",
        texture_set="river_water",
        base_color=(0.06, 0.34, 0.42, 1.0),
        roughness=0.07,
        metallic=0.14,
        uv_scale=(2.5, 8.0),
    )
    # Transparência suave na água para enxergar o leito rochoso mais claro nas margens e escuro no centro!
    nt = water_mat.node_tree
    bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf:
        bsdf.inputs["Alpha"].default_value = 0.78
        if "Transmission Weight" in bsdf.inputs:
            bsdf.inputs["Transmission Weight"].default_value = 0.45
    if hasattr(water_mat, "blend_method"):
        water_mat.blend_method = "BLEND"

    foam_mat = U.make_pbr_material("RiverShoreFoam", base_color=(0.76, 0.90, 0.94, 1.0), roughness=0.55)
    f_bsdf = next((n for n in foam_mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if f_bsdf:
        f_bsdf.inputs["Alpha"].default_value = 0.42

    # 1. Leito rochoso esculpido (canal em U com profundidade variável -0.45m nas margens até -2.1m no centro)
    bed_mesh = bpy.data.meshes.new("RiverBed_mesh")
    bed_obj = bpy.data.objects.new("RiverBed", bed_mesh)
    bpy.context.collection.objects.link(bed_obj)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.verify()
    nx, ny = 18, 36
    W_R, L_R = 12.6, 36.0
    grid = []
    for j in range(ny + 1):
        v_t = j / ny
        y = (v_t - 0.5) * L_R
        row = []
        for i in range(nx + 1):
            u_t = i / nx
            x = (u_t - 0.5) * W_R
            edge_dist = abs(u_t - 0.5) * 2.0  # 0 no centro, 1 nas margens
            depth = -1.95 * (1.0 - edge_dist ** 2.2) - 0.15
            ripple = math.sin(x * 1.4 + y * 0.7) * 0.12 + math.cos(x * 2.1 - y * 0.9) * 0.08
            row.append(bm.verts.new((x, y, depth + ripple)))
        grid.append(row)
    for j in range(ny):
        for i in range(nx):
            f = bm.faces.new((grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]))
            f.smooth = True
            for loop in f.loops:
                loop[uv].uv = (loop.vert.co.x / 5.0, loop.vert.co.y / 5.0)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(bed_mesh)
    bm.free()
    U.assign_material(bed_obj, bed_mat)

    # 2. Margens orgânicas suaves com terra e musgo
    for sx in (-1, 1):
        U.create_box(f"RiverBankSlope_{sx}", (2.4, L_R, 0.45), (sx * (W_R * 0.5 - 0.6), 0, -0.45), (0, sx * 0.34, 0), mat=bank_mat, bevel=0.06)

    # 3. Superfície d'água natural ondulada (em z = -0.78m)
    w_mesh = bpy.data.meshes.new("WaterSurface_mesh")
    w_obj = bpy.data.objects.new("WaterSurface", w_mesh)
    bpy.context.collection.objects.link(w_obj)
    bm2 = bmesh.new()
    uv2 = bm2.loops.layers.uv.verify()
    wgrid = []
    for j in range(ny + 1):
        v_t = j / ny
        y = (v_t - 0.5) * L_R
        row = []
        for i in range(nx + 1):
            u_t = i / nx
            x = (u_t - 0.5) * (W_R - 0.6)
            wave = math.sin(y * 1.1 + x * 0.6) * 0.035 + math.cos(y * 2.3 - x * 1.2) * 0.018
            row.append(bm2.verts.new((x, y, -0.78 + wave)))
        wgrid.append(row)
    for j in range(ny):
        for i in range(nx):
            f = bm2.faces.new((wgrid[j][i], wgrid[j][i + 1], wgrid[j + 1][i + 1], wgrid[j + 1][i]))
            f.smooth = True
            for loop in f.loops:
                loop[uv2].uv = (loop.vert.co.x / 4.2, loop.vert.co.y / 4.2)
    bmesh.ops.recalc_face_normals(bm2, faces=bm2.faces)
    bm2.to_mesh(w_mesh)
    bm2.free()
    U.assign_material(w_obj, water_mat)

    # 4. Faixas sutis de espuma e interação visual nas duas margens
    for sx in (-1, 1):
        for k in range(12):
            fy = -15.5 + k * 2.85 + (k % 2) * 0.4
            fx = sx * (W_R * 0.5 - 1.18) + math.sin(k * 1.7) * 0.18
            U.create_sculpted_sphere(f"ShoreFoam_{sx}_{k}", (0.48, 1.35, 0.03), (fx, fy, -0.75), subdivisions=1, noise_amp=0.18, seed=70 + k, mat=foam_mat)

    U.export_asset_bundle("valdren_natural_river", "Environment", export_lod1=False)


if __name__ == "__main__":
    print("=== [Blender 4.5 LTS] Construindo Taverna Heroica 3D e Rio Natural em Camadas ===")
    build_hero_medieval_tavern()
    build_natural_river_section()
    print("=== Taverna Heroica 3D e Rio Natural concluídos ===")
