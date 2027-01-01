import concurrent.futures
import re
import urllib.request

HEADERS = {"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) DungeonEscapeAudit/1.0"}

def inspect_oga(slug):
    url = f"https://opengameart.org/content/{slug}"
    try:
        req = urllib.request.Request(url, headers=HEADERS)
        with urllib.request.urlopen(req, timeout=10) as r:
            html = r.read().decode("utf-8-sig", errors="replace")
        has_cc0 = ("publicdomain/zero" in html) or ("CC0" in html)
        author_m = re.search(r'<span class="username"[^>]*>([^<]+)</span>|<a[^>]*class="username"[^>]*>([^<]+)</a>', html)
        author = (author_m.group(1) or author_m.group(2)) if author_m else "Unknown"
        files = sorted(set(re.findall(r'https://opengameart\.org/sites/default/files/[^"\'\s<>]+', html)))
        files = [f for f in files if "/audio_preview/" not in f and any(f.lower().endswith(ext) for ext in [".zip", ".ogg", ".wav", ".mp3", ".7z", ".tar.gz"])]
        return (slug, author, has_cc0, files[:6], None)
    except Exception as e:
        return (slug, "", False, [], str(e))

slugs = [
    "50-rpg-sound-effects",
    "rpg-sound-pack",
    "swishes-sound-pack",
    "fantozzis-footsteps-grasssand-stone",
    "monster-sound-pack-volume-1",
    "51-ui-sound-effects-buttons-switches-and-clicks",
    "dungeon-ambience",
    "dark-cavern-ambient",
    "the-darkest-dungeon",
    "boss-battle-music",
    "battle-theme-a",
]

with concurrent.futures.ThreadPoolExecutor(max_workers=11) as ex:
    for slug, author, cc0, files, err in ex.map(inspect_oga, slugs):
        print(f"{slug} | author={author} | CC0={cc0} | err={err}")
        for f in files:
            print(f"  {f}")
