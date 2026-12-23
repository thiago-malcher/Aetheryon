"""
Aetheryon — Gerador Automatizado do Guardião (Personagem Principal) + Equipamentos + 5 Classes Futuras (Blender 4.5 LTS).
Produz:
- Assets/Models/Characters/guardian_hero.usdz (+ .blend + .glb) com anatomia adulta, rosto detalhado
  (olhos, sobrancelhas, nariz, cabelo), armadura de aço PBR, couro, capa azul-petróleo,
  Armature completa, pesos de deformação (skinning) e animações embutidas.
- Assets/Models/Weapons/guardian_sword.usdz e guardian_shield.usdz (equipamentos separáveis esculpidos).
- Assets/Models/Characters/Classes/{arcanista,sentinela,xama,espectro,forjarruna}_base.usdz (+ .blend + .glb).
"""

import os
import sys
import math
import bpy
import bmesh
from mathutils import Vector, Euler

sys.path.insert(0, os.path.dirname(__file__))
import aetheryon_pipeline_utils as U


def char_mats():
    return {
        "steel": U.make_pbr_material("GuardianSteelPBR", texture_set="forged_steel", roughness=0.25, metallic=0.90),
        "dark_steel": U.make_pbr_material("GuardianDarkSteelPBR", texture_set="forged_steel", base_color=(0.30, 0.33, 0.38, 1), roughness=0.38, metallic=0.85),
        "leather": U.make_pbr_material("GuardianLeatherPBR", texture_set="leather_brown", roughness=0.72, metallic=0.04),
        "gold": U.make_pbr_material("GuardianGoldPBR", base_color=(0.84, 0.68, 0.30, 1), roughness=0.26, metallic=0.88),
        "cape": U.make_pbr_material("GuardianCapeEtherPBR", base_color=(0.03, 0.45, 0.49, 1), roughness=0.70, metallic=0.05),
        "skin": U.make_pbr_material("HumanSkinPBR", base_color=(0.84, 0.69, 0.58, 1), roughness=0.58, metallic=0.0),
        "hair": U.make_pbr_material("HumanHairPBR", base_color=(0.26, 0.19, 0.13, 1), roughness=0.62, metallic=0.02),
        "eye_white": U.make_pbr_material("EyeSclera", base_color=(0.94, 0.93, 0.91, 1), roughness=0.18),
        "eye_iris": U.make_pbr_material("EyeIrisEther", base_color=(0.08, 0.48, 0.54, 1), roughness=0.15),
        "ether_glow": U.make_pbr_material("WeaponEtherGem", base_color=(0.08, 0.84, 0.90, 1), roughness=0.12, emissive_color=(0.08, 0.90, 0.95), emissive_strength=3.2),
        "banner": U.make_pbr_material("ShieldEtherFace", texture_set="banner_ether", roughness=0.45, metallic=0.22),
    }


def build_guardian_sword():
    """Espada longa original do Guardião: lâmina chanfrada com gume duplo e canal central, guarda cruzada e gema de Éter."""
    U.reset_scene()
    M = char_mats()

    # Lâmina esculpida ao longo de +Y (apontando para frente)
    mesh = bpy.data.meshes.new("Blade_mesh")
    obj = bpy.data.objects.new("GuardianSwordBlade", mesh)
    bpy.context.collection.objects.link(obj)
    bm = bmesh.new()
    # Perfil losangular de lâmina afunilada
    sections = [
        (0.06, 0.044, 0.018),
        (0.45, 0.039, 0.015),
        (0.86, 0.030, 0.011),
        (1.06, 0.002, 0.002),
    ]
    rings = []
    for y, hw, ht in sections:
        rings.append([
            bm.verts.new((-hw, y, 0.0)),
            bm.verts.new((0.0, y, ht)),
            bm.verts.new((hw, y, 0.0)),
            bm.verts.new((0.0, y, -ht)),
        ])
    for i in range(len(rings) - 1):
        r0, r1 = rings[i], rings[i + 1]
        for s in range(4):
            sn = (s + 1) % 4
            bm.faces.new((r0[s], r0[sn], r1[sn], r1[s]))
    bm.faces.new(list(reversed(rings[0])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    U.apply_cubic_uv(obj, scale=1.5)
    U.assign_material(obj, M["steel"])

    # Guarda cruzada medieval com abas recurvadas + gema de Éter central
    U.create_box("CrossguardCore", (0.30, 0.045, 0.042), (0, 0.04, 0), mat=M["gold"], bevel=0.008)
    U.create_box("CrossguardWingL", (0.08, 0.055, 0.036), (-0.16, 0.06, 0), (0, 0, 0.35), mat=M["gold"], bevel=0.006)
    U.create_box("CrossguardWingR", (0.08, 0.055, 0.036), ( 0.16, 0.06, 0), (0, 0, -0.35), mat=M["gold"], bevel=0.006)
    U.create_sculpted_sphere("GuardGem", (0.025, 0.025, 0.028), (0, 0.04, 0), subdivisions=2, mat=M["ether_glow"])

    # Empunhadura revestida de couro + pomo facetado dourado
    grip = U.create_lathe("SwordGrip", [(-0.22, 0.020), (-0.12, 0.024), (0.02, 0.021)], segments=12, mat=M["leather"])
    grip.rotation_euler = (math.pi * 0.5, 0, 0)
    U.create_sculpted_sphere("SwordPommel", (0.042, 0.048, 0.038), (0, -0.24, 0), subdivisions=2, mat=M["gold"])

    U.export_asset_bundle("guardian_sword", "Weapons", export_lod1=False)


def build_guardian_shield():
    """Escudo medieval original de Valdren com borda de aço chanfrada, face curva em Éter e estrela dourada em relevo."""
    U.reset_scene()
    M = char_mats()

    # Base curva de escudo kite/heater via malha esculpida
    mesh = bpy.data.meshes.new("ShieldBody_mesh")
    obj = bpy.data.objects.new("GuardianShieldBody", mesh)
    bpy.context.collection.objects.link(obj)
    bm = bmesh.new()
    # Contorno do escudo (Z = altura, X = largura, Y = curvatura frontal)
    rows = [
        ( 0.42, 0.27),
        ( 0.24, 0.29),
        ( 0.02, 0.27),
        (-0.22, 0.20),
        (-0.42, 0.10),
        (-0.54, 0.02),
    ]
    cols = 6
    front_grid, back_grid = [], []
    for z, hw in rows:
        f_row, b_row = [], []
        for c in range(cols + 1):
            t = (c / cols) * 2.0 - 1.0  # -1..1
            x = t * hw
            curve = (1.0 - t * t) * 0.08
            f_row.append(bm.verts.new((x, -curve - 0.025, z)))
            b_row.append(bm.verts.new((x, -curve + 0.025, z)))
        front_grid.append(f_row)
        back_grid.append(b_row)

    for r in range(len(rows) - 1):
        for c in range(cols):
            bm.faces.new((front_grid[r][c], front_grid[r][c+1], front_grid[r+1][c+1], front_grid[r+1][c]))
            bm.faces.new((back_grid[r][c+1], back_grid[r][c], back_grid[r+1][c], back_grid[r+1][c+1]))
    # Bordas perimetrais
    for c in range(cols):
        bm.faces.new((front_grid[0][c], back_grid[0][c], back_grid[0][c+1], front_grid[0][c+1]))
        bm.faces.new((front_grid[-1][c+1], back_grid[-1][c+1], back_grid[-1][c], front_grid[-1][c]))
    for r in range(len(rows) - 1):
        bm.faces.new((front_grid[r][0], front_grid[r+1][0], back_grid[r+1][0], back_grid[r][0]))
        bm.faces.new((front_grid[r+1][-1], front_grid[r][-1], back_grid[r][-1], back_grid[r+1][-1]))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    U.apply_cubic_uv(obj, scale=1.2)
    U.shade_smooth(obj, True)
    U.assign_material(obj, M["banner"])

    # Borda de aço reforçada + boss central dourado + estrela de Valdren
    U.create_box("ShieldTopRim", (0.56, 0.06, 0.06), (0, -0.05, 0.42), mat=M["steel"], bevel=0.012)
    U.create_sculpted_sphere("ShieldBoss", (0.095, 0.065, 0.095), (0, -0.11, 0.06), subdivisions=3, mat=M["gold"])
    U.create_box("ShieldCrossH", (0.36, 0.03, 0.045), (0, -0.105, 0.06), mat=M["gold"], bevel=0.006)
    U.create_box("ShieldCrossV", (0.045, 0.46, 0.03), (0, -0.105, 0.02), mat=M["gold"], bevel=0.006)
    U.create_box("ShieldStrap", (0.07, 0.08, 0.24), (0, 0.03, 0.02), mat=M["leather"], bevel=0.01)

    U.export_asset_bundle("guardian_shield", "Weapons", export_lod1=False)


def build_rigged_guardian():
    """Constrói o personagem Guardião esculpido com rosto, cabelo, armadura, capa, Armature e animações no Blender."""
    U.reset_scene()
    M = char_mats()
    meshes = []

    # 1. Tronco e Couraça Anatômica Esculpida (altura adulta ~1.82m)
    torso = U.create_lathe("GuardianBreastplate", [
        (0.92, 0.17), (1.05, 0.18), (1.20, 0.22), (1.36, 0.24), (1.46, 0.19), (1.51, 0.11)
    ], segments=16, mat=M["steel"])
    torso.scale = (1.12, 0.72, 1.0)
    meshes.append(torso)

    # Cota de malha, cinturão de couro e escarcelas (tassets)
    meshes.append(U.create_lathe("GuardianWaist", [(0.80, 0.19), (0.94, 0.18)], segments=14, mat=M["leather"]))
    meshes.append(U.create_box("BeltBuckle", (0.10, 0.04, 0.09), (0, -0.17, 0.92), mat=M["gold"], bevel=0.008))
    for sx in (-0.13, 0.13):
        meshes.append(U.create_box(f"Tasset_{sx}", (0.14, 0.05, 0.22), (sx, -0.16, 0.78), (0.12, 0, 0), mat=M["steel"], bevel=0.012))
    # Tabardo frontal azul-petróleo com brasão dourado
    meshes.append(U.create_box("TabardFront", (0.20, 0.04, 0.56), (0, -0.175, 1.06), mat=M["cape"], bevel=0.008))
    meshes.append(U.create_box("ChestCrest", (0.11, 0.03, 0.11), (0, -0.195, 1.28), (0, math.pi / 4, 0), mat=M["gold"], bevel=0.005))

    # 2. Pescoço e Cabeça Anatômica com Rosto Detalhado (Olhos, Sobrancelhas, Nariz, Queixo, Cabelo)
    meshes.append(U.create_lathe("Neck", [(1.48, 0.072), (1.59, 0.065)], segments=12, mat=M["skin"]))
    meshes.append(U.create_lathe("Gorget", [(1.47, 0.115), (1.54, 0.102)], segments=14, mat=M["steel"]))
    # Crânio e maxilar esculpidos
    meshes.append(U.create_sculpted_sphere("HeadCranium", (0.105, 0.118, 0.122), (0, 0.0, 1.69), subdivisions=3, mat=M["skin"]))
    meshes.append(U.create_sculpted_sphere("HeadJaw", (0.078, 0.095, 0.075), (0, -0.025, 1.615), subdivisions=2, mat=M["skin"]))
    # Nariz
    meshes.append(U.create_box("NoseBridge", (0.026, 0.042, 0.048), (0, -0.118, 1.675), (-0.25, 0, 0), mat=M["skin"], bevel=0.007))
    # Olhos (esclera + íris) e sobrancelhas
    for ex in (-0.038, 0.038):
        meshes.append(U.create_sculpted_sphere(f"EyeWhite_{ex}", (0.018, 0.014, 0.013), (ex, -0.104, 1.695), subdivisions=2, mat=M["eye_white"]))
        meshes.append(U.create_sculpted_sphere(f"EyeIris_{ex}", (0.010, 0.010, 0.010), (ex, -0.114, 1.695), subdivisions=2, mat=M["eye_iris"]))
        meshes.append(U.create_box(f"Eyebrow_{ex}", (0.038, 0.014, 0.011), (ex, -0.112, 1.716), (0, 0.12 if ex < 0 else -0.12, 0), mat=M["hair"], bevel=0.003))
    # Cabelo esculpido em mechas + diadema de aço de Valdren
    meshes.append(U.create_sculpted_sphere("HairMain", (0.114, 0.126, 0.112), (0, 0.018, 1.725), subdivisions=3, noise_amp=0.07, seed=4, mat=M["hair"]))
    meshes.append(U.create_sculpted_sphere("HairBack", (0.108, 0.082, 0.105), (0, 0.072, 1.655), subdivisions=2, noise_amp=0.08, seed=9, mat=M["hair"]))
    meshes.append(U.create_lathe("CircletBand", [(1.715, 0.116), (1.755, 0.118)], segments=18, mat=M["steel"]))
    meshes.append(U.create_box("CircletGem", (0.028, 0.025, 0.036), (0, -0.118, 1.735), mat=M["ether_glow"], bevel=0.004))

    # 3. Braços, Ombreiras Blindadas, Braceletes e Luvas
    for side, sx in (("L", -1.0), ("R", 1.0)):
        # Ombreira em camadas com friso dourado
        meshes.append(U.create_sculpted_sphere(f"Pauldron_{side}", (0.135, 0.135, 0.105), (sx * 0.29, 0.0, 1.43), subdivisions=3, mat=M["steel"]))
        meshes.append(U.create_box(f"PauldronRim_{side}", (0.19, 0.19, 0.032), (sx * 0.29, 0.0, 1.37), mat=M["gold"], bevel=0.008))
        # Braço superior, cotoveleira, antebraço blindado e luva de couro/aço
        meshes.append(U.create_lathe(f"UpperArm_{side}", [(1.14, 0.062), (1.39, 0.072)], segments=12, location=(sx * 0.30, 0.0, 0), mat=M["dark_steel"]))
        meshes.append(U.create_sculpted_sphere(f"ElbowGuard_{side}", (0.068, 0.068, 0.068), (sx * 0.30, 0.01, 1.13), subdivisions=2, mat=M["steel"]))
        meshes.append(U.create_lathe(f"Forearm_{side}", [(0.87, 0.052), (1.12, 0.064)], segments=12, location=(sx * 0.30, 0.0, 0), mat=M["steel"]))
        meshes.append(U.create_sculpted_sphere(f"Gauntlet_{side}", (0.056, 0.068, 0.065), (sx * 0.30, -0.01, 0.83), subdivisions=2, mat=M["leather"]))

    # 4. Pernas Anatômicas, Coxotes, Joelheiras, Grevas e Botas Medievais
    for side, sx in (("L", -1.0), ("R", 1.0)):
        meshes.append(U.create_lathe(f"Thigh_{side}", [(0.50, 0.078), (0.86, 0.098)], segments=14, location=(sx * 0.125, 0.0, 0), mat=M["dark_steel"]))
        meshes.append(U.create_sculpted_sphere(f"KneeGuard_{side}", (0.084, 0.088, 0.080), (sx * 0.125, -0.02, 0.49), subdivisions=2, mat=M["steel"]))
        meshes.append(U.create_lathe(f"Greave_{side}", [(0.14, 0.064), (0.47, 0.078)], segments=14, location=(sx * 0.125, 0.0, 0), mat=M["steel"]))
        meshes.append(U.create_box(f"Boot_{side}", (0.125, 0.25, 0.13), (sx * 0.125, -0.045, 0.065), mat=M["leather"], bevel=0.025))

    # 5. Capa Azul-Petróleo Drapeada com Borda Dourada
    cape_mesh = bpy.data.meshes.new("GuardianCape_mesh")
    cape_obj = bpy.data.objects.new("GuardianCape", cape_mesh)
    bpy.context.collection.objects.link(cape_obj)
    bm = bmesh.new()
    rows, cols = 10, 6
    grid = []
    for r in range(rows + 1):
        t = r / rows
        z = 1.44 - t * 1.18
        w = 0.44 + t * 0.22
        y = 0.16 + t * 0.14
        row_v = []
        for c in range(cols + 1):
            u = (c / cols) * 2.0 - 1.0
            fold = math.cos(u * math.pi * 2.0) * 0.025 * t
            row_v.append(bm.verts.new((u * w * 0.5, y + fold, z)))
        grid.append(row_v)
    for r in range(rows):
        for c in range(cols):
            bm.faces.new((grid[r][c], grid[r][c+1], grid[r+1][c+1], grid[r+1][c]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(cape_mesh)
    bm.free()
    solid = cape_obj.modifiers.new("Solidify", 'SOLIDIFY')
    solid.thickness = 0.018
    U.apply_cubic_uv(cape_obj, scale=1.0)
    U.shade_smooth(cape_obj, True)
    U.assign_material(cape_obj, M["cape"])
    meshes.append(cape_obj)

    # Aplica modificadores antes de unir / vincular ao esqueleto
    U.apply_all_modifiers_on_meshes()

    # 6. Esqueleto (Armature) Completo do Guardião + Automatic Bone Weights (Skinning)
    arm_data = bpy.data.armatures.new("GuardianArmature")
    arm_obj = bpy.data.objects.new("GuardianArmature", arm_data)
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
    spine = add_bone("Spine", (0, 0, 1.02), (0, 0, 1.28), pelvis)
    chest = add_bone("Chest", (0, 0, 1.28), (0, 0, 1.50), spine)
    neck = add_bone("Neck", (0, 0, 1.50), (0, 0, 1.60), chest)
    add_bone("Head", (0, 0, 1.60), (0, 0, 1.82), neck)
    cape1 = add_bone("CapeUpper", (0, 0.16, 1.44), (0, 0.22, 0.90), chest)
    add_bone("CapeLower", (0, 0.22, 0.90), (0, 0.30, 0.28), cape1)

    for side, sx in (("L", -1.0), ("R", 1.0)):
        sh = add_bone(f"Shoulder.{side}", (sx * 0.10, 0, 1.43), (sx * 0.29, 0, 1.43), chest)
        ua = add_bone(f"UpperArm.{side}", (sx * 0.29, 0, 1.43), (sx * 0.30, 0, 1.13), sh)
        fa = add_bone(f"Forearm.{side}", (sx * 0.30, 0, 1.13), (sx * 0.30, 0, 0.84), ua)
        add_bone(f"Hand.{side}", (sx * 0.30, 0, 0.84), (sx * 0.30, -0.05, 0.74), fa)

        th = add_bone(f"Thigh.{side}", (sx * 0.125, 0, 0.88), (sx * 0.125, 0, 0.49), pelvis)
        shn = add_bone(f"Shin.{side}", (sx * 0.125, 0, 0.49), (sx * 0.125, 0, 0.09), th)
        add_bone(f"Foot.{side}", (sx * 0.125, 0, 0.09), (sx * 0.125, -0.14, 0.03), shn)

    bpy.ops.object.mode_set(mode='OBJECT')

    # Une todas as partes anatômicas em uma malha deformável contínua e aplica skinning automático
    bpy.ops.object.select_all(action='DESELECT')
    for m in meshes:
        m.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.join()
    hero_mesh = bpy.context.view_layer.objects.active
    hero_mesh.name = "GuardianHeroMesh"

    hero_mesh.select_set(True)
    arm_obj.select_set(True)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.parent_set(type='ARMATURE_AUTO')

    # Animação base de repouso (respiração sutil) gravada na linha do tempo do .blend/.usdz/.glb
    bpy.ops.object.mode_set(mode='POSE')
    scene = bpy.context.scene
    scene.frame_start = 1
    scene.frame_end = 60
    chest_pb = arm_obj.pose.bones["Chest"]
    cape_pb = arm_obj.pose.bones["CapeUpper"]
    for f, pitch, cape_p in [(1, 0.0, 0.06), (30, 0.035, 0.12), (60, 0.0, 0.06)]:
        scene.frame_set(f)
        chest_pb.rotation_mode = 'XYZ'
        chest_pb.rotation_euler = (pitch, 0, 0)
        chest_pb.keyframe_insert(data_path="rotation_euler", frame=f)
        cape_pb.rotation_mode = 'XYZ'
        cape_pb.rotation_euler = (cape_p, 0, 0)
        cape_pb.keyframe_insert(data_path="rotation_euler", frame=f)
    bpy.ops.object.mode_set(mode='OBJECT')

    U.export_asset_bundle("guardian_hero", "Characters", export_lod1=False, has_animation=True)


def build_future_class_bases():
    """Gera modelos conceituais/base reutilizáveis para as 5 classes futuras (Arcanista, Sentinela, Xamã, Espectro, Forjarruna)."""
    class_specs = [
        ("arcanista_base", (0.05, 0.34, 0.56, 1), (0.08, 0.88, 0.96), True, "staff"),
        ("sentinela_base", (0.16, 0.34, 0.20, 1), (0.76, 0.64, 0.32), False, "bow"),
        ("xama_base",      (0.32, 0.24, 0.16, 1), (0.12, 0.82, 0.58), True, "totem"),
        ("espectro_base",  (0.11, 0.12, 0.16, 1), (0.48, 0.22, 0.78), True, "daggers"),
        ("forjarruna_base",(0.28, 0.22, 0.20, 1), (0.98, 0.52, 0.14), False, "hammer"),
    ]
    for name, robe_col, accent_col, has_hood, prop_kind in class_specs:
        U.reset_scene()
        mat_body = U.make_pbr_material(f"{name}_body", base_color=robe_col, roughness=0.72, metallic=0.15)
        mat_acc = U.make_pbr_material(f"{name}_accent", base_color=(*accent_col, 1), roughness=0.25, metallic=0.5, emissive_color=accent_col, emissive_strength=1.8)
        mat_skin = U.make_pbr_material(f"{name}_skin", base_color=(0.82, 0.68, 0.58, 1), roughness=0.6)
        mat_wood = U.make_pbr_material(f"{name}_wood", texture_set="dark_wood", roughness=0.78)

        U.create_lathe("ClassBody", [(0.05, 0.26), (0.85, 0.20), (1.38, 0.23), (1.50, 0.12)], segments=14, mat=mat_body)
        U.create_sculpted_sphere("ClassHead", (0.11, 0.11, 0.12), (0, 0, 1.66), subdivisions=2, mat=mat_skin)
        if has_hood:
            U.create_sculpted_sphere("ClassHood", (0.14, 0.15, 0.15), (0, 0.02, 1.69), subdivisions=2, mat=mat_body)
        for sx in (-0.26, 0.26):
            U.create_sculpted_sphere(f"Shoulder_{sx}", (0.10, 0.10, 0.09), (sx, 0, 1.40), subdivisions=2, mat=mat_acc)
            U.create_lathe(f"Arm_{sx}", [(0.86, 0.05), (1.36, 0.065)], segments=10, location=(sx, 0, 0), mat=mat_body)

        if prop_kind == "staff":
            U.create_lathe("StaffShaft", [(0.05, 0.028), (1.92, 0.032)], segments=10, location=(0.35, -0.10, 0), mat=mat_wood)
            U.create_lathe("StaffCrystal", [(1.92, 0.01), (2.08, 0.09), (2.24, 0.01)], segments=6, location=(0.35, -0.10, 0), mat=mat_acc, smooth=False)
        elif prop_kind == "bow":
            U.create_lathe("BowLimb", [(0.55, 0.025), (1.15, 0.04), (1.75, 0.025)], segments=8, location=(-0.34, -0.08, 0), mat=mat_wood)
        elif prop_kind == "totem":
            U.create_box("TotemStaff", (0.09, 0.09, 1.75), (0.35, -0.08, 0.92), mat=mat_wood, bevel=0.015)
            U.create_box("TotemRune", (0.24, 0.08, 0.28), (0.35, -0.08, 1.75), mat=mat_acc, bevel=0.01)
        elif prop_kind == "daggers":
            for sx in (-0.31, 0.31):
                U.create_box(f"Dagger_{sx}", (0.03, 0.44, 0.04), (sx, -0.22, 0.85), mat=mat_acc, bevel=0.005)
        elif prop_kind == "hammer":
            U.create_lathe("HammerHandle", [(0.25, 0.03), (1.45, 0.032)], segments=10, location=(0.36, -0.08, 0), mat=mat_wood)
            U.create_box("HammerHead", (0.24, 0.42, 0.24), (0.36, -0.08, 1.48), mat=mat_acc, bevel=0.02)

        U.export_asset_bundle(name, "Characters/Classes", export_lod1=False)


if __name__ == "__main__":
    print("=== [Blender 4.5 LTS] Gerando Guardião Rigged, Armas Separadas e 5 Classes Futuras ===")
    build_guardian_sword()
    build_guardian_shield()
    build_rigged_guardian()
    build_future_class_bases()
    print("=== Personagens concluídos com sucesso ===")
