import json
import os
import shutil

BASE = r"d:\dungeon game"
RAW = os.path.join(BASE, "raw_assets")
ASSETS = os.path.join(BASE, "assets")

DIRS = {
    "weapons": os.path.join(ASSETS, "models", "weapons"),
    "props": os.path.join(ASSETS, "models", "props"),
    "sculta": os.path.join(ASSETS, "models", "sculta"),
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
        with open(src_file, "r", encoding="utf-8") as fh:
            data = json.load(fh)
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


adv_assets = os.path.join(
    RAW,
    "kaykit_adventurers",
    "KayKit-Character-Pack-Adventures-1.0-main",
    "addons",
    "kaykit_character_pack_adventures",
    "Assets",
    "gltf",
)
hal_assets = os.path.join(
    RAW,
    "kaykit_halloween",
    "KayKit-Halloween-Bits-1.0-main",
    "addons",
    "kaykit_halloween_bits",
    "Assets",
    "gltf",
)

print("=== v3.0.0 WEAPONS & SHIELDS (KayKit Adventurers CC0) ===")
weapons = [
    "shield_round_barbarian.gltf",
    "shield_square_color.gltf",
    "spellbook_closed.gltf",
    "smokebomb.gltf",
]
for f in weapons:
    if not copy_gltf_with_deps(os.path.join(adv_assets, f), DIRS["weapons"]):
        raise SystemExit(1)

print("=== v3.0.0 BIOME PROPS (KayKit Halloween CC0) ===")
props = [
    "tree_dead_large_decorated.gltf",
    "tree_dead_medium.gltf",
    "ribcage.gltf",
    "gravestone.gltf",
    "shrine_candles.gltf",
    "plaque_candles.gltf",
    "candle_triple.gltf",
    "lantern_hanging.gltf",
    "post_skull.gltf",
    "fence_gate.gltf",
]
for f in props:
    if not copy_gltf_with_deps(os.path.join(hal_assets, f), DIRS["props"]):
        raise SystemExit(1)

print("DONE v3.0.0 CURATION")
