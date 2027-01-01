# Dungeon Escape — Development Roadmap

## Phase 0 — Audit and Discovery [DONE & VERIFIED]
- Audited `d:\dungeon game`, Godot 4.8-stable, Windows & Android export templates, Blender 5.3.1 (Python 3.13.13), and JDK 22 / Android SDK.
- Installed `sculta-3d@0.6.0` locally in `tools/sculta/` with `.gdignore` isolation and authored core documentation.

## Phase 1–7 — Initial Release Candidate (v1.0.0) [DONE & VERIFIED]
- Curated verified CC0 KayKit, Poly Haven, Kenney, and OpenGameArt packs, built 9 watertight Sculta GLBs, implemented 12-room campaign, 4 regular foes, final boss *The Obsidian Warden*, atomic Save v1, Android touch HUD, and standalone Windows/Android exports (`51/51` tests passing).

## Expansion Milestone 1 — Ultra Graphics, Deep Combat & Expanded Vaults (v1.1.0) [DONE & VERIFIED]
- Added dual-renderer Forward+ Ultra (SSAO, SSIL, Volumetric Fog, 4096 shadows, floor scorch decals) with Mobile Vulkan guards.
- Added 5 custom `.gdshader`s, 2 Sculta GLBs (`necrolord_staff`, `champion_brazier`), Mana, 4 Active Skills, Target Lock-On, Critical Hits & Ripostes, 4 Weapons, 4 Passive Relics, Merchant Eldrin, *Skeleton Necromancer*, *Crypt Crossbowman*, Mid-Boss *Crypt Necrolord*, and expanded dungeon to 16 rooms (`68/68` unit + `30/30` E2E tests).

## Expansion Milestones 2–5 — Complete 5-Act RPG, Endgame Modes & Release Polish (v2.0.0) [DONE & VERIFIED]
- **Milestone 2 (Acts IV & V + Status Effects + Skill Trees):**
  - Expanded campaign from 16 → **36 handcrafted rooms** (40 DoorGates, 0 overlaps, 100% reachable) with *Act IV: The Frozen Catacombs* and *Act V: The Abyssal Forge*.
  - Added 3 new shaders (`glacial_ice`, `forge_slag_conveyor`, `status_aura`), 6 new watertight Sculta GLBs (`frost_crown_scepter`, `forge_golem_core`, `pendulum_scythe_trap`, `flame_jet_pillar`, `crushing_piston_trap`, `glacial_obelisk`), 4 new enemies (*Frost Wraith*, *Plague Stalker*, *Shadow Assassin*, *Cinder Juggernaut*), and 2 new 3-phase Act Bosses (*Frost Lich Sovereign* & *Infernal Forge Golem*).
  - Built `StatusComponent` (*Burn*, *Frostbite/Shatter*, *Poison*, *Bleed/Hemorrhage*, *Electrocuted*, *Phantom Haste*) and `SkillTreeSystem` (XP/Leveling up to Lv 35 + 18 nodes across *Vanguard*, *Pyromancer*, *Frostblade*).
- **Milestone 3 (Endless Abyss + 8 Weapons + 3-Slot Armor + Rune Sockets):**
  - Expanded arsenal to **8 Playable Weapons** (adding *Twin Shadowfang Daggers*, *Dwarven Siege Arbalest*, *Frostmourne Runeblade*, *Vulcan's Mythic Maul*).
  - Built `EquipmentSystem`: 15 armor pieces across 5 sets with live 3D Knight tinting & 2pc/3pc Set Bonuses, 6 Rune types across 5 Rarity tiers with glowing beam pillars, 2-socket Weapon Enchanting, and 3-to-1 Rune Fusion.
  - Built procedural **Endless Abyss Mode** (`scenes/endless_abyss.tscn`) with 5 randomized Floor Affixes, rotating Boss floors every 3rd floor, and persistent leaderboard.
- **Milestone 4 (Quests, Lore Codex, Mechanical Traps, Boss Rush & NG+):**
  - Built `QuestSystem` with 3 Hub NPCs (*Torin*, *Lyra*, *Vex*), 12 Quests/Bounties, 16 Lore Tomes, and 14-species Bestiary Mastery (`+8%` damage).
  - Built 3 Sculta mechanical traps (`PendulumTrap`, `FlameJetTrap`, `PistonTrap`), **Boss Rush Gauntlet** (`scenes/boss_rush.tscn`) with split timer & Bronze/Silver/Gold/Mythic medals, and **New Game+** scaling with Elite variants.
- **Milestone 5 (Adaptive Audio, Tome UI, Rebinding, Input Glyphs, F3 Telemetry & Verification):**
  - Built 4-tab `CharacterTomeUI`, `ProfilerOverlay` (`F3`), adaptive combat music + biome `AudioEffectReverb` presets (*Vault*, *Ice*, *Foundry*), dynamic Keyboard/Xbox/PlayStation/Touch glyphs, Keyboard Rebinding, and Save v3 (`v1 → v2 → v3` migration).
  - Verified with `63/63` scripts compiled, `0` project/audio errors, **`130/130`** unit/integration tests, **`37/37`** 5-Act Desktop E2E tests, 8 live Vulkan Forward+ Ultra visual QA captures, standalone Windows Release EXE + PCK smoke tests, and signed Android Debug APK.

## Expansion Milestone 6 — The Blighted & Astral Expansion (v3.0.0) [DONE & VERIFIED]
- **16 New Handcrafted Rooms (36 → 52 Rooms, 58 DoorGates, 7 Shrine Waystones):**
  - *Act VI: The Blighted Mire* (Rooms 37–44) with `toxic_mire.gdshader`, Sculta `PlagueCauldron` totems, *Alchemist Morwen*, *Blighted Alchemist*, *Swamp Mire Behemoth*, and 3-phase boss **The Blighted Matriarch**.
  - *Act VII: The Astral Citadel* (Rooms 45–52) with `astral_starfield.gdshader`, Sculta `VoidLaserTrap` emitters, *Astral Citadel Sentinel*, *Astral Void Weaver*, and 3-phase boss **The Astral Seraph** (`seraph_wings.glb` + `astral_greatspear.glb`).
- **Next-Tier ARPG Systems:**
  - `ComboStyleSystem` (`D→SSS` Style Rank + Sovereign Overdrive `[5]`/`[B]`/Touch `ULT`), `CraftingSystem` (5 materials, 6 Alchemy recipes, `+1..+5` Weapon Tempering), `ArcaneFamiliar` (3 stances), `WaystonePedestal` Fast Travel, `AchievementSystem` (20 Feats of Valor + passive bonus), `ScreenFXOverlay`, 10 Weapons, 21 Armor Pieces / 7 Sets, 6-Tab `CharacterTomeUI`, 6-Boss Rush, 5-biome Endless Abyss, and Save **v4** (`v1→v4`).
  - Verified with `77/77` scripts compiled, `0` errors in `442` project files, **`186/186`** unit tests, **`48/48`** 7-Act E2E tests, 8 live Vulkan Forward+ Ultra visual QA renders (`qa_v3_01..08.png`), standalone Windows EXE (`139.9 MB`) + signed Android APK (`66.3 MB`), totaling **23,645 LOC** across **123 files**.

## Polish & Release Milestone 7 — Dual-Platform Separation, All-Ages UX, Wayfinder, Combat Feel & Cinematic Ending (v3.1.0) [DONE & VERIFIED]
- **Strict Windows Desktop vs. Android Separation:** Dedicated export presets (`desktop_release` -> `builds/desktop/DungeonEscape_Windows.exe`, `android_release` -> `builds/android/DungeonEscape_Android.apk`), platform-specific Settings/Prompts/HUD, larger readable gradient typography, and ergonomic zero-overlap Android Touch Controls (`MAP / HERO / BAG / MENU`, thumbstick, combat arc, `S1–S4 / ULT / LOCK`, clickable `"Tap to ..."` prompts).
- **Minimal All-Ages English Copy:** Simplified all skills, gear, runes, quests, NPC greetings, lore tomes, bestiary entries, and UI banners for instant readability across all ages.
- **Wayfinder & Full Map Guidance:** Added BFS shortest-path Wayfinder (`DungeonData`), upgraded Minimap (corridors, player heading, Waystones, pulsing Goal star), interactive `FullMapOverlay` (`[M]` / `MAP`), and glowing 3D Floor Guide Chevron.
- **Camera & Combat Responsiveness:** Overhauled 3rd-person camera rig (wider FOV, shoulder offset, combat/boss pullback, wall-clip pitch lift) and fixed passive/frozen enemies (instant AI wake-up + ally alert on hit, `2.8s` post-stagger hyper-armor with Perfect Parry bypass, amber windup flash, Familiar LOS guard).
- **Cinematic Dawn & True 6-Boss Ending (`EndingSequence`):** HUD-free 3.4s 3D Golden Dawn Ascension Cutscene (`Skip >>`), 3-slide ally epilogue, `S+ / S / A / B` Hero Grades (*Dawn of Freedom* vs. *Sovereign of the Seven Vaults*), and `Keep Exploring` free-roam.
- **Verification:** `0` errors/warnings in `446` files, `79/79` scripts compiled, **`206/206`** unit tests, **`50/50`** 7-Act E2E tests, 10 live Vulkan Forward+ GPU renders (`qa_v31_01..10.png`), standalone Windows EXE (`140.0 MB`, smoke test `EXIT=0`), and aligned/signed Android APK (`66.4 MB`).
- **Remaining Post-Export Hardware Step:** Sideload and playtest `builds/android/DungeonEscape_Android.apk` on a physical Android phone/tablet to verify live touch responsiveness and Mobile Vulkan frame pacing on real mobile hardware.
