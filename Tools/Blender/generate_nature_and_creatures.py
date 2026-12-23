"""
Aetheryon — Gerador Automatizado de Ambientes Naturais e 5 Criaturas Originais (Blender 4.5 LTS).

Ambientes Naturais (Assets/Models/Environment):
- valdren_oak_tree, valdren_tall_oak, valdren_pine_tree
- valdren_bush, valdren_grass_tuft, valdren_wildflowers
- valdren_boulder, valdren_mountain_ridge, valdren_waterfall_cliff

5 Criaturas Originais com Esqueleto (Armature) e Animações Base (Assets/Models/Creatures):
- lobo_cinzento_valdren (Lobo Cinzento de Valdren)
- golem_de_eter (Golem de Éter)
- aranha_das_ruinas (Aranha das Ruínas)
- saqueador_das_fronteiras (Saqueador das Fronteiras)
- guardiao_corrompido (Guardião Corrompido)
"""

import os
import sys
import math
import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import aetheryon_pipeline_utils as U


def nature_mats():
    return {
        "bark": U.make_pbr_material("OakBarkPBR", texture_set="bark_oak", roughness=0.88),
        "leaf": U.make_pbr_material("OakLeafPBR", texture_set="foliage_leaf", roughness=0.80),
        "leaf_autumn": U.make_pbr_material("AutumnLeafPBR", texture_set="foliage_leaf", base_color=(0.36, 0.46, 0.18, 1), roughness=0.82),
        "pine": U.make_pbr_material("PineNeedlePBR", texture_set="pine_needle", roughness=0.82),
        "rock": U.make_pbr_material("MossyRockPBR", texture_set="mossy_rock", roughness=0.86),
        "mountain": U.make_pbr_material("MountainStonePBR", texture_set="mossy_rock", base_color=(0.24, 0.28, 0.34, 1), roughness=0.90),
        "water": U.make_pbr_material("WaterfallWaterPBR", texture_set="river_water", roughness=0.08, emissive_color=(0.08, 0.45, 0.52), emissive_strength=0.65),
        "flower_p": U.make_pbr_material("WildflowerPurple", base_color=(0.52, 0.28, 0.74, 1), roughness=0.75),
        "flower_g": U.make_pbr_material("WildflowerGold", base_color=(0.88, 0.72, 0.24, 1), roughness=0.75),
    }


def build_oak_tree(asset_name, height_scale=1.0, seed=1, alt_foliage=False):
    U.reset_scene()
    M = nature_mats()
    h = height_scale
    U.create_lathe("OakTrunk", [
        (0.0, 0.50 * h), (0.35 * h, 0.34 * h), (1.3 * h, 0.25 * h), (2.5 * h, 0.19 * h), (3.4 * h, 0.10 * h)
    ], segments=12, mat=M["bark"])
    # Galhos orgânicos
    for idx, (bx, by, bz, rot) in enumerate([
        (0.55 * h, 0.18 * h, 2.55 * h, (0.3, 0.75, 0.2)),
        (-0.52 * h, -0.22 * h, 2.70 * h, (-0.3, -0.78, 0.4)),
        (0.12 * h, 0.54 * h, 2.85 * h, (0.8, 0.1, 0.0)),
    ]):
        b = U.create_box(f"Branch_{idx}", (0.18 * h, 0.18 * h, 1.35 * h), (bx, by, bz), rot, mat=M["bark"], bevel=0.03)
    leaf_mat = M["leaf_autumn"] if alt_foliage else M["leaf"]
    clusters = [
        ((0.0, 0.0, 3.85 * h), (1.55 * h, 1.45 * h, 1.15 * h)),
        ((1.15 * h, 0.45 * h, 3.25 * h), (1.15 * h, 1.10 * h, 0.92 * h)),
        ((-1.05 * h, -0.42 * h, 3.45 * h), (1.18 * h, 1.08 * h, 0.95 * h)),
        ((0.35 * h, -1.05 * h, 3.20 * h), (1.05 * h, 1.05 * h, 0.88 * h)),
        ((-0.45 * h, 0.98 * h, 3.35 * h), (1.02 * h, 1.12 * h, 0.90 * h)),
        ((0.05 * h, 0.08 * h, 4.65 * h), (1.05 * h, 1.02 * h, 0.85 * h)),
    ]
    for i, (loc, rad) in enumerate(clusters):
        U.create_sculpted_sphere(f"LeafCluster_{i}", rad, loc, subdivisions=3, noise_amp=0.18, seed=seed + i * 7, mat=leaf_mat)
    U.export_asset_bundle(asset_name, "Environment", export_lod1=True, lod1_ratio=0.40)


def build_pine_tree():
    U.reset_scene()
    M = nature_mats()
    U.create_lathe("PineTrunk", [(0.0, 0.34), (0.5, 0.24), (2.4, 0.16), (4.8, 0.06)], segments=10, mat=M["bark"])
    tiers = [
        (1.6, 1.55, 1.45),
        (2.5, 1.32, 1.35),
        (3.4, 1.05, 1.25),
        (4.2, 0.78, 1.15),
        (4.9, 0.48, 1.05),
    ]
    for i, (z0, rad, th) in enumerate(tiers):
        U.create_lathe(f"PineTier_{i}", [(z0, rad), (z0 + th * 0.35, rad * 0.72), (z0 + th, 0.03)], segments=11, mat=M["pine"], smooth=False)
    U.export_asset_bundle("valdren_pine_tree", "Environment", export_lod1=True, lod1_ratio=0.45)


def build_natural_props():
    # Arbusto
    U.reset_scene()
    M = nature_mats()
    for i, (loc, rad) in enumerate([
        ((0, 0, 0.42), (0.68, 0.62, 0.48)),
        ((0.46, 0.22, 0.30), (0.48, 0.45, 0.36)),
        ((-0.44, -0.18, 0.32), (0.50, 0.48, 0.38)),
    ]):
        U.create_sculpted_sphere(f"Bush_{i}", rad, loc, subdivisions=2, noise_amp=0.22, seed=21 + i, mat=M["leaf"])
    U.export_asset_bundle("valdren_bush", "Environment", export_lod1=False)

    # Tufo de grama
    U.reset_scene()
    M = nature_mats()
    for i in range(9):
        a = i * math.tau / 9.0
        r = 0.12 + (i % 3) * 0.10
        U.create_box(f"Blade_{i}", (0.05, 0.02, 0.42 + (i % 3) * 0.08), (math.cos(a) * r, math.sin(a) * r, 0.20), (0.28 * math.sin(a), -0.28 * math.cos(a), a), mat=M["leaf"])
    U.export_asset_bundle("valdren_grass_tuft", "Environment", export_lod1=False)

    # Canteiro de flores silvestres
    U.reset_scene()
    M = nature_mats()
    U.create_sculpted_sphere("FlowerBase", (0.55, 0.50, 0.22), (0, 0, 0.16), subdivisions=2, noise_amp=0.20, mat=M["leaf"])
    for i in range(8):
        a = i * math.tau / 8.0
        r = 0.28 + (i % 2) * 0.14
        U.create_sculpted_sphere(f"Bloom_{i}", (0.09, 0.09, 0.07), (math.cos(a) * r, math.sin(a) * r, 0.36 + (i % 3) * 0.04), subdivisions=1, mat=M["flower_p"] if i % 2 == 0 else M["flower_g"])
    U.export_asset_bundle("valdren_wildflowers", "Environment", export_lod1=False)

    # Rocha natural musgosa
    U.reset_scene()
    M = nature_mats()
    U.create_sculpted_sphere("BoulderMain", (1.05, 0.88, 0.62), (0, 0, 0.38), subdivisions=3, noise_amp=0.26, seed=55, mat=M["rock"], smooth=False)
    U.create_sculpted_sphere("BoulderSub", (0.58, 0.52, 0.38), (0.68, 0.35, 0.22), subdivisions=2, noise_amp=0.24, seed=62, mat=M["rock"], smooth=False)
    U.export_asset_bundle("valdren_boulder", "Environment", export_lod1=True)

    # Cordilheira distante de fundo
    U.reset_scene()
    M = nature_mats()
    for i, (mx, my, rad, h) in enumerate([
        (-8.0, 0.0, 7.5, 11.0),
        ( 0.0, 1.5, 9.5, 15.5),
        ( 9.5, -0.5, 8.0, 12.2),
    ]):
        U.create_sculpted_sphere(f"Peak_{i}", (rad, rad * 0.72, h), (mx, my, h * 0.42), subdivisions=3, noise_amp=0.22, seed=80 + i * 11, mat=M["mountain"], smooth=False)
    U.export_asset_bundle("valdren_mountain_ridge", "Environment", export_lod1=True, lod1_ratio=0.40)

    # Penhasco com cachoeira lateral para o cânion do rio (referência Aetheryon_Conceito_3D.png)
    U.reset_scene()
    M = nature_mats()
    U.create_sculpted_sphere("CliffMassL", (3.2, 2.6, 3.8), (-2.2, 0.5, 1.8), subdivisions=3, noise_amp=0.22, seed=101, mat=M["rock"], smooth=False)
    U.create_sculpted_sphere("CliffMassR", (3.0, 2.4, 3.6), ( 2.4, 0.4, 1.7), subdivisions=3, noise_amp=0.22, seed=107, mat=M["rock"], smooth=False)
    U.create_box("CliffCrest", (3.6, 2.2, 3.0), (0, 0.8, 1.5), mat=M["rock"], bevel=0.18)
    U.create_box("WaterfallSheet", (2.1, 0.28, 3.9), (0, -0.45, 1.55), (0.14, 0, 0), mat=M["water"], bevel=0.05)
    U.create_sculpted_sphere("WaterfallFoam", (1.55, 0.95, 0.28), (0, -0.85, -0.25), subdivisions=2, noise_amp=0.20, mat=M["water"])
    U.export_asset_bundle("valdren_waterfall_cliff", "Environment", export_lod1=True)


# MARK: - 5 Criaturas Originais com Esqueleto (Armature) e Animações (Repouso, Locomoção, Ataque, Morte)

def rig_and_animate_creature(name, meshes, bones_spec):
    U.apply_all_modifiers_on_meshes()
    arm_data = bpy.data.armatures.new(f"{name}_Armature")
    arm_obj = bpy.data.objects.new(f"{name}_Armature", arm_data)
    bpy.context.collection.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode='EDIT')

    created = {}
    for bname, head, tail, parent_name in bones_spec:
        b = arm_data.edit_bones.new(bname)
        b.head = Vector(head)
        b.tail = Vector(tail)
        if parent_name and parent_name in created:
            b.parent = created[parent_name]
        created[bname] = b
    bpy.ops.object.mode_set(mode='OBJECT')

    bpy.ops.object.select_all(action='DESELECT')
    for m in meshes:
        m.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.join()
    c_mesh = bpy.context.view_layer.objects.active
    c_mesh.name = f"{name}_Mesh"

    c_mesh.select_set(True)
    arm_obj.select_set(True)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.parent_set(type='ARMATURE_AUTO')

    # 4 segmentos na linha do tempo: 1-30 Repouso, 31-60 Locomoção, 61-90 Ataque, 91-120 Morte
    bpy.ops.object.mode_set(mode='POSE')
    scene = bpy.context.scene
    scene.frame_start = 1
    scene.frame_end = 120
    root_pb = arm_obj.pose.bones[bones_spec[0][0]]
    root_pb.rotation_mode = 'XYZ'
    for f, rot in [
        (1, (0.0, 0.0, 0.0)), (15, (0.04, 0.0, 0.0)), (30, (0.0, 0.0, 0.0)),      # Repouso
        (45, (0.08, 0.0, 0.06)), (60, (-0.04, 0.0, -0.06)),                         # Locomoção
        (75, (-0.28, 0.0, 0.0)), (85, (0.32, 0.0, 0.0)), (90, (0.0, 0.0, 0.0)),     # Ataque
        (105, (0.65, 0.45, 0.0)), (120, (1.45, 0.90, 0.0)),                         # Morte
    ]:
        scene.frame_set(f)
        root_pb.rotation_euler = rot
        root_pb.keyframe_insert(data_path="rotation_euler", frame=f)
    bpy.ops.object.mode_set(mode='OBJECT')

    U.export_asset_bundle(name, "Creatures", export_lod1=False, has_animation=True)


def build_five_creatures():
    # 1. Lobo Cinzento de Valdren
    U.reset_scene()
    fur = U.make_pbr_material("WolfFur", base_color=(0.36, 0.38, 0.41, 1), roughness=0.88)
    fur_dark = U.make_pbr_material("WolfFurDark", base_color=(0.18, 0.20, 0.23, 1), roughness=0.90)
    eye = U.make_pbr_material("WolfEye", base_color=(0.95, 0.78, 0.22, 1), emissive_color=(0.95, 0.72, 0.16), emissive_strength=2.2)
    m = [
        U.create_sculpted_sphere("WolfTorso", (0.28, 0.56, 0.26), (0, 0, 0.62), subdivisions=3, noise_amp=0.06, mat=fur),
        U.create_sculpted_sphere("WolfChest", (0.31, 0.30, 0.29), (0, -0.32, 0.68), subdivisions=2, noise_amp=0.08, mat=fur_dark),
        U.create_sculpted_sphere("WolfHead", (0.17, 0.24, 0.16), (0, -0.68, 0.80), subdivisions=2, mat=fur),
        U.create_box("WolfSnout", (0.12, 0.22, 0.10), (0, -0.88, 0.76), mat=fur_dark, bevel=0.03),
        U.create_box("WolfEarL", (0.06, 0.06, 0.15), (-0.10, -0.64, 0.96), mat=fur_dark, bevel=0.015),
        U.create_box("WolfEarR", (0.06, 0.06, 0.15), ( 0.10, -0.64, 0.96), mat=fur_dark, bevel=0.015),
        U.create_sculpted_sphere("WolfEyeL", (0.025, 0.025, 0.025), (-0.08, -0.82, 0.84), subdivisions=1, mat=eye),
        U.create_sculpted_sphere("WolfEyeR", (0.025, 0.025, 0.025), ( 0.08, -0.82, 0.84), subdivisions=1, mat=eye),
        U.create_sculpted_sphere("WolfTail", (0.09, 0.34, 0.09), (0, 0.68, 0.54), subdivisions=2, mat=fur_dark),
    ]
    for lx in (-0.17, 0.17):
        for ly in (-0.36, 0.34):
            m.append(U.create_lathe(f"WolfLeg_{lx}_{ly}", [(0.02, 0.05), (0.56, 0.075)], segments=10, location=(lx, ly, 0), mat=fur))
    rig_and_animate_creature("lobo_cinzento_valdren", m, [
        ("Root", (0, 0, 0.62), (0, -0.35, 0.68), None),
        ("Head", (0, -0.55, 0.74), (0, -0.92, 0.78), "Root"),
        ("Tail", (0, 0.45, 0.60), (0, 0.92, 0.48), "Root"),
    ])

    # 2. Golem de Éter
    U.reset_scene()
    stone = U.make_pbr_material("GolemStone", texture_set="mossy_rock", roughness=0.86)
    ether = U.make_pbr_material("GolemEtherCore", base_color=(0.06, 0.82, 0.88, 1), emissive_color=(0.08, 0.90, 0.96), emissive_strength=3.6)
    m = [
        U.create_sculpted_sphere("GolemTorso", (0.68, 0.52, 0.65), (0, 0, 1.48), subdivisions=2, noise_amp=0.20, mat=stone, smooth=False),
        U.create_lathe("GolemCore", [(1.18, 0.02), (1.48, 0.32), (1.78, 0.02)], segments=6, location=(0, -0.38, 0), mat=ether, smooth=False),
        U.create_sculpted_sphere("GolemHead", (0.28, 0.28, 0.26), (0, -0.05, 2.25), subdivisions=2, noise_amp=0.18, mat=stone, smooth=False),
        U.create_box("GolemVisor", (0.30, 0.08, 0.09), (0, -0.28, 2.26), mat=ether),
    ]
    for sx in (-1.0, 1.0):
        m.append(U.create_sculpted_sphere(f"GolemSh_{sx}", (0.38, 0.36, 0.34), (sx * 0.92, 0, 1.88), subdivisions=2, noise_amp=0.22, mat=stone, smooth=False))
        m.append(U.create_box(f"GolemArm_{sx}", (0.42, 0.42, 1.15), (sx * 0.96, -0.08, 1.12), mat=stone, bevel=0.06))
        m.append(U.create_box(f"GolemLeg_{sx}", (0.38, 0.44, 0.92), (sx * 0.34, 0, 0.46), mat=stone, bevel=0.06))
    rig_and_animate_creature("golem_de_eter", m, [
        ("Pelvis", (0, 0, 0.95), (0, 0, 1.75), None),
        ("ArmL", (-0.85, 0, 1.85), (-0.98, 0, 0.65), "Pelvis"),
        ("ArmR", ( 0.85, 0, 1.85), ( 0.98, 0, 0.65), "Pelvis"),
    ])

    # 3. Aranha das Ruínas
    U.reset_scene()
    chitin = U.make_pbr_material("SpiderChitin", base_color=(0.14, 0.12, 0.16, 1), roughness=0.42, metallic=0.18)
    venom = U.make_pbr_material("SpiderVenom", base_color=(0.12, 0.82, 0.62, 1), emissive_color=(0.12, 0.88, 0.64), emissive_strength=2.8)
    m = [
        U.create_sculpted_sphere("SpiderAbdomen", (0.46, 0.62, 0.42), (0, 0.48, 0.52), subdivisions=3, noise_amp=0.08, mat=chitin),
        U.create_sculpted_sphere("SpiderThorax", (0.30, 0.34, 0.24), (0, -0.22, 0.44), subdivisions=2, mat=chitin),
        U.create_sculpted_sphere("SpiderMark", (0.16, 0.24, 0.08), (0, 0.48, 0.90), subdivisions=2, mat=venom),
    ]
    for ex in (-0.12, -0.04, 0.04, 0.12):
        m.append(U.create_sculpted_sphere(f"SpiderEye_{ex}", (0.032, 0.032, 0.032), (ex, -0.52, 0.48), subdivisions=1, mat=venom))
    for side in (-1.0, 1.0):
        for idx, ly in enumerate((-0.34, -0.14, 0.08, 0.28)):
            m.append(U.create_box(f"LegU_{side}_{idx}", (0.58, 0.07, 0.07), (side * 0.45, ly, 0.54), (0, -side * 0.45, side * (idx - 1.5) * 0.18), mat=chitin, bevel=0.015))
            m.append(U.create_box(f"LegL_{side}_{idx}", (0.07, 0.07, 0.68), (side * 0.82, ly * 1.35, 0.30), (0, side * 0.24, 0), mat=chitin, bevel=0.015))
    rig_and_animate_creature("aranha_das_ruinas", m, [
        ("Thorax", (0, -0.20, 0.44), (0, 0.50, 0.52), None),
        ("FrontL", (-0.25, -0.30, 0.46), (-0.85, -0.55, 0.08), "Thorax"),
        ("FrontR", ( 0.25, -0.30, 0.46), ( 0.85, -0.55, 0.08), "Thorax"),
    ])

    # 4. Saqueador das Fronteiras
    U.reset_scene()
    leather = U.make_pbr_material("RaiderLeather", texture_set="leather_brown", roughness=0.80)
    cloth = U.make_pbr_material("RaiderCloth", base_color=(0.38, 0.15, 0.14, 1), roughness=0.88)
    iron = U.make_pbr_material("RaiderIron", base_color=(0.24, 0.26, 0.29, 1), roughness=0.45, metallic=0.82)
    skin = U.make_pbr_material("RaiderSkin", base_color=(0.76, 0.62, 0.52, 1), roughness=0.65)
    m = [
        U.create_lathe("RaiderTorso", [(0.88, 0.18), (1.42, 0.22)], segments=12, mat=leather),
        U.create_sculpted_sphere("RaiderHead", (0.11, 0.11, 0.12), (0, 0, 1.63), subdivisions=2, mat=skin),
        U.create_sculpted_sphere("RaiderHood", (0.14, 0.15, 0.14), (0, 0.02, 1.66), subdivisions=2, mat=cloth),
        U.create_box("RaiderBlade", (0.04, 0.82, 0.06), (0.32, -0.35, 0.90), (0.2, 0, 0), mat=iron, bevel=0.006),
    ]
    for sx in (-1.0, 1.0):
        m.append(U.create_lathe(f"RaiderLeg_{sx}", [(0.04, 0.065), (0.86, 0.09)], segments=10, location=(sx * 0.13, 0, 0), mat=leather))
        m.append(U.create_lathe(f"RaiderArm_{sx}", [(0.84, 0.055), (1.38, 0.07)], segments=10, location=(sx * 0.28, 0, 0), mat=cloth))
    rig_and_animate_creature("saqueador_das_fronteiras", m, [
        ("Pelvis", (0, 0, 0.90), (0, 0, 1.50), None),
        ("RightArm", (0.28, 0, 1.38), (0.30, -0.25, 0.85), "Pelvis"),
    ])

    # 5. Guardião Corrompido
    U.reset_scene()
    dark_plate = U.make_pbr_material("CorruptedPlate", texture_set="forged_steel", base_color=(0.14, 0.15, 0.19, 1), roughness=0.38, metallic=0.88)
    corrupt = U.make_pbr_material("CorruptedEther", base_color=(0.56, 0.18, 0.78, 1), emissive_color=(0.64, 0.18, 0.88), emissive_strength=3.6)
    m = [
        U.create_lathe("CG_Torso", [(0.92, 0.21), (1.46, 0.27), (1.58, 0.15)], segments=14, mat=dark_plate),
        U.create_box("CG_Fissure", (0.08, 0.06, 0.42), (0, -0.23, 1.24), (0, 0.25, 0), mat=corrupt),
        U.create_sculpted_sphere("CG_Helm", (0.14, 0.15, 0.16), (0, 0, 1.76), subdivisions=2, mat=dark_plate),
        U.create_box("CG_Visor", (0.18, 0.05, 0.045), (0, -0.14, 1.76), mat=corrupt),
        U.create_box("CG_Greatsword", (0.07, 1.35, 0.05), (0.38, -0.52, 0.98), (0.25, 0, 0), mat=dark_plate, bevel=0.008),
        U.create_box("CG_SwordRune", (0.03, 0.95, 0.06), (0.38, -0.52, 0.98), (0.25, 0, 0), mat=corrupt),
    ]
    for sx in (-1.0, 1.0):
        m.append(U.create_sculpted_sphere(f"CG_Sh_{sx}", (0.17, 0.16, 0.14), (sx * 0.35, 0, 1.52), subdivisions=2, mat=dark_plate))
        m.append(U.create_lathe(f"CG_Arm_{sx}", [(0.86, 0.065), (1.46, 0.085)], segments=12, location=(sx * 0.35, 0, 0), mat=dark_plate))
        m.append(U.create_lathe(f"CG_Leg_{sx}", [(0.05, 0.078), (0.92, 0.11)], segments=12, location=(sx * 0.15, 0, 0), mat=dark_plate))
    rig_and_animate_creature("guardiao_corrompido", m, [
        ("Pelvis", (0, 0, 0.95), (0, 0, 1.60), None),
        ("RightArm", (0.35, 0, 1.50), (0.38, -0.35, 0.90), "Pelvis"),
    ])


if __name__ == "__main__":
    print("=== [Blender 4.5 LTS] Gerando Ambientes Naturais e 5 Criaturas Originais ===")
    build_oak_tree("valdren_oak_tree", height_scale=1.0, seed=1, alt_foliage=False)
    build_oak_tree("valdren_tall_oak", height_scale=1.28, seed=19, alt_foliage=True)
    build_pine_tree()
    build_natural_props()
    build_five_creatures()
    print("=== Ambientes Naturais e Criaturas concluídos com sucesso ===")
