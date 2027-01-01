import concurrent.futures
import os
import urllib.request
import zipfile

BASE = r"d:\dungeon game"
DL_DIR = os.path.join(BASE, "downloads")
RAW_DIR = os.path.join(BASE, "raw_assets")
TEX_DIR = os.path.join(BASE, "assets", "textures", "pbr")
AUD_MUSIC_DIR = os.path.join(BASE, "assets", "audio", "music")
AUD_AMB_DIR = os.path.join(BASE, "assets", "audio", "ambience")

for d in [DL_DIR, RAW_DIR, TEX_DIR, AUD_MUSIC_DIR, AUD_AMB_DIR]:
    os.makedirs(d, exist_ok=True)

HEADERS = {"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) DungeonEscapeDownloader/1.0"}

ZIPS = [
    ("kaykit_adventurers.zip", "https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0/archive/refs/heads/main.zip", "kaykit_adventurers"),
    ("kaykit_skeletons.zip", "https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Skeletons-1.0/archive/refs/heads/main.zip", "kaykit_skeletons"),
    ("kaykit_dungeon.zip", "https://github.com/KayKit-Game-Assets/KayKit-Dungeon-Remastered-1.0/archive/refs/heads/main.zip", "kaykit_dungeon"),
    ("kaykit_halloween.zip", "https://github.com/KayKit-Game-Assets/KayKit-Halloween-Bits-1.0/archive/refs/heads/main.zip", "kaykit_halloween"),
    ("kenney_rpg_audio.zip", "https://opengameart.org/sites/default/files/RPGsounds_Kenney.zip", "kenney_rpg_audio"),
    ("oga_rpg_sound_pack.zip", "https://opengameart.org/sites/default/files/rpg_sound_pack.zip", "oga_rpg_sound_pack"),
    ("oga_swishes.zip", "https://opengameart.org/sites/default/files/swishes.zip", "oga_swishes"),
    ("oga_monsters_sfx.zip", "https://opengameart.org/sites/default/files/monster-sounds-volume-2.zip", "oga_monsters_sfx"),
    ("oga_ui_sfx.zip", "https://opengameart.org/sites/default/files/UI_SFX_Set.zip", "oga_ui_sfx"),
]

DIRECT_FILES = [
    # Poly Haven CC0 1K PBR stone textures
    ("https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/medieval_blocks_03/medieval_blocks_03_diff_1k.jpg", os.path.join(TEX_DIR, "medieval_blocks_diff.jpg")),
    ("https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/medieval_blocks_03/medieval_blocks_03_nor_gl_1k.jpg", os.path.join(TEX_DIR, "medieval_blocks_nor.jpg")),
    ("https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/medieval_blocks_03/medieval_blocks_03_rough_1k.jpg", os.path.join(TEX_DIR, "medieval_blocks_rough.jpg")),
    ("https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/castle_wall_slates/castle_wall_slates_diff_1k.jpg", os.path.join(TEX_DIR, "castle_slates_diff.jpg")),
    ("https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/castle_wall_slates/castle_wall_slates_nor_gl_1k.jpg", os.path.join(TEX_DIR, "castle_slates_nor.jpg")),
    ("https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/castle_wall_slates/castle_wall_slates_rough_1k.jpg", os.path.join(TEX_DIR, "castle_slates_rough.jpg")),
    ("https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/cobblestone_floor_04/cobblestone_floor_04_diff_1k.jpg", os.path.join(TEX_DIR, "cobblestone_diff.jpg")),
    ("https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/cobblestone_floor_04/cobblestone_floor_04_nor_gl_1k.jpg", os.path.join(TEX_DIR, "cobblestone_nor.jpg")),
    ("https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/cobblestone_floor_04/cobblestone_floor_04_rough_1k.jpg", os.path.join(TEX_DIR, "cobblestone_rough.jpg")),
    # OpenGameArt CC0 Ambience & Music
    ("https://opengameart.org/sites/default/files/dungeon002.ogg", os.path.join(AUD_AMB_DIR, "dungeon_ambience.ogg")),
    ("https://opengameart.org/sites/default/files/dark_cavern_ambient_001.ogg", os.path.join(AUD_AMB_DIR, "dark_cavern_ambient.ogg")),
    ("https://opengameart.org/sites/default/files/Darkest%20Dungeon%20%28Version%202%29.mp3", os.path.join(AUD_MUSIC_DIR, "dungeon_explore.mp3")),
    ("https://opengameart.org/sites/default/files/Juhani%20Junkala%20-%20Epic%20Boss%20Battle%20Preview.mp3", os.path.join(AUD_MUSIC_DIR, "boss_battle.mp3")),
    ("https://opengameart.org/sites/default/files/battleThemeA.mp3", os.path.join(AUD_MUSIC_DIR, "combat_theme.mp3")),
]

def download_file(url, dest):
    if os.path.exists(dest) and os.path.getsize(dest) > 1024:
        return f"CACHED {os.path.basename(dest)} ({os.path.getsize(dest)} bytes)"
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=60) as resp:
        data = resp.read()
    with open(dest, "wb") as f:
        f.write(data)
    return f"OK {os.path.basename(dest)} ({len(data)} bytes)"

def handle_zip(item):
    fname, url, subdir = item
    zpath = os.path.join(DL_DIR, fname)
    out_dir = os.path.join(RAW_DIR, subdir)
    try:
        msg = download_file(url, zpath)
        if not os.path.exists(out_dir) or not os.listdir(out_dir):
            os.makedirs(out_dir, exist_ok=True)
            with zipfile.ZipFile(zpath, "r") as zf:
                zf.extractall(out_dir)
            msg += f" -> extracted to raw_assets/{subdir}"
        else:
            msg += f" -> already extracted"
        return msg
    except Exception as e:
        return f"FAIL {fname}: {e}"

def handle_direct(item):
    url, dest = item
    try:
        return download_file(url, dest)
    except Exception as e:
        return f"FAIL {os.path.basename(dest)}: {e}"

print("=== DOWNLOADING & EXTRACTING CC0 PACKS ===", flush=True)
with concurrent.futures.ThreadPoolExecutor(max_workers=6) as ex:
    for res in ex.map(handle_zip, ZIPS):
        print(" ", res, flush=True)

print("\n=== DOWNLOADING PBR TEXTURES & MUSIC ===", flush=True)
with concurrent.futures.ThreadPoolExecutor(max_workers=8) as ex:
    for res in ex.map(handle_direct, DIRECT_FILES):
        print(" ", res, flush=True)
print("DONE", flush=True)
