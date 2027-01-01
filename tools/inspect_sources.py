import concurrent.futures
import json
import re
import urllib.request

HEADERS = {"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) DungeonEscapeAudit/1.0"}

def fetch(url, timeout=8):
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return resp.read().decode("utf-8-sig", errors="replace")

def check_quaternius(p):
    try:
        html = fetch(f"https://quaternius.com/packs/{p}")
        links = sorted(set(re.findall(r'href=["\'](https?://[^"\']+)["\']', html)))
        dl = [u for u in links if any(k in u.lower() for k in ["drive.google", "dropbox", "itch.io", ".zip", "github", "download", "quaternius.com/files", "patreon", "mega"])]
        lic = "CC0" if ("cc0" in html.lower() or "public domain" in html.lower() or "creative commons" in html.lower()) else "CHECK"
        return (p, lic, dl[:5], None)
    except Exception as e:
        return (p, "ERR", [], str(e))

def check_kenney(slug):
    try:
        html = fetch(f"https://kenney.nl/assets/{slug}")
        links = sorted(set(re.findall(r'href=["\']([^"\']+)["\']', html)))
        dl = [u for u in links if any(k in u.lower() for k in [".zip", "download", "media/pages", "content/"])]
        return (slug, dl[:6], None)
    except Exception as e:
        return (slug, [], str(e))

def check_oga(url):
    try:
        html = fetch(url)
        files = sorted(set(re.findall(r'https://opengameart\.org/sites/default/files/[^"\'\s<>]+', html)))
        audio = [f for f in files if any(f.lower().endswith(ext) for ext in [".ogg", ".mp3", ".wav", ".zip"])]
        has_cc0 = "CC0" in html or "publicdomain/zero" in html
        author_m = re.search(r'class="username"[^>]*>([^<]+)<', html)
        author = author_m.group(1) if author_m else "Unknown"
        return (url.split('/')[-1], author, has_cc0, audio[:4], None)
    except Exception as e:
        return (url.split('/')[-1], "", False, [], str(e))

qpacks = [
    "knightcharacter.html",
    "rpgcharacters.html",
    "universalbasecharacters.html",
    "universalanimationlibrary.html",
    "bestiarydungeonmonsterskit.html",
    "ultimatemonsters.html",
    "medievaldungeon.html",
    "modulardungeon.html",
    "fantasypropsmegakit.html",
    "medievalweapons.html",
    "ultimaterpg.html",
]
kenney_slugs = ["rpg-audio", "impact-sounds", "interface-sounds", "particle-pack", "fantasy-ui-borders"]
oga_pages = [
    "https://opengameart.org/content/dungeon-ambience",
    "https://opengameart.org/content/the-darkest-dungeon",
    "https://opengameart.org/content/dark-cavern-ambient",
    "https://opengameart.org/content/boss-battle-music",
    "https://opengameart.org/content/medieval-battle",
    "https://opengameart.org/content/battle-theme-a",
]

with concurrent.futures.ThreadPoolExecutor(max_workers=12) as ex:
    q_res = list(ex.map(check_quaternius, qpacks))
    k_res = list(ex.map(check_kenney, kenney_slugs))
    o_res = list(ex.map(check_oga, oga_pages))

print("=== 1. QUATERNIUS PACKS ===", flush=True)
for p, lic, dl, err in q_res:
    print(f"  {p} [{lic}] err={err}")
    for u in dl:
        print(f"    {u}")

print("\n=== 2. KENNEY DOWNLOAD LINKS ===", flush=True)
for slug, dl, err in k_res:
    print(f"  {slug}: err={err} links={dl}")

print("\n=== 3. OPENGAMEART CC0 MUSIC ===", flush=True)
for name, author, cc0, audio, err in o_res:
    print(f"  {name} | author={author} | CC0={cc0} | err={err} | files={audio}")

print("\n=== 4. GITHUB KAYKIT / QUATERNIUS GLTF ===", flush=True)
for q in ["KayKit+Dungeon+Remastered", "KayKit+Adventurers", "quaternius+monsters+glb"]:
    try:
        res = json.loads(fetch(f"https://api.github.com/search/repositories?q={q}&per_page=5"))
        print(f"  Query '{q}':")
        for r in res.get("items", []):
            lic = r["license"]["spdx_id"] if r.get("license") else "None"
            print(f"    {r['full_name']} | stars={r['stargazers_count']} | lic={lic} | {r['html_url']}")
    except Exception as e:
        print(f"  Query '{q}' ERROR: {e}")
