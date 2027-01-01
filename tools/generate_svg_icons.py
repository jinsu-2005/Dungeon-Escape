"""Generate crisp 64x64 dark-fantasy SVG icons for Dungeon Escape (Windows & Android)."""
import os
import xml.etree.ElementTree as ET

OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "icons")
os.makedirs(OUT_DIR, exist_ok=True)


def wrap(body: str, defs: str = "") -> str:
    d = f"<defs>{defs}</defs>" if defs else ""
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="64" height="64">'
        f"{d}{body}</svg>\n"
    )


def sword_svg(blade_a: str, blade_b: str, edge: str, guard_a: str, guard_b: str, gem: str, glow: str = "", ornate: int = 0) -> str:
    defs = f"""
    <linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0%" stop-color="{blade_a}"/>
      <stop offset="100%" stop-color="{blade_b}"/>
    </linearGradient>
    <linearGradient id="gd" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0%" stop-color="{guard_a}"/>
      <stop offset="100%" stop-color="{guard_b}"/>
    </linearGradient>"""
    aura = ""
    if glow:
        aura = f'<circle cx="36" cy="28" r="22" fill="{glow}" opacity="0.22"/>'
    # Diagonal sword from bottom-left hilt to top-right tip
    if ornate == 0:
        blade = f'<path d="M54 10 L44 14 L22 36 L28 42 L50 20 Z" fill="url(#bg)" stroke="{edge}" stroke-width="2" stroke-linejoin="round"/>'
        fuller = '<path d="M48 16 L26 38" stroke="#ffffff" stroke-opacity="0.45" stroke-width="2" stroke-linecap="round"/>'
        guard = '<path d="M16 32 L32 48 L29 51 L13 35 Z" fill="url(#gd)" stroke="#1a1c24" stroke-width="1.8" stroke-linejoin="round"/>'
    elif ornate == 1:
        blade = f'<path d="M56 8 L42 12 L20 34 L30 44 L52 22 Z" fill="url(#bg)" stroke="{edge}" stroke-width="2.2" stroke-linejoin="round"/>'
        fuller = '<path d="M50 14 L25 39" stroke="#e6f5ff" stroke-opacity="0.65" stroke-width="2.5" stroke-linecap="round"/>'
        guard = '<path d="M13 30 L24 38 L26 40 L34 51 L29 53 L21 43 L11 35 Z" fill="url(#gd)" stroke="#112238" stroke-width="1.8" stroke-linejoin="round"/>'
    elif ornate == 2:
        blade = (
            f'<path d="M57 7 L43 11 L37 20 L33 19 L20 33 L31 44 L45 31 L44 27 L53 21 Z" '
            f'fill="url(#bg)" stroke="{edge}" stroke-width="2.2" stroke-linejoin="round"/>'
        )
        fuller = (
            '<path d="M50 14 L26 38" stroke="#f5d9ff" stroke-opacity="0.8" stroke-width="2.5" stroke-linecap="round"/>'
            '<circle cx="40" cy="24" r="2.2" fill="#ffffff"/>'
            '<circle cx="34" cy="30" r="1.8" fill="#ffffff"/>'
        )
        guard = '<path d="M12 28 Q22 36 36 52 L31 54 Q21 44 10 33 Z" fill="url(#gd)" stroke="#1d0d2c" stroke-width="1.8"/>'
    else:
        blade = (
            f'<path d="M58 6 L43 10 L38 18 L34 17 L19 32 L32 45 L47 30 L46 26 L54 21 Z" '
            f'fill="url(#bg)" stroke="{edge}" stroke-width="2.2" stroke-linejoin="round"/>'
        )
        fuller = (
            '<path d="M52 12 L25 39" stroke="#fff8d6" stroke-width="3" stroke-linecap="round"/>'
            '<path d="M46 8 L48 13 L53 15 L48 17 L46 22 L44 17 L39 15 L44 13 Z" fill="#fff7cc"/>'
        )
        guard = (
            '<path d="M10 27 Q20 32 25 39 Q32 44 37 54 L31 55 Q24 46 9 33 Z" '
            'fill="url(#gd)" stroke="#3b2205" stroke-width="1.8" stroke-linejoin="round"/>'
        )
    grip = (
        '<path d="M21 41 L12 50 L14 52 L23 43 Z" fill="#5c3822" stroke="#1a120b" stroke-width="1.8"/>'
        f'<circle cx="11" cy="53" r="4.5" fill="url(#gd)" stroke="#1a120b" stroke-width="1.8"/>'
        f'<circle cx="24" cy="40" r="3.4" fill="{gem}" stroke="#1a120b" stroke-width="1.4"/>'
    )
    return wrap(aura + blade + fuller + guard + grip, defs)


def armor_svg(body_a: str, body_b: str, trim: str, gem: str, glow: str = "", ornate: int = 0) -> str:
    defs = f"""
    <linearGradient id="ab" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="{body_a}"/>
      <stop offset="100%" stop-color="{body_b}"/>
    </linearGradient>"""
    aura = f'<circle cx="32" cy="32" r="25" fill="{glow}" opacity="0.22"/>' if glow else ""
    pauldrons = (
        f'<path d="M8 22 Q11 12 22 14 L20 28 Q11 29 8 22 Z" fill="url(#ab)" stroke="{trim}" stroke-width="2.2" stroke-linejoin="round"/>'
        f'<path d="M56 22 Q53 12 42 14 L44 28 Q53 29 56 22 Z" fill="url(#ab)" stroke="{trim}" stroke-width="2.2" stroke-linejoin="round"/>'
    )
    if ornate >= 2:
        pauldrons += (
            f'<path d="M6 19 L14 10 L17 16 Z M58 19 L50 10 L47 16 Z" fill="{trim}" stroke="#14141d" stroke-width="1.4"/>'
        )
    chest = (
        f'<path d="M20 14 Q32 20 44 14 L47 34 L42 52 L32 57 L22 52 L17 34 Z" '
        f'fill="url(#ab)" stroke="{trim}" stroke-width="2.4" stroke-linejoin="round"/>'
        f'<path d="M32 20 L32 54 M20 35 L44 35" stroke="{trim}" stroke-opacity="0.72" stroke-width="2" stroke-linecap="round"/>'
    )
    emblem = f'<polygon points="32,24 38,31 32,39 26,31" fill="{gem}" stroke="#12141e" stroke-width="1.6"/>'
    crown = ""
    if ornate >= 3:
        crown = '<path d="M23 11 L27 6 L32 10 L37 6 L41 11 Z" fill="#ffe066" stroke="#4a2e04" stroke-width="1.4"/>'
    return wrap(aura + pauldrons + chest + emblem + crown, defs)


def potion_svg(liq_a: str, liq_b: str, glow: str, symbol: str) -> str:
    defs = f"""
    <linearGradient id="pl" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="{liq_a}"/>
      <stop offset="100%" stop-color="{liq_b}"/>
    </linearGradient>"""
    body = (
        f'<circle cx="32" cy="39" r="21" fill="{glow}" opacity="0.22"/>'
        '<rect x="26" y="7" width="12" height="7" rx="2" fill="#b8844c" stroke="#2c1b0c" stroke-width="2"/>'
        '<path d="M25 14 L39 14 L37 22 L46 31 A17 17 0 1 1 18 31 L27 22 Z" fill="#232a3c" stroke="#d8e4f5" stroke-width="2.4" stroke-linejoin="round"/>'
        '<path d="M21 35 Q32 31 43 35 A14 14 0 1 1 21 35 Z" fill="url(#pl)"/>'
        '<path d="M22 39 A11 11 0 0 1 27 29" fill="none" stroke="#ffffff" stroke-opacity="0.55" stroke-width="2.6" stroke-linecap="round"/>'
        f"{symbol}"
    )
    return wrap(body, defs)


ICONS: dict[str, str] = {
    # 4 Swords
    "sword_common": sword_svg("#dde3ec", "#8a95a6", "#232834", "#9aa3b2", "#596270", "#cfd8e6", "", 0),
    "sword_rare": sword_svg("#9be0ff", "#2c82e8", "#0f2e59", "#ffd86b", "#b87f1e", "#5ce1ff", "#38a4ff", 1),
    "sword_epic": sword_svg("#e8b0ff", "#8a2be2", "#2e0c4d", "#d9b6ff", "#6b2ca6", "#ff66e5", "#b74dff", 2),
    "sword_legendary": sword_svg("#fff3b0", "#ff9d1c", "#4f2600", "#ffe066", "#cc6b00", "#ff4d2e", "#ffb82e", 3),

    # 4 Armors
    "armor_common": armor_svg("#c2cad6", "#6b7485", "#e2e7f0", "#8d99ad", "", 0),
    "armor_rare": armor_svg("#6ec3ff", "#1e63bf", "#ffd466", "#aef0ff", "#3ba2ff", 1),
    "armor_epic": armor_svg("#c678ff", "#5c1f9c", "#f0c2ff", "#ff7ef2", "#a846ff", 2),
    "armor_legendary": armor_svg("#ffe27a", "#d97706", "#fff6cc", "#ff4d2e", "#ffb82e", 3),

    # 3 Potions
    "potion_health": potion_svg(
        "#ff5967", "#b81426", "#ff3b4d",
        '<path d="M32 48 C32 48 24 43 24 38.5 A4 4 0 0 1 32 37 A4 4 0 0 1 40 38.5 C40 43 32 48 32 48 Z" fill="#ffe6e9"/>'
    ),
    "potion_power": potion_svg(
        "#d46eff", "#6b18b8", "#c24dff",
        '<polygon points="34,33 27,42 32,42 30,50 38,40 33,40" fill="#fff0ff"/>'
    ),
    "potion_shield": potion_svg(
        "#ffe066", "#c97a0c", "#ffbb2b",
        '<path d="M32 33 L39 36 L38 43 Q35 47 32 49 Q29 47 26 43 L25 36 Z" fill="#fff7d1" stroke="#663d00" stroke-width="1.4"/>'
    ),

    # HUD & Navigation Icons
    "hud_heart": wrap(
        '<path d="M32 54 C32 54 10 40 10 24 A12 12 0 0 1 32 18 A12 12 0 0 1 54 24 C54 40 32 54 32 54 Z" '
        'fill="url(#hg)" stroke="#4a0912" stroke-width="2.6" stroke-linejoin="round"/>'
        '<path d="M18 22 A6 6 0 0 1 25 17" fill="none" stroke="#ffd1d6" stroke-width="3" stroke-linecap="round"/>',
        '<linearGradient id="hg" x1="0" y1="0" x2="0" y2="1"><stop offset="0%" stop-color="#ff6675"/><stop offset="100%" stop-color="#c9182b"/></linearGradient>'
    ),
    "hud_shield": wrap(
        '<path d="M32 7 L52 15 L49 36 Q44 49 32 57 Q20 49 15 36 L12 15 Z" fill="url(#sh)" stroke="#dce8ff" stroke-width="2.6" stroke-linejoin="round"/>'
        '<path d="M32 12 L32 51 M19 26 L45 26" stroke="#ffffff" stroke-opacity="0.45" stroke-width="2.4"/>',
        '<linearGradient id="sh" x1="0" y1="0" x2="0" y2="1"><stop offset="0%" stop-color="#58b8ff"/><stop offset="100%" stop-color="#1e4fa3"/></linearGradient>'
    ),
    "hud_coin": wrap(
        '<circle cx="32" cy="32" r="24" fill="url(#cg)" stroke="#5c3600" stroke-width="2.8"/>'
        '<circle cx="32" cy="32" r="18" fill="none" stroke="#fff3b0" stroke-width="2.2"/>'
        '<polygon points="32,19 36,28 45,32 36,36 32,45 28,36 19,32 28,28" fill="#fff3b0"/>',
        '<linearGradient id="cg" x1="0" y1="0" x2="1" y2="1"><stop offset="0%" stop-color="#ffe77a"/><stop offset="100%" stop-color="#d98200"/></linearGradient>'
    ),
    "hud_key": wrap(
        '<circle cx="21" cy="24" r="11" fill="none" stroke="#ffd859" stroke-width="5"/>'
        '<circle cx="21" cy="24" r="4" fill="#543608"/>'
        '<path d="M29 31 L52 54 L56 50 L50 44 L54 40 L48 34 L44 38 L34 28 Z" fill="#ffd859" stroke="#543608" stroke-width="2" stroke-linejoin="round"/>'
    ),
    "hud_map": wrap(
        '<path d="M8 15 L23 10 L41 16 L56 11 L56 49 L41 54 L23 48 L8 53 Z" fill="#e8d5a8" stroke="#3b2810" stroke-width="2.6" stroke-linejoin="round"/>'
        '<path d="M23 10 L23 48 M41 16 L41 54" stroke="#8a6b3e" stroke-width="2.2"/>'
        '<path d="M16 36 Q26 24 35 34 T48 26" fill="none" stroke="#c9362c" stroke-width="2.6" stroke-dasharray="4 3" stroke-linecap="round"/>'
        '<circle cx="48" cy="26" r="4" fill="#e03131"/>'
    ),
    "hud_gear": wrap(
        '<path d="M16 24 Q16 14 32 14 Q48 14 48 24 L52 48 Q52 55 44 55 L20 55 Q12 55 12 48 Z" fill="url(#bg2)" stroke="#f2cf7e" stroke-width="2.4"/>'
        '<path d="M24 16 Q24 8 32 8 Q40 8 40 16" fill="none" stroke="#f2cf7e" stroke-width="3.2" stroke-linecap="round"/>'
        '<rect x="26" y="30" width="12" height="10" rx="2" fill="#ffd466" stroke="#3d2407" stroke-width="2"/>'
        '<path d="M15 33 L49 33" stroke="#3d2407" stroke-width="2.4"/>',
        '<linearGradient id="bg2" x1="0" y1="0" x2="0" y2="1"><stop offset="0%" stop-color="#8c542b"/><stop offset="100%" stop-color="#4d2911"/></linearGradient>'
    ),
    "hud_quest": wrap(
        '<path d="M16 12 L48 12 Q53 12 53 18 L53 46 Q53 52 47 52 L17 52 Q11 52 11 46 L11 18 Q11 12 16 12 Z" fill="#f3e1b4" stroke="#593a14" stroke-width="2.6"/>'
        '<rect x="8" y="9" width="48" height="8" rx="4" fill="#c9933b" stroke="#472c08" stroke-width="2"/>'
        '<rect x="8" y="47" width="48" height="8" rx="4" fill="#c9933b" stroke="#472c08" stroke-width="2"/>'
        '<path d="M21 25 L43 25 M21 33 L43 33 M21 41 L35 41" stroke="#6b4416" stroke-width="3" stroke-linecap="round"/>'
    ),
    "hud_pause": wrap(
        '<rect x="16" y="12" width="12" height="40" rx="4" fill="#f4efe2" stroke="#222738" stroke-width="2.4"/>'
        '<rect x="36" y="12" width="12" height="40" rx="4" fill="#f4efe2" stroke="#222738" stroke-width="2.4"/>'
    ),
    "hud_crown": wrap(
        '<path d="M10 46 L14 20 L25 32 L32 14 L39 32 L50 20 L54 46 Z" fill="#ffd447" stroke="#5c3600" stroke-width="2.6" stroke-linejoin="round"/>'
        '<rect x="12" y="46" width="40" height="7" rx="3" fill="#e69d17" stroke="#5c3600" stroke-width="2.2"/>'
        '<circle cx="32" cy="37" r="3.5" fill="#ff3b4d"/>'
    ),
    "hud_shrine": wrap(
        '<polygon points="32,7 48,28 32,57 16,28" fill="url(#cr)" stroke="#d9f9ff" stroke-width="2.4" stroke-linejoin="round"/>'
        '<polygon points="32,12 42,28 32,48 22,28" fill="#8ff3ff" opacity="0.55"/>',
        '<linearGradient id="cr" x1="0" y1="0" x2="0" y2="1"><stop offset="0%" stop-color="#8ff5ff"/><stop offset="100%" stop-color="#1479c9"/></linearGradient>'
    ),

    # Combat & Action Icons
    "act_attack": wrap(
        '<path d="M51 11 L41 15 L19 37 L27 45 L49 23 Z" fill="#f2f6ff" stroke="#2a1116" stroke-width="2.4" stroke-linejoin="round"/>'
        '<path d="M15 35 L29 49 L25 53 L11 39 Z" fill="#ffd466" stroke="#2a1116" stroke-width="2"/>'
        '<path d="M18 44 L10 52 L12 54 L20 46 Z" fill="#6e3f20"/>'
        '<path d="M14 20 Q28 8 46 10" fill="none" stroke="#ff9a66" stroke-width="3.5" stroke-linecap="round"/>'
    ),
    "act_heavy": wrap(
        '<path d="M16 14 Q36 8 52 24 Q58 38 44 50 L36 42 Q44 34 40 26 Q32 18 16 14 Z" fill="#ff9e3d" stroke="#421700" stroke-width="2.2"/>'
        '<path d="M48 16 L24 40 L19 35 L43 11 Z" fill="#fff2d6" stroke="#421700" stroke-width="2"/>'
        '<path d="M14 45 L24 35 L29 40 L19 50 Z" fill="#ffd15c" stroke="#421700" stroke-width="2"/>'
    ),
    "act_dodge": wrap(
        '<path d="M12 22 L30 22 M8 32 L26 32 M14 42 L30 42" stroke="#85e3ff" stroke-width="3.6" stroke-linecap="round"/>'
        '<path d="M36 16 L54 32 L36 48 L36 38 L26 38 L26 26 L36 26 Z" fill="#e6f9ff" stroke="#104970" stroke-width="2.4" stroke-linejoin="round"/>'
    ),
    "act_block": wrap(
        '<path d="M32 9 L50 16 L47 36 Q43 48 32 55 Q21 48 17 36 L14 16 Z" fill="#4f88e8" stroke="#e6f0ff" stroke-width="2.8" stroke-linejoin="round"/>'
        '<path d="M32 16 L32 48 M21 28 L43 28" stroke="#ffe17d" stroke-width="3.2" stroke-linecap="round"/>'
    ),
    "act_jump": wrap(
        '<path d="M32 10 L50 30 L39 30 L39 50 L25 50 L25 30 L14 30 Z" fill="#9effc2" stroke="#0d4f2b" stroke-width="2.6" stroke-linejoin="round"/>'
        '<path d="M18 55 L46 55" stroke="#9effc2" stroke-width="3.4" stroke-linecap="round"/>'
    ),
    "act_use": wrap(
        '<path d="M32 8 L37 25 L54 30 L37 35 L32 52 L27 35 L10 30 L27 25 Z" fill="#ffe570" stroke="#4d3100" stroke-width="2.4" stroke-linejoin="round"/>'
        '<circle cx="48" cy="14" r="4" fill="#fff6c2"/>'
        '<circle cx="16" cy="48" r="3" fill="#fff6c2"/>'
    ),
    "act_swap": wrap(
        '<path d="M16 24 A18 18 0 0 1 48 22" fill="none" stroke="#f0f4ff" stroke-width="4.2" stroke-linecap="round"/>'
        '<polygon points="48,12 54,25 41,24" fill="#f0f4ff"/>'
        '<path d="M48 40 A18 18 0 0 1 16 42" fill="none" stroke="#ffd866" stroke-width="4.2" stroke-linecap="round"/>'
        '<polygon points="16,52 10,39 23,40" fill="#ffd866"/>'
    ),
    "act_lock": wrap(
        '<circle cx="32" cy="32" r="17" fill="none" stroke="#91e0ff" stroke-width="3.6"/>'
        '<circle cx="32" cy="32" r="5" fill="#ff595e"/>'
        '<path d="M32 7 L32 18 M32 46 L32 57 M7 32 L18 32 M46 32 L57 32" stroke="#91e0ff" stroke-width="3.6" stroke-linecap="round"/>'
    ),

    # 4 Skills
    "skill_spin": wrap(
        '<path d="M16 32 A16 16 0 1 1 32 48" fill="none" stroke="#ffd15c" stroke-width="5" stroke-linecap="round"/>'
        '<polygon points="28,40 42,48 28,56" fill="#ffd15c"/>'
        '<path d="M48 32 A16 16 0 0 0 32 16" fill="none" stroke="#fff3c4" stroke-width="3.4" stroke-linecap="round"/>'
        '<circle cx="32" cy="32" r="6" fill="#ff9f1c"/>'
    ),
    "skill_fireball": wrap(
        '<path d="M33 8 C46 18 52 29 50 40 C48 51 39 56 30 56 C19 56 13 48 14 37 C15 28 21 24 23 18 C25 24 29 22 33 8 Z" '
        'fill="url(#fg)" stroke="#4a1100" stroke-width="2.4" stroke-linejoin="round"/>'
        '<path d="M32 28 C38 34 40 40 37 46 C34 50 27 50 25 45 C23 40 27 35 32 28 Z" fill="#fff2a6"/>',
        '<linearGradient id="fg" x1="0" y1="0" x2="0" y2="1"><stop offset="0%" stop-color="#ffd13b"/><stop offset="55%" stop-color="#ff5e1a"/><stop offset="100%" stop-color="#b81600"/></linearGradient>'
    ),
    "skill_aegis": wrap(
        '<circle cx="32" cy="32" r="24" fill="#38c8ff" opacity="0.22"/>'
        '<path d="M32 9 L50 17 L47 37 Q42 49 32 56 Q22 49 17 37 L14 17 Z" fill="url(#ag)" stroke="#d9f9ff" stroke-width="2.6" stroke-linejoin="round"/>'
        '<polygon points="32,20 38,31 32,43 26,31" fill="#ffffff"/>',
        '<linearGradient id="ag" x1="0" y1="0" x2="0" y2="1"><stop offset="0%" stop-color="#7ef2ff"/><stop offset="100%" stop-color="#1375cc"/></linearGradient>'
    ),
    "skill_dash": wrap(
        '<path d="M10 44 L30 24 L26 20 L54 12 L46 40 L42 36 L22 56 Z" fill="url(#dg)" stroke="#2b084d" stroke-width="2.4" stroke-linejoin="round"/>'
        '<path d="M10 26 L22 14 M36 54 L52 38" stroke="#f0b8ff" stroke-width="3" stroke-linecap="round"/>',
        '<linearGradient id="dg" x1="0" y1="1" x2="1" y2="0"><stop offset="0%" stop-color="#8b2be2"/><stop offset="100%" stop-color="#f09eff"/></linearGradient>'
    ),
}


def main() -> None:
    for name, svg in ICONS.items():
        ET.fromstring(svg)  # Validate well-formed XML
        path = os.path.join(OUT_DIR, f"{name}.svg")
        with open(path, "w", encoding="utf-8", newline="\n") as f:
            f.write(svg)
    print(f"Generated {len(ICONS)} validated SVG icons in {OUT_DIR}")


if __name__ == "__main__":
    main()
