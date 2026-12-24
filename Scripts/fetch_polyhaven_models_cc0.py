#!/usr/bin/env python3
"""
Aetheryon — Fase 2D: Download automatizado de Modelos 3D Reais CC0 (glTF + texturas 1K/2K)
e Texturas de Tecido CC0 do Poly Haven, com registro integral de procedência e licença.
Licença: CC0 1.0 Universal (https://polyhaven.com/license).
"""
import json
import os
import subprocess
import sys

ROOT = "/Volumes/Apps/Aetheryon"
MODELS_CC0_DIR = os.path.join(ROOT, "Assets", "Models", "CC0")
TEX_CC0_DIR = os.path.join(ROOT, "Assets", "Textures", "CC0")
os.makedirs(MODELS_CC0_DIR, exist_ok=True)
os.makedirs(TEX_CC0_DIR, exist_ok=True)

HEADERS = ["-A", "AetheryonAssetPipeline/0.2.3"]

# Modelos 3D reais (1K gltf para equilíbrio entre detalhe PBR e 60+ FPS em 1080p)
MODEL_LIST = [
    # Árvores reais com troncos, galhos e folhas recortadas (zero esferas verdes)
    ("tree_small_02", "1k", "nature_tree"),
    ("island_tree_01", "1k", "nature_tree"),
    ("fir_tree_01", "1k", "nature_tree"),
    # Vegetação orgânica (arbustos, samambaia, grama, flores)
    ("shrub_01", "1k", "nature_plant"),
    ("shrub_02", "1k", "nature_plant"),
    ("fern_02", "1k", "nature_plant"),
    ("grass_medium_01", "1k", "nature_plant"),
    ("periwinkle_plant", "1k", "nature_plant"),
    # Rochas com musgo reais
    ("boulder_01", "1k", "nature_rock"),
    ("rock_moss_set_01", "1k", "nature_rock"),
    # Arquitetura e props medievais reais (3D esculpido, não caixas)
    ("large_castle_door", "2k", "architecture"),
    ("large_iron_gate", "1k", "architecture"),
    ("wooden_lantern_01", "1k", "prop"),
    ("Lantern_01", "1k", "prop"),
    ("wine_barrel_01", "1k", "prop"),
    ("wooden_crate_01", "1k", "prop"),
    ("painted_wooden_bench", "1k", "prop"),
    ("wooden_bucket_01", "1k", "prop"),
    ("gothic_statue", "1k", "prop"),
    ("kite_shield", "2k", "weapon"),
    ("antique_estoc", "2k", "weapon"),
]

# Texturas CC0 adicionais de tecido realista (lã pesada para capa e linho rústico para toldos)
CLOTH_TEX_LIST = [
    ("caban", "wool_cc0", "2k"),
    ("rough_linen", "linen_cc0", "2k"),
]


def fetch_json(url):
    out = subprocess.check_output(["curl", "-fsSL"] + HEADERS + [url], text=True)
    return json.loads(out)


def download_file(url, dest):
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    if os.path.exists(dest) and os.path.getsize(dest) > 256:
        return False
    subprocess.check_call(["curl", "-fsSL"] + HEADERS + ["-o", dest, url])
    return True


def fetch_model(asset_id, preferred_res, category):
    files = fetch_json(f"https://api.polyhaven.com/files/{asset_id}")
    gltf_block = files.get("gltf")
    if not gltf_block:
        raise RuntimeError(f"Modelo {asset_id} sem bloco gltf")
    res = preferred_res if preferred_res in gltf_block else sorted(gltf_block.keys())[0]
    entry = gltf_block[res].get("gltf")
    if not entry:
        raise RuntimeError(f"Modelo {asset_id} ({res}) sem entrada gltf")

    asset_dir = os.path.join(MODELS_CC0_DIR, asset_id)
    os.makedirs(asset_dir, exist_ok=True)

    main_url = entry["url"]
    main_name = os.path.basename(main_url)
    main_path = os.path.join(asset_dir, main_name)
    download_file(main_url, main_path)

    downloaded_files = [main_name]
    for rel_path, inc in entry.get("include", {}).items():
        inc_dest = os.path.join(asset_dir, rel_path)
        download_file(inc["url"], inc_dest)
        downloaded_files.append(rel_path)

    print(f"MODEL_CC0_OK: {asset_id} ({res}, {len(downloaded_files)} arquivos)")
    return {
        "id": asset_id,
        "category": category,
        "resolution": res,
        "format": "glTF 2.0",
        "license": "CC0 1.0 Universal (Public Domain)",
        "source": f"https://polyhaven.com/a/{asset_id}",
        "gltf_path": os.path.relpath(main_path, ROOT),
        "file_count": len(downloaded_files),
    }


def fetch_cloth_texture(asset_id, local_name, preferred_res):
    files = fetch_json(f"https://api.polyhaven.com/files/{asset_id}")
    mapping = [
        ("Diffuse", "albedo"),
        ("nor_gl", "normal"),
        ("Rough", "roughness"),
        ("AO", "ao"),
    ]
    saved = []
    for ph_key, suffix in mapping:
        ch = files.get(ph_key)
        if not ch:
            continue
        res = preferred_res if preferred_res in ch else sorted(ch.keys())[0]
        fmt = "jpg" if "jpg" in ch[res] else ("png" if "png" in ch[res] else None)
        if not fmt:
            continue
        url = ch[res][fmt]["url"]
        dest = os.path.join(TEX_CC0_DIR, f"{local_name}_{suffix}.{fmt}")
        download_file(url, dest)
        saved.append(os.path.basename(dest))
    print(f"CLOTH_CC0_OK: {local_name} <- {asset_id} ({len(saved)} mapas)")
    return {
        "id": asset_id,
        "local_name": local_name,
        "resolution": preferred_res,
        "license": "CC0 1.0 Universal (Public Domain)",
        "source": f"https://polyhaven.com/a/{asset_id}",
        "files": saved,
    }


def main():
    prov_models = []
    for asset_id, res, cat in MODEL_LIST:
        try:
            prov_models.append(fetch_model(asset_id, res, cat))
        except Exception as e:
            print(f"WARN_MODEL_FAILED: {asset_id}: {e}", file=sys.stderr)

    prov_cloth = []
    for asset_id, local_name, res in CLOTH_TEX_LIST:
        try:
            prov_cloth.append(fetch_cloth_texture(asset_id, local_name, res))
        except Exception as e:
            print(f"WARN_CLOTH_FAILED: {asset_id}: {e}", file=sys.stderr)

    prov_path = os.path.join(MODELS_CC0_DIR, "PROVENANCE_MODELS_CC0.json")
    with open(prov_path, "w", encoding="utf-8") as f:
        json.dump(
            {
                "license": "CC0 1.0 Universal (https://polyhaven.com/license)",
                "provider": "Poly Haven (https://polyhaven.com)",
                "models": prov_models,
                "additional_cloth_textures": prov_cloth,
            },
            f,
            indent=2,
            ensure_ascii=False,
        )
    print(f"PROVENANCE_SAVED: {prov_path} (models={len(prov_models)}, cloth={len(prov_cloth)})")


if __name__ == "__main__":
    main()
