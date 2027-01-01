# Dungeon Escape — Testing & Quality Assurance Report (v4.2.0)

## 1. Automated Static, Compile, Audio, Unit & 7-Act E2E Tests (v4.2.0)

| Check | Command / Tool | Status | Result |
|---|---|---|---|
| Static Scene/Resource Integrity | `check_godot_project.py "d:\dungeon game"` | **VERIFIED PASS** | Exit 0, `0 errors, 0 warnings in 521 files checked` |
| GDScript Full Compilation | `check_scripts_compile.gd` (with autoloads) | **VERIFIED PASS** | Exit 0, `scripts checked: 81, broken: 0` |
| Audio Bus Verification | `check_audio_buses.gd` | **VERIFIED PASS** | Exit 0, `0 unknown bus references` (`Master, Music, SFX, Ambience, UI`) |
| v4.2 Unit & Integration Suite | `tests/test_suite.tscn` | **VERIFIED PASS** | Exit 0, **`219 passed, 0 failed`**, `0` script errors (verifies buying Epic Armor never unlocks/equips Epic Sword & equips `Spike_Shield` while keeping `1H_Sword`, Boss Rush never silently grants unbought swords, Shield Skill `[3]` plays `Block_Attack` + activates 3D `aegis_dome`, Gold Chest 1-word `Open` prompt, `GoalCard` hidden across all modes, `ToastFeed` removed, `android_control_scale >= 1.20`, `UITheme.fs()` live scaling, Android Settings `Text Size` + `Control Size` sliders, Desktop Settings hiding `Control Size`, and zoomable `FullMapOverlay`) |
| 7-Act Desktop E2E Playthrough | `tests/test_desktop_e2e.tscn` | **VERIFIED PASS** | Exit 0, **`45 passed, 0 failed`**, `0` script errors |
| Live Vulkan Forward+ GPU Visual QA | `tools/visual_qa.tscn` (`qa_v42_01..08.png`) | **VERIFIED PASS** | 8 live RTX 3050 renders inspected with `0` script errors: multi-tone `VoidWeaver`/`BlightedAlchemist`/`FrostWraith` + glowing 3D Cyan Aegis Dome + zero side text (`01`), emptied Gold Chest + near-object `[E] Open` pill (`02`), bold condensed Desktop & Android `GEAR & SHOP` showing Epic Armor + Common Sword cleanly separated (`03`, `07`), 360° circular radar Full Map + `1.75×` zoomed Android Map with `-`/`◎`/`+` buttons (`04`, `06`), `1.22×` larger Android controls + floating 1-word `Open` pill (`05`), and Android Settings with `Text Size (112%)` + `Control Size (122%)` sliders (`08`). |

### Live Runtime Bugs Caught & Fixed During v4.2.0 GPU QA
1. **Skill 3 (`Aegis Frost-Nova`) Crash (`player_controller.gd`):** Called nonexistent `status.cleanse_negative()`, aborting Skill 3 before spawning the Frost Shockwave and `+SHIELD` burst; fixed to `status.clear_debuffs()`.
2. **Scene-Exit Prompt Null Tree Guard (`hud.gd`):** Guarded `_update_floating_prompt_pos()` with `if not is_inside_tree(): return` when interactable areas exit during scene teardown.
3. **Freed Lambda Warning (`treasure_chest.gd`):** Replaced inline tween lambda with bound methods `_finish_empty_gold_chest` and `_hide_glow_light`.

---

## Previous Release Verification (v4.1.0)

| Check | Command / Tool | Status | Result |
|---|---|---|---|
| Static Scene/Resource Integrity | `check_godot_project.py "d:\dungeon game"` | **VERIFIED PASS** | Exit 0, `0 errors, 0 warnings in 483 files checked` |
| GDScript Full Compilation | `check_scripts_compile.gd` (with autoloads) | **VERIFIED PASS** | Exit 0, `scripts checked: 81, broken: 0` |
| Audio Bus Verification | `check_audio_buses.gd` | **VERIFIED PASS** | Exit 0, `0 unknown bus references` (`Master, Music, SFX, Ambience, UI`) |
| v4.1 Unit & Integration Suite | `tests/test_suite.tscn` | **VERIFIED PASS** | Exit 0, **`201 passed, 0 failed`**, `0` script errors (verifies 0 Lore Books, hidden Campaign `GoalCard`, exact 7-button Android combat cluster, `Easy/Hard/Hell` scaling, Eldrin 10% Gear Shop discount, Shrine Teleport Map mode, Boss Rush 0 HP retry fix, hidden Boss Rush Minimap, dedicated `BOSS RUSH CHAMPION!` screen w/ `Jinsu J` credit, plus all core dungeon/combat/save checks) |
| 7-Act Desktop E2E Playthrough | `tests/test_desktop_e2e.tscn` | **VERIFIED PASS** | Exit 0, **`45 passed, 0 failed`**, `0` script errors (verifies Final Boss Door Cheese Exploit 100% blocked outside sealed `door_11_12`, 0 Lore Books, all 5 Sub-Bosses unsealing Final Gate, Obsidian Warden → Escape Portal → Dawn Ending crediting `Jinsu J`, Save v5 reload, and New Game+ 1) |
| Live Vulkan Forward+ GPU Visual QA | `tools/visual_qa.tscn` (`qa_v41_01..08.png`) | **VERIFIED PASS** | 8 live RTX 3050 renders inspected (Main Menu `EASY/HARD/HELL`, Clean Windows HUD, Multi-Tone Legendary & Rare Armors/Swords with Eldrin 10% OFF, `SHRINE TELEPORT MAP` with pulsing real Waystones & distinct Mint Guide dots, Live Android Boss Rush with colorful Forge Golem & 7-button frosted glass controls, `BOSS RUSH CHAMPION!` + Campaign `Jinsu J` Victory cards). **Measured Performance:** `DrawCalls=403`, `StaticRAM=198.6 MB`, `LiveEnemies=2` at spawn. |

### Visual QA Defects Caught & Fixed During v4.1.0 Inspection
1. **Gradient Header Label Lookup (`full_map_overlay.gd`, `menus_overlay.gd`):** `find_child("*", true, false) as Label` matched the gradient `TextureRect` first; switched to `find_children("*", "Label", true, false)` so `SHRINE TELEPORT MAP` and `BOSS RUSH CHAMPION!` titles render accurately.
2. **Spawn Frame-0 Camera Holder Distance (`player_controller.gd`, `boss_rush_controller.gd`):** Initialized `CameraShakeHolder.position.z = 6.4` (instead of `0.0`), increased `SpringArm3D` helmet hide threshold to `hit_len < 1.95`, and moved Boss Rush player spawn to `z = 5.0` — verified crisp unobstructed Boss Rush arena view in `qa_v41_05_boss_rush_android.png`.
3. **Indoor Metallic Armor Brightness (`equipment_system.gd`):** Tuned metallic (`0.40–0.46`) and roughness (`0.30–0.34`) so Rare Cobalt, Epic Amethyst, and Legendary Royal Gold Armors shine vividly under dungeon lighting without darkening.

---

## Previous Release Verification (v4.0.0)

| Check | Command / Tool | Status | Result |
|---|---|---|---|
| Godot Asset & Class Cache Import | `Godot_v4.8-stable_win64_console.exe --headless --import --quit` | **VERIFIED PASS** | Exit 0 (`IconRegistry`, `LoadingOverlay`, 33 `.svg` icons in `assets/icons/`, all models/shaders imported cleanly) |
| Static Scene/Resource Integrity | `check_godot_project.py "d:\dungeon game"` | **VERIFIED PASS** | Exit 0, `0 errors, 0 warnings in 483 files checked` |
| GDScript Full Compilation | `check_scripts_compile.gd` (with autoloads) | **VERIFIED PASS** | Exit 0, `scripts checked: 81, broken: 0` |
| Audio Bus Verification | `check_audio_buses.gd` | **VERIFIED PASS** | Exit 0, `0 unknown bus references` (`Master, Music, SFX, Ambience, UI`) |
| v4.0 Unit & Integration Suite | `tests/test_suite.tscn` | **VERIFIED PASS** | Exit 0, **`187 passed, 0 failed`**, `0` script errors (4 Swords, 4 Armors, 3 Potions max 10, 8 Gold/Potion quests with NPC auto-unlock & HUD badge claim, 5-Sub-Boss gate on `door_11_12`, 33 SVG icons in `IconRegistry`, Gold Chest `chest_gold_lid` + 2.2m radius, rebalanced Poison + Health Potion cure, MultiMesh + lazy room culling, Save v5 migration, strict Desktop vs. Android separation, EndingSequence) |
| 7-Act Desktop E2E Playthrough | `tests/test_desktop_e2e.tscn` | **VERIFIED PASS** | Exit 0, **`44 passed, 0 failed`**, `0` script errors (Full 5-Sub-Boss → Final Boss Gate unlock → Obsidian Warden → Escape Portal → Dawn Cutscene → Save v5 reload → New Game+ 1) |
| Live Vulkan Forward+ GPU Visual QA | `tools/visual_qa.tscn` (`qa_v40_01..06.png`) | **VERIFIED PASS** | 6 live RTX 3050 renders inspected (Windows & Android HUD, Gamified 3D Gear & Shop with head-to-toe Hero Preview and zero weapon stat bars, Quest Claim Modal, 52-room Full Map with green defeated boss checkmark & Final Boss lock). **Measured Performance:** `DrawCalls=400`, `StaticRAM=195.7 MB`, `Nodes=4218`, `LiveEnemies=2` at spawn. |

### Visual QA Polishes Caught & Verified in v4.0.0
1. **3D Hero Preview Framing (`scripts/ui/menus_overlay.gd`):** First pass slightly cropped the helmet tip/boots (`z = 2.75`); pulled preview camera back to `Vector3(0.0, 1.25, 3.65)` (`fov = 42.0`, looking at `0, 1.05, 0`) and re-verified clean head-to-toe framing in both `qa_v40_02_win_gear.png` and `qa_v40_06_android_gear.png`.
2. **Full Map Entrance Label Spacing (`scripts/ui/full_map_overlay.gd`):** Nudged `"ENTRANCE"` from `Vector2(7.8, 1.8)` to `Vector2(9.2, 2.2)` and re-verified crisp separation from `"YOU"` in `qa_v40_04_win_map.png`.

---

## Previous Release Verification (v3.2.0 Clean & Simple Edition)

| Check | Command / Tool | Status | Result |
|---|---|---|---|
| Static Scene/Resource Integrity | `check_godot_project.py "d:\dungeon game"` | **VERIFIED PASS** | Exit 0, `0 errors, 0 warnings in 446 files checked` |
| GDScript Full Compilation | `check_scripts_compile.gd` (with autoloads) | **VERIFIED PASS** | Exit 0, `scripts checked: 79, broken: 0` |
| Audio Bus Verification | `check_audio_buses.gd` | **VERIFIED PASS** | Exit 0, `0 unknown bus references` (`Master, Music, SFX, Ambience, UI`) |
| v3.2 Unit & Integration Suite | `tests/test_suite.tscn` | **VERIFIED PASS** | Exit 0, **`211 passed, 0 failed`**, `0` script errors (verifies clean HUD without Style/Overdrive/Achievement spam, 1-line `GoalCard`, always-visible 52-room `FullMapOverlay`, clean Pause Menu with `Gear & Potions` + `Dungeon Map` and no `Hero Book`, 4-button Gold Shrine, Android `MAP/GEAR/PAUSE` without `HERO/ULT`, strict Desktop vs. Android separation, combat wake-up & hyper-armor, EndingSequence, and all 52 rooms / 6 bosses) |
| 7-Act Desktop E2E Playthrough | `tests/test_desktop_e2e.tscn` | **VERIFIED PASS** | Exit 0, **`51 passed, 0 failed`**, `0` script errors |
| Live Vulkan Forward+ GPU Visual QA | `tools/visual_qa.tscn` (`qa_v32_01..08.png`) | **VERIFIED PASS** | 8 live RTX 3050 renders inspected (Desktop & Android clean HUD, always-visible 52-room Full Map, simple Gear & Potions screen, 4-button Gold Shrine, Pause Menu); fixed Android Minimap/Goal gap & Full Map `ENTRANCE` label placement and re-verified |

---

## Previous Release Verification (v3.1.0)

## 1. Automated Static, Compile, Audio, Unit & 7-Act E2E Tests

| Check | Command / Tool | Status | Result |
|---|---|---|---|
| Godot Asset & Class Cache Import | `Godot_v4.8-stable_win64_console.exe --headless --import --quit` | **VERIFIED PASS** | Exit 0 (`FullMapOverlay`, `EndingSequence`, all curated KayKit GLB/GLTFs, 23 Sculta GLBs, 11 `.gdshader`s registered) |
| Static Scene/Resource Integrity | `check_godot_project.py "d:\dungeon game"` | **VERIFIED PASS** | Exit 0, `0 errors, 0 warnings in 446 files checked` |
| GDScript Full Compilation | `check_scripts_compile.gd` (with autoloads) | **VERIFIED PASS** | Exit 0, `scripts checked: 79, broken: 0` |
| Audio Bus Verification | `check_audio_buses.gd` | **VERIFIED PASS** | Exit 0, `0 unknown bus references` (`Master, Music, SFX, Ambience, UI`) |
| v3.1 Unit & Integration Suite | `tests/test_suite.tscn` | **VERIFIED PASS** | Exit 0, **`206 passed, 0 failed`**, `0` script errors (52 rooms, 58 doors, 7 waystones, 0 overlaps, 100% reachability & returnability, pacing, BFS Wayfinder routing, `FullMapOverlay`, strict Desktop vs. Android Settings/Prompt separation, sleeping enemy wake-up on hit & post-stagger hyper-armor with Perfect Parry bypass, `EndingSequence` Normal vs. True 6-Boss `S+` grading, 10 weapons, 6 consumables, 21 armor pieces/7 sets, 6 runes, 18 skill nodes, 16 quests, 4 NPCs, 20 lore tomes, 20 bestiary species, 20 Feats of Valor, Combo Style `D→SSS` & Overdrive, Alchemy & `+1..+5` Tempering, Familiar stances, Save `v1→v4` migration + `.bak` recovery, multi-res UI enclosure `1280x720`/`1536x648`/`1600x720`, 6 bosses, 5-biome Endless Abyss, 6-Boss Rush) |
| 7-Act Desktop E2E Playthrough | `tests/test_desktop_e2e.tscn` | **VERIFIED PASS** | Exit 0, **`50 passed, 0 failed`**, `0` script errors (Full playthrough through Acts I–VII, all 6 Bosses, all 4 Hub NPCs, Waystone Fast Travel, Alchemy, Tempering, Familiar stance switching, Overdrive, 6-Tab Hero Book, Obsidian Warden → Escape Portal → Cinematic Dawn `EndingSequence` → True 6-Boss Epilogue Card → `Keep Exploring` free-roam restoration, Save v4 reload verifying all 6 boss flags + temper + familiar + achievements, and New Game+ 1 transition) |

## 2. Live Desktop Vulkan 1.4.341 Forward+ Ultra Visual QA (RTX 3050)

All 10 v3.1.0 live GPU renders saved in `tools/renders/qa_v31_01..10.png` and visually inspected:
1. `qa_v31_01_desktop_main_menu.png` — Windows Edition Main Menu with live 3D Knight & Portal diorama, gradient left backdrop, short punchy buttons (`Continue`, `Play Campaign`, `Endless Abyss`, `Boss Rush`, `New Game+`, `Settings`, `Credits`, `Exit Game`). Zero clipping. **VERIFIED PASS**
2. `qa_v31_02_desktop_gameplay_hud.png` — Desktop Gameplay HUD showing wider anti-zoom camera, glowing 3D Floor Guide Chevron pointing toward the north door, upgraded Minimap (`Act I • [M] Map`, corridors, player facing triangle, Waystone diamond, Gold Goal ring), 2-line Wayfinder Guide Card (`GOAL: Get Bronze Key / Go North -> Guard Barracks`), `RANK S` Overdrive card, `[E] Talk to Hunter Vex` pill, 4-skill bar, and crisp single-line Desktop controls hint. **VERIFIED PASS**
3. `qa_v31_03_desktop_full_map.png` — Full-Screen `DUNGEON MAP — 7 ACTS` overlay (`[M]`) with gradient header, active Wayfinder direction subtitle, corridor links, Waystones, Boss red marker, Gold Goal star, and color legend. **VERIFIED PASS**
4. `qa_v31_04_desktop_hero_book.png` — `HERO BOOK` (`Skills` tab) with gradient header, simplified short all-ages English across *Vanguard*, *Pyromancer*, and *Frostblade* columns, and crisp readable spacing. **VERIFIED PASS**
5. `qa_v31_05_desktop_settings.png` — Desktop `SETTINGS` modal (`Mouse Speed`, `Graphics: Ultra`, `Button Prompts: Auto`, `Show FPS Counter [F3]`, `KEYBOARD CONTROLS`, `Reset Keys`). Zero mention of Touch or Android. **VERIFIED PASS**
6. `qa_v31_06_android_main_menu.png` — Android Edition Main Menu preview (`Android Edition` subtitle, larger touch-friendly buttons, no `Exit Game` button). **VERIFIED PASS**
7. `qa_v31_07_android_gameplay_touch.png` — Android Gameplay preview showing top utility buttons (`MAP`, `HERO`, `BAG`, `MENU`) cleanly left of the Minimap (`Act I • Tap Map`), Wayfinder Guide & Overdrive panels cleanly above the mid-right skill row (`ULT`, `LOCK`, `S4..S1`) and right-hand combat arc (`ATK`, `HVY`, `GUARD`, `HEAL`, `ROLL`, `JUMP`, `USE`, `SWAP`), bottom-left thumbstick, and clickable bottom-center `"Tap to Talk to Hunter Vex"` button. Zero overlap, zero Desktop key prompts. **VERIFIED PASS**
8. `qa_v31_08_android_settings.png` — Android `SETTINGS` modal (`Camera Look Speed`, `Graphics: Balanced`, `Reduce Bright Flashes`, `Save & Close`). Zero mention of Keyboard, Mouse, `[F3]`, or Controller prompts. **VERIFIED PASS**
9. `qa_v31_09_ending_dawn_cutscene.png` — HUD-free 3D Golden Dawn Ascension Cutscene with golden light ring and particles around Alden in front of the glowing Escape Portal + bottom-right `Skip >>` button. **VERIFIED PASS**
10. `qa_v31_10_ending_true_legend.png` — Balanced final epilogue card displaying `★ FINAL HERO GRADE: S+ ★`, `SOVEREIGN OF THE SEVEN VAULTS`, heartfelt 2-line tribute, centered playthrough stats (`Bosses Beaten: 6 / 6`), and `Keep Exploring` / `New Game+` / `Main Menu` buttons. **VERIFIED PASS**

### Defects Caught & Fixed During v3.1.0 QA
1. **Override Signature Mismatch (`crypt_crossbowman.gd`):** `check_scripts_compile.gd` caught `CryptCrossbowman.apply_stagger()` needing the new `force_stagger: bool = false` parameter from `EnemyBase`; updated cleanly and verified `79/79` scripts compile with `0` errors.
2. **Test Helper Subtype Order (`tests/test_suite.gd`):** `OptionButton` inherits from `Button`, so `_collect_control_texts()` matched `Button` before `OptionButton`; reordered to inspect `OptionButton` items first (`206/206` passed).
3. **Ending Cutscene HUD Visibility & Card Balance:** First visual pass of `qa_v31_09` & `qa_v31_10` showed the HUD remaining visible behind the Dawn Cutscene and extra blank vertical space above Slide 2 stats; updated `GameSession` to hide `GameHUD` during the ending (and restore it on `Keep Exploring`) and balanced `EndingSequence` Slide 2 layout, then re-captured and verified both renders.

## 3. Standalone Export & Smoke Verification

| Platform | Output File | Size | Export Status | Runtime Verification |
|---|---|---|---|---|
| **Windows 64-bit Release (Forward+)** | `builds/desktop/DungeonEscape_Windows.exe` | **140.0 MB** (`146,769,192 B`) | **VERIFIED PASS** (`EXIT=0`) | **VERIFIED PASS** — Standalone `.exe` launch (`--headless --quit-after 90`, `EXIT=0`, 0 errors) |
| **Android arm64-v8a Debug APK (Mobile)** | `builds/android/DungeonEscape_Android.apk` | **66.4 MB** (`69,586,702 B`) | **VERIFIED PASS** (`EXIT=0`, aligned & signed via `apksigner`) | **NOT TESTED ON PHYSICAL ANDROID DEVICE** — Dual-renderer Forward+ runtime guards, Android settings/prompt separation, and zero-overlap touch UI verified via automated tests & live Android preview renders on Desktop; ready for sideload testing on physical Android hardware. |
