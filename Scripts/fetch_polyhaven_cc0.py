#!/usr/bin/env python3
"""
Baixa texturas PBR fotoscaneadas (2K) e mapas HDRI (2K) 100% CC0 (Domínio Público)
da biblioteca oficial Poly Haven (https://polyhaven.com — licença CC0 1.0 Universal),
registrando procedência completa em Assets/Textures/CC0/PROVENANCE_CC0.json.
"""
import json
import os
import subprocess

ROOT = "/Volumes/Apps/Aetheryon/Assets"
CC0_TEX_DIR = os.path.join(ROOT, "Textures", "CC0")
LIGHT_DIR = os.path.join(ROOT, "Lighting")
os.makedirs(CC0_TEX_DIR, exist_ok=True)
os.makedirs(LIGHT_DIR, exist_ok=True)

USER_AGENT = "AetheryonAssetPipeline/0.2.2 (Thiago Malcher)"

def fetch_json(url):
    out = subprocess.check_output(
        ["curl", "-fsSL", "-A", USER_AGENT, "--max-time", "30", url],
        stderr=subprocess.DEVNULL,
    )
    return json.loads(out.decode("utf-8"))

def download_file(url, dest):
    if os.path.exists(dest) and os.path.getsize(dest) > 4096:
        print(f"  [cache] {os.path.basename(dest)}")
        return True
    subprocess.check_call(
        ["curl", "-fsSL", "-A", USER_AGENT, "--max-time", "90", "-o", dest, url],
        stderr=subprocess.DEVNULL,
    )
    print(f"  [ok] {os.path.basename(dest)} ({os.path.getsize(dest)//1024} KB)")
    return True

def pick_first_available(candidates):
    for cid in candidates:
        try:
            files = fetch_json(f"https://api.polyhaven.com/files/{cid}")
            if files:
                return cid, files
        except Exception:
            continue
    return None, None

manifest = {
    "source": "Poly Haven (https://polyhaven.com)",
    "license": "CC0 1.0 Universal (Public Domain)",
    "license_url": "https://polyhaven.com/license",
    "hdris": [],
    "textures": []
}

# 1. HDRIs CC0 (2K .hdr para RealityKit EnvironmentResource)
hdri_specs = [
    ("valdren_day_cc0.hdr", ["kloppenheim_06_puresky", "kloofendal_48d_partly_cloudy_puresky", "qwantani_puresky"]),
    ("valdren_sunset_cc0.hdr", ["kiara_1_dawn", "kloofendal_48d_partly_cloudy", "evening_road_01_puresky"]),
    ("valdren_night_cc0.hdr", ["dikhololo_night", "moonless_golf", "kloppenheim_02_puresky"]),
]

print("=== Baixando HDRIs CC0 (2K) da Poly Haven ===")
for out_name, candidates in hdri_specs:
    cid, files = pick_first_available(candidates)
    if not cid:
        print(f"  [warn] Nenhum HDRI encontrado para {out_name}")
        continue
    hdr_info = files.get("hdri", {}).get("2k", {}).get("hdr") or files.get("hdri", {}).get("1k", {}).get("hdr")
    if not hdr_info:
        continue
    dest = os.path.join(LIGHT_DIR, out_name)
    download_file(hdr_info["url"], dest)
    manifest["hdris"].append({
        "local_path": f"Assets/Lighting/{out_name}",
        "polyhaven_id": cid,
        "url": f"https://polyhaven.com/a/{cid}",
        "download_url": hdr_info["url"],
        "license": "CC0 1.0 Universal"
    })

# 2. Texturas PBR Fotoscaneadas CC0 (2K JPG/PNG: Diffuse, Normal GL, Roughness, AO)
tex_specs = [
    ("cobblestone_cc0", ["cobblestone_floor_04", "medieval_blocks_05", "cobblestone_05"]),
    ("castle_stone_cc0", ["stone_wall", "castle_wall_slates", "medieval_blocks_02", "brick_wall_001"]),
    ("plaster_cc0", ["rough_plaster_brick", "beige_wall_001", "plaster_grey_04"]),
    ("roof_slate_cc0", ["roof_slates_02", "roof_tiles_14", "clay_roof_tiles"]),
    ("aged_wood_cc0", ["weathered_brown_planks", "dark_wood", "wood_planks_dirt"]),
    ("leather_cc0", ["brown_leather", "leather_red_02", "fabric_leather_02"]),
    ("steel_cc0", ["metal_plate", "rusty_metal_02", "corrugated_iron"]),
    ("dirt_moss_cc0", ["forest_floor", "brown_mud_leaves_01", "forrest_ground_01"]),
    ("bark_cc0", ["bark_brown_02", "bark_willow", "tree_bark_01"]),
    ("rock_cc0", ["rock_05", "rock_face_03", "aerial_rocks_02"]),
]

print("=== Baixando Texturas PBR Fotoscaneadas CC0 (2K) da Poly Haven ===")
for prefix, candidates in tex_specs:
    cid, files = pick_first_available(candidates)
    if not cid:
        print(f"  [warn] Nenhuma textura encontrada para {prefix}")
        continue
    print(f"-> {prefix} (Poly Haven ID: {cid})")
    entry = {
        "prefix": prefix,
        "polyhaven_id": cid,
        "url": f"https://polyhaven.com/a/{cid}",
        "license": "CC0 1.0 Universal",
        "maps": {}
    }
    map_lookup = [
        ("albedo", ["Diffuse", "diff", "albedo"]),
        ("normal", ["nor_gl", "Normal"]),
        ("roughness", ["Rough", "rough"]),
        ("ao", ["AO", "ao"]),
        ("metallic", ["Metal", "metal"]),
    ]
    for slot, keys in map_lookup:
        found = None
        for k in keys:
            if k in files:
                res_dict = files[k].get("2k") or files[k].get("1k")
                if res_dict:
                    fmt = res_dict.get("jpg") or res_dict.get("png")
                    if fmt and "url" in fmt:
                        ext = "jpg" if "jpg" in res_dict else "png"
                        found = (fmt["url"], ext)
                        break
        if found:
            url, ext = found
            fname = f"{prefix}_{slot}.{ext}"
            dest = os.path.join(CC0_TEX_DIR, fname)
            download_file(url, dest)
            entry["maps"][slot] = f"Assets/Textures/CC0/{fname}"
    manifest["textures"].append(entry)

prov_path = os.path.join(CC0_TEX_DIR, "PROVENANCE_CC0.json")
with open(prov_path, "w", encoding="utf-8") as f:
    json.dump(manifest, f, indent=2, ensure_ascii=False)
print(f"=== Concluído: {len(manifest['hdris'])} HDRIs + {len(manifest['textures'])} sets PBR CC0 registrados em {prov_path} ===")
