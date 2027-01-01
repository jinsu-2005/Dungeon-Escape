# Dungeon Mode: The Escape — Changelog

## [1.0.0] — Public Release Rebrand, Original Stone PBR, Multi-Platform Icons, Story Flashback, Finale Surprise & Automated CI Releases
### Rebranding, Story & Finale Surprise
- **New Title:** Rebranded to **Dungeon Mode: The Escape** across Desktop, macOS, Linux, and in-app UI, with the compact launcher name **Dungeon Mode** on Android home screens (`com.jinsuj.dungeonmode`, Android `versionCode 10`).
- **Pre-Play Story Flashback (`StoryOverlay`, `MainMenu`):** Added a **Story** button on the Main Menu opening a 4-slide dramatic flashback modal before entering the dungeon.
- **Finale Surprise (`EndingSequence`):** Added a post-victory surprise reveal granting a secret reward gift from Developer Jinsu J (`+500 Gold`, `+3 Health Potions`, full vitality restored, persisted to save) followed by a cliffhanger tease beyond the golden portal.
- **Simplified In-Game Credits:** Updated the in-game Credits panel to display `Developer: Jinsu J`.

### Desktop HUD Parity & Controls
- **Desktop Top-Right Utility Bar (`GameHUD`):** Added the full 4-button top-right utility bar matching Android with key letter badges: **Map `[M]`**, **Gear `[I]`**, **Quests `[J]`** (with pulsing gold claim badge), and **Pause `[ESC]`**.
- **Removed Desktop Shift Roll & Fixed `J` Key Conflict:** Removed `Left Shift` from the `dodge` input action (aligning Desktop with Android) and removed `J` from `attack_light` so `J` strictly opens Quests.

### Original Assets, Multi-Platform Icons & GitHub Actions CI/CD
- **Original Seamless Stone PBR Textures (`tools/generate_stone_pbr.gd`):** Replaced all external Poly Haven textures with original 1024×1024 procedural stone-slate albedo, normal, and roughness maps (`assets/textures/pbr/original_stone_*.png`).
- **New Modern Vibrant App Icon Suite (`tools/build_platform_icons.gd`, `tools/pack_ico_icns.mjs`):**
  - Replaced default Godot icon/splash takeover on Desktop with custom multi-resolution `app_icon.ico`, `app_icon.icns`, `app_icon_512.png`, and custom `boot_splash.png`.
  - Fixed Android icon over-expansion with properly framed 66% safe-zone adaptive foreground, full-bleed stone background, Android 13+ monochrome icon, and padded legacy 192×192 icon.
  - Added full Microsoft Store / MSIX visual asset matrix and Linux desktop icon set.
- **Automated Multi-Platform Releases (`.github/workflows/release.yml`):** Added GitHub Actions CI/CD building and publishing 7 release packages automatically on version tags (`v*.*.*`): Windows Installer (Inno Setup), Windows Portable ZIP, Microsoft Store MSIX, Android Universal APK, Android ARM64-v8a APK, macOS Universal DMG, and Linux x86_64 `.tar.gz`, plus `SHA256SUMS.txt`.

---

## [4.2.0] — Multi-Tone Monsters, Empty Looted Gold Chests, Aegis Shield Dome, Near-Object Prompt, Zoomable Radar Map & Mobile Size Settings
### Critical Bugfixes & Visual Polish
- **Multi-Tone Textured Palettes for All 9 Regular Monsters (`EnemyBase`, `VoidWeaver`, `BlightedAlchemist`, `PlagueStalker`, `FrostWraith`, `CinderJuggernaut`, `ShadowAssassin`, `SwampBehemoth`, `AstralSentinel`, `IroncladBrute`):**
  - Replaced flat monochrome material overrides with layered part-by-part textured palettes preserving eyes, faces, trim, and weapons cleanly.
- **Fixed Gold Chest Coin Persistence Bug (`TreasureChest`):**
  - Looted Gold Chests (`chest_gold.glb`) now burst gold sparks + 3D floating `+XX Gold` text and swap cleanly to the empty open `chest.glb` after `0.75s` (and load empty directly from saves).
- **Fixed Shield / Sword Coupling Bug (`EquipmentSystem`, `PlayerController`, `BossRushController`):**
  - Separated 3D Shield meshes (`Badge_Shield`, `Round_Shield`, `Spike_Shield`, `Rectangle_Shield`) onto equipped Armor (`apply_armor_visuals_to_knight`), leaving Sword meshes (`1H_Sword`, `2H_Sword`) strictly governed by equipped Sword.
  - Removed silent free `rare_sword` / `epic_sword` unlocks in `BossRushController` (replaced with fair starter Gold for the shop) so buying Armor never unlocks or equips unbought Swords.
- **Fixed Shield Skill `[3]` Animation, Crash & Added 3D Glowing Aegis Energy Dome (`PlayerController`):**
  - Fixed `StatusComponent.clear_debuffs()` crash during Skill 3 (`Aegis Frost-Nova`), switched Skill 3 to the punchy `Block_Attack` shield slam, Skill 2 to `Throw`, Skill 4 to `1H/2H_Melee_Attack_Stab`, and added a visible **3D Translucent Cyan Aegis Energy Dome + Base Rune Ring** that pulses around Alden while `absorb_shield > 0` and shatters into cyan shards on break.

### HUD Cleanup, Near-Object 1-Word Prompt & Zoomable Radar Map
- **Near-Object Floating 1-Word Interact Pill (`GameHUD`, `SaveManager`, All Interactables):**
  - Replaced verbose bottom-edge `"Tap to ..."` bars with a compact glowing 1-word action pill (`Open`, `Talk`, `Shop`, `Shrine`, `Travel`, `Pull`, `Escape`, `Fight`; `[E] Open` on Desktop) projected smoothly near the detected 3D interactable via `camera.unproject_position()` and safely clamped in the middle viewport band.
- **Eliminated Side Text Clutter (`GameHUD`, `EndlessAbyssController`):**
  - Removed the left-side stacked `ToastFeed` wall (replaced by a single sleek auto-fading top-center micro-pill) and permanently hid the right-side yellow `GoalCard` across all modes, folding `Floor X` / `Boss X/6` cleanly into the top-left Vitals Card and short 2-word modifiers (`Lava Floor`, `Tough Foes`, etc.) into the top Floor Banner.
- **Zoomable / Pannable Mobile Map & Fixed 360° Circular Hero Radar (`FullMapOverlay`, `GameHUD`):**
  - Fixed broken map direction lookup (`_cam_yaw` instead of stationary root transform) and upgraded both Minimap & Full Map to a **glowing circular hero marker + 360° translucent camera vision cone**.
  - Added `1.75×` default zoomed mobile view centered on Hero, 1-finger pan drag, 2-finger pinch-to-zoom, mouse wheel zoom, crisp floating **`-` / `◎` / `+`** zoom buttons, and larger legible typography.

### Mobile Ergonomics & Bold Condensed Gear & Shop
- **Boosted Default Android Controls & Live Size Sliders (`TouchControls`, `SaveManager`, `UITheme`, `MenusOverlay`):**
  - Raised default Android control scale to **`1.22×`** (Attack `129px`, Jump `90px`, Abilities `78px`, Joystick `90px`) and default Android text scale to **`1.12×`**, with persisted live **`Text Size`** (`85%–140%`) and Android-only **`Control Size`** (`85%–150%`) sliders in Settings.
- **Bold Condensed `GEAR & SHOP` (`MenusOverlay`):**
  - Streamlined Swords (2×2), Armors (2×2), and instant-buy Potions (3 compact cards: `Use` + `+<Price> G`) with larger, bolder fonts and zero verbose explanation paragraphs across PC and Android.

## [4.1.0] — Pro Android Controls, Multi-Tone 3D Art, Combat Exploit Fixes, Shrine Teleport Map, Difficulty Modes & Jinsu J Endings
### Critical Bug Hunts & Combat Overhaul
- **Blocked All Attacks & Boss Wake-Up Through Locked Doors (`PlayerController`, `CombatProjectile`, `EnemyBase`, All 6 Bosses):**
  - Added wall/door line-of-sight checks (`collision_mask = 1`) to melee strikes, AoE skills (`Spin`, `Aegis`), `Dash Strike`, `Fireball` explosions, and all 6 Bosses' wake-up logic — eliminating the Final Boss door cheese exploit permanently.
- **Fixed Android Tap-Anywhere Attack Bug (`PlayerController`, `TouchControls`):**
  - Isolated Android Attack onto a dedicated `attack_pressed` signal and ignored emulated mouse-from-touch clicks on touch devices so dragging the 360° camera anywhere on screen never swings the sword.
- **Fixed Camera Clipping Inside Hero Helmet (`PlayerController`, `BossRushController`):**
  - Initialized camera spring holder at full trailing distance (`6.4m`), tuned 360° damped finger-drag look (`-46°..+10°`), raised corner pitch lift, auto-hid `knight_model` if `SpringArm3D` compresses under `1.95m`, and moved Boss Rush spawn forward to `z = 5.0`.
- **Fixed Boss Hit-Flash White/Peach Cutout & Boss Rush 0 HP Retry (`HealthComponent`, `BossRushController`, `EndlessAbyssController`):**
  - Replaced race-prone `material_override` hit-flashes with token-guarded translucent `material_overlay` flashes that preserve boss textures cleanly.
  - Restored full player HP/Stamina/Mana/cooldowns cleanly on every Boss Rush and Endless Abyss launch/retry.
- **Supercharged All 4 Hero Abilities (`PlayerController`):**
  - All 4 skills now scale off equipped Sword damage (`Common → Legendary`): **Cyclone Spin** (move freely while spinning, 2× hits, `4.6m` radius), **Meteor Fireball** (auto-aim + `4.0m` AoE explosion + Burn), **Aegis Frost-Nova** (35% Max HP shield + Poison/Burn cure + `5.5m` Frost stun), and **Phantom Dash Strike** (auto-target guaranteed Crit blink + 35% cooldown refund on kill).

### Pro 7-Button Android HUD, Shrine Map Teleport & World Cleanup
- **Sleek 7-Button Semi-Transparent Android Controls (`TouchControls`):**
  - Cut 13 cluttered circles down to **7 frosted-glass ARPG controls** (Large `106px` Attack, Medium `74px` Jump, 4 curved `64px` Abilities, `60px` Quick Heal + count badge) and a sleek translucent Joystick.
- **HUD & World Declutter (`GameHUD`, `DungeonWorld`, `MenusOverlay`, `DoorGate`):**
  - Removed the noisy right-side yellow `Goal:` box in Campaign, shrank overflowing HP-bar keys into a compact `xN Keys • MODE` counter, hid the empty circular Minimap in Boss Rush & Endless Abyss, prevented Boss Banner overlap, deduplicated toasts, removed all **20 leftover Lore Book pedestals**, and tightened Gear & Shop spacing so 20:9 phones never clip bottom Potion buttons.
  - **Eldrin the Merchant:** Opens Gear & Shop directly with an active **10% Eldrin Discount** (`ELDRIN 10% OFF!`).
- **Shrine-Based Map Teleportation (`FullMapOverlay`, `MenusOverlay`, `GameSession`):**
  - Replaced the long Shrine fast-travel button list with ONE `Teleport on Map` button opening `SHRINE TELEPORT MAP` with glowing rings on the **7 real Waystone Shrines**; gave the 4 NPC rest camps distinct Mint Guide icons so zero broken cyan diamonds exist.

### Multi-Tone 3D Graphics, Difficulty Modes & Playful Endings
- **Multi-Tone PBR Armors, Swords & All 6 Bosses (`EquipmentSystem`, `PlayerController`, `EnemyBase`, All 6 Bosses):**
  - Preserved KayKit textures & painted details across 4 layered Knight Armors (Iron+Crimson, Cobalt+Navy, Obsidian-Amethyst+Violet, Paladin Gold+Crimson), 4 textured Sword+Shield tiers, and part-by-part colorful palettes for all 6 Bosses.
- **Difficulty Modes (`Easy` / `Hard` / `Hell`) (`GameManager`, `SaveManager`, `MainMenu`, `EnemyBase`):**
  - Added a Main Menu 3-pill Difficulty selector applying across **Campaign, Boss Rush & Endless Abyss**, saved in settings & Save v5 (`HELL CONQUEROR` victory badge on Hell!).
- **Ultra-Short Quests & Joyful Endings Crediting `Jinsu J` (`QuestSystem`, `MenusOverlay`, `EndingSequence`, `MainMenu`):**
  - Shortened all 8 quests & 4 NPC greetings to crisp 3–6 word lines, built a dedicated **`BOSS RUSH CHAMPION!`** Victory screen (removing Campaign `New Game+` mix-up), refreshed Campaign epilogue copy to be upbeat & playful, and featured **`Game Developer: Jinsu J`** on Victory screens and Credits.

## [4.0.0] — Icon-Driven Gamified Overhaul, Simplified Gear/Quests, True Boss Progression & Engine Performance Update
### Simplified & Gamified Gameplay
- **4 Simple Swords & 4 Simple Armors (`WeaponData`, `EquipmentSystem`, `GameManager`, `PlayerController`):**
  - Replaced the cluttered 10-weapon / 21-armor / rune-socket spreadsheet with **4 Swords** (`Common Sword`, `Rare Sword`, `Epic Sword`, `Legendary Sword`) and **4 Armors** (`Common Armor`, `Rare Armor`, `Epic Armor`, `Legendary Armor`), color-coded by rarity (Gray, Blue, Purple, Gold).
  - Every Sword and Armor can be **found in dungeon chests OR bought directly with Gold** in the Gear & Shop screen; duplicate chest finds convert into Gold bonuses.
- **3 Simple Potions (Max 10 Each) (`ConsumableData`, `GameManager`):**
  - Streamlined to **Health Potion** (`25 G`, restores 55+ HP & cures Poison/Burn), **Power Potion** (`40 G`, +35% attack & spell damage for 20s), and **Shield Potion** (`40 G`, -35% damage taken + full stamina for 20s), all capped at 10 each with direct `+Buy` & `Use` buttons.
- **8 Gold & Potion Quests + Instant HUD Claim Badge (`QuestSystem`, `QuestNPC`, `GameHUD`, `MenusOverlay`):**
  - Simplified to **8 quests** (4 NPCs × 2 quests), rewarding **Gold & Potions only** (no gear locked behind quests). Meeting an NPC or entering their wing unlocks all of that NPC's quests automatically.
  - Added a dedicated **Quest Scroll icon button** on both Windows & Android HUDs with a glowing pulsing gold badge (`1`, `2`, ...) whenever a quest is ready to claim anywhere via one tap/click.
- **True 5-Sub-Boss Progression & Floor Arrow Removed (`DungeonData`, `DoorGate`, `FullMapOverlay`, `GameHUD`, `PlayerController`):**
  - Removed the 3D floor guide chevron (`_guide_chevron`) so exploration feels natural.
  - Sealed the Final Boss Gate (`door_11_12` → *Obsidian Warden*) until all **5 Sub-Bosses** (*Crypt Necrolord*, *Frost Lich Sovereign*, *Infernal Forge Golem*, *Blighted Matriarch*, *Astral Seraph*) are defeated, displaying crisp green checkmarks on beaten bosses across both the Full Map and Minimap.
- **Chest & Poison Fixes (`TreasureChest`, `DungeonWorld`, `StatusComponent`, `SwampBehemoth`, `BlightedMatriarch`):**
  - Fixed Gold Chests (`chest_gold_lid` mesh lookup) and expanded chest interaction radius to `2.2m`; cleaned outdated Act VII `overdrive_draft` chest entries and converted overflow potions to Gold.
  - Rebalanced Poison damage & duration (`4.0 DPS`, 1-stack cap, `1.5s` cooldown) and made Health Potions immediately cure Poison & Burn.

### Icon-Driven UI & Smooth Android Camera
- **Custom 33-Icon Fantasy SVG Package (`assets/icons/`, `IconRegistry`):**
  - Added crisp 64×64 vector SVG icons used across **both Windows & Android**: 4 tiered Swords & Armors, 3 Potions, Heart, Coin, Key, Quest Scroll, Map, Gear, Pause, 4 Skills, Attack, Heavy, Shield, Dodge, Jump, Interact, Lock-On, Boss Crown, and Checkmark.
- **Gamified 3D Gear & Shop Modal (`MenusOverlay`):**
  - Live rotating 3D Knight preview showing equipped rarity Sword & Armor tinting head-to-toe, rarity-colored icon cards with **no weapon stat bars**, and instant Equip / Wear / Buy buttons.
- **Icon-Only Genshin-Style Android Controls & Smooth Camera (`TouchControls`, `PlayerController`):**
  - Replaced text labels on Android combat buttons & top bar (`Map`, `Gear`, `Quest + badge`, `Pause`) with clean circular SVG icons.
  - Added full-screen damped touch camera orbit, gentle walking auto-follow, soft combat auto-face on attack, and thumbstick outer-ring auto-sprint.

### Major PC & Android Performance Overhaul + Auto-Save + Loading Screen
- **Rendering, Culling & Memory Optimization (`DungeonWorld`, `TorchLight`, `SaveManager`, `project.godot`):**
  - Batched static floor & wall meshes into **`MultiMeshInstance3D`** per room, implemented true room visibility & `PROCESS_MODE_DISABLED` culling (`RoomTriggers` always active), lazy room enemy spawning + distant undamaged mob release, and shared Torch meshes with paused far particles.
  - Measured live Vulkan Forward+ footprint dropped from ~1 GB RAM / 71 active mobs down to **`195.7 MB` static RAM, `400` draw calls, and `2` active enemies** at spawn.
  - Balanced PC `High` default (`2048` directional shadows, zero OmniLight shadow maps, SSIL & Volumetric Fog off, VSync + 60 FPS cap) and tuned Android `.mobile` overrides (`0.78` scaling, `1024` shadow atlas, MSAA off, Glow off, `60/45 FPS` cap).
- **Async Loading Screen & Silent Auto-Save (`LoadingOverlay`, `MainMenu`, `GameSession`, `SaveManager`):**
  - Added animated `LoadingOverlay` using `ResourceLoader.load_threaded_request` to eliminate Continue/New Game freezes.
  - Upgraded to **Save v5** (migrating `v1–v4` cleanly) with silent auto-save on room/door transitions, chest opens, quest claims, app pause/background, and window close.

## [3.2.0] — Clean & Simple Edition (Always-Visible Full Map, One Simple Gear & Shrine UI, Clean HUD)
### Simplified & Improved
- **Always-Visible Full-Blueprint Dungeon Map (`FullMapOverlay` & `GameHUD.DungeonMinimap`):**
  - Shows **all 52 rooms and corridors by default** (dim gray/biome-tinted when unvisited, bright colored when visited, green when cleared, cyan diamond for Shrines, red crown for Bosses, gold padlock icons on locked doors, pulsing gold star for the active Goal).
  - Tracks **your exact live continuous position & facing arrow** smoothly inside each room (`20 Hz` on the Minimap) instead of snapping to room centers.
  - Full Map (`[M]` on Desktop / `MAP` or tap Minimap on Android) includes **7 Biome Zone Labels**, hover/tap room inspector, and direct click/tap fast-travel on awakened Shrines.
- **Removed 6-Tab Spreadsheet "Hero Book" — Replaced with ONE Simple Gear & Shrine Experience (`MenusOverlay`, `GameSession`, `BossRushController`, `EndlessAbyssController`):**
  - Removed the 6-tab `CharacterTomeUI` from player UI (no Skill Tree math wall, no Rune Socket/Fusion screen, no 5-material Alchemy/Tempering screen, no 20-item Feats checklist, no 40-box Lore/Bestiary wall, no Style Rank `D→SSS` / Overdrive HUD clutter, no Familiar stance switcher).
  - Replaced with ONE clean 2-column **`GEAR & POTIONS`** screen (`[I]` / `GEAR`): owned **Weapons** (simple `Damage` & `Speed`), owned **Armor & Outfits** (`+Max Health` & `+Defense%`), and a clean bottom **Potions & Keys** strip.
  - Simplified the **Shrine** to **4 obvious Gold-only buttons**: `+Max Health`, `+Attack Power`, `+Stamina & Magic`, and `Refill Health Potions (25 G)` + awakened Fast Travel.
  - Simplified Pause Menu (`Resume Game`, `Gear & Potions`, `Dungeon Map`, `Save Game`, `Settings`, `Main Menu`), cleaned up Eldrin's shop (no Rune Satchel), limited NPC dialogue to 1 current quest at a time, and silenced spammy RPG popups in `GameManager`.
- **Clean Gameplay HUD & Android Touch Layout (`GameHUD`, `TouchControls`):**
  - Compact top-left vitals card (`HP`, slim `ST`/`MP` bars, `Gold`, `Potions`, and `Keys` shown only when held).
  - Top-right live blueprint Minimap + single clean **1-line Goal** pill.
  - Android top utility bar simplified to **3 buttons (`MAP`, `GEAR`, `PAUSE`)** and removed `HERO` & `ULT` clutter.
- **GitHub Repository:** Initialized local repo and pushed cleanly to `https://github.com/jinsu-2005/Dungeon-Mode-The-Escape-Game` (`main`) with modular commits.

## [3.1.0] — Dual-Platform Polish, All-Ages UI, Wayfinder Map, Combat Feel & Cinematic Ending
### Added & Improved
- **Strict Windows Desktop vs. Android Release Separation (`SaveManager`, `export_presets.cfg`, `MenusOverlay`, `GameHUD`, `MainMenu`):**
  - Separate export presets and output binaries: `builds/desktop/DungeonEscape_Windows.exe` (`desktop_release` feature tag, `146.77 MB`) and `builds/android/DungeonEscape_Android.apk` (`android_release` feature tag, `69.59 MB`, aligned & apksigner-verified).
  - Desktop builds show Windows Edition branding, Mouse Speed, Desktop Graphics (`Low/Medium/High/Ultra`), Button Prompts, `[F3]` FPS Counter, Keyboard Controls, and `Exit Game` — with zero mention of Android or Touch controls.
  - Android builds show Android Edition branding, Camera Look Speed, Mobile Graphics (`Battery Saver/Balanced/High`), larger platform-scaled typography (`UITheme.fs()` +3px) & `48px+` touch targets (`UITheme.btn_h()`), clickable bottom-center `"Tap to ..."` prompts (`SaveManager.format_prompt()`), clickable Minimap/Guide/Overdrive panels, and an ergonomic zero-overlap `TouchControls` layout (`MAP / HERO / BAG / MENU` cleanly to the left of the Minimap, thumbstick bottom-left, combat arc & skill row bottom-right) — with zero mention of Keyboard, Mouse, `[F3]`, or Desktop keys.
- **Minimal, All-Ages English Copy & High-Contrast Gradient UI (`UITheme`, Progression, Quests & Interactables):**
  - Shortened all verbose descriptions, NPC dialogues, quest goals, Lore Tomes, Bestiary tips, weapon/armor/rune summaries, and Feats of Valor to crisp, easy-to-read English across `skill_tree_system.gd`, `equipment_system.gd`, `crafting_system.gd`, `achievement_system.gd`, `quest_system.gd`, `game_manager.gd`, and all 9 interactable scripts.
  - Added gradient headers (`UITheme.make_gradient_header()`), drop-shadowed dark-midnight panels, and high-contrast gold/ivory/sky/emerald/coral text colors.
- **BFS Wayfinder, Upgraded Minimap, 3D Floor Guide Chevron & Full Dungeon Map (`DungeonData`, `GameHUD`, `FullMapOverlay`, `PlayerController`):**
  - Added shortest-path BFS routing (`DungeonData.find_bfs_path()`, `get_active_goal_info()`, `get_wayfinder_step()`) guiding players step-by-step toward the next key, gate, boss, or portal.
  - Upgraded `DungeonMinimap` with corridor lines, player facing triangle, Waystone cyan diamonds, Boss red squares, pulsing Gold Goal ring, and click/tap-to-open Full Map.
  - Added full-screen interactive `FullMapOverlay` (`[M]` on Desktop or tap `MAP`/Minimap/Guide on Android) and a glowing golden 3D Floor Guide Chevron orbiting Alden's feet toward the next doorway.
- **Anti-Zoom Combat Camera & Active Enemy Combat Fixes (`PlayerController`, `EnemyBase`, `ArcaneFamiliar`, Act I Foes):**
  - Overhauled the 3rd-person camera rig (`camera_pivot.y = 2.05`, shoulder offset `(0.32, 0.12, 0.0)`, `spring_length` `6.4m` explore / `7.2m` combat / `8.2m` boss, `arm_shape.radius = 0.16`, `fov 68°–72°`, anti-clip pitch lift near walls, and softer lock-on yaw tracking) to eliminate cramped over-zooming during fights.
  - Fixed frozen/passive enemies dying without attacking: `EnemyBase.take_damage()` now immediately activates `ai_active = true`, wakes `IDLE`/`PATROL` foes into `CHASE`, and alerts allies within `7.5m`; added `2.8s` post-stagger hyper-armor (bypassed by Perfect Parry `force_stagger = true`), warm amber attack windup flashes, tuned Act I durability/poise (`SkeletonWarrior`, `CryptRogue`, `DungeonSlime`), and added `ai_active` + LOS raycast checks to `ArcaneFamiliar`.
- **Cinematic Dawn Ending & True 6-Boss Secret Ending (`EndingSequence`, `EscapePortal`, `GameSession`):**
  - Stepping into the unsealed Escape Portal hides the HUD and plays a live 3.4-second 3D Golden Dawn Ascension Cutscene (`Skip >>`) followed by a 3-slide epilogue celebrating rescued allies (*Vex*, *Eldrin*, *Lyra*, *Torin*, *Morwen*), Hero Grade calculation (`S+ / S / A / B`), **Normal Ending** (*Dawn of Freedom*) vs. **True Secret Ending** (*Sovereign of the Seven Vaults* when all 6 Dungeon Bosses are defeated), and `Keep Exploring` free-roam / `New Game+` / `Main Menu`.
- **Verification:** `0` errors/warnings in `446` files, `79/79` scripts compiled (`0` broken), `0` unknown audio buses, **`206/206`** unit/integration tests, **`50/50`** 7-Act Desktop E2E tests, 10 live Vulkan 1.4.341 Forward+ GPU renders (`qa_v31_01..10.png` covering Desktop, Android preview, Full Map, Hero Book, Settings, Dawn Cutscene, and `S+` Legend Card), standalone Windows EXE smoke test (`EXIT=0`), and signed Android APK (`EXIT=0`).

## [3.0.0] — The Blighted & Astral Expansion (Acts VI–VII, Overdrive, Alchemy, Familiar, Waystones & Achievements)
### Added
- **16 New Handcrafted Rooms (36 → 52 Total, 58 DoorGates, 0 Overlaps, 100% Reachable):**
  - *Act VI: The Blighted Mire* (Rooms 37–44, south of Trap Hall) with `toxic_mire.gdshader` bubbling poison pools, destructible Sculta `PlagueCauldron` totems, curated KayKit Halloween graveyard/swamp props, *Alchemist Morwen* hub, and *The Matriarch's Bog*.
  - *Act VII: The Astral Citadel* (Rooms 45–52, north of Mirror-Ice Gallery) with `astral_starfield.gdshader` cosmic floor panels, sweeping Sculta `VoidLaserTrap` prism emitters, and *The Astral Sanctum*.
- **6 New Watertight Sculta 3D Models (17 → 23 Total):** `plague_cauldron.glb`, `void_prism_laser.glb`, `astral_greatspear.glb`, `seraph_wings.glb`, `waystone_teleporter.glb`, `spectral_familiar.glb`.
- **3 New Shaders (8 → 11 Total):** `toxic_mire.gdshader`, `astral_starfield.gdshader`, and `screen_fx.gdshader` (`ScreenFXOverlay` for crimson damage vignette, low-HP heartbeat, golden Overdrive edge surge, and parry/shatter impact flashes).
- **Combat Style Rank (`D → SSS`) & Sovereign Overdrive (`ComboStyleSystem`):** Move-variety scoring, up to `+20%` damage & `+35%` Gold/XP multiplier, and `[5]`/`[B]`/Touch `ULT` 10-second golden surge (`+35%` DMG, `+22%` Speed, `+40%` Cooldown speed, free dodges).
- **Alchemy Brewing & Weapon Tempering (`CraftingSystem`):** 5 dungeon crafting materials, 6 Alchemy recipes (adding *Purifying Mire Elixir* & *Astral Overdrive Draft*), and Weapon Tempering up to `+5` (`+40%` weapon damage).
- **Arcane Familiar Companion (`ArcaneFamiliar`):** Orbiting Sculta spirit companion with 3 switchable combat stances (*Ember Wisp*, *Rime Sprite*, *Aegis Sentinel*).
- **Waystone Fast-Travel Network (`WaystonePedestal`):** 7 Shrine Waystones across Acts I–VII with teleportation directly inside the Shrine Sanctuary modal.
- **20 Feats of Valor Achievements (`AchievementSystem`):** Live golden HUD unlock banners and `+2%` passive Gold & XP bonus per unlocked feat (up to `+40%`).
- **2 New Playable Weapons (8 → 10 Total) & 2 New Armor Sets (15 → 21 Pieces / 7 Sets):** *Venomfang Cleaver & Mire Shield*, *Starlight Astral Greatspear*, *Blighted Stalker* (Epic, 2pc Poison Immunity + 3pc Mire Siphon), and *Celestial Seraph* (Mythic, 2pc Overdrive Charge + 3pc Starfall Nova).
- **4 New Enemies & 2 New 3-Phase Act Bosses (14 → 20 Total Species):** *Blighted Alchemist*, *Swamp Mire Behemoth*, *Astral Citadel Sentinel*, *Astral Void Weaver*, **The Blighted Matriarch** (healing Plague Cauldrons), and **The Astral Seraph** (Seraph Wings, Starfall telegraphs & Sentinel summons).
- **Expanded Quests, Codex, Endgame & Audio:** 4th Hub NPC *Alchemist Morwen* (12 → **16 Quests**, 16 → **20 Lore Tomes**, 14 → **20 Bestiary Species**), **6-Tab `CharacterTomeUI`** (+Tab 5 *Alchemy & Forge* + Tab 6 *Feats of Valor*), **6-Boss Rush Gauntlet**, 5-biome **Endless Abyss**, `"mire"` & `"astral"` reverb presets, and atomic **Save v4** (`v1 → v2 → v3 → v4` migration).
- **Verification:** `77/77` scripts compiled (`0` broken), `0` errors in `442` project files, `186/186` unit/integration tests, `48/48` 7-Act Desktop E2E tests, 8 live Vulkan Forward+ Ultra visual QA captures (`qa_v3_01..08.png`), standalone `DungeonEscape.exe` (139.9 MB) + signed `DungeonEscape_debug.apk` (66.3 MB). Codebase grew to **23,645 LOC** across **123 files**.

## [2.0.0] — Complete 5-Act RPG Expansion (Milestones 2–5)
### Added
- **20 New Handcrafted Rooms (16 → 36 Total, 40 DoorGates):**
  - *Act IV: The Frozen Catacombs* (Rooms 17–26) with `glacial_ice.gdshader` slippery ice physics, shatterable `GlacialObelisk` spires, Sculta `PendulumTrap` swinging scythes, *Archivist Lyra*, and *Throne of Permafrost*.
  - *Act V: The Abyssal Forge* (Rooms 27–36) with `forge_slag_conveyor.gdshader` directional conveyor push belts, Sculta `FlameJetTrap` fire vents, Sculta `PistonTrap` foundry smashers, *Master Blacksmith Torin*, and *The Core Crucible*.
- **6 New Watertight Sculta 3D Models (11 → 17 Total):** `frost_crown_scepter.glb`, `forge_golem_core.glb`, `pendulum_scythe_trap.glb`, `flame_jet_pillar.glb`, `crushing_piston_trap.glb`, `glacial_obelisk.glb`.
- **3 New Dual-Renderer Spatial Shaders (5 → 8 Total):** `glacial_ice.gdshader`, `forge_slag_conveyor.gdshader`, `status_aura.gdshader`.
- **Elemental Status Effects Engine (`StatusComponent`):** Burn (fire DoT), Frostbite (slow + 3-stack SHATTER AoE burst), Poison (acid DoT + armor shred + healing reduction), Bleed (3-stack HEMORRHAGE %HP burst), Electrocuted, Phantom Haste, and Superheated.
- **XP, Leveling (Lv 1–35) & 3-Branch Skill Trees (`SkillTreeSystem`):** 18 multi-rank nodes across *Vanguard* (`Earthshatter`), *Pyromancer* (`Meteor Surge`), and *Frostblade* (`Blizzard Tempest`) with full Respec.
- **4 New Playable Weapons (4 → 8 Total):** *Twin Shadowfang Daggers*, *Dwarven Siege Arbalest* (piercing bolts + 3-bolt explosive spread), *Frostmourne Runeblade & Spiked Aegis*, and *Vulcan's Mythic Anvil Maul*.
- **3-Slot Equippable Armor & 2-Socket Weapon Rune Enchanting (`EquipmentSystem`):** 15 armor pieces across 5 sets with live 3D Knight visual tinting & 2pc/3pc Set Bonuses; 6 Rune types across 5 Rarity tiers with color-coded vertical beam pillars, Chain Lightning procs, and 3-to-1 Rune Fusion.
- **4 New Enemy Archetypes & 2 New 3-Phase Act Bosses:** *Frost Wraith*, *Plague Stalker*, *Shadow Assassin* (`Rogue_Hooded.glb`), *Cinder Juggernaut*, **The Frost Lich Sovereign** (Permafrost Ward Obelisk mechanic), and **The Infernal Forge Golem** (Frostbite-quenchable Superheated Carapace).
- **Quest, Dialogue, Lore Codex & Bestiary Engine (`QuestSystem`):** 3 Hub NPCs (*Torin*, *Lyra*, *Vex*), 12 Quests/Bounties, 16 Lore Tome Pedestals, and 14-species Bestiary Mastery (`+8%` damage).
- **Endgame Replay Modes:** Procedural **Endless Abyss Mode** (`scenes/endless_abyss.tscn`, 5 Floor Affixes, rotating Boss floors, leaderboard), **Boss Rush Gauntlet** (`scenes/boss_rush.tscn`, 4-boss Colosseum, split timer, Bronze/Silver/Gold/Mythic medals), and **New Game+** (`ng_plus_tier` scaling + Elite enemy promotion).
- **UI, Audio & Platform Polish:** 4-tab `CharacterTomeUI` (`[U]`), adaptive combat music & biome `AudioEffectReverb` presets (*Vault*, *Ice*, *Foundry*), dynamic Keyboard/Xbox/PlayStation/Touch prompt glyphs, Keyboard Rebinding in Settings, `F3` Performance Telemetry Overlay (`ProfilerOverlay`), Save **v3** (`v1 → v2 → v3` migration), and expanded Android Touch Controls (`TOME`, `S1–S4`).
- **Verification:** `63/63` scripts compiled (`0` broken), `0` project/audio errors, `130/130` unit/integration tests, `37/37` 5-Act Desktop E2E tests, 8 live Vulkan Forward+ Ultra visual QA captures, standalone `DungeonEscape.exe` (139.3 MB) + `DungeonEscape_debug.apk` (65.7 MB). Codebase grew to **19,329 LOC** across **99 files**.

## [1.1.0] — Milestone 1: Ultra Graphics, Deep Combat & Expanded Vaults
### Added
- Created `EXPANSION_IMPLEMENTATION_PLAN.md` mapping Milestones 1–5 while preserving Android compatibility.
- Switched Desktop rendering to **Forward+ Ultra** with automatic Mobile Vulkan guards, 5 custom spatial shaders, floor scorch decals, 2 Sculta GLBs, Mana, 4 Active Skills, Lock-On, 4 Weapons, 4 Passive Relics, Merchant Eldrin, ranged enemies, Mid-Boss *Crypt Necrolord*, 16 handcrafted rooms, Save v2, and Desktop E2E tests (`68/68` unit + `30/30` E2E).

## [1.0.0] — Release Candidate (Phases 1–7 Complete)
### Added
- Curated CC0 KayKit, Poly Haven, Kenney & OGA assets, 9 watertight Sculta GLBs, 12-room interconnected dungeon, 4 enemies + final boss *Obsidian Warden*, atomic Save v1, Android touch HUD, and verified Windows/Android exports (`51/51` tests).

## [0.0.1] — Phase 0: Audit, Discovery & Architecture
### Added
- Audited environment, installed `sculta-3d@0.6.0` locally in `tools/sculta/`, created `.gdignore` workspace isolation, and authored initial project docs.
