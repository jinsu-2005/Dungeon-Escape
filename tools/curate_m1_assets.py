import json
import os
import shutil

BASE = r"d:\dungeon game"
RAW = os.path.join(BASE, "raw_assets")
ASSETS = os.path.join(BASE, "assets")

DIRS = {
    "chars": os.path.join(ASSETS, "models", "characters"),
    "weapons": os.path.join(ASSETS, "models", "weapons"),
    "dungeon": os.path.join(ASSETS, "models", "dungeon"),
    "props": os.path.join(ASSETS, "models", "props"),
}
for d in DIRS.values():
    os.makedirs(d, exist_ok=True)


def copy_gltf_with_deps(src_file, dst_dir, rename=None):
    if not os.path.exists(src_file):
        print(f"  MISSING: {src_file}")
        return False
    src_dir = os.path.dirname(src_file)
    fname = rename or os.path.basename(src_file)
    shutil.copy2(src_file, os.path.join(dst_dir, fname))
    if src_file.lower().endswith(".gltf"):
        data = json.load(open(src_file, "r", encoding="utf-8"))
        for b in data.get("buffers", []):
            uri = b.get("uri", "")
            if uri and not uri.startswith("data:"):
                p = os.path.join(src_dir, uri)
                if os.path.exists(p):
                    shutil.copy2(p, os.path.join(dst_dir, os.path.basename(uri)))
        for img in data.get("images", []):
            uri = img.get("uri", "")
            if uri and not uri.startswith("data:"):
                p = os.path.join(src_dir, uri)
                if os.path.exists(p):
                    shutil.copy2(p, os.path.join(dst_dir, os.path.basename(uri)))
    print(f"  COPIED: {fname} -> {os.path.relpath(dst_dir, BASE)}")
    return True


adv_char = os.path.join(RAW, "kaykit_adventurers", "KayKit-Character-Pack-Adventures-1.0-main", "addons", "kaykit_character_pack_adventures", "Characters", "gltf")
adv_assets = os.path.join(RAW, "kaykit_adventurers", "KayKit-Character-Pack-Adventures-1.0-main", "addons", "kaykit_character_pack_adventures", "Assets", "gltf")
skel_assets = os.path.join(RAW, "kaykit_skeletons", "KayKit-Character-Pack-Skeletons-1.0-main", "addons", "kaykit_character_pack_skeletons", "Assets", "gltf")
dun_assets = os.path.join(RAW, "kaykit_dungeon", "KayKit-Dungeon-Remastered-1.0-main", "addons", "kaykit_dungeon_remastered", "Assets", "gltf")
hal_assets = os.path.join(RAW, "kaykit_halloween", "KayKit-Halloween-Bits-1.0-main", "addons", "kaykit_halloween_bits", "Assets", "gltf")

print("=== M1 CHARACTERS ===")
for f in ["Mage.glb", "mage_texture.png"]:
    copy_gltf_with_deps(os.path.join(adv_char, f), DIRS["chars"])

print("=== M1 WEAPONS ===")
for f in ["Skeleton_Crossbow.gltf", "Skeleton_Staff.gltf", "Skeleton_Arrow.gltf", "Skeleton_Blade.gltf", "Skeleton_Shield_Large_A.gltf"]:
    copy_gltf_with_deps(os.path.join(skel_assets, f), DIRS["weapons"])
for f in ["sword_2handed_color.gltf", "staff.gltf", "spellbook_open.gltf"]:
    copy_gltf_with_deps(os.path.join(adv_assets, f), DIRS["weapons"])

print("=== M1 DUNGEON & PROPS ===")
copy_gltf_with_deps(os.path.join(dun_assets, "shelf_large.gltf.glb"), DIRS["props"], "shelf_large.glb")
copy_gltf_with_deps(os.path.join(dun_assets, "shelf_small_candles.gltf.glb"), DIRS["props"], "shelf_small_candles.glb")
copy_gltf_with_deps(os.path.join(dun_assets, "wall_window_open.gltf.glb"), DIRS["dungeon"], "wall_window_open.glb")
copy_gltf_with_deps(os.path.join(dun_assets, "floor_tile_big_spikes.glb"), DIRS["dungeon"], "floor_tile_big_spikes.glb")
for f in ["coffin_decorated.gltf", "arch_gate.gltf", "bone_A.gltf"]:
    copy_gltf_with_deps(os.path.join(hal_assets, f), DIRS["props"])
print("DONE M1 ASSET CURATION")
