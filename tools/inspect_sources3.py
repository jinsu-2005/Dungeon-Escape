import html as html_mod
import json
import re
import urllib.request

HEADERS = {"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) DungeonEscapeAudit/1.0"}

def fetch(url, timeout=10):
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return resp.read().decode("utf-8-sig", errors="replace")

print("=== 1. KAYKIT LICENSE VERIFICATION ===")
for repo in [
    "KayKit-Character-Pack-Adventures-1.0",
    "KayKit-Character-Pack-Skeletons-1.0",
    "KayKit-Dungeon-Remastered-1.0",
]:
    try:
        items = json.loads(fetch(f"https://api.github.com/repos/KayKit-Game-Assets/{repo}/contents"))
        names = [i["name"] for i in items]
        print(f"  {repo}: top-level={names}")
        for f in items:
            if "license" in f["name"].lower() or "readme" in f["name"].lower():
                txt = fetch(f["download_url"])[:400].replace("\n", " | ")
                print(f"    [{f['name']}]: {txt}")
    except Exception as e:
        print(f"  {repo} ERR: {e}")

print("\n=== 2. KENNEY ACTUAL ZIP URLS ===")
for slug in ["rpg-audio", "impact-sounds", "interface-sounds", "particle-pack", "fantasy-ui-borders"]:
    try:
        h = html_mod.unescape(fetch(f"https://kenney.nl/assets/{slug}"))
        zips = sorted(set(re.findall(r'https?://[^"\'\s<>]+\.zip', h)))
        print(f"  {slug}: {zips}")
    except Exception as e:
        print(f"  {slug} ERR: {e}")

print("\n=== 3. POLY HAVEN 1K TEXTURE FILE URLS ===")
for tex in ["medieval_blocks_03", "castle_wall_slates", "cobblestone_floor_04"]:
    try:
        data = json.loads(fetch(f"https://api.polyhaven.com/files/{tex}"))
        for ch in ["Diffuse", "nor_gl", "Rough"]:
            u = data.get(ch, {}).get("1k", {}).get("jpg", {}).get("url")
            print(f"  {tex}.{ch}: {u}")
    except Exception as e:
        print(f"  {tex} ERR: {e}")

print("\n=== 4. OPENGAMEART CC0 SFX SEARCH (sword, footsteps, monster, chest) ===")
for q in ["sword+swing", "footsteps+stone", "monster+growl", "rpg+sound"]:
    try:
        url = f"https://opengameart.org/art-search-advanced?keys={q}&field_art_type_tid%5B%5D=13&field_art_licenses_tid%5B%5D=4"
        h = fetch(url)
        links = re.findall(r'<a href="(/content/[^"]+)">([^<]+)</a>', h)
        seen = []
        for href, title in links:
            if href not in [s[0] for s in seen]:
                seen.append((href, title))
        print(f"  [{q}]:", seen[:4])
    except Exception as e:
        print(f"  [{q}] ERR: {e}")
