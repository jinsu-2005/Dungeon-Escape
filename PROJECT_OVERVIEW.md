# Dungeon Escape — Project Overview

## Project Identity
- **Game Title:** Dungeon Escape (*Vaults of the Obsidian Warden*) — **v4.2.0**
- **Game Developer:** **Jinsu J**
- **Genre:** 3D Fantasy Action-Adventure / Dungeon Crawler
- **Engine:** Godot `4.8.stable.official.6b1d9928d`
- **Primary Language:** Strictly Typed GDScript 2.0 (`81` verified `.gd` scripts, `0` compile errors)
- **Visual Assets:** Multi-tone layered PBR KayKit CC0 3D models (Hero Armors, Shields, Swords, all 6 Bosses & all 9 regular elemental/void/plague monsters), 23 watertight Sculta `.glb` models, 11 dual-renderer `.gdshader` files (including 3D Cyan Aegis Shield Dome), and a custom **33-icon Fantasy SVG Package** (`assets/icons/`, `IconRegistry`).
- **Renderer & Performance Architecture:** Dual-target **Forward+ (Balanced High default on Windows)** + **Mobile Vulkan (`.mobile` optimized on Android)** with room-level `MultiMeshInstance3D` floor/wall batching, visibility & `PROCESS_MODE_DISABLED` culling, lazy room enemy spawning, shared Torch meshes, async `LoadingOverlay`, and silent Auto-Save (`Save v5`).
- **Separate Target Releases:** Windows 64-bit (`builds/desktop/DungeonEscape_Windows.exe`, `desktop_release`) and Android arm64-v8a (`builds/android/DungeonEscape_Android.apk`, `android_release`).
- **Workspace Root:** `d:\dungeon game` (100% project-local storage).

## Core Implemented & Verified Features (v4.2.0)
- **52-Room Handcrafted 7-Act Campaign with Zoomable Mobile Map & 360° Hero Radar (`DungeonData` / `DungeonWorld` / `FullMapOverlay`):**
  - 7 themed dungeon wings (*Entrance*, *Flooded Crypts*, *Warden's Sanctum*, *Frozen Catacombs*, *Abyssal Forge*, *Blighted Mire*, *Astral Citadel*) with **7 real Waystone Shrines** (`Teleport on Map`), 4 Guide Camps, zero Lore Books, a zoomable/pannable Full Map (`1.75×` default mobile zoom, pinch/wheel zoom, `- / ◎ / +` buttons), and a smooth **360° circular radar hero marker + camera vision cone**.
  - Final Boss Gate (`door_11_12` → *Obsidian Warden*) stays sealed until all **5 Sub-Bosses** are beaten, with full wall/door line-of-sight protection.
- **Difficulty Modes (`Easy` / `Hard` / `Hell`) Across All Modes (`GameManager`, `MainMenu`):**
  - Selectable directly on the Main Menu for **Campaign**, **Boss Rush**, and **Endless Abyss** (with `HELL CONQUEROR` victory recognition on Hell).
- **Bold Condensed `GEAR & SHOP`, Clean Armor/Sword Separation & 3D Aegis Shield Dome (`EquipmentSystem`, `PlayerController`, `MenusOverlay`):**
  - **4 Layered Swords** (`Common / Rare / Epic / Legendary`) & **4 Multi-Tone Armors + Matching Shields** (`Common / Rare / Epic / Legendary`) with strict visual/ownership separation, plus **3 Instant-Buy Potions (Max 10 Each)** and zero cluttered descriptions.
  - **4 High-Impact Sword-Scaled Abilities:** Moving double-hit **Cyclone Spin**, auto-aim AoE **Meteor Fireball**, **Aegis Frost-Nova** (shield slam + visible **3D Translucent Cyan Aegis Energy Dome** + cleanse + `5.5m` Frost stun), and **Phantom Dash Strike**.
  - **Emptying Looted Gold Chests:** Gold chests pop open with a 3D `+Gold` burst and cleanly swap to an empty open chest after collection.
- **8 Short Gold & Potion Quests + Instant HUD Claim Badge (`QuestSystem`, `GameHUD`):**
  - 4 Hub NPCs × 2 concise quests; instant 1-tap Gold & Potion claims via the pulsing HUD Quest Scroll icon.
- **Ergonomic `1.22×` Android Controls, Near-Object 1-Word Prompt & Zero Side Clutter (`TouchControls`, `GameHUD`, `SaveManager`):**
  - Larger frosted-glass 7-button Android layout with customizable **`Control Size` (`85%–150%`)** & **`Text Size` (`85%–140%`)** Settings sliders, compact floating near-object 1-word action pill (`Open`, `Talk`, `Shop`, `Shrine`), zero left-side toast walls, and zero right-side yellow boxes.
- **Joyful Endings & Replay Modes (`EndingSequence`, `BossRushController`, `EndlessAbyssController`):**
  - Dedicated playful **`BOSS RUSH CHAMPION!`** victory popup, cheerful Campaign epilogue crediting **`Game Developer: Jinsu J`**, 5-biome **Endless Abyss**, **New Game+**, and atomic **Save v5**.
