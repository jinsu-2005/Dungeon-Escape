# Dungeon Escape — Project Overview

## Project Identity
- **Game Title:** Dungeon Escape (*Vaults of the Obsidian Warden*) — **v4.1.0**
- **Game Developer:** **Jinsu J**
- **Genre:** 3D Fantasy Action-Adventure / Dungeon Crawler
- **Engine:** Godot `4.8.stable.official.6b1d9928d`
- **Primary Language:** Strictly Typed GDScript 2.0 (`81` verified `.gd` scripts, `0` compile errors)
- **Visual Assets:** Multi-tone layered PBR KayKit CC0 3D models (Hero Armors, Swords & all 6 Bosses), 23 watertight Sculta `.glb` models, 11 dual-renderer `.gdshader` files, and a custom **33-icon Fantasy SVG Package** (`assets/icons/`, `IconRegistry`).
- **Renderer & Performance Architecture:** Dual-target **Forward+ (Balanced High default on Windows)** + **Mobile Vulkan (`.mobile` optimized on Android)** with room-level `MultiMeshInstance3D` floor/wall batching, visibility & `PROCESS_MODE_DISABLED` culling, lazy room enemy spawning (`2` active enemies at spawn, `198.6 MB` static RAM, `403` draw calls on RTX 3050), shared Torch meshes, async `LoadingOverlay`, and silent Auto-Save (`Save v5`).
- **Separate Target Releases:** Windows 64-bit (`builds/desktop/DungeonEscape_Windows.exe`, `desktop_release`) and Android arm64-v8a (`builds/android/DungeonEscape_Android.apk`, `android_release`).
- **Workspace Root:** `d:\dungeon game` (100% project-local storage).

## Core Implemented & Verified Features (v4.1.0)
- **52-Room Handcrafted 7-Act Campaign with True 5-Sub-Boss Progression & Shrine Map Teleport (`DungeonData` / `DungeonWorld` / `FullMapOverlay`):**
  - 7 themed dungeon wings (*Entrance*, *Flooded Crypts*, *Warden's Sanctum*, *Frozen Catacombs*, *Abyssal Forge*, *Blighted Mire*, *Astral Citadel*) with **7 real Waystone Shrines** (accessible via `Teleport on Map` from any Shrine) and 4 clearly marked Guide Camps, zero Lore Book clutter, and an always-visible 52-room Full Map.
  - Final Boss Gate (`door_11_12` → *Obsidian Warden*) stays sealed until all **5 Sub-Bosses** are beaten, with full wall/door line-of-sight protection blocking all through-door attacks and aggro.
- **Difficulty Modes (`Easy` / `Hard` / `Hell`) Across All Modes (`GameManager`, `MainMenu`):**
  - Selectable directly on the Main Menu for **Campaign**, **Boss Rush**, and **Endless Abyss** (with `HELL CONQUEROR` victory recognition on Hell).
- **Simple, Multi-Tone Gear, Eldrin Discount Shop & Scaled Abilities (`EquipmentSystem`, `PlayerController`, `MenusOverlay`):**
  - **4 Layered Swords** (`Common / Rare / Epic / Legendary`) & **4 Multi-Tone Armors** (`Common / Rare / Epic / Legendary`) found in chests or bought with Gold (10% discount when trading with Eldrin), plus **3 Simple Potions (Max 10 Each)**.
  - **4 High-Impact Sword-Scaled Abilities:** Moving double-hit **Cyclone Spin**, auto-aim AoE **Meteor Fireball**, 35% HP shield + cleanse **Aegis Frost-Nova**, and auto-target guaranteed-Crit **Phantom Dash Strike**.
- **8 Short Gold & Potion Quests + Instant HUD Claim Badge (`QuestSystem`, `GameHUD`):**
  - 4 Hub NPCs × 2 concise quests; instant 1-tap Gold & Potion claims via the pulsing HUD Quest Scroll icon.
- **Pro 7-Button Transparent Android Controls & Clean Windows HUD (`TouchControls`, `GameHUD`):**
  - Sleek frosted-glass 7-button Android layout (Large Attack, Medium Jump, 4 Arc Abilities, Quick Heal) with isolated touch-attack input, silky 360° finger-drag camera, near-wall anti-clip helmet protection, compact `xN Keys • MODE` vitals readout, and zero yellow Goal box clutter.
- **Joyful Endings & Replay Modes (`EndingSequence`, `BossRushController`, `EndlessAbyssController`):**
  - Dedicated playful **`BOSS RUSH CHAMPION!`** victory popup, cheerful Campaign epilogue crediting **`Game Developer: Jinsu J`**, 5-biome **Endless Abyss**, **New Game+**, and atomic **Save v5**.
