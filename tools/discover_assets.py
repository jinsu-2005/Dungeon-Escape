import json
import re
import urllib.request

HEADERS = {"User-Agent": "DungeonEscapeAssetAudit/1.0"}

def fetch(url):
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=20) as resp:
        return resp.read().decode("utf-8-sig", errors="replace")

print("=== 1. KAYKIT GITHUB ORG ===")
try:
    repos = json.loads(fetch("https://api.github.com/orgs/KayKit-Game-Assets/repos?per_page=100"))
    for r in repos:
        lic = r["license"]["spdx_id"] if r.get("license") else "CHECK_README"
        print(f"  {r['name']} | {lic} | {r['size']}KB | {r['default_branch']} | {r['html_url']}")
except Exception as e:
    print("  ERROR:", e)

print("\n=== 2. KENNEY ZIP LINKS ===")
for slug in ["rpg-audio", "impact-sounds", "interface-sounds", "particle-pack", "fantasy-ui-borders", "ui-pack-rpg-expansion"]:
    try:
        html = fetch(f"https://kenney.nl/assets/{slug}")
        zips = sorted(set(re.findall(r'https?://[^"\'\s<>]+\.zip', html)))
        # Also look for /media/pages or kenney_ links
        rel = sorted(set(re.findall(r'href=["\']([^"\']+\.zip)["\']', html)))
        print(f"  {slug}: abs={zips[:2]} rel={rel[:2]}")
    except Exception as e:
        print(f"  {slug}: ERROR {e}")

print("\n=== 3. POLY HAVEN CC0 STONE/DUNGEON TEXTURES ===")
try:
    ph = json.loads(fetch("https://api.polyhaven.com/assets?t=textures"))
    matches = []
    for k, v in ph.items():
        hay = (k + " " + v.get("name", "") + " " + " ".join(v.get("tags", []))).lower()
        if any(w in hay for w in ["castle_wall", "stone_wall", "dungeon", "cobblestone", "medieval", "rock_wall", "slate_floor", "flagstone", "brick_wall"]):
            matches.append((k, v.get("name", ""), v.get("download_count", 0)))
    matches.sort(key=lambda x: -x[2])
    for k, name, cnt in matches[:15]:
        print(f"  {k} | {name} | dl={cnt}")
except Exception as e:
    print("  ERROR:", e)

print("\n=== 4. QUATERNIUS OFFICIAL PACKS ===")
try:
    qhtml = fetch("https://quaternius.com/index.html")
    packs = sorted(set(re.findall(r'packs/([a-zA-Z0-9_-]+\.html)', qhtml)))
    print("  Packs:", [p for p in packs if any(w in p.lower() for w in ["monster", "dungeon", "medieval", "rpg", "character", "weapon", "fantasy", "animated", "universal"])])
except Exception as e:
    print("  ERROR:", e)

print("\n=== 5. OPENGAMEART CC0 DUNGEON/BOSS MUSIC ===")
for query in ["dungeon", "boss", "dark+ambient", "fantasy+battle"]:
    try:
        # field_art_type_tid[]=12 (Music), field_art_licenses_tid[]=4 (CC0)
        url = f"https://opengameart.org/art-search-advanced?keys={query}&field_art_type_tid%5B%5D=12&field_art_licenses_tid%5B%5D=4"
        html = fetch(url)
        links = re.findall(r'<a href="(/content/[^"]+)">([^<]+)</a>', html)
        seen = []
        for href, title in links:
            if href not in [s[0] for s in seen]:
                seen.append((href, title))
        print(f"  [{query}]:")
        for href, title in seen[:5]:
            print(f"    {title} => https://opengameart.org{href}")
    except Exception as e:
        print(f"  [{query}] ERROR: {e}")
