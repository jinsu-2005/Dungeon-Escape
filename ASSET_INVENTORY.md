# Dungeon Escape — Asset Inventory (v3.0.0 Verified)

All third-party packs reside in `downloads/` (`.gdignore`) and `raw_assets/` (`.gdignore`), verified for **CC0 1.0 Public Domain** licenses, curated into `assets/`, and verified via `Godot 4.8 --headless --import` (`0 errors`) and `check_godot_project.py` (`0 errors, 0 warnings in 442 files checked`).

## 1. Curated Free Third-Party Assets (CC0 1.0 Verified)

| Pack / Asset | Category | Creator | License | Local Curated Path |
|---|---|---|---|---|
| **KayKit: Adventurers 1.0** (`Knight.glb`, `Barbarian.glb`, `Mage.glb`, `Rogue_Hooded.glb`, `Rogue.glb`, swords, axes, shields including `shield_round_barbarian.gltf` & `shield_square_color.gltf`, daggers, staff, `crossbow_2handed.gltf`, `crossbow_1handed.gltf`, `wand.gltf`, `spellbook_closed.gltf`, `smokebomb.gltf`, `shield_spikes_color.gltf`, `quiver.gltf`, `arrow.gltf`) | Characters & Weapons | Kay Lousberg | CC0 1.0 | `assets/models/characters/`, `assets/models/weapons/` |
| **KayKit: Skeletons 1.0** (`Skeleton_Warrior.glb`, `Skeleton_Rogue.glb`, `Skeleton_Mage.glb`, `Skeleton_Minion.glb` + skeleton weapons) | Monsters & Weapons | Kay Lousberg | CC0 1.0 | `assets/models/characters/`, `assets/models/weapons/` |
| **KayKit: Dungeon Remastered 1.0** (modular walls, floors, arches, pillars, stairs, banners, chests, barrels, shelves, kegs, keys, coins, potions) | Modular Dungeon & Props | Kay Lousberg | CC0 1.0 | `assets/models/dungeon/`, `assets/models/props/` |
| **KayKit: Halloween Bits 1.0** (`coffin`, `coffin_decorated`, `crypt`, `grave_A`, `gravestone`, `lantern_standing`, `lantern_hanging`, `bench_decorated`, `skull`, `bone_A`, `tree_dead_large_decorated`, `tree_dead_medium`, `ribcage`, `shrine_candles`, `plaque_candles`, `candle_triple`, `post_skull`, `fence_gate`) | Crypt, Mire & Astral Props | Kay Lousberg | CC0 1.0 | `assets/models/props/` |
| **Poly Haven 1K Stone PBR Maps** (`medieval_blocks`, `castle_slates`, `cobblestone` Diff/Nor/Rough) | PBR Stone Textures | Poly Haven | CC0 1.0 | `assets/textures/pbr/` |
| **Kenney RPG Audio + OGA RPG Sound Pack + Swishes + Monster Pack + UI SFX** (35 curated files) | Sound Effects | Kenney, Artisticdude, qubodup, LFA | CC0 1.0 | `assets/audio/sfx/` |
| **Dungeon Ambience & Dark Cavern Ambient** | Ambience Loops | OGA CC0 | CC0 1.0 | `assets/audio/ambience/` |
| **The Darkest Dungeon, Combat Theme A, Epic Boss Battle** | Adaptive Music Tracks | OGA CC0 / Juhani Junkala | CC0 1.0 | `assets/audio/music/` |

## 2. Procedurally Generated Sculta 3D Assets (23 Watertight GLBs)

All 23 models compiled via local `sculta 0.6.0 --scene`, visually inspected via 4-view studio PNG renders in `tools/renders/`, and imported cleanly in Godot 4.8:

| GLB Asset | Parts | Status | Intended Use |
|---|---|---|---|
| `assets/models/sculta/spike_trap.glb` | `trap_frame`, `iron_trim`, `spikes_plate` | WT=ok, NM=0 | Animated floor spike trap |
| `assets/models/sculta/pressure_plate.glb` | `plate_frame`, `plate_pad`, `rune_inlay` | WT=ok, NM=0 | Runic puzzle floor switch |
| `assets/models/sculta/upgrade_shrine.glb` | `shrine_base`, `shrine_iron`, `shrine_crystal` | WT=ok, NM=0 | Rest, Save & Upgrade Shrine |
| `assets/models/sculta/escape_portal.glb` | `portal_stone`, `portal_runes`, `portal_energy` | WT=ok, NM=0 | Boss Arena & Abyssal Descent Portal |
| `assets/models/sculta/dungeon_slime.glb` | `slime_body`, `slime_core`, `slime_eyes` | WT=ok, NM=0 | Corrosive Dungeon Slime enemy |
| `assets/models/sculta/warden_crown.glb` | `warden_crown`, `crown_gem` | WT=ok, NM=0 | Boss Crowns & Rune pickups |
| `assets/models/sculta/warden_greathammer.glb` | `hammer_shaft`, `hammer_head`, `hammer_runes` | WT=ok, NM=0 | Obsidian Warden Boss Greathammer |
| `assets/models/sculta/runic_lever.glb` | `lever_base`, `lever_arm` | WT=ok, NM=0 | Secret vault mechanical levers |
| `assets/models/sculta/fire_brazier.glb` | `brazier_iron`, `brazier_coals` | WT=ok, NM=0 | Standing iron fire braziers |
| `assets/models/sculta/necrolord_staff.glb` | `staff_body`, `staff_skull`, `staff_arcane` | WT=ok, NM=0 | Crypt Necrolord & Matriarch Staff |
| `assets/models/sculta/champion_brazier.glb` | `brazier_stone`, `brazier_gold`, `brazier_embers` | WT=ok, NM=0 | Hall of Champions 3-wave arena trigger |
| `assets/models/sculta/frost_crown_scepter.glb` | `scepter_silver`, `scepter_ice` | WT=ok, NM=0 | Act IV Frost Lich Sovereign Scepter |
| `assets/models/sculta/forge_golem_core.glb` | `maul_haft`, `maul_head`, `maul_furnace` | WT=ok, NM=0 | Act V Forge Golem & Vulcan's Mythic Maul |
| `assets/models/sculta/pendulum_scythe_trap.glb` | `arch_frame`, `pendulum_arm` | WT=ok, NM=0 | Act IV swinging overhead scythe trap |
| `assets/models/sculta/flame_jet_pillar.glb` | `vent_stone`, `vent_brass`, `vent_ember` | WT=ok, NM=0 | Act V timed Dwarven flame vent |
| `assets/models/sculta/crushing_piston_trap.glb` | `piston_frame`, `piston_head` | WT=ok, NM=0 | Act V industrial foundry crushing stamper |
| `assets/models/sculta/glacial_obelisk.glb` | `obelisk_plinth`, `obelisk_ice` | WT=ok, NM=0 | Act IV destructible cryo-spire & Lich tether |
| `assets/models/sculta/plague_cauldron.glb` | `cauldron_iron`, `cauldron_venom` | WT=ok, NM=0 | Act VI destructible healing Plague Cauldron |
| `assets/models/sculta/void_prism_laser.glb` | `prism_base`, `prism_gold`, `prism_crystal` | WT=ok, NM=0 | Act VII sweeping Void Prism Laser emitter |
| `assets/models/sculta/astral_greatspear.glb` | `spear_gold`, `spear_blade` | WT=ok, NM=0 | Act VII Astral Seraph & Player Mythic Greatspear |
| `assets/models/sculta/seraph_wings.glb` | `wing_frame`, `wing_feathers` | WT=ok, NM=0 | Act VII Astral Seraph celestial dorsal wings |
| `assets/models/sculta/waystone_teleporter.glb` | `waystone_stone`, `waystone_trim`, `waystone_crystal` | WT=ok, NM=0 | Shrine Hub Fast-Travel Waystone obelisk |
| `assets/models/sculta/spectral_familiar.glb` | `familiar_core`, `familiar_rings` | WT=ok, NM=0 | Orbiting Arcane Familiar Spirit Companion |

## 3. Original Dual-Renderer Shaders (11 `.gdshader` Files)
- `portal_vortex.gdshader` — Swirling animated escape/abyss rift energy.
- `lava_molten.gdshader` — Multi-octave flowing molten magma crust.
- `arcane_rune_glow.gdshader` — Pulsing fresnel cyan runic shrine crystal glow.
- `dissolve_death.gdshader` — Fiery ash dissolve shader on enemy death.
- `weapon_trail_ribbon.gdshader` — Additive swept slash ribbon for melee arcs.
- `glacial_ice.gdshader` — Crystalline cracked rime floor shader with animated frost shimmer.
- `forge_slag_conveyor.gdshader` — Scrolling industrial grate & molten slag belt shader.
- `status_aura.gdshader` — Additive fresnel elemental status effect aura shader.
- `toxic_mire.gdshader` — Bubbling emerald/chartreuse swamp mire shader for Act VI.
- `astral_starfield.gdshader` — Deep-indigo parallax twinkling starfield & gold Fresnel shader for Act VII.
- `screen_fx.gdshader` — Full-screen `canvas_item` post-FX overlay (damage vignette, low-HP heartbeat, golden Overdrive edge surge, parry/shatter flash).
