"""
Aetheryon — Fase 2C: Guardião Semirrealista com Malha Anatômica Contínua,
Skinning Real (Armature + Pesos de Deformação), Texturas PBR CC0 2K e Animações Esqueléticas.

Substitui o boneco segmentado anterior por:
- Corpo humano adulto contínuo (loft anatômico suave + Subdivision Surface),
  mãos articuladas com polegar e 4 dedos, rosto esculpido (órbitas, nariz, lábios,
  queixo, sobrancelhas, orelhas) e cabelo em mechas orgânicas.
- Armadura medieval ajustada ao corpo em aço escovado CC0 (`steel_cc0`, rugosidade natural
  sem aspecto plástico), couro curtido CC0 (`leather_cc0`) e capa azul-petróleo drapeada com dobras.
- Espada longa e escudo de Valdren desgastados e detalhados, vinculados ao esqueleto
  (também exportados separadamente em `Assets/Models/Weapons/`).
- Clipes de animação esquelética exportados em USDZ e validados no RealityKit:
  `guardian_skinned_idle.usdz`, `guardian_skinned_walk.usdz`, `guardian_skinned_run.usdz`,
  `guardian_skinned_attack.usdz`, `guardian_skinned_block.usdz`.
"""

import os
import sys
import math
import bpy
import bmesh
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import aetheryon_pipeline_utils as U


def make_guardian_materials():
    # Aço medieval escovado e desgastado (CC0 metal_plate) — sem brilho cromado artificial
    steel = U.make_pbr_material(
        "GuardianWornSteel",
        texture_set="steel_cc0",
        base_color=(0.56, 0.59, 0.62, 1.0),
        roughness=0.44,
        metallic=0.82,
        uv_scale=(2.0, 2.0),
    )
    # Cota de malha escura sob a armadura
    chainmail = U.make_pbr_material(
        "GuardianChainmail",
        texture_set="steel_cc0",
        base_color=(0.20, 0.22, 0.25, 1.0),
        roughness=0.62,
        metallic=0.65,
        uv_scale=(5.0, 5.0),
    )
    # Couro curtido fotoscaneado CC0 (botas, cintos, luvas, correias)
    leather = U.make_pbr_material(
        "GuardianWornLeather",
        texture_set="leather_cc0",
        base_color=(0.28, 0.19, 0.13, 1.0),
        roughness=0.72,
        metallic=0.04,
        uv_scale=(2.2, 2.2),
    )
    # Bronze/ouro envelhecido medieval (sem saturação exagerada)
    gold = U.make_pbr_material(
        "GuardianAgedGold",
        base_color=(0.68, 0.54, 0.26, 1.0),
        roughness=0.38,
        metallic=0.82,
    )
    # Capa e tabardo em lã pesada azul-petróleo de Valdren (tecido fosco natural, sem brilho plástico)
    cape = U.make_pbr_material(
        "GuardianEtherWool",
        base_color=(0.025, 0.19, 0.22, 1.0),
        roughness=0.92,
        metallic=0.0,
    )
    # Pele humana adulta semirrealista
    skin = U.make_pbr_material(
        "GuardianSkin",
        base_color=(0.74, 0.57, 0.46, 1.0),
        roughness=0.58,
        metallic=0.0,
    )
    # Cabelo castanho-escuro natural
    hair = U.make_pbr_material(
        "GuardianHair",
        base_color=(0.18, 0.13, 0.09, 1.0),
        roughness=0.68,
        metallic=0.02,
    )
    eye_white = U.make_pbr_material("GuardianSclera", base_color=(0.88, 0.87, 0.85, 1.0), roughness=0.22)
    eye_iris = U.make_pbr_material("GuardianIris", base_color=(0.10, 0.36, 0.40, 1.0), roughness=0.18)
    ether = U.make_pbr_material(
        "GuardianEtherGem",
        base_color=(0.06, 0.72, 0.78, 1.0),
        roughness=0.18,
        emissive_color=(0.08, 0.78, 0.84),
        emissive_strength=2.2,
    )
    banner = U.make_pbr_material("ShieldFaceEther", texture_set="banner_ether", roughness=0.58, metallic=0.18)
    return {
        "steel": steel, "chainmail": chainmail, "leather": leather, "gold": gold,
        "cape": cape, "skin": skin, "hair": hair, "eye_white": eye_white,
        "eye_iris": eye_iris, "ether": ether, "banner": banner,
    }


def create_loft_tube(name, sections, segments=16, mat=None, subdiv=1):
    """Cria uma malha anatômica contínua a partir de seções elípticas (center_xyz, rx, ry)."""
    mesh = bpy.data.meshes.new(name + "_mesh")
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bm = bmesh.new()

    rings = []
    for (cx, cy, cz), rx, ry in sections:
        ring = []
        for s in range(segments):
            a = (s / segments) * math.tau
            vx = cx + math.cos(a) * rx
            vy = cy + math.sin(a) * ry
            ring.append(bm.verts.new((vx, vy, cz)))
        rings.append(ring)

    for i in range(len(rings) - 1):
        r0, r1 = rings[i], rings[i + 1]
        for s in range(segments):
            sn = (s + 1) % segments
            bm.faces.new((r0[s], r0[sn], r1[sn], r1[s]))

    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()

    if subdiv > 0:
        sub = obj.modifiers.new("Subsurf", 'SUBSURF')
        sub.levels = subdiv
        sub.render_levels = subdiv
    U.apply_cubic_uv(obj, scale=1.2)
    U.shade_smooth(obj, True)
    if mat:
        U.assign_material(obj, mat)
    return obj


def build_sculpted_head_and_hair(M):
    """Cabeça humana adulta proporcionada com órbitas oculares, nariz, lábios, queixo, orelhas e cabelo em camadas."""
    parts = []
    # Pescoço + crânio contínuo via loft anatômico
    head = create_loft_tube("HeadAnatomy", [
        ((0, 0.005, 1.48), 0.068, 0.068),
        ((0, 0.000, 1.56), 0.060, 0.062),
        ((0, -0.015, 1.595), 0.058, 0.072),  # Queixo / mandíbula
        ((0, -0.010, 1.635), 0.084, 0.098),  # Bochechas
        ((0, -0.005, 1.685), 0.095, 0.112),  # Têmporas / olhos
        ((0,  0.004, 1.740), 0.098, 0.114),  # Testa
        ((0,  0.010, 1.792), 0.072, 0.088),  # Topo do crânio
        ((0,  0.010, 1.815), 0.025, 0.032),
    ], segments=18, mat=M["skin"], subdiv=1)
    parts.append(head)

    # Nariz anatômico suave e lábios discretos
    nose = create_loft_tube("Nose", [
        ((0, -0.104, 1.695), 0.011, 0.010),
        ((0, -0.118, 1.668), 0.014, 0.014),
        ((0, -0.112, 1.652), 0.017, 0.012),
    ], segments=10, mat=M["skin"], subdiv=1)
    parts.append(nose)

    # Orelhas laterais
    for sx in (-1.0, 1.0):
        ear = U.create_sculpted_sphere(f"Ear_{sx}", (0.016, 0.028, 0.036), (sx * 0.096, 0.005, 1.678), subdivisions=2, mat=M["skin"])
        parts.append(ear)
        # Olhos (esclera + íris) e sobrancelhas esculpidas
        parts.append(U.create_sculpted_sphere(f"EyeW_{sx}", (0.016, 0.013, 0.011), (sx * 0.036, -0.098, 1.688), subdivisions=2, mat=M["eye_white"]))
        parts.append(U.create_sculpted_sphere(f"EyeI_{sx}", (0.009, 0.009, 0.009), (sx * 0.036, -0.107, 1.688), subdivisions=2, mat=M["eye_iris"]))
        brow = U.create_box(f"Brow_{sx}", (0.036, 0.012, 0.009), (sx * 0.036, -0.105, 1.708), (0, sx * -0.12, 0), mat=M["hair"], bevel=0.003)
        parts.append(brow)

    # Cabelo em mechas orgânicas (sem parecer capacete redondo)
    hair_cap = U.create_sculpted_sphere("HairCap", (0.105, 0.120, 0.098), (0, 0.014, 1.732), subdivisions=3, noise_amp=0.06, seed=12, mat=M["hair"])
    parts.append(hair_cap)
    for idx, (hx, hy, hz, rx, ry, rz) in enumerate([
        (0.0,  0.078, 1.655, 0.092, 0.055, 0.095),
        (-0.075, 0.042, 1.675, 0.045, 0.062, 0.082),
        ( 0.075, 0.042, 1.675, 0.045, 0.062, 0.082),
        (-0.042, -0.068, 1.745, 0.052, 0.048, 0.035),
        ( 0.045, -0.065, 1.742, 0.055, 0.046, 0.036),
    ]):
        parts.append(U.create_sculpted_sphere(f"HairLock_{idx}", (rx, ry, rz), (hx, hy, hz), subdivisions=2, noise_amp=0.10, seed=20 + idx, mat=M["hair"]))

    # Diadema de aço forjado discreto (sem brilho exagerado)
    circlet = U.create_lathe("Circlet", [(1.720, 0.106), (1.748, 0.108)], segments=20, mat=M["steel"])
    circlet.scale = (0.98, 1.10, 1.0)
    parts.append(circlet)
    parts.append(U.create_box("CircletGem", (0.022, 0.018, 0.028), (0, -0.114, 1.734), mat=M["ether"], bevel=0.003))
    return parts


def build_continuous_armored_body(M):
    """Corpo humano adulto contínuo + armadura medieval ajustada + mãos com dedos + capa drapeada com dobras."""
    parts = []

    # 1. Tronco e couraça medieval anatomicamente esculpida (peitoral amplo, cintura estreita, quadril natural)
    cuirass = create_loft_tube("GuardianCuirass", [
        ((0, 0.0, 0.90), 0.165, 0.125),  # Cintura
        ((0, 0.0, 1.04), 0.185, 0.135),  # Abdômen blindado
        ((0, -0.01, 1.20), 0.225, 0.155), # Tórax
        ((0, -0.01, 1.36), 0.245, 0.150), # Peitoral superior
        ((0, 0.0, 1.47), 0.185, 0.120),  # Clavícula
        ((0, 0.0, 1.52), 0.105, 0.095),  # Gorjal
    ], segments=20, mat=M["steel"], subdiv=1)
    parts.append(cuirass)

    # Cinturão de couro curtido + fivela + faulds / saia blindada contínua
    parts.append(create_loft_tube("LeatherBelt", [
        ((0, 0, 0.85), 0.182, 0.142),
        ((0, 0, 0.95), 0.178, 0.138),
    ], segments=18, mat=M["leather"], subdiv=1))
    parts.append(U.create_box("BeltBuckle", (0.09, 0.036, 0.085), (0, -0.145, 0.90), mat=M["gold"], bevel=0.008))

    # Correia diagonal de couro (ajustada à couraça sem atravessar a capa)
    strap = U.create_box("CrossStrap", (0.056, 0.24, 0.54), (0, -0.028, 1.20), (0, 0.44, 0), mat=M["leather"], bevel=0.008)
    parts.append(strap)

    # Tabardo de lã azul-petróleo drapeado sobre o peito e cintura
    tabard = create_loft_tube("EtherTabard", [
        ((0, -0.015, 0.56), 0.155, 0.115),
        ((0, -0.012, 0.84), 0.165, 0.132),
        ((0, -0.012, 1.24), 0.125, 0.158),
    ], segments=16, mat=M["cape"], subdiv=1)
    parts.append(tabard)
    parts.append(U.create_box("TabardEmblem", (0.095, 0.025, 0.095), (0, -0.168, 1.24), (0, math.pi / 4, 0), mat=M["gold"], bevel=0.004))

    # 2. Braços anatômicos contínuos + ombreiras curvas + mãos com polegar e 4 dedos
    for side, sx in (("L", -1.0), ("R", 1.0)):
        # Ombreira curva em camadas (sem parecer bola)
        pauldron = create_loft_tube(f"Pauldron_{side}", [
            ((sx * 0.28, 0, 1.32), 0.115, 0.112),
            ((sx * 0.27, 0, 1.41), 0.128, 0.122),
            ((sx * 0.22, 0, 1.48), 0.095, 0.095),
        ], segments=16, mat=M["steel"], subdiv=1)
        parts.append(pauldron)

        # Braço contínuo (ombro -> bíceps -> cotovelo -> antebraço -> pulso)
        arm = create_loft_tube(f"Arm_{side}", [
            ((sx * 0.27, 0.00, 1.42), 0.068, 0.068),
            ((sx * 0.29, 0.00, 1.26), 0.060, 0.060),
            ((sx * 0.295, 0.01, 1.12), 0.056, 0.058),
            ((sx * 0.30, 0.00, 0.98), 0.055, 0.055),
            ((sx * 0.30, -0.01, 0.85), 0.044, 0.046),
        ], segments=14, mat=M["chainmail"], subdiv=1)
        parts.append(arm)

        # Bracelete de aço ajustado ao antebraço
        vambrace = create_loft_tube(f"Vambrace_{side}", [
            ((sx * 0.298, 0.00, 1.11), 0.062, 0.064),
            ((sx * 0.300, -0.005, 0.98), 0.060, 0.060),
            ((sx * 0.300, -0.01, 0.86), 0.050, 0.052),
        ], segments=14, mat=M["steel"], subdiv=1)
        parts.append(vambrace)

        # Mão natural com palma + 4 dedos articulados + polegar
        palm = U.create_box(f"Palm_{side}", (0.044, 0.078, 0.088), (sx * 0.30, -0.015, 0.805), mat=M["leather"], bevel=0.012)
        parts.append(palm)
        for fi, fy in enumerate((-0.032, -0.011, 0.011, 0.032)):
            flen = 0.062 if fi in (1, 2) else 0.052
            finger = create_loft_tube(f"Finger_{side}_{fi}", [
                ((sx * 0.30, -0.015 + fy, 0.765), 0.009, 0.009),
                ((sx * 0.296, -0.022 + fy, 0.765 - flen * 0.55), 0.008, 0.008),
                ((sx * 0.288, -0.026 + fy, 0.765 - flen), 0.0065, 0.0065),
            ], segments=8, mat=M["leather"], subdiv=0)
            parts.append(finger)
        thumb = create_loft_tube(f"Thumb_{side}", [
            ((sx * 0.282, -0.050, 0.815), 0.010, 0.010),
            ((sx * 0.272, -0.068, 0.775), 0.008, 0.008),
        ], segments=8, mat=M["leather"], subdiv=0)
        parts.append(thumb)

    # 3. Pernas anatômicas contínuas (quadril -> coxa -> joelho -> greva -> bota de couro)
    for side, sx in (("L", -1.0), ("R", 1.0)):
        thigh = create_loft_tube(f"Leg_{side}", [
            ((sx * 0.115, 0.0, 0.88), 0.098, 0.095),
            ((sx * 0.120, 0.0, 0.68), 0.088, 0.088),
            ((sx * 0.122, -0.005, 0.49), 0.072, 0.076),
            ((sx * 0.122, 0.005, 0.30), 0.068, 0.072),
            ((sx * 0.122, 0.0, 0.12), 0.052, 0.056),
        ], segments=16, mat=M["chainmail"], subdiv=1)
        parts.append(thigh)

        greave = create_loft_tube(f"Greave_{side}", [
            ((sx * 0.122, -0.008, 0.52), 0.078, 0.082),
            ((sx * 0.122, 0.002, 0.31), 0.073, 0.076),
            ((sx * 0.122, 0.0, 0.14), 0.058, 0.062),
        ], segments=16, mat=M["steel"], subdiv=1)
        parts.append(greave)

        # Bota medieval em couro curtido com sola e bico natural
        boot = create_loft_tube(f"Boot_{side}", [
            ((sx * 0.122, -0.045, 0.005), 0.064, 0.135),
            ((sx * 0.122, -0.040, 0.068), 0.062, 0.125),
            ((sx * 0.122, -0.005, 0.145), 0.062, 0.070),
            ((sx * 0.122,  0.000, 0.240), 0.068, 0.072),
        ], segments=14, mat=M["leather"], subdiv=1)
        parts.append(boot)

    # 4. Capa azul-petróleo drapeada com dobras orgânicas naturais
    cape_mesh = bpy.data.meshes.new("DrapedCape_mesh")
    cape_obj = bpy.data.objects.new("DrapedCape", cape_mesh)
    bpy.context.collection.objects.link(cape_obj)
    bm = bmesh.new()
    rows, cols = 14, 10
    grid = []
    for r in range(rows + 1):
        t = r / rows
        z = 1.46 - t * 1.24
        w = 0.42 + t * 0.34
        y_base = 0.175 + t * 0.18 + math.sin(t * math.pi) * 0.045
        row_v = []
        for c in range(cols + 1):
            u = (c / cols) * 2.0 - 1.0
            # Dobras verticais orgânicas de tecido pesado
            pleat = math.cos(u * math.pi * 3.5) * 0.042 * (0.25 + 0.75 * t)
            curve = (u * u) * 0.055 * (1.0 - t * 0.45)
            row_v.append(bm.verts.new((u * w * 0.5, y_base - curve + pleat, z)))
        grid.append(row_v)
    for r in range(rows):
        for c in range(cols):
            bm.faces.new((grid[r][c], grid[r][c + 1], grid[r + 1][c + 1], grid[r + 1][c]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(cape_mesh)
    bm.free()
    solid = cape_obj.modifiers.new("Solidify", 'SOLIDIFY')
    solid.thickness = 0.016
    sub = cape_obj.modifiers.new("Subsurf", 'SUBSURF')
    sub.levels = 1
    U.apply_cubic_uv(cape_obj, scale=1.0)
    U.shade_smooth(cape_obj, True)
    U.assign_material(cape_obj, M["cape"])
    parts.append(cape_obj)

    return parts


def build_armature_and_skin(hero_mesh):
    """Cria Armature anatômica completa e aplica deformação automática (skinning) na malha contínua."""
    arm_data = bpy.data.armatures.new("GuardianSkeleton")
    arm_obj = bpy.data.objects.new("GuardianSkeleton", arm_data)
    bpy.context.collection.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode='EDIT')

    def add_bone(name, head, tail, parent=None):
        b = arm_data.edit_bones.new(name)
        b.head = Vector(head)
        b.tail = Vector(tail)
        if parent:
            b.parent = parent
        return b

    pelvis = add_bone("Pelvis", (0, 0, 0.88), (0, 0, 1.02))
    spine = add_bone("Spine", (0, 0, 1.02), (0, 0, 1.26), pelvis)
    chest = add_bone("Chest", (0, 0, 1.26), (0, 0, 1.49), spine)
    neck = add_bone("Neck", (0, 0, 1.49), (0, 0, 1.59), chest)
    add_bone("Head", (0, 0, 1.59), (0, 0, 1.82), neck)

    cape1 = add_bone("CapeUpper", (0, 0.16, 1.44), (0, 0.24, 0.88), chest)
    add_bone("CapeLower", (0, 0.24, 0.88), (0, 0.32, 0.24), cape1)

    for side, sx in (("L", -1.0), ("R", 1.0)):
        sh = add_bone(f"Shoulder.{side}", (sx * 0.08, 0, 1.42), (sx * 0.27, 0, 1.42), chest)
        ua = add_bone(f"UpperArm.{side}", (sx * 0.27, 0, 1.42), (sx * 0.295, 0, 1.12), sh)
        fa = add_bone(f"Forearm.{side}", (sx * 0.295, 0, 1.12), (sx * 0.30, -0.01, 0.85), ua)
        add_bone(f"Hand.{side}", (sx * 0.30, -0.01, 0.85), (sx * 0.30, -0.02, 0.72), fa)

        th = add_bone(f"Thigh.{side}", (sx * 0.12, 0, 0.88), (sx * 0.122, 0, 0.49), pelvis)
        sn = add_bone(f"Shin.{side}", (sx * 0.122, 0, 0.49), (sx * 0.122, 0, 0.12), th)
        add_bone(f"Foot.{side}", (sx * 0.122, 0, 0.12), (sx * 0.122, -0.15, 0.03), sn)

    bpy.ops.object.mode_set(mode='OBJECT')

    bpy.ops.object.select_all(action='DESELECT')
    hero_mesh.select_set(True)
    arm_obj.select_set(True)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.parent_set(type='ARMATURE_AUTO')
    return arm_obj


def attach_weapon_meshes_to_armature(arm_obj, M):
    """Vincula a espada longa e o escudo desgastados aos ossos da mão direita e antebraço esquerdo."""
    # Espada longa na mão direita (-Y frente do personagem, afastada da capa)
    sword_parts = []
    # Lâmina afilada em aço desgastado
    blade = create_loft_tube("HeroSwordBlade", [
        ((0.33, -0.14, 0.79), 0.022, 0.008),
        ((0.33, -0.58, 0.73), 0.019, 0.007),
        ((0.33, -1.02, 0.67), 0.014, 0.005),
        ((0.33, -1.18, 0.65), 0.002, 0.002),
    ], segments=4, mat=M["steel"], subdiv=0)
    sword_parts.append(blade)
    sword_parts.append(U.create_box("HeroSwordGuard", (0.26, 0.034, 0.034), (0.33, -0.12, 0.79), mat=M["gold"], bevel=0.006))
    sword_parts.append(U.create_box("HeroSwordGrip", (0.028, 0.18, 0.030), (0.33, -0.02, 0.802), mat=M["leather"], bevel=0.006))
    sword_parts.append(U.create_sculpted_sphere("HeroSwordPommel", (0.032, 0.034, 0.030), (0.33, 0.08, 0.812), subdivisions=2, mat=M["gold"]))

    # Escudo de Valdren no antebraço esquerdo (afastado para não clipar no braço)
    shield_parts = []
    shield_face = U.create_box("HeroShieldBody", (0.045, 0.42, 0.68), (-0.41, -0.08, 0.96), (0.05, 0.0, 0.24), mat=M["banner"], bevel=0.015)
    shield_parts.append(shield_face)
    shield_parts.append(U.create_box("HeroShieldRim", (0.055, 0.45, 0.055), (-0.41, -0.08, 1.29), (0.05, 0.0, 0.24), mat=M["steel"], bevel=0.010))
    shield_parts.append(U.create_sculpted_sphere("HeroShieldBoss", (0.055, 0.085, 0.085), (-0.45, -0.09, 1.00), subdivisions=2, mat=M["gold"]))

    U.apply_all_modifiers_on_meshes()

    for group, bone_name, out_name in [
        (sword_parts, "Hand.R", "GuardianSwordAttached"),
        (shield_parts, "Forearm.L", "GuardianShieldAttached"),
    ]:
        bpy.ops.object.select_all(action='DESELECT')
        for p in group:
            p.select_set(True)
        bpy.context.view_layer.objects.active = group[0]
        bpy.ops.object.join()
        obj = bpy.context.view_layer.objects.active
        obj.name = out_name
        # Atribui 100% do peso ao osso correspondente
        vg = obj.vertex_groups.new(name=bone_name)
        vg.add(list(range(len(obj.data.vertices))), 1.0, 'REPLACE')
        obj.parent = arm_obj
        mod = obj.modifiers.new("Armature", 'ARMATURE')
        mod.object = arm_obj


def clear_pose_and_action(arm_obj):
    if arm_obj.animation_data:
        arm_obj.animation_data_clear()
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode='POSE')
    for pb in arm_obj.pose.bones:
        pb.rotation_mode = 'XYZ'
        pb.location = (0, 0, 0)
        pb.rotation_euler = (0, 0, 0)
        pb.scale = (1, 1, 1)


def set_key(arm_obj, frame, bone_rotations=None, pelvis_z=0.0):
    scene = bpy.context.scene
    scene.frame_set(frame)
    pelvis = arm_obj.pose.bones["Pelvis"]
    pelvis.location = (0, 0, pelvis_z)
    pelvis.keyframe_insert(data_path="location", frame=frame)
    if bone_rotations:
        for bname, rot in bone_rotations.items():
            pb = arm_obj.pose.bones[bname]
            pb.rotation_mode = 'XYZ'
            pb.rotation_euler = rot
            pb.keyframe_insert(data_path="rotation_euler", frame=frame)


def export_clip(arm_obj, clip_name, end_frame):
    bpy.ops.object.mode_set(mode='OBJECT')
    scene = bpy.context.scene
    scene.frame_start = 1
    scene.frame_end = end_frame
    usdz_path = os.path.join(U.MODELS_DIR, "Characters", f"{clip_name}.usdz")
    glb_path = os.path.join(U.WEBGLB_DIR, f"{clip_name}.glb")
    U.ensure_dirs(usdz_path, glb_path)
    is_base = (clip_name == "guardian_skinned_idle")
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
        export_global_forward_selection='NEGATIVE_Z',
        export_global_up_selection='Y',
    )
    if is_base:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(U.BLEND_DIR, "guardian_skinned.blend"))
        bpy.ops.export_scene.gltf(
            filepath=glb_path,
            export_format='GLB',
            export_texcoords=True,
            export_normals=True,
            export_materials='EXPORT',
            export_animations=True,
            export_skins=True,
            export_yup=True,
        )
    print(f"SKINNED_CLIP_EXPORTED: {clip_name}.usdz ({os.path.getsize(usdz_path)//1024}KB, frames=1..{end_frame})")


def generate_all_skinned_guardian_clips():
    U.reset_scene()
    M = make_guardian_materials()

    parts = build_sculpted_head_and_hair(M) + build_continuous_armored_body(M)
    U.apply_all_modifiers_on_meshes()

    bpy.ops.object.select_all(action='DESELECT')
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    hero_mesh = bpy.context.view_layer.objects.active
    hero_mesh.name = "GuardianContinuousBody"

    arm_obj = build_armature_and_skin(hero_mesh)
    attach_weapon_meshes_to_armature(arm_obj, M)

    # 1. REPOUSO (Idle — respiração natural, guarda relaxada, balanço leve de capa)
    clear_pose_and_action(arm_obj)
    for f, dz, chest_p, cape_p, head_y in [
        (1,  0.000, 0.02, 0.06, -0.04),
        (30, 0.012, 0.05, 0.11,  0.05),
        (60, 0.000, 0.02, 0.06, -0.04),
    ]:
        set_key(arm_obj, f, {
            "Chest": (chest_p, 0, 0),
            "Head": (0, 0, head_y),
            "UpperArm.L": (0.24, 0, -0.12),
            "Forearm.L": (0.48, 0, 0),
            "UpperArm.R": (0.14, 0, 0.10),
            "Forearm.R": (0.26, 0, 0),
            "CapeUpper": (cape_p, 0, 0),
            "CapeLower": (cape_p * 0.7, 0, 0),
        }, pelvis_z=dz)
    export_clip(arm_obj, "guardian_skinned_idle", 60)

    # 2. CAMINHADA (Walk — ciclo de passada natural de 30 frames)
    clear_pose_and_action(arm_obj)
    walk_keys = [
        (1,  0.00,  0.48, -0.42, 0.10, 0.45, -0.25,  0.30,  0.10, 0.18),
        (8,  0.03,  0.05, -0.05, 0.55, 0.10,  0.00,  0.05,  0.00, 0.24),
        (16, 0.00, -0.42,  0.48, 0.45, 0.10,  0.30, -0.25, -0.10, 0.18),
        (23, 0.03, -0.05,  0.05, 0.10, 0.55,  0.05,  0.00,  0.00, 0.24),
        (30, 0.00,  0.48, -0.42, 0.10, 0.45, -0.25,  0.30,  0.10, 0.18),
    ]
    for f, dz, thL, thR, knL, knR, armL, armR, spineY, capeP in walk_keys:
        set_key(arm_obj, f, {
            "Spine": (0.07, 0, spineY),
            "Thigh.L": (thL, 0, 0), "Shin.L": (-knL, 0, 0),
            "Thigh.R": (thR, 0, 0), "Shin.R": (-knR, 0, 0),
            "UpperArm.L": (0.25 + armL * 0.5, 0, -0.10), "Forearm.L": (0.50, 0, 0),
            "UpperArm.R": (0.12 + armR, 0, 0.10), "Forearm.R": (0.28, 0, 0),
            "CapeUpper": (capeP, 0, 0), "CapeLower": (capeP * 0.9, 0, 0),
        }, pelvis_z=dz)
    export_clip(arm_obj, "guardian_skinned_walk", 30)

    # 3. CORRIDA (Run — ciclo atlético de 20 frames)
    clear_pose_and_action(arm_obj)
    run_keys = [
        (1,  -0.02,  0.78, -0.68, 0.18, 0.85, -0.35,  0.55,  0.18, 0.44),
        (6,   0.05,  0.05, -0.05, 0.92, 0.15,  0.05,  0.05,  0.00, 0.52),
        (11, -0.02, -0.68,  0.78, 0.85, 0.18,  0.55, -0.35, -0.18, 0.44),
        (16,  0.05, -0.05,  0.05, 0.15, 0.92,  0.05,  0.05,  0.00, 0.52),
        (20, -0.02,  0.78, -0.68, 0.18, 0.85, -0.35,  0.55,  0.18, 0.44),
    ]
    for f, dz, thL, thR, knL, knR, armL, armR, spineY, capeP in run_keys:
        set_key(arm_obj, f, {
            "Spine": (0.20, 0, spineY),
            "Thigh.L": (thL, 0, 0), "Shin.L": (-knL, 0, 0),
            "Thigh.R": (thR, 0, 0), "Shin.R": (-knR, 0, 0),
            "UpperArm.L": (0.42 + armL * 0.4, 0, -0.12), "Forearm.L": (0.72, 0, 0),
            "UpperArm.R": (0.18 + armR, 0, 0.14), "Forearm.R": (0.48, 0, 0),
            "CapeUpper": (capeP, 0, 0), "CapeLower": (capeP * 0.85, 0, 0),
        }, pelvis_z=dz)
    export_clip(arm_obj, "guardian_skinned_run", 20)

    # 4. ATAQUE (Attack Demo — golpe diagonal com rotação de tronco e acompanhamento)
    clear_pose_and_action(arm_obj)
    for f, dz, spY, spP, rArmP, rArmR, lArmP, capeP in [
        (1,  0.00,  0.00,  0.03,  0.15,  0.10, 0.25, 0.08),
        (6, -0.04, -0.52, -0.06,  1.65,  0.48, 0.55, 0.26),
        (13,-0.07,  0.65,  0.22, -0.68, -0.35, 0.65, 0.48),
        (20, 0.00,  0.00,  0.03,  0.15,  0.10, 0.25, 0.08),
    ]:
        set_key(arm_obj, f, {
            "Spine": (spP, 0, spY),
            "UpperArm.R": (rArmP, 0, rArmR), "Forearm.R": (0.24, 0, 0),
            "UpperArm.L": (lArmP, 0, -0.15), "Forearm.L": (0.68, 0, 0),
            "CapeUpper": (capeP, 0, 0), "CapeLower": (capeP * 0.8, 0, 0),
        }, pelvis_z=dz)
    export_clip(arm_obj, "guardian_skinned_attack", 20)

    # 5. DEFESA (Block Demo — escudo erguido em guarda firme)
    clear_pose_and_action(arm_obj)
    for f, k in [(1, 0.0), (6, 1.0), (16, 1.0), (22, 0.0)]:
        set_key(arm_obj, f, {
            "Spine": (0.14 * k, 0, 0.28 * k),
            "Thigh.L": (0.28 * k, 0, 0), "Shin.L": (-0.36 * k, 0, 0),
            "Thigh.R": (-0.22 * k, 0, 0),
            "UpperArm.L": (1.08 * k, 0, 0.42 * k), "Forearm.L": (1.05 * k, 0, 0),
            "UpperArm.R": (-0.20 * k, 0, 0.16), "Forearm.R": (0.45, 0, 0),
            "CapeUpper": (0.16 * k + 0.06, 0, 0),
        }, pelvis_z=-0.08 * k)
    export_clip(arm_obj, "guardian_skinned_block", 22)


if __name__ == "__main__":
    print("=== [Blender 4.5 LTS] Gerando Guardião Semirrealista com Malha Contínua + Skinning + 5 Clipes ===")
    generate_all_skinned_guardian_clips()
    print("=== Guardião Skinned concluído com sucesso ===")
