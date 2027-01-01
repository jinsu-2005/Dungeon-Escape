import json
import os
import shutil
import struct

BASE = r"d:\dungeon game"
RAW = os.path.join(BASE, "raw_assets")
ASSETS = os.path.join(BASE, "assets")

DIRS = {
    "chars": os.path.join(ASSETS, "models", "characters"),
    "weapons": os.path.join(ASSETS, "models", "weapons"),
    "dungeon": os.path.join(ASSETS, "models", "dungeon"),
    "props": os.path.join(ASSETS, "models", "props"),
    "sfx": os.path.join(ASSETS, "audio", "sfx"),
}
for d in DIRS.values():
    os.makedirs(d, exist_ok=True)

def read_glb_json(path):
    with open(path, "rb") as f:
        magic, ver, length = struct.unpack("<4sII", f.read(12))
        if magic != b"glTF":
            return None
        clen, ctype = struct.unpack("<II", f.read(8))
        return json.loads(f.read(clen).decode("utf-8"))

def glb_bbox(gltf):
    mins = [1e9, 1e9, 1e9]
    maxs = [-1e9, -1e9, -1e9]
    for m in gltf.get("meshes", []):
        for p in m.get("primitives", []):
            acc_idx = p.get("attributes", {}).get("POSITION")
            if acc_idx is not None:
                acc = gltf["accessors"][acc_idx]
                if "min" in acc and "max" in acc:
                    for i in range(3):
                        mins[i] = min(mins[i], acc["min"][i])
                        maxs[i] = max(maxs[i], acc["max"][i])
    return [round(maxs[i] - mins[i], 3) for i in range(3)], [round(x, 3) for x in mins], [round(x, 3) for x in maxs]

def copy_gltf_with_deps(src_file, dst_dir, rename=None):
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

# 1. Copy KayKit Characters (GLBs + textures)
adv_char_dir = os.path.join(RAW, "kaykit_adventurers", "KayKit-Character-Pack-Adventures-1.0-main", "addons", "kaykit_character_pack_adventures", "Characters", "gltf")
adv_asset_dir = os.path.join(RAW, "kaykit_adventurers", "KayKit-Character-Pack-Adventures-1.0-main", "addons", "kaykit_character_pack_adventures", "Assets", "gltf")
skel_char_dir = os.path.join(RAW, "kaykit_skeletons", "KayKit-Character-Pack-Skeletons-1.0-main", "addons", "kaykit_character_pack_skeletons", "Characters", "gltf")
skel_asset_dir = os.path.join(RAW, "kaykit_skeletons", "KayKit-Character-Pack-Skeletons-1.0-main", "addons", "kaykit_character_pack_skeletons", "Assets", "gltf")
dun_dir = os.path.join(RAW, "kaykit_dungeon", "KayKit-Dungeon-Remastered-1.0-main", "addons", "kaykit_dungeon_remastered", "Assets", "gltf")
hal_dir = os.path.join(RAW, "kaykit_halloween", "KayKit-Halloween-Bits-1.0-main", "addons", "kaykit_halloween_bits", "Assets", "gltf")

for f in ["Knight.glb", "Barbarian.glb", "knight_texture.png", "barbarian_texture.png"]:
    src = os.path.join(adv_char_dir, f)
    if os.path.exists(src):
        shutil.copy2(src, os.path.join(DIRS["chars"], f))

for f in ["Skeleton_Warrior.glb", "Skeleton_Rogue.glb", "Skeleton_Mage.glb", "Skeleton_Minion.glb", "skeleton_texture.png"]:
    src = os.path.join(skel_char_dir, f)
    if os.path.exists(src):
        shutil.copy2(src, os.path.join(DIRS["chars"], f))

# 2. Copy KayKit Weapons (from Adventures & Skeletons)
for f in ["sword_1handed.gltf", "sword_2handed.gltf", "axe_1handed.gltf", "axe_2handed.gltf", "shield_badge_color.gltf", "shield_spikes.gltf", "dagger.gltf", "staff.gltf"]:
    src = os.path.join(adv_asset_dir, f)
    if os.path.exists(src):
        copy_gltf_with_deps(src, DIRS["weapons"])

if os.path.exists(skel_asset_dir):
    for f in os.listdir(skel_asset_dir):
        if f.lower().endswith((".gltf", ".glb")) and any(k in f.lower() for k in ["blade", "axe", "shield", "staff", "sword"]):
            copy_gltf_with_deps(os.path.join(skel_asset_dir, f), DIRS["weapons"])

# 3. Inspect all dungeon GLBs to select exact modular pieces
dun_all = sorted(os.listdir(dun_dir))
print("=== DUNGEON FLOOR & WALL NAMES ===")
for f in dun_all:
    if any(f.startswith(p) for p in ["floor_tile", "wall", "pillar", "column", "chest", "door", "barrel", "crate", "torch", "banner_patternA", "key", "coin", "bottle", "table_long", "rubble", "stairs", "keg", "shelf", "bookshelf", "candle", "box"]):
        if f.endswith(".glb") or f.endswith(".png"):
            print(" ", f)

# Copy curated modular dungeon architecture & props
DUNGEON_PICKS = [
    "dungeon_texture.png",
    "floor_tile_large.gltf.glb",
    "floor_tile_large_rocks.gltf.glb",
    "floor_tile_small.gltf.glb",
    "floor_tile_grate.gltf.glb",
    "floor_tile_extralarge_grates.gltf.glb",
    "floor_dirt_large.gltf.glb",
    "floor_wood_large.gltf.glb",
    "wall.gltf.glb",
    "wall_half.gltf.glb",
    "wall_arched.gltf.glb",
    "wall_cracked.gltf.glb",
    "wall_corner.gltf.glb",
    "wall_doorway.glb",
    "wall_doorway_sides.gltf.glb",
    "wall_gated.gltf.glb",
    "wall_archedwindow_gated.gltf.glb",
    "wall_pillar.gltf.glb",
    "pillar.gltf.glb",
    "pillar_decorated.gltf.glb",
    "column.gltf.glb",
    "stairs.gltf.glb",
    "stairs_wide.gltf.glb",
    "banner_patternA_red.gltf.glb",
    "banner_patternA_blue.gltf.glb",
    "banner_patternA_yellow.gltf.glb",
    "banner_patternB_red.gltf.glb",
    "rubble_half.gltf.glb",
    "rubble_large.gltf.glb",
]
PROP_PICKS = [
    "dungeon_texture.png",
    "chest.glb",
    "chest_gold.glb",
    "barrel_large.gltf.glb",
    "barrel_small.gltf.glb",
    "barrel_small_stack.gltf.glb",
    "crates_stacked.gltf.glb",
    "box_large.gltf.glb",
    "box_small.gltf.glb",
    "key.gltf.glb",
    "keyring.gltf.glb",
    "coin.gltf.glb",
    "coin_stack_small.gltf.glb",
    "coin_stack_large.gltf.glb",
    "bottle_A_brown.gltf.glb",
    "bottle_A_green.gltf.glb",
    "bottle_B_brown.gltf.glb",
    "bottle_C_green.gltf.glb",
    "torch_lit.gltf.glb",
    "torch_mounted.gltf.glb",
    "table_long.gltf.glb",
    "table_long_decorated_A.gltf.glb",
    "table_medium.gltf.glb",
    "keg.gltf.glb",
    "candle_triple.gltf.glb",
]

copied_dun = []
for f in DUNGEON_PICKS:
    src = os.path.join(dun_dir, f)
    if os.path.exists(src):
        dst_name = f.replace(".gltf.glb", ".glb")
        shutil.copy2(src, os.path.join(DIRS["dungeon"], dst_name))
        copied_dun.append(dst_name)

copied_props = []
for f in PROP_PICKS:
    src = os.path.join(dun_dir, f)
    if os.path.exists(src):
        dst_name = f.replace(".gltf.glb", ".glb")
        shutil.copy2(src, os.path.join(DIRS["props"], dst_name))
        copied_props.append(dst_name)

# Also copy a few Halloween crypt props (skulls, lanterns, iron fence, shrine)
if os.path.exists(hal_dir):
    for f in ["skull.gltf", "lantern_standing.gltf", "fence.gltf", "shrine.gltf", "coffin.gltf", "crypt.gltf", "gravestone.gltf"]:
        src = os.path.join(hal_dir, f)
        if os.path.exists(src):
            copy_gltf_with_deps(src, DIRS["props"])

print(f"\nCopied dungeon pieces ({len(copied_dun)}): {copied_dun}")
print(f"Copied props ({len(copied_props)}): {copied_props}")

# 4. Curate clean CC0 SFX into assets/audio/sfx
def copy_sfx(src_rel, dst_name):
    src = os.path.join(RAW, src_rel)
    if os.path.exists(src):
        shutil.copy2(src, os.path.join(DIRS["sfx"], dst_name))
        return True
    return False

SFX_MAP = [
    # Footsteps (Kenney CC0)
    ("kenney_rpg_audio/OGG/footstep00.ogg", "footstep_1.ogg"),
    ("kenney_rpg_audio/OGG/footstep02.ogg", "footstep_2.ogg"),
    ("kenney_rpg_audio/OGG/footstep05.ogg", "footstep_3.ogg"),
    ("kenney_rpg_audio/OGG/footstep08.ogg", "footstep_4.ogg"),
    # Weapon swings (qubodup Swishes + OGA RPG Sound Pack)
    ("oga_swishes/swishes/swish-1.wav", "swing_light_1.wav"),
    ("oga_swishes/swishes/swish-4.wav", "swing_light_2.wav"),
    ("oga_swishes/swishes/swish-8.wav", "swing_heavy.wav"),
    ("oga_rpg_sound_pack/RPG Sound Pack/battle/swing.wav", "enemy_swing.wav"),
    ("oga_rpg_sound_pack/RPG Sound Pack/battle/sword-unsheathe.wav", "weapon_swap.wav"),
    # Weapon impacts & shield block
    ("kenney_rpg_audio/OGG/knifeSlice.ogg", "hit_flesh_1.ogg"),
    ("kenney_rpg_audio/OGG/knifeSlice2.ogg", "hit_flesh_2.ogg"),
    ("kenney_rpg_audio/OGG/chop.ogg", "hit_heavy.ogg"),
    ("oga_rpg_sound_pack/RPG Sound Pack/inventory/metal-ringing.wav", "block_parry.wav"),
    ("oga_rpg_sound_pack/RPG Sound Pack/inventory/armor-light.wav", "player_hurt.wav"),
    # Dodge / Jump / Magic / Potion
    ("kenney_rpg_audio/OGG/cloth2.ogg", "dodge_roll.ogg"),
    ("oga_rpg_sound_pack/RPG Sound Pack/inventory/bubble2.wav", "potion_drink.wav"),
    ("oga_rpg_sound_pack/RPG Sound Pack/battle/magic1.wav", "shrine_upgrade.wav"),
    ("oga_rpg_sound_pack/RPG Sound Pack/battle/spell.wav", "portal_activate.wav"),
    # Loot, Keys, Chests, Doors, Traps
    ("kenney_rpg_audio/OGG/handleCoins.ogg", "coin_pickup_1.ogg"),
    ("kenney_rpg_audio/OGG/handleCoins2.ogg", "coin_pickup_2.ogg"),
    ("kenney_rpg_audio/OGG/metalLatch.ogg", "key_pickup.ogg"),
    ("kenney_rpg_audio/OGG/creak1.ogg", "chest_open.ogg"),
    ("kenney_rpg_audio/OGG/doorOpen_1.ogg", "door_open.ogg"),
    ("kenney_rpg_audio/OGG/doorClose_1.ogg", "door_locked.ogg"),
    ("kenney_rpg_audio/OGG/metalClick.ogg", "trap_trigger.ogg"),
    ("oga_rpg_sound_pack/RPG Sound Pack/inventory/wood-small.wav", "crate_break.wav"),
    # Monsters (LFA Monster Pack + OGA RPG Sound Pack)
    ("oga_monsters_sfx/Monster-Sounds-Volume-2/Monster-1.wav", "monster_aggro.wav"),
    ("oga_monsters_sfx/Monster-Sounds-Volume-2/Monster-4.wav", "monster_hit.wav"),
    ("oga_monsters_sfx/Monster-Sounds-Volume-2/Monster-7.wav", "monster_death.wav"),
    ("oga_rpg_sound_pack/RPG Sound Pack/NPC/giant/giant1.wav", "boss_roar.wav"),
    ("oga_rpg_sound_pack/RPG Sound Pack/NPC/giant/giant3.wav", "boss_slam.wav"),
    ("oga_rpg_sound_pack/RPG Sound Pack/NPC/beetle/bite-small.wav", "slime_jump.wav"),
    # UI Sounds
    ("oga_ui_sfx/click1.wav", "ui_click.wav"),
    ("oga_ui_sfx/rollover2.wav", "ui_hover.wav"),
    ("oga_ui_sfx/switch10.wav", "ui_confirm.wav"),
]
ok_sfx = sum(1 for s, d in SFX_MAP if copy_sfx(s, d))
missing_sfx = [s for s, d in SFX_MAP if not os.path.exists(os.path.join(DIRS["sfx"], d))]
print(f"\nCopied SFX: {ok_sfx}/{len(SFX_MAP)} missing={missing_sfx}")

# 5. Inspect KayKit Character GLBs (animations & bone names!)
print("\n=== KAYKIT CHARACTER ANIMATIONS & BONES ===")
for cname in ["Knight.glb", "Skeleton_Warrior.glb", "Skeleton_Rogue.glb", "Skeleton_Minion.glb"]:
    p = os.path.join(DIRS["chars"], cname)
    g = read_glb_json(p)
    anims = [a.get("name", "") for a in g.get("animations", [])]
    nodes = [n.get("name", "") for n in g.get("nodes", [])]
    slots = [n for n in nodes if any(k in n.lower() for k in ["hand", "head", "chest", "slot", "weapon", "shield"])]
    print(f"  {cname}: {len(anims)} anims, slots={slots[:14]}")
    if cname in ("Knight.glb", "Skeleton_Warrior.glb"):
        print(f"    ANIMS: {anims}")

# 6. Inspect KayKit Modular Tile Dimensions
print("\n=== KAYKIT MODULAR TILE DIMENSIONS ===")
for fname in ["floor_tile_large.glb", "wall.glb", "wall_doorway.glb", "wall_gated.glb", "pillar.glb", "chest.glb", "torch_mounted.glb"]:
    p = os.path.join(DIRS["dungeon"], fname)
    if not os.path.exists(p):
        p = os.path.join(DIRS["props"], fname)
    if os.path.exists(p):
        g = read_glb_json(p)
        sz, mn, mx = glb_bbox(g)
        nodes = [n.get("name", "") for n in g.get("nodes", [])]
        print(f"  {fname}: size={sz} min={mn} max={mx} nodes={nodes[:8]}")
