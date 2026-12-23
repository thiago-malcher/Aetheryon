"""
Aetheryon — Gerador Automatizado de Arquitetura Medieval Modular de Valdren (Blender 4.5 LTS).
Produz arquivos .blend editáveis + .usdz (RealityKit) + _lod1.usdz + .glb (WebGL2) para:
- Portão monumental com arco chanfrado, torres e ameias
- Casa medieval em enxaimel detalhada (telhado com telhas, janelas iluminadas, porta, chaminé)
- Taverna de Valdren (dois andares, varanda de madeira, letreiro suspenso)
- Ferraria de Valdren (forja com brasas, bigorna, cobertura de madeira)
- Torre defensiva cilíndrica com ameias e pináculo cônico
- Muralha modular de pedra com contrafortes
- Ponte de pedra com arcos duplos e parapeitos chanfrados
- Escadaria medieval de pedra
- Estátua monumental de pedra de Valdren (inspirada em Aetheryon_Conceito_3D.png)
- Fonte octogonal de pedra com cristal de Éter
- Banca de mercado, carroça com rodas raiadas, barril, caixote, banco, braseiro, lanterna de Éter, aglomerado de cristais e estandarte
"""

import os
import sys
import math
import bpy
import bmesh
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import aetheryon_pipeline_utils as U


def shared_mats():
    return {
        "stone": U.make_pbr_material("CastleStoneCC0", texture_set="castle_stone_cc0", roughness=0.86, metallic=0.02, uv_scale=(1.4, 1.4)),
        "stone_trim": U.make_pbr_material("LightStoneCC0", texture_set="castle_stone_cc0", base_color=(0.66, 0.65, 0.62, 1), roughness=0.80, metallic=0.02, uv_scale=(1.1, 1.1)),
        "moss_stone": U.make_pbr_material("MossyStoneCC0", texture_set="rock_cc0", roughness=0.88, metallic=0.02, uv_scale=(1.3, 1.3)),
        "plaster": U.make_pbr_material("PlasterCC0", texture_set="plaster_cc0", roughness=0.88, metallic=0.0, uv_scale=(1.4, 1.2)),
        "wood": U.make_pbr_material("AgedWoodCC0", texture_set="aged_wood_cc0", roughness=0.82, metallic=0.02, uv_scale=(1.6, 1.6)),
        "roof": U.make_pbr_material("SlateRoofCC0", texture_set="roof_slate_cc0", roughness=0.76, metallic=0.03, uv_scale=(2.4, 2.4)),
        "iron": U.make_pbr_material("ForgedIronCC0", texture_set="steel_cc0", base_color=(0.18, 0.20, 0.22, 1), roughness=0.52, metallic=0.80, uv_scale=(1.5, 1.5)),
        "steel": U.make_pbr_material("ForgedSteelCC0", texture_set="steel_cc0", roughness=0.42, metallic=0.84, uv_scale=(1.5, 1.5)),
        "gold": U.make_pbr_material("ValdrenAgedGold", base_color=(0.72, 0.58, 0.28, 1), roughness=0.38, metallic=0.82),
        "banner": U.make_pbr_material("BannerEtherPBR", texture_set="banner_ether", roughness=0.82, uv_scale=(1.0, 1.0)),
        "awning_ivory": U.make_pbr_material("AwningIvoryPBR", texture_set="awning_ivory", roughness=0.90, uv_scale=(1.0, 1.0)),
        "awning_burgundy": U.make_pbr_material("AwningBurgundyPBR", texture_set="awning_burgundy", roughness=0.90, uv_scale=(1.0, 1.0)),
        "window": U.make_pbr_material("WarmWindowGlow", base_color=(0.95, 0.62, 0.24, 1), roughness=0.22, emissive_color=(1.0, 0.58, 0.18), emissive_strength=1.15),
        "fire": U.make_pbr_material("BrazierFireGlow", base_color=(1.0, 0.52, 0.12, 1), roughness=0.24, emissive_color=(1.0, 0.44, 0.08), emissive_strength=2.8),
        "ether": U.make_pbr_material("EtherCrystalGlow", base_color=(0.06, 0.72, 0.78, 1), roughness=0.16, metallic=0.08, emissive_color=(0.08, 0.80, 0.86), emissive_strength=2.4),
        "water": U.make_pbr_material("FountainWaterPBR", texture_set="river_water", roughness=0.10, metallic=0.12, emissive_color=(0.02, 0.18, 0.22), emissive_strength=0.32),
        "foliage": U.make_pbr_material("WindowFoliagePBR", texture_set="foliage_leaf", roughness=0.84),
        "flower": U.make_pbr_material("FlowerBoxPurple", base_color=(0.44, 0.24, 0.62, 1), roughness=0.82),
    }


def add_gable_roof(name, width, depth, height, base_z, mat, overhang=0.35):
    mesh = bpy.data.meshes.new(name + "_mesh")
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bm = bmesh.new()
    hw = (width + overhang * 2) * 0.5
    hd = (depth + overhang * 2) * 0.5
    # Em Blender Z é para cima; cumeeira ao longo de X
    v0 = bm.verts.new((-hw, -hd, base_z))
    v1 = bm.verts.new(( hw, -hd, base_z))
    v2 = bm.verts.new(( hw,  hd, base_z))
    v3 = bm.verts.new((-hw,  hd, base_z))
    r0 = bm.verts.new((-hw,  0.0, base_z + height))
    r1 = bm.verts.new(( hw,  0.0, base_z + height))
    bm.faces.new((v0, v1, r1, r0))
    bm.faces.new((v2, v3, r0, r1))
    bm.faces.new((v3, v0, r0))
    bm.faces.new((v1, v2, r1))
    bm.faces.new((v3, v2, v1, v0))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    U.apply_cubic_uv(obj, scale=0.45)
    U.assign_material(obj, mat)
    return obj


def build_gatehouse():
    U.reset_scene()
    M = shared_mats()
    # Torres laterais com base chanfrada e ameias
    for sx in (-3.6, 3.6):
        U.create_box(f"TowerPlinth_{sx}", (3.6, 3.3, 1.0), (sx, 0, 0.5), mat=M["moss_stone"], bevel=0.06)
        U.create_box(f"TowerBody_{sx}", (3.2, 3.0, 6.8), (sx, 0, 4.4), mat=M["stone"], bevel=0.05)
        U.create_box(f"TowerCornice_{sx}", (3.55, 3.35, 0.35), (sx, 0, 7.85), mat=M["stone_trim"], bevel=0.04)
        for mx in (-1.2, 0.0, 1.2):
            U.create_box(f"MerlonF_{sx}_{mx}", (0.72, 0.52, 0.85), (sx + mx, -1.4, 8.45), mat=M["stone_trim"], bevel=0.03)
            U.create_box(f"MerlonB_{sx}_{mx}", (0.72, 0.52, 0.85), (sx + mx,  1.4, 8.45), mat=M["stone_trim"], bevel=0.03)
        # Nicho de estátua lateral
        U.create_box(f"TowerButtress_{sx}", (0.55, 0.55, 5.2), (sx + (1.7 if sx > 0 else -1.7), -1.4, 2.6), mat=M["stone_trim"], bevel=0.04)

    # Corpo central acima do arco
    U.create_box("GateUpperWall", (4.4, 2.7, 3.1), (0, 0, 6.25), mat=M["stone"], bevel=0.05)
    U.create_box("GateTopCornice", (4.5, 3.0, 0.35), (0, 0, 7.85), mat=M["stone_trim"], bevel=0.04)
    for mx in (-1.4, 0.0, 1.4):
        U.create_box(f"CenterMerlon_{mx}", (0.75, 0.52, 0.85), (mx, -1.25, 8.45), mat=M["stone_trim"], bevel=0.03)

    # Arco medieval em aduelas (voussoirs)
    arch_segs = 11
    for i in range(arch_segs):
        t = i / (arch_segs - 1)
        ang = math.pi * t
        ax = math.cos(ang) * 2.05
        az = 3.25 + math.sin(ang) * 1.45
        U.create_box(f"ArchStone_{i}", (0.58, 2.86, 0.55), (ax, 0, az), (0, -(ang - math.pi * 0.5), 0), mat=M["stone_trim"], bevel=0.03)

    # Grade de ferro forjado (portcullis)
    for px in (-1.65, -1.1, -0.55, 0.0, 0.55, 1.1, 1.65):
        U.create_box(f"PortBarV_{px}", (0.10, 0.10, 4.5), (px, 0.2, 2.25), mat=M["iron"])
    for pz in (0.75, 1.65, 2.55, 3.45, 4.25):
        U.create_box(f"PortBarH_{pz}", (3.85, 0.13, 0.11), (0, 0.2, pz), mat=M["iron"])

    U.export_asset_bundle("valdren_gatehouse", "Environment", export_lod1=True, lod1_ratio=0.55)


def build_timber_house():
    U.reset_scene()
    M = shared_mats()
    # Fundação de pedra rústica
    U.create_box("StoneBase", (5.2, 4.6, 1.05), (0, 0, 0.525), mat=M["moss_stone"], bevel=0.05)
    # Pavimento térreo e pavimento superior saliente (jetty medieval)
    U.create_box("GroundWalls", (4.95, 4.35, 2.0), (0, 0, 2.0), mat=M["plaster"])
    U.create_box("UpperWalls", (5.25, 4.65, 1.55), (0, 0, 3.65), mat=M["plaster"])

    # Enxaimel detalhado em madeira escura
    for sx in (-2.52, -0.85, 0.85, 2.52):
        U.create_box(f"PostF_{sx}", (0.18, 0.18, 3.55), (sx, -2.30, 2.75), mat=M["wood"], bevel=0.015)
        U.create_box(f"PostB_{sx}", (0.18, 0.18, 3.55), (sx,  2.30, 2.75), mat=M["wood"], bevel=0.015)
    for sz in (1.08, 2.95, 4.40):
        U.create_box(f"BeamF_{sz}", (5.38, 0.22, 0.20), (0, -2.32, sz), mat=M["wood"], bevel=0.015)
        U.create_box(f"BeamB_{sz}", (5.38, 0.22, 0.20), (0,  2.32, sz), mat=M["wood"], bevel=0.015)
        U.create_box(f"BeamL_{sz}", (0.22, 4.78, 0.20), (-2.62, 0, sz), mat=M["wood"], bevel=0.015)
        U.create_box(f"BeamR_{sz}", (0.22, 4.78, 0.20), ( 2.62, 0, sz), mat=M["wood"], bevel=0.015)

    # Porta de carvalho com degrau e ferragens
    U.create_box("DoorStep", (1.5, 0.55, 0.22), (-1.2, -2.42, 0.11), mat=M["stone_trim"], bevel=0.02)
    U.create_box("DoorFrame", (1.28, 0.22, 2.15), (-1.2, -2.28, 1.18), mat=M["wood"], bevel=0.02)
    U.create_box("DoorPanel", (1.02, 0.12, 1.98), (-1.2, -2.25, 1.12), mat=M["wood"])
    U.create_box("DoorHinge1", (0.72, 0.05, 0.08), (-1.28, -2.33, 1.65), mat=M["iron"])
    U.create_box("DoorHinge2", (0.72, 0.05, 0.08), (-1.28, -2.33, 0.72), mat=M["iron"])

    # Janelas iluminadas com caixilhos e floreiras (detalhe característico do conceito 3D)
    for wx, wz in ((1.15, 2.15), (1.15, 3.68), (-1.2, 3.68)):
        U.create_box(f"WinFrame_{wx}_{wz}", (1.18, 0.20, 1.05), (wx, -2.32, wz), mat=M["wood"], bevel=0.015)
        U.create_box(f"WinGlass_{wx}_{wz}", (0.94, 0.08, 0.82), (wx, -2.34, wz), mat=M["window"])
        U.create_box(f"WinMullionV_{wx}_{wz}", (0.06, 0.12, 0.86), (wx, -2.37, wz), mat=M["wood"])
        U.create_box(f"WinMullionH_{wx}_{wz}", (0.98, 0.12, 0.06), (wx, -2.37, wz), mat=M["wood"])
        U.create_box(f"FlowerBox_{wx}_{wz}", (1.12, 0.30, 0.24), (wx, -2.44, wz - 0.54), mat=M["wood"], bevel=0.015)
        U.create_sculpted_sphere(f"FlowerBush_{wx}_{wz}", (0.48, 0.14, 0.16), (wx, -2.46, wz - 0.38), subdivisions=2, noise_amp=0.15, mat=M["flower"])

    # Janela lateral
    U.create_box("SideWinFrame", (0.20, 1.25, 1.05), (2.64, 0, 2.2), mat=M["wood"], bevel=0.015)
    U.create_box("SideWinGlass", (0.08, 1.02, 0.82), (2.67, 0, 2.2), mat=M["window"])

    # Telhado de duas águas com telhas, cumeeira e chaminé de pedra
    add_gable_roof("SlateRoof", 5.25, 4.65, 2.45, 4.38, M["roof"], overhang=0.45)
    U.create_box("RoofRidge", (6.25, 0.24, 0.22), (0, 0, 6.84), mat=M["wood"], bevel=0.02)
    U.create_box("ChimneyStack", (0.92, 0.92, 3.4), (1.75, 1.15, 6.0), mat=M["stone"], bevel=0.04)
    U.create_box("ChimneyCap", (1.12, 1.12, 0.22), (1.75, 1.15, 7.75), mat=M["stone_trim"], bevel=0.03)

    U.export_asset_bundle("valdren_timber_house", "Buildings", export_lod1=True, lod1_ratio=0.50)


def build_tavern():
    U.reset_scene()
    M = shared_mats()
    # Taverna imponente de dois andares com alpendre e letreiro suspenso
    U.create_box("TavernBase", (6.6, 5.2, 2.5), (0, 0, 1.25), mat=M["stone"], bevel=0.05)
    U.create_box("TavernUpper", (7.0, 5.6, 2.2), (0, 0, 3.60), mat=M["plaster"], bevel=0.03)
    for sx in (-3.45, -1.15, 1.15, 3.45):
        U.create_box(f"TavPost_{sx}", (0.20, 0.20, 2.25), (sx, -2.78, 3.6), mat=M["wood"])
    U.create_box("TavBeamMid", (7.15, 0.26, 0.24), (0, -2.80, 2.52), mat=M["wood"])
    U.create_box("TavBeamTop", (7.15, 0.26, 0.24), (0, -2.80, 4.70), mat=M["wood"])

    # Alpendre de entrada + placa de taverna pendurada em ferro
    U.create_box("PorchPostL", (0.18, 0.18, 2.4), (-1.2, -3.55, 1.2), mat=M["wood"])
    U.create_box("PorchPostR", (0.18, 0.18, 2.4), ( 1.2, -3.55, 1.2), mat=M["wood"])
    U.create_box("PorchRoof", (2.9, 1.35, 0.16), (0, -3.25, 2.42), (0.22, 0, 0), mat=M["roof"])
    U.create_box("TavDoor", (1.45, 0.18, 2.15), (0, -2.62, 1.08), mat=M["wood"], bevel=0.02)
    U.create_box("SignArm", (0.08, 1.1, 0.08), (2.2, -3.15, 2.75), mat=M["iron"])
    U.create_box("SignBoard", (0.08, 0.72, 0.56), (2.2, -3.35, 2.38), mat=M["wood"], bevel=0.02)
    U.create_box("SignCrest", (0.11, 0.30, 0.30), (2.2, -3.35, 2.38), mat=M["gold"])

    for wx in (-2.2, 2.2):
        for wz, wy in ((1.45, -2.62), (3.65, -2.82)):
            U.create_box(f"TavWinFrame_{wx}_{wz}", (1.30, 0.20, 1.12), (wx, wy, wz), mat=M["wood"], bevel=0.015)
            U.create_box(f"TavWin_{wx}_{wz}", (1.06, 0.06, 0.88), (wx, wy - 0.11, wz), mat=M["window"])
            U.create_box(f"TavMulV_{wx}_{wz}", (0.07, 0.06, 0.92), (wx, wy - 0.135, wz), mat=M["wood"])
            U.create_box(f"TavMulH_{wx}_{wz}", (1.10, 0.06, 0.07), (wx, wy - 0.135, wz), mat=M["wood"])
    U.create_box("TavWinCFrame", (1.38, 0.20, 1.16), (0, -2.82, 3.65), mat=M["wood"], bevel=0.015)
    U.create_box("TavWinC", (1.14, 0.06, 0.92), (0, -2.93, 3.65), mat=M["window"])
    U.create_box("TavMulCV", (0.07, 0.06, 0.96), (0, -2.955, 3.65), mat=M["wood"])
    U.create_box("TavMulCH", (1.18, 0.06, 0.07), (0, -2.955, 3.65), mat=M["wood"])

    add_gable_roof("TavernRoof", 7.0, 5.6, 2.85, 4.70, M["roof"], overhang=0.52)
    U.create_box("TavChimney", (1.05, 1.05, 3.9), (-2.3, 1.4, 6.2), mat=M["stone"], bevel=0.04)

    U.export_asset_bundle("valdren_tavern", "Buildings", export_lod1=True, lod1_ratio=0.50)


def build_smithy():
    U.reset_scene()
    M = shared_mats()
    # Pavilhão da Ferraria: piso de pedra, fornalha com brasas, chaminé, bigorna e cobertura
    U.create_box("SmithyFloor", (5.4, 4.4, 0.32), (0, 0, 0.16), mat=M["moss_stone"], bevel=0.03)
    for sx in (-2.4, 2.4):
        for sy in (-1.9, 1.9):
            U.create_box(f"SmPost_{sx}_{sy}", (0.24, 0.24, 3.1), (sx, sy, 1.7), mat=M["wood"], bevel=0.02)
    U.create_box("SmithyBackWall", (5.1, 0.45, 3.1), (0, 1.95, 1.7), mat=M["stone"], bevel=0.04)

    # Forja de pedra com braseiro incandescente
    U.create_box("ForgeHearth", (1.8, 1.4, 1.15), (-1.2, 1.15, 0.85), mat=M["stone"], bevel=0.04)
    U.create_box("ForgeCoals", (1.1, 0.85, 0.25), (-1.2, 1.05, 1.42), mat=M["fire"])
    U.create_box("ForgeHood", (1.7, 1.35, 1.4), (-1.2, 1.2, 2.75), mat=M["stone_trim"], bevel=0.04)
    U.create_box("ForgeChimney", (1.0, 1.0, 3.2), (-1.2, 1.3, 4.85), mat=M["stone"], bevel=0.04)

    # Bigorna sobre cepo de carvalho
    U.create_lathe("AnvilStump", [(0.32, 0.34), (0.92, 0.30)], segments=12, location=(1.1, -0.35, 0), mat=M["wood"])
    U.create_box("AnvilBase", (0.58, 0.34, 0.18), (1.1, -0.35, 1.00), mat=M["iron"], bevel=0.02)
    U.create_box("AnvilTop", (0.88, 0.28, 0.22), (1.1, -0.35, 1.19), mat=M["steel"], bevel=0.02)

    add_gable_roof("SmithyRoof", 5.4, 4.4, 1.95, 3.22, M["roof"], overhang=0.45)
    U.export_asset_bundle("valdren_smithy", "Buildings", export_lod1=True, lod1_ratio=0.50)


def build_castle_tower():
    U.reset_scene()
    M = shared_mats()
    U.create_lathe("TowerBase", [(0.0, 2.55), (1.6, 2.25), (8.2, 2.05), (8.8, 2.35), (9.6, 2.35)], segments=16, mat=M["stone"], smooth=False)
    for i in range(8):
        a = i * math.tau / 8.0
        U.create_box(f"TowerMerlon_{i}", (0.75, 0.45, 0.85), (math.cos(a) * 2.12, math.sin(a) * 2.12, 10.0), (0, 0, a + math.pi * 0.5), mat=M["stone_trim"], bevel=0.03)
    U.create_lathe("TowerSpire", [(9.5, 2.25), (12.8, 0.55), (13.6, 0.02)], segments=16, mat=M["roof"], smooth=False)
    U.export_asset_bundle("valdren_castle_tower", "Buildings", export_lod1=True, lod1_ratio=0.50)


def build_stone_wall():
    U.reset_scene()
    M = shared_mats()
    U.create_box("WallPlinth", (6.0, 2.4, 0.9), (0, 0, 0.45), mat=M["moss_stone"], bevel=0.05)
    U.create_box("WallBody", (6.0, 2.0, 4.6), (0, 0, 3.2), mat=M["stone"], bevel=0.04)
    U.create_box("WallCornice", (6.1, 2.35, 0.30), (0, 0, 5.65), mat=M["stone_trim"], bevel=0.03)
    for mx in (-2.25, -0.75, 0.75, 2.25):
        U.create_box(f"WallMerlon_{mx}", (0.82, 0.48, 0.85), (mx, -0.9, 6.22), mat=M["stone_trim"], bevel=0.03)
    for bx in (-2.4, 2.4):
        U.create_box(f"Buttress_{bx}", (0.65, 0.65, 4.2), (bx, -1.15, 2.1), mat=M["stone_trim"], bevel=0.04)
    U.export_asset_bundle("valdren_stone_wall", "Environment", export_lod1=True, lod1_ratio=0.55)


def build_stone_bridge():
    U.reset_scene()
    M = shared_mats()
    cobble = U.make_pbr_material("BridgeCobbleCC0", texture_set="cobblestone_cc0", roughness=0.84, uv_scale=(2.6, 1.3))
    U.create_box("BridgeDeck", (11.2, 5.0, 0.48), (0, 0, -0.24), mat=cobble, bevel=0.03)
    # Guardas laterais com capitel chanfrado
    for sy in (-2.38, 2.38):
        U.create_box(f"BridgeParapet_{sy}", (10.8, 0.52, 1.05), (0, sy, 0.52), mat=M["stone"], bevel=0.04)
        U.create_box(f"BridgeCap_{sy}", (11.0, 0.64, 0.16), (0, sy, 1.10), mat=M["stone_trim"], bevel=0.03)
    # Pilares e quebra-mares triangulares
    for px in (-3.6, 0.0, 3.6):
        U.create_box(f"BridgePier_{px}", (1.15, 5.2, 2.5), (px, 0, -1.45), mat=M["moss_stone"], bevel=0.06)
        U.create_box(f"CutwaterF_{px}", (0.85, 0.85, 1.4), (px, -2.65, -1.65), (0, 0, math.pi / 4), mat=M["stone_trim"], bevel=0.03)
        U.create_box(f"CutwaterB_{px}", (0.85, 0.85, 1.4), (px,  2.65, -1.65), (0, 0, math.pi / 4), mat=M["stone_trim"], bevel=0.03)
    # Arcos de pedra nos dois vãos
    for span_x in (-1.8, 1.8):
        for i in range(7):
            ang = math.pi * (i / 6.0)
            ax = span_x + math.cos(ang) * 1.35
            az = -1.25 + math.sin(ang) * 0.92
            U.create_box(f"BridgeArch_{span_x}_{i}", (0.52, 5.18, 0.36), (ax, 0, az), (0, -(ang - math.pi * 0.5), 0), mat=M["stone_trim"], bevel=0.02)
    U.export_asset_bundle("valdren_stone_bridge", "Environment", export_lod1=True, lod1_ratio=0.55)


def build_staircase():
    U.reset_scene()
    M = shared_mats()
    for i in range(6):
        U.create_box(f"Step_{i}", (2.6, 0.48, 0.24 * (i + 1)), (0, i * 0.42, 0.12 * (i + 1)), mat=M["stone_trim"], bevel=0.02)
    for sx in (-1.45, 1.45):
        U.create_box(f"StairCheek_{sx}", (0.34, 2.75, 1.15), (sx, 1.05, 0.58), mat=M["stone"], bevel=0.03)
    U.export_asset_bundle("valdren_staircase", "Environment", export_lod1=True)


def build_guardian_statue():
    """Estátua monumental de pedra de um Guardião antigo de Valdren (inspirada no conceito 3D)."""
    U.reset_scene()
    M = shared_mats()
    s = M["stone_trim"]
    ms = M["moss_stone"]
    # Pedestal em 3 degraus
    U.create_box("PedBase", (1.9, 1.9, 0.35), (0, 0, 0.175), mat=ms, bevel=0.04)
    U.create_box("PedMid", (1.45, 1.45, 0.95), (0, 0, 0.82), mat=s, bevel=0.04)
    U.create_box("PedCap", (1.65, 1.65, 0.22), (0, 0, 1.40), mat=s, bevel=0.03)
    # Manto esculpido em pedra
    U.create_lathe("StatueRobe", [(1.50, 0.58), (2.25, 0.48), (3.15, 0.44), (3.42, 0.22)], segments=14, mat=s, smooth=True)
    # Ombreiras, braços cruzados na espada e capuz
    U.create_sculpted_sphere("StatueShoulderL", (0.28, 0.24, 0.24), (-0.44, 0, 3.12), subdivisions=2, mat=s)
    U.create_sculpted_sphere("StatueShoulderR", (0.28, 0.24, 0.24), ( 0.44, 0, 3.12), subdivisions=2, mat=s)
    U.create_sculpted_sphere("StatueHood", (0.26, 0.30, 0.32), (0, 0.02, 3.62), subdivisions=3, noise_amp=0.06, mat=s)
    U.create_box("StatueArms", (0.72, 0.24, 0.22), (0, -0.34, 2.75), mat=s, bevel=0.04)
    # Espada vertical apoiada no chão à frente da estátua
    U.create_box("StatueSwordBlade", (0.14, 0.07, 1.55), (0, -0.46, 2.30), mat=s, bevel=0.015)
    U.create_box("StatueSwordGuard", (0.58, 0.10, 0.10), (0, -0.46, 2.95), mat=s, bevel=0.015)
    U.export_asset_bundle("valdren_statue", "Props", export_lod1=True, lod1_ratio=0.45)


def build_fountain():
    U.reset_scene()
    M = shared_mats()
    U.create_lathe("FountainRimOuter", [(0.0, 2.15), (0.65, 2.05), (0.78, 2.20), (0.85, 1.95)], segments=8, mat=M["stone_trim"], smooth=False)
    U.create_lathe("FountainWater", [(0.55, 1.92), (0.62, 1.92)], segments=8, mat=M["water"], smooth=True)
    U.create_lathe("FountainPillar", [(0.55, 0.48), (1.45, 0.32), (1.62, 0.85), (1.76, 0.78), (2.25, 0.22)], segments=12, mat=M["stone_trim"], smooth=True)
    U.create_lathe("FountainEtherOrb", [(2.32, 0.02), (2.68, 0.26), (3.04, 0.02)], segments=6, mat=M["ether"], smooth=False)
    U.export_asset_bundle("valdren_fountain", "Props", export_lod1=True)


def build_market_stall(variant_name, awning_mat_key):
    U.reset_scene()
    M = shared_mats()
    w, d = 3.8, 2.6
    for sx in (-w * 0.44, w * 0.44):
        for sy in (-d * 0.42, d * 0.42):
            h = 2.85 if sy > 0 else 2.38
            U.create_box(f"Post_{sx}_{sy}", (0.14, 0.14, h), (sx, sy, h * 0.5), mat=M["wood"], bevel=0.015)
    # Vigas superiores + balcão + prateleiras
    U.create_box("RafterL", (0.12, d * 1.05, 0.12), (-w * 0.44, 0, 2.62), (0.18, 0, 0), mat=M["wood"])
    U.create_box("RafterR", (0.12, d * 1.05, 0.12), ( w * 0.44, 0, 2.62), (0.18, 0, 0), mat=M["wood"])
    U.create_box("CounterBase", (w * 0.90, d * 0.50, 0.94), (0, -d * 0.12, 0.47), mat=M["wood"], bevel=0.02)
    U.create_box("CounterTop", (w * 0.98, d * 0.62, 0.10), (0, -d * 0.12, 0.98), mat=M["wood"], bevel=0.015)
    # Toldo listrado inclinado com aba frontal
    U.create_box("CanopyTop", (w * 1.12, d * 1.22, 0.10), (0, 0, 2.68), (0.18, 0, 0), mat=M[awning_mat_key], bevel=0.02, uv_scale=0.35)
    U.create_box("CanopyValance", (w * 1.12, 0.06, 0.28), (0, -d * 0.60, 2.32), mat=M[awning_mat_key], uv_scale=0.35)
    # Frascos alquímicos de Éter e ouro sobre o balcão
    for i, fx in enumerate((-1.1, -0.45, 0.25, 0.95)):
        U.create_lathe(f"Flask_{i}", [(1.03, 0.08), (1.14, 0.12), (1.26, 0.05), (1.33, 0.06)], segments=10, location=(fx, -0.25, 0), mat=M["ether"] if i % 2 == 0 else M["gold"])
    U.export_asset_bundle(variant_name, "Props", export_lod1=True)


def build_props_pack():
    # 1. Barril cooperado com aros de ferro
    U.reset_scene()
    M = shared_mats()
    U.create_lathe("BarrelWood", [(0.0, 0.28), (0.18, 0.35), (0.46, 0.39), (0.74, 0.35), (0.92, 0.28)], segments=16, mat=M["wood"])
    for hz in (0.16, 0.46, 0.76):
        r = 0.402 if abs(hz - 0.46) < 0.1 else 0.362
        U.create_lathe(f"Hoop_{hz}", [(hz - 0.028, r), (hz + 0.028, r)], segments=16, mat=M["iron"])
    U.export_asset_bundle("valdren_barrel", "Props", export_lod1=True)

    # 2. Caixote reforçado com cantoneiras
    U.reset_scene()
    M = shared_mats()
    U.create_box("CrateCore", (0.92, 0.92, 0.88), (0, 0, 0.44), mat=M["wood"], bevel=0.02)
    for sz in (0.08, 0.80):
        U.create_box(f"CrateRim_{sz}", (0.98, 0.98, 0.11), (0, 0, sz), mat=M["wood"], bevel=0.015)
    U.create_box("CrateDiag", (0.11, 0.99, 1.02), (0, 0, 0.44), (0, 0.78, 0), mat=M["wood"])
    U.export_asset_bundle("valdren_crate", "Props", export_lod1=False)

    # 3. Carroça medieval com rodas raiadas
    U.reset_scene()
    M = shared_mats()
    U.create_box("CartBed", (2.0, 1.2, 0.14), (0, 0, 0.68), mat=M["wood"], bevel=0.02)
    U.create_box("CartSideL", (2.0, 0.09, 0.64), (0, -0.56, 1.02), mat=M["wood"], bevel=0.015)
    U.create_box("CartSideR", (2.0, 0.09, 0.64), (0,  0.56, 1.02), mat=M["wood"], bevel=0.015)
    U.create_box("CartBack", (0.09, 1.2, 0.64), (-0.96, 0, 1.02), mat=M["wood"], bevel=0.015)
    for sy in (-0.36, 0.36):
        U.create_box(f"CartShaft_{sy}", (1.35, 0.09, 0.09), (1.55, sy, 0.62), mat=M["wood"], bevel=0.01)
    # Rodas com 8 raios + aro metálico
    for wy in (-0.68, 0.68):
        for s in range(12):
            a = s * math.tau / 12.0
            U.create_box(f"Rim_{wy}_{s}", (0.24, 0.09, 0.09), (math.cos(a) * 0.46, wy, 0.48 + math.sin(a) * 0.46), (0, -a, 0), mat=M["iron"])
        for sp in range(4):
            a = sp * math.pi / 4.0
            U.create_box(f"Spoke_{wy}_{sp}", (0.86, 0.06, 0.06), (0, wy, 0.48), (0, a, 0), mat=M["wood"])
        U.create_box(f"Hub_{wy}", (0.16, 0.18, 0.16), (0, wy, 0.48), mat=M["iron"], bevel=0.02)
    U.export_asset_bundle("valdren_cart", "Props", export_lod1=True)

    # 4. Banco medieval
    U.reset_scene()
    M = shared_mats()
    U.create_box("BenchSeat", (1.80, 0.50, 0.09), (0, 0, 0.48), mat=M["wood"], bevel=0.015)
    U.create_box("BenchBack", (1.80, 0.08, 0.28), (0, 0.21, 0.86), (-0.12, 0, 0), mat=M["wood"], bevel=0.015)
    for lx in (-0.70, 0.70):
        U.create_box(f"BenchLeg_{lx}", (0.10, 0.48, 0.48), (lx, 0, 0.24), mat=M["iron"], bevel=0.015)
        U.create_box(f"BenchBackSupport_{lx}", (0.08, 0.08, 0.52), (lx, 0.21, 0.72), mat=M["iron"])
    U.export_asset_bundle("valdren_bench", "Props", export_lod1=False)

    # 5. Braseiro medieval forjado
    U.reset_scene()
    M = shared_mats()
    U.create_lathe("BrazierStand", [(0.0, 0.44), (0.12, 0.36), (0.82, 0.20), (1.02, 0.54), (1.34, 0.62), (1.28, 0.50)], segments=14, mat=M["iron"])
    U.create_sculpted_sphere("BrazierEmbers", (0.42, 0.42, 0.26), (0, 0, 1.32), subdivisions=2, noise_amp=0.18, mat=M["fire"])
    U.export_asset_bundle("valdren_brazier", "Props", export_lod1=False)

    # 6. Lanterna ornamental de Cristal de Éter
    U.reset_scene()
    M = shared_mats()
    U.create_box("LanternFoot", (0.98, 0.98, 0.34), (0, 0, 0.17), mat=M["moss_stone"], bevel=0.04)
    U.create_box("LanternColumn", (0.62, 0.62, 1.65), (0, 0, 1.15), mat=M["stone_trim"], bevel=0.03)
    U.create_box("LanternCap", (0.86, 0.86, 0.22), (0, 0, 2.08), mat=M["stone_trim"], bevel=0.03)
    for sx in (-0.24, 0.24):
        for sy in (-0.24, 0.24):
            U.create_box(f"CageBar_{sx}_{sy}", (0.045, 0.045, 0.96), (sx, sy, 2.66), mat=M["iron"])
    U.create_lathe("LanternRoof", [(3.12, 0.40), (3.42, 0.12), (3.58, 0.01)], segments=8, mat=M["iron"], smooth=False)
    U.create_lathe("EtherCrystal", [(2.26, 0.01), (2.66, 0.22), (3.06, 0.01)], segments=6, mat=M["ether"], smooth=False)
    U.export_asset_bundle("valdren_ether_lantern", "Props", export_lod1=True)

    # 7. Aglomerado de Cristais de Éter naturais
    U.reset_scene()
    M = shared_mats()
    U.create_sculpted_sphere("CrystalRock", (0.68, 0.62, 0.34), (0, 0, 0.18), subdivisions=2, noise_amp=0.22, mat=M["moss_stone"])
    for idx, (cx, cy, h, r, rot) in enumerate([
        (0.0, 0.0, 1.45, 0.22, (0.05, -0.05, 0)),
        (0.28, 0.18, 0.95, 0.16, (0.28, -0.22, 0.5)),
        (-0.26, 0.14, 1.05, 0.17, (-0.25, 0.20, 1.1)),
        (0.08, -0.28, 0.82, 0.14, (-0.30, -0.18, 2.0)),
    ]):
        c = U.create_lathe(f"Shard_{idx}", [(0.15, r * 0.7), (0.15 + h * 0.75, r), (0.15 + h, 0.01)], segments=6, location=(cx, cy, 0), mat=M["ether"], smooth=False)
        c.rotation_euler = rot
    U.export_asset_bundle("valdren_ether_crystal_cluster", "Props", export_lod1=False)

    # 8. Estandarte oficial de Valdren em mastro de ferro e tecido Éter
    U.reset_scene()
    M = shared_mats()
    U.create_lathe("BannerPole", [(0.0, 0.07), (4.2, 0.055)], segments=10, mat=M["iron"])
    U.create_lathe("BannerFinial", [(4.2, 0.02), (4.42, 0.11), (4.65, 0.01)], segments=8, mat=M["gold"], smooth=False)
    U.create_box("BannerCrossbar", (1.28, 0.07, 0.07), (0, -0.08, 3.95), mat=M["gold"], bevel=0.01)
    # Pano levemente ondulado com UV limpo para exibir a estrela de Valdren
    mesh = bpy.data.meshes.new("BannerCloth_mesh")
    obj = bpy.data.objects.new("BannerCloth", mesh)
    bpy.context.collection.objects.link(obj)
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.verify()
    rows, cols = 8, 4
    w, h = 1.12, 2.45
    grid = []
    for r in range(rows + 1):
        v_t = r / rows
        z = 3.90 - v_t * h
        wave = math.sin(v_t * math.pi * 2.0) * 0.06 * v_t
        row_v = []
        for c in range(cols + 1):
            u_t = c / cols
            x = (u_t - 0.5) * w
            row_v.append(bm.verts.new((x, -0.10 + wave, z)))
        grid.append(row_v)
    for r in range(rows):
        for c in range(cols):
            f = bm.faces.new((grid[r][c], grid[r][c+1], grid[r+1][c+1], grid[r+1][c]))
            uvs = [
                (c / cols, 1.0 - r / rows),
                ((c + 1) / cols, 1.0 - r / rows),
                ((c + 1) / cols, 1.0 - (r + 1) / rows),
                (c / cols, 1.0 - (r + 1) / rows),
            ]
            for loop, uv in zip(f.loops, uvs):
                loop[uv_layer].uv = uv
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    U.shade_smooth(obj, True)
    U.assign_material(obj, M["banner"])
    U.export_asset_bundle("valdren_banner", "Props", export_lod1=False)


if __name__ == "__main__":
    print("=== [Blender 4.5 LTS] Gerando Arquitetura Modular e Props de Valdren ===")
    build_gatehouse()
    build_timber_house()
    build_tavern()
    build_smithy()
    build_castle_tower()
    build_stone_wall()
    build_stone_bridge()
    build_staircase()
    build_guardian_statue()
    build_fountain()
    build_market_stall("valdren_market_stall_ivory", "awning_ivory")
    build_market_stall("valdren_market_stall_burgundy", "awning_burgundy")
    build_props_pack()
    print("=== Arquitetura de Valdren concluída com sucesso ===")
