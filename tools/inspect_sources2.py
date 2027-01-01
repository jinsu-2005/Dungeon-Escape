import json
import re
import urllib.request

HEADERS = {"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) DungeonEscapeAudit/1.0"}

def fetch(url, timeout=10):
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return resp.read().decode("utf-8-sig", errors="replace")

print("=== 1. KAYKIT USER REPOS ===")
try:
    repos = json.loads(fetch("https://api.github.com/users/KayKit-Game-Assets/repos?per_page=100"))
    for r in repos:
        print(f"  {r['name']} | {r['size']}KB | {r['default_branch']} | {r['html_url']}")
except Exception as e:
    print("  ERR:", e)

print("\n=== 2. KENNEY DOWNLOAD MODAL SNIPPET (rpg-audio) ===")
try:
    html = fetch("https://kenney.nl/assets/rpg-audio")
    idx = html.find("inline-download")
    print(html[max(0, idx-200):idx+1800])
except Exception as e:
    print("  ERR:", e)

print("\n=== 3. QUATERNIUS DOWNLOAD BUTTON SNIPPET (ultimatemonsters) ===")
try:
    html = fetch("https://quaternius.com/packs/ultimatemonsters.html")
    for m in re.finditer(r'(?i)(download|drive|dropbox|zip|itch|mega|cdn|files)', html):
        s = max(0, m.start() - 80)
        e = min(len(html), m.end() + 140)
        chunk = html[s:e].replace("\n", " ")
        if "href" in chunk or "onclick" in chunk or "http" in chunk:
            print("  MATCH:", chunk[:220])
except Exception as e:
    print("  ERR:", e)

print("\n=== 4. QUATERNIUS SHOWCASE / MONSTERS ON GITHUB ===")
try:
    res = json.loads(fetch("https://api.github.com/search/repositories?q=quaternius+monsters&per_page=8"))
    for r in res.get("items", []):
        print(f"  {r['full_name']} | stars={r['stargazers_count']} | {r['size']}KB | {r['html_url']}")
except Exception as e:
    print("  ERR:", e)
