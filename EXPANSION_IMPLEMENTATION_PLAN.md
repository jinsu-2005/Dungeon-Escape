# Dungeon Escape — Expansion Implementation Plan (Road to 50,000+ LOC)

## 1. Current Status Audit (v3.0.0 — Milestones 1–6 Delivered & Verified)
| Metric | v1.0.0 Baseline | v1.1.0 (M1) | v2.0.0 (M2–M5) | v3.0.0 (M6 Blighted & Astral) |
|---|---|---|---|---|
| Engine | Godot `4.8.stable` | Godot `4.8.stable` | Godot `4.8.stable` | Godot `4.8.stable` |
| Gameplay Code (`scripts/`) | 33 files, 6,437 LOC | 40 files, 8,458 LOC | 60 files, 17,209 LOC | **74 files, 21,050 LOC** |
| Shaders (`assets/shaders/`) | 0 | 5 files, 165 LOC | 8 files, 253 LOC | **11 files, 400 LOC** |
| Test Suite (`tests/`) | 2 files, 248 LOC (`51/51`) | 3 files, 445 LOC (`68+30`) | 3 files, 610 LOC (`130+37`) | **3 files, 739 LOC (`186+48`)** |
| Sculta Scripts + Tools | 9 files, 146 LOC | 11 files, 182 LOC | 28 files, 1,257 LOC (17 GLBs) | **35 files, 1,456 LOC (23 GLBs)** |
| Total Measured Project Code | 6,831 LOC | 9,250 LOC | 19,329 LOC (99 files) | **23,645 LOC (123 files)** |
| Handcrafted Campaign Rooms | 12 rooms (3 Acts) | 16 rooms (3 Acts) | 36 rooms (5 Acts, 40 Doors) | **52 rooms (7 Acts, 58 Doors, 7 Waystones)** |
| Enemies & Multi-Phase Bosses | 4 foes + 1 boss | 6 foes + 2 bosses | 10 foes + 4 bosses | **14 foes + 6 multi-phase bosses** |
| Playable Weapons / Armor Sets | 2 weapons / 0 armor | 4 weapons / 4 relics | 8 weapons / 5 sets / 6 runes | **10 weapons / 7 sets (21 pcs) / Tempering +5 / Alchemy** |
| Replay Modes | Campaign | Campaign | Campaign, Endless Abyss, Boss Rush, NG+ | **7-Act Campaign, 5-Biome Abyss, 6-Boss Rush, NG+** |
| Exported Builds | Win EXE + Android APK | Win EXE + Android APK | Win EXE (139.3 MB) + APK (65.7 MB) | **Win EXE (139.9 MB) + Android APK (66.3 MB)** |

---

## 2. Engineering Philosophy: Reaching 50,000+ LOC with Real Value
We do **not** pad code with boilerplate or duplicated scripts. Reaching **50,000+ lines of clean, modular GDScript, shaders, data schemas, Sculta scripts, and automated tests** happens organically by building five deeply playable, interconnected expansion milestones—each producing a shippable, tested release build.

```
v1.0 (6.8k) ─> M1 (12k) ─> M2 (22k) ─> M3 (32k) ─> M4 (42k) ─> M5 (52k+ LOC)
```

---

## 3. Multi-Milestone Roadmap

### Milestone 1 — *Ultra Graphics, Deep Combat & Expanded Vaults* [DONE & VERIFIED]
- **Desktop Ultra Forward+ Graphics & Android Mobile Parity:**
  - Dual renderer config (`forward_plus` on Desktop, `mobile` on Android) with 4-tier Quality selector (`Low`, `Medium`, `High`, `Ultra`).
  - Dynamic SSAO, SSIL, Volumetric Fog, AgX tonemapping, Bloom/Glow, 4096 shadow atlases, and distance-culled dynamic brazier shadows.
  - 5 custom dual-renderer `.gdshader` spatial shaders: `portal_vortex`, `lava_molten`, `arcane_rune_glow`, `dissolve_death`, `weapon_trail_ribbon`.
  - Floor scorch `Decal` system for heavy slams, fireballs, and boss AoEs.
- **Deepened Combat & Arsenal:**
  - **Mana** resource (passive regen + melee-hit siphon).
  - **4 Active Skills / Spells** (`1–4` / `Z,X,C,V` + touch buttons): *Whirlwind Cleave*, *Arcane Fireball*, *Aegis Shockwave* (stun + absorb shield), *Shadow Dash Strike* (piercing i-frame dash).
  - **Target Lock-On** (`L` / Middle Mouse / Gamepad R3) with floating 3D golden reticle.
  - **Critical Hits & Perfect-Parry Riposte** (guaranteed `2.2x` counter-crit after a timed block).
  - **4 Playable Weapons:** *Broadsword & Shield*, *Obsidian Battleaxe*, *Sunforged Greatsword*, and ranged *Archmage's Ember Staff* (homing arcane bolts + ember nova).
- **Expanded World, Foes & Economy (12 → 16 Handcrafted Rooms):**
  - Reusable `CombatProjectile` system with raycast wall collision & AoE splash.
  - 2 new ranged enemies: *Skeleton Necromancer* (homing orbs + blink) & *Crypt Crossbowman* (telegraphed laser-aim high-speed bolts).
  - New Mid-Boss: **The Crypt Necrolord** (2-phase arcane duel dropping *Sunforged Greatsword*).
  - Friendly Hub NPC: **Eldrin the Relic Keeper** (`Mage.glb`) with Shop UI for potions and **4 Passive Equippable Relics** (*Vampiric Fang*, *Windstep Greaves*, *Archmage's Band*, *Titan's Sigil*).
  - 4 new handcrafted rooms: *Ossuary Vault* (Mini-Boss), *Molten Causeway* (animated lava shader + hazard), *Alchemist's Study* (Ember Staff + Titan's Sigil), *Hall of Champions* (3-wave survival arena).
  - Save format v2 with automatic v1 → v2 migration.
  - Full **Desktop End-to-End Playthrough Test** (`tests/test_desktop_e2e.tscn`) + 8 live Vulkan Forward+ GPU QA renders.

### Milestone 2 — *Acts IV & V: Frozen Catacombs & Abyssal Forge* [DONE & VERIFIED]
- **20 New Handcrafted Rooms** across two distinct new biomes (total 36 rooms):
  - *Act IV: The Frozen Catacombs* — ice floor friction physics, shattering frost pillars, blizzard particle volumes, reflective ice shader.
  - *Act V: The Abyssal Forge* — conveyor slag channels, molten hammer pistons, ember wind vents, foundry lighting.
- **2 New Multi-Phase Act Bosses:**
  - *The Frost Lich Sovereign* (ice lance volleys, frozen floor prison, glacial mirror clones).
  - *The Infernal Forge Golem* (slag wave slams, anvil crushers, superheated carapace mechanic).
- **Elemental Status Effects Engine:** Burn (DoT), Frostbite (slow + shatter), Poison (armor shred + DoT), Bleed (burst proc).
- **Branching Skill Trees:** 3 specializations (*Vanguard*, *Pyromancer*, *Frostblade*) with 18 unlockable passive/active nodes.
- **Bestiary & Lore Codex UI:** Track enemy weaknesses, kill counts, discovered relics, and dungeon journal entries.

### Milestone 3 — *The Endless Abyss & Gear Crafting* [DONE & VERIFIED]
- **Procedural Endless Abyss Mode:** Seeded room-graph generator (BSPT/template stitching) with escalating floor depth, randomized **Floor Affixes** (*Molten Floors*, *Swift Foes*, *Arcane Surge*, *Treasure Goblin Wave*), endless boss scaling, and local persistent leaderboard.
- **3-Slot Equippable Armor System:** Helm, Cuirass, and Greaves with visible 3D mesh/material swaps on the Knight rig, set bonuses, and stat modifiers.
- **Weapon Enchanting & Rune Sockets:** Socket fire/frost/lightning/vampiric runes discovered in chests and bosses.
- **Loot Rarity Tiers:** Common, Uncommon, Rare, Epic, Mythic with color-coded beam pillars and inspectable item tooltips.

### Milestone 4 — *Living Vaults, Quests & Mechanical Traps* [DONE & VERIFIED]
- **3 Hub NPCs with Branching Quests & Dialogue System** (JSON-driven dialogue trees):
  - *Master Blacksmith Torin* (forging quests, mythic blueprints).
  - *Archivist Lyra* (lore recovery quests, codex decoding, spell upgrades).
  - *Relic Hunter Vex* (bounty contracts, secret room clues).
- **Advanced Sculta Mechanical Traps:** Swinging pendulum scythes, timed flame vents, crushing ceiling pillars, collapsing chasm bridges, rotating laser-rune obelisks.
- **Replay Modes:** Boss Rush Mode (back-to-back bosses with timer medals) and **New Game+** (retained gear, remix enemy elites, mythic drops).

### Milestone 5 — *Adaptive Audio, Steam Deck & Android Release Polish* [DONE & VERIFIED]
- **Adaptive Multi-Stem Combat Audio:** Dynamic intensity layering (calm exploration → combat percussion → boss choir) + 3D spatial `Area3D` reverb zones per room material (stone vault, cavern, forge).
- **Input & Platform Polish:** Context-sensitive controller button glyphs (Xbox / PlayStation / Keyboard / Touch), Steam Deck `1280x800` preset, full rebindable controls screen.
- **Production Optimization & QA Scale-Up:** Mesh LOD generation, texture atlasing, object pooling for projectiles/particles/damage numbers, memory/FPS profiler overlay, Android thermal/battery throttling profiles, and 200+ automated soak, combat-balance, and playthrough regression tests.

---

## 4. Desktop-First + Future Android Compatibility Contract
Every milestone obeys these non-negotiable architectural guardrails so Android never falls behind:
1. **Dual Renderer Safety:** `forward_plus` on Windows Desktop, `mobile` on Android. Every Forward+-only `Environment` option (`ssao_enabled`, `ssil_enabled`, `volumetric_fog_enabled`) MUST be guarded by `RenderingServer.get_current_rendering_method() == "forward_plus"`.
2. **Shader Portability:** All `.gdshader` files use standard Godot spatial shader math compatible with both Forward+ and Mobile Vulkan backends.
3. **Texture Compression:** `textures/vram_compression/import_etc2_astc=true` stays enabled alongside S3TC/BPTC so both Windows and Android export packs stay crisp and compact.
4. **Unified Input Abstraction:** Every combat skill, lock-on, weapon swap, and movement action routes through `InputMap` actions consumed equally by Keyboard+Mouse, Gamepad, and `TouchControls`.
5. **Active-Room Culling:** Only the player's current room and immediate neighbors keep active AI ticks and dynamic point lights running—preserving silky 60 FPS on mobile GPUs as total room count scales from 16 to 36+.
6. **Zero Outside-Workspace Writes:** All downloads, caches, raw packs, Sculta/Blender scripts, renders, logs, and exported binaries live exclusively inside `d:\dungeon game`.
