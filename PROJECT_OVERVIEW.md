# Dungeon Escape — Project Overview

## Project Identity
- **Game Title:** Dungeon Escape (*Vaults of the Obsidian Warden*) — **v4.0.0**
- **Genre:** 3D Fantasy Action-Adventure / Dungeon Crawler
- **Engine:** Godot `4.8.stable.official.6b1d9928d`
- **Primary Language:** Strictly Typed GDScript 2.0 (`81` verified `.gd` scripts, `0` compile errors)
- **Visual Assets:** Curated KayKit CC0 3D models, 23 watertight Sculta `.glb` models, 11 dual-renderer `.gdshader` files, and a custom **33-icon Fantasy SVG Package** (`assets/icons/`, `IconRegistry`).
- **Renderer & Performance Architecture:** Dual-target **Forward+ (Balanced High default on Windows)** + **Mobile Vulkan (`.mobile` optimized on Android)** with room-level `MultiMeshInstance3D` floor/wall batching, visibility & `PROCESS_MODE_DISABLED` culling, lazy room enemy spawning (`2` active enemies at spawn, `195.7 MB` static RAM, `400` draw calls on RTX 3050), shared Torch meshes, async `LoadingOverlay`, and silent Auto-Save (`Save v5`).
- **Separate Target Releases:** Windows 64-bit (`builds/desktop/DungeonEscape_Windows.exe`, `desktop_release`) and Android arm64-v8a (`builds/android/DungeonEscape_Android.apk`, `android_release`).
- **Workspace Root:** `d:\dungeon game` (100% project-local storage).

## Core Implemented & Verified Features (v4.0.0)
- **52-Room Handcrafted 7-Act Campaign with True 5-Sub-Boss Progression (`DungeonData` / `DungeonWorld`):**
  - 7 themed dungeon wings (*Entrance*, *Flooded Crypts*, *Warden's Sanctum*, *Frozen Catacombs*, *Abyssal Forge*, *Blighted Mire*, *Astral Citadel*) with 7 fast-travel Waystone Shrines and an always-visible 52-room Full Map & live continuous Minimap.
  - The Final Boss Gate (`door_11_12` → *Obsidian Warden*) stays sealed until all **5 Sub-Bosses** (*Crypt Necrolord*, *Frost Lich Sovereign*, *Infernal Forge Golem*, *Blighted Matriarch*, *Astral Seraph*) are defeated, tracked with green checkmarks on the map.
- **Simple, Gamified Gear & Potions (`WeaponData`, `EquipmentSystem`, `ConsumableData`, `MenusOverlay`):**
  - **4 Rarity Swords:** `Common Sword` (Starter), `Rare Sword` (`150 G`), `Epic Sword` (`350 G`), `Legendary Sword` (`650 G`).
  - **4 Rarity Armors:** `Common Armor` (Starter), `Rare Armor` (`180 G`), `Epic Armor` (`380 G`), `Legendary Armor` (`700 G`).
  - Both Swords & Armors can be found in dungeon chests OR bought directly with Gold in the **3D Gear & Shop** modal (live rotating Knight preview, color-coded SVG icon cards, no weapon stat bars).
  - **3 Simple Potions (Max 10 Each):** `Health Potion` (`25 G`, heals 55+ HP & cures Poison/Burn), `Power Potion` (`40 G`, +35% DMG 20s), `Shield Potion` (`40 G`, -35% DMG taken + full stamina 20s).
- **8 Gold & Potion Quests with Instant HUD Claim Badge (`QuestSystem`, `QuestNPC`, `GameHUD`):**
  - 4 Hub NPCs (*Hunter Vex*, *Archivist Lyra*, *Blacksmith Torin*, *Alchemist Morwen*) × 2 quests each; meeting an NPC unlocks all of their quests automatically, and completed quests light up the HUD Quest Scroll badge for instant 1-tap Gold & Potion reward claiming.
- **Icon-First Windows & Android UX (`IconRegistry`, `GameHUD`, `TouchControls`, `PlayerController`):**
  - Strict platform separation: Windows Edition (keyboard/mouse/gamepad) vs. Android Edition (icon-only Genshin-style touch controls, full-screen damped touch camera, gentle auto-follow, soft combat auto-face, outer-ring thumbstick auto-sprint).
- **Cinematic Dawn Ending & Replay Modes (`EndingSequence`, `EndlessAbyss`, `BossRush`, `SaveManager`):**
  - 3D Golden Dawn Ascension cutscene, Hero Grade epilogue (`S+ / S / A / B`), `Keep Exploring`, 5-biome **Endless Abyss**, **6-Boss Rush**, **New Game+**, and atomic **Save v5** with silent auto-save.
