# Dungeon Escape — Project Overview

## Project Identity
- **Game Title:** Dungeon Escape (*Vaults of the Obsidian Warden*) — **v3.1.0**
- **Genre:** 3D Fantasy Action-RPG / Dungeon Crawler
- **Engine:** Godot `4.8.stable.official.6b1d9928d`
- **Primary Language:** Strictly Typed GDScript 2.0
- **Measured Codebase:** **21,677 LOC** across **125 files** (`76` gameplay `.gd` scripts = `19,308 LOC`; `11` dual-renderer `.gdshader` files = `344 LOC`; `3` automated test scripts = `709 LOC`; `23` Sculta `.sculta` scripts = `331 LOC`; `12` pipeline/QA tools = `985 LOC`).
- **Renderer:** Dual-target — **Forward+ Ultra** on Windows Desktop (`SSAO`, `SSIL`, `VolumetricFog`, 4096 shadow atlases, dynamic brazier shadows, `Decal` scorch marks, `ScreenFXOverlay` shader post-FX) + **Mobile Vulkan** on Android (automatic runtime guard).
- **Separate Target Releases:** Windows 64-bit (`builds/desktop/DungeonEscape_Windows.exe`, 140.0 MB, `desktop_release`) and Android arm64-v8a (`builds/android/DungeonEscape_Android.apk`, 66.4 MB, `android_release`).
- **Workspace Root:** `d:\dungeon game` (100% project-local storage).

## Core Implemented & Verified Features (v3.1.0)
- **52-Room Handcrafted 7-Act Campaign (`DungeonData` / `DungeonWorld`):**
  - *Act I: Forgotten Entrance* (Rooms 01–04)
  - *Act II: Flooded Crypts & Ossuary* (Rooms 05–09, 13)
  - *Act III: Warden's Sanctum* (Rooms 10–12, 14–16)
  - *Act IV: The Frozen Catacombs* (Rooms 17–26) — `glacial_ice.gdshader`, `GlacialObelisk`, `PendulumTrap`, *Archivist Lyra*, *Throne of Permafrost*.
  - *Act V: The Abyssal Forge* (Rooms 27–36) — `forge_slag_conveyor.gdshader`, `FlameJetTrap`, `PistonTrap`, *Master Torin*, *The Core Crucible*.
  - *Act VI: The Blighted Mire* (Rooms 37–44) — `toxic_mire.gdshader` corrosive pools, destructible Sculta `PlagueCauldron` totems, *Alchemist Morwen*, and *The Matriarch's Bog*.
  - *Act VII: The Astral Citadel* (Rooms 45–52) — `astral_starfield.gdshader` starlit marble, sweeping Sculta `VoidLaserTrap` prisms, and *The Astral Sanctum*.
  - **Waystone Fast-Travel Network (`WaystonePedestal`):** 7 Sculta Waystone obelisks linking every Shrine hub across Acts I–VII.
- **Deep Action-RPG Combat, Style Rank, Overdrive, Familiar & Status Effects:**
  - HP, Stamina, Mana, **4 Active Skills (`1–4` / `Z,X,C,V`)**, Target Lock-On, Critical Hits & Perfect-Parry Ripostes (`2.2x`).
  - **Combat Style Rank (`D → SSS`) & Sovereign Overdrive (`[5]` / `[B]` / Touch `ULT`):** Move variety scoring grants up to `+20%` damage & `+35%` Gold/XP; triggering Overdrive at 100% unleashes a 10s golden surge (`+35%` DMG, `+22%` Speed, `+40%` Cooldown speed, free dodges, instant heal/mana burst).
  - **Arcane Familiar Companion (`ArcaneFamiliar`):** Orbiting Sculta spirit companion with 3 switchable stances (*Ember Wisp*, *Rime Sprite*, *Aegis Sentinel*).
  - **Elemental Status Effects (`StatusComponent`):** *Burn*, *Frostbite* (+3-stack **SHATTER**), *Poison* (armor shred, countered by *Blighted Stalker* 2pc immunity), *Bleed* (+3-stack **HEMORRHAGE**), *Electrocuted*, *Phantom Haste*, *Superheated*.
  - **XP & Leveling (Lv 1–35) + 18-Node Skill Trees (`SkillTreeSystem`):** *Vanguard*, *Pyromancer*, and *Frostblade* branches with capstones & full Respec.
- **10 Playable Weapons, 7 Armor Sets (21 Pieces), Rune Forge & Alchemy/Tempering:**
  - **10 Weapons:** *Broadsword*, *Battleaxe*, *Sunforged Greatsword*, *Ember Staff*, *Twin Shadowfang Daggers*, *Dwarven Siege Arbalest*, *Frostmourne Runeblade*, *Vulcan's Mythic Anvil Maul*, *Venomfang Cleaver & Mire Shield*, and *Starlight Astral Greatspear*.
  - **21 Armor Pieces across 7 Sets** (*Squire's Iron*, *Vanguard Crusader*, *Glacial Runemail*, *Infernal Forged*, *Abyssal Sovereign*, *Blighted Stalker*, *Celestial Seraph*) with live 3D Knight visual tinting & 2pc/3pc Set Bonuses.
  - **Alchemy & Tempering (`CraftingSystem`):** 5 dungeon crafting materials, 6 Alchemy brewing recipes (including *Purifying Mire Elixir* & *Astral Overdrive Draft*), and Weapon Tempering up to **+5 (`+40%` DMG)**.
  - **6 Rune Types × 5 Rarity Tiers** (*Common → Mythic*) + 2-Socket Enchanting & 3-to-1 Rune Fusion.
- **20 Monster & Boss Species:** 14 regular enemies (adding *Blighted Alchemist*, *Swamp Mire Behemoth*, *Astral Citadel Sentinel*, *Astral Void Weaver*) + **6 Multi-Phase Bosses** (*Crypt Necrolord*, *Frost Lich Sovereign*, *Infernal Forge Golem*, *Blighted Matriarch*, *Astral Seraph*, *Obsidian Warden*).
- **4 Hub Quest NPCs, 16 Quests, 20 Lore Tomes, Bestiary & 20 Feats of Valor:** *Vex*, *Lyra*, *Torin*, *Alchemist Morwen*, plus *Eldrin the Relic Keeper* and 20 passive-bonus Achievements (`+2%` Gold & XP each, up to `+40%`).
- **Endgame Modes, Guidance, Ending & Platform Separation:**
  - **Strict Windows vs. Android UI & Releases:** Platform-specific Settings, Prompts (`[E] ...` vs. clickable `"Tap to ..."`), larger readable gradient UI (`UITheme.fs()` / `btn_h()`), simplified all-ages English copy, and zero-overlap ergonomic Android Touch Controls (`MAP`, `HERO`, `BAG`, `MENU`, combat arc, `S1–S4`, `ULT`, `LOCK`).
  - **BFS Wayfinder, Full Dungeon Map (`[M]` / `MAP`) & 3D Floor Guide Chevron:** Live goal routing, upgraded Minimap with corridors/player heading/Waystones/Goal star, and a golden 3D floor arrow guiding players to the next doorway.
  - **Anti-Zoom Combat Camera & Responsive Enemy AI:** Wider shoulder-offset camera with combat/boss pullback and anti-clip wall lift; instant enemy AI wake-up & ally alert on hit plus `2.8s` post-stagger hyper-armor (bypassed by Perfect Parries).
  - **Cinematic Dawn Ending & True 6-Boss Secret Ending (`EndingSequence`):** HUD-free 3.4s 3D Golden Dawn Ascension Cutscene (`Skip >>`), 3-slide ally epilogue, `S+ / S / A / B` Hero Grades (*Dawn of Freedom* vs. *Sovereign of the Seven Vaults*), plus `Keep Exploring` free-roam, 5-biome **Endless Abyss**, **6-Boss Rush**, **New Game+**, and atomic **Save v4**.
