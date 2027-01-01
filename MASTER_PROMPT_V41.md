# MASTER UPGRADE PROMPT — DUNGEON ESCAPE v4.1
## Pro Bug Hunter • Mobile & PC UX Designer • Combat Designer • 3D Technical Artist • Code Optimizer

> **Workspace:** `d:\dungeon game` (100% project-local — never write outside this directory)  
> **Engine:** Godot `4.8-stable` (`D:\Program Files\Godot\Godot_v4.8-stable_win64_console.exe`)  
> **Targets:** Separate **Windows Desktop** (`builds/desktop/DungeonEscape_Windows.exe`) & **Android** (`builds/android/DungeonEscape_Android.apk`) releases  
> **Repository:** `https://github.com/jinsu-2005/Dungeon-Escape` (`main`, clean modular commits)  
> **Game Developer Credit:** **Jinsu J**

---

## MISSION STATEMENT

Audit and overhaul **Dungeon Escape** to **AAA-polish mobile & desktop quality** from the combined perspective of:
1. **Professional Bug Hunter** — crush every exploit, input conflict, camera clip, UI overlap, and broken map teleport found in live PC & Android playtesting.
2. **Mobile & PC Game UX Designer** — replace the cluttered 13-button Android screen with a clean, semi-transparent, Genshin/ARPG-grade thumb layout, remove all text clutter, and make every screen fit 16:9 and 20:9 phones cleanly.
3. **Combat & Balance Designer** — overhaul all 4 Hero Abilities so they feel impactful, responsive, and scale with equipped Swords; add **Easy / Hard / Hell** difficulty modes across **Campaign, Boss Rush, and Endless Abyss**.
4. **3D Technical Artist & Graphic Designer** — replace flat monochrome "plastic blob" armor/sword/boss overrides with rich, layered, multi-tone fantasy materials that preserve KayKit mesh & texture detail.
5. **Code Quality & Performance Optimizer** — keep 0 compile errors, 0 project errors, high FPS and low heat on Android & PC, clean typed GDScript 2.0, and full automated + live GPU visual QA.

---

## PILLAR 1 — CRITICAL BUG HUNTS & EXPLOIT FIXES

### 1.1 Stop Attacking / Killing Bosses & Enemies Through Closed Doors or Walls
- **Bug:** Standing outside the sealed Final Boss door (`door_11_12`) lets melee hits, Spin, Aegis Shockwave, Fireball, and the Familiar damage and defeat *The Obsidian Warden* through the locked door.
- **Required Fix:**
  - Add a world-geometry raycast check (`collision_mask = 1`, blocking walls & closed doors) in `PlayerController` melee hits, `_aoe_damage_enemies()`, Shadow Dash Strike, and `ArcaneFamiliar` attacks.
  - Require unobstructed line-of-sight (or player presence inside the boss's room) before any Boss (`ObsidianWarden`, `CryptNecrolord`, `FrostLichSovereign`, `InfernalForgeGolem`, `BlightedMatriarch`, `AstralSeraph`) can wake up or take damage.

### 1.2 Fix Android "Tap Anywhere Attacks" Bug
- **Bug:** On Android, touching empty screen space to rotate the 360° camera triggers Godot's mouse-from-touch emulation (`MOUSE_BUTTON_LEFT`), causing Alden to swing his sword every time the player touches the screen.
- **Required Fix:**
  - In `PlayerController`, ignore mouse-button attack/block inputs when `SaveManager.is_touch_enabled()` (or filter out emulated mouse events from touch) so **ONLY** the dedicated Touch Attack button triggers `try_attack()`.
  - Ensure `TouchControls` cleanly separates left-side joystick touches, right-side button touches, and open-screen 360° camera drag touches with zero bleed-through.

### 1.3 Fix 360° Android Touch Camera & Camera-Inside-Head Clipping
- **Bug:** Rotating camera near walls collapses `SpringArm3D` inside Alden's hollow helmet/head; finger swipe camera rotation feels stiff and jerky.
- **Required Fix:**
  - Upgrade touch 360° look in `TouchControls` + `PlayerController`: full-screen right/center multi-touch camera drag with smooth exponential damping, responsive horizontal 360° yaw + comfortable vertical pitch (`-46°` to `+12°`), clean sensitivity scaling, and zero interference with UI buttons.
  - Add near-camera anti-clip protection: raise `SpringArm3D` collision margin & smooth pullback, keep camera slightly above/behind head on wall compression, and softly hide/fade Alden's head/body mesh only if camera distance ever compresses below `1.15m` so the player NEVER sees inside the character model.

### 1.4 Fix Boss Rush Respawn 0 HP Bug, Overlapping Boss Banner & Useless Minimap
- **Bug:** Retrying Boss Rush can start Round 1 with `0 / 167 HP`; the `BOSS RUSH — ROUND 1/6` banner overlaps the Boss Health Bar; Boss Rush shows an empty circular `Tap Map` minimap.
- **Required Fix:**
  - Restore full HP/Stamina/Mana cleanly before spawning Round 1 on every Boss Rush start & retry.
  - Never overlap the Room/Round Banner with the Boss Health Bar (hide or compact the round title inside the boss bar header when a boss is active).
  - Hide the Minimap (and Android `Map` top icon) during Boss Rush & show only a clean compact `Boss X/6 • 00s` pill in the top-right.

### 1.5 Fix Boss Hit-Flash / Burn Silhouette Bug
- **Bug:** During hit-flash or Burn aura on Android Mobile Vulkan, bosses like *Infernal Forge Golem* flash into a flat peach/white cutout silhouette.
- **Required Fix:**
  - Replace full `material_override` white-flash swaps in `EnemyBase` with clean non-destructive emissive pulse (preserving multi-part materials & textures without washing out the mesh).

---

## PILLAR 2 — PRO ANDROID CONTROLS & CLEAN HUD OVERHAUL

### 2.1 Strip 13-Button Android Clutter Down to 7 Sleek, Transparent Pro Controls
- **Design Benchmark:** Genshin Impact / Honkai / Diablo Immortal ergonomic mobile HUD.
- **Remove from Android HUD:** `Heavy`, `Guard`, `Dodge`, `Interact/Use` icon (we already have the big centered `"Tap to ..."` pill!), `Swap Weapon`, and `Lock-On` buttons.
- **Keep ONLY 7 Clean, Properly Sized, Semi-Transparent Glass Controls (Right Side):**
  1. **Large Primary Attack Button (`104×104` px, bottom-right anchor):** Sleek dark frosted glass (`alpha ~0.58`) with glowing crimson-gold ring, crisp large sword icon (`54px`), and subtle scale-pulse feedback on press.
  2. **Medium Jump Button (`72×72` px, cleanly positioned right above-right of Attack):** Frosted dark glass with emerald ring and crisp upward arrow icon.
  3. **4 Ability Buttons (`64×64` px each, arranged in a smooth ergonomic arc around Attack — Spin, Fireball, Shield, Dash):** Frosted dark glass (`alpha ~0.56`) with crisp color-coded rim (Gold / Flame / Cyan / Violet), clear SVG icon (`34px`), and clean dark cooldown sweep/number when cooling down.
  4. **Quick Health Potion Button (`60×60` px, tucked neatly to the lower-left of the arc):** Frosted glass with ruby rim, potion SVG icon, and clean crisp count badge (`x10`).
- **Left Side:** Clean semi-transparent **Virtual Joystick** (soft translucent ring & thumb knob, auto-sprint on outer push).
- **Top Bar (Android):** Clean semi-transparent 4-icon bar (`Map`, `Gear`, `Quest + gold badge`, `Pause`) sized cleanly for fingers (`50×50` px) with zero overlap against the Minimap.
- **Android Gear & Shop Modal Fix:** Ensure the entire **Gear & Shop** screen (including the full bottom Potions `Use` / `+Buy` buttons) fits 100% cleanly on wide 20:9 phones with zero bottom clipping.

### 2.2 Cleanse All Unwanted HUD Text & Clutter (PC + Android)
- **Remove the right-side yellow `Goal: ...` box** under the Minimap on both PC & Android (keep the active objective inside the Full Map header when the player opens the map!).
- **Fix the overflowing Keys text under the HP Bar:** Replace the long scrolling key names (`Bronze, Crypt, Rime, Foundry, Glacial, Abyssal, Mire...`) inside the top-left HP box with a clean compact **`Key Icon × N`** counter (showing count of owned keys cleanly without stretching the HP panel).
- **Remove all 20 Lore Book Pedestals (`LoreTomePedestal`)** from dungeon rooms — zero `[E] Read V. Better Gear` / `[E] Read X. Ice Pillars` reading interruptions.
- **Silence Toast Spam:** Deduplicate toasts, drop verbose tip toasts (`"Find or buy Rare, Epic & Legendary Swords!"`), and stop duplicating locked-door messages to the left side when the bottom pill already shows them.
- **Eldrin the Merchant:** Talking to Eldrin opens the clean **Gear & Shop** modal directly (with a cheerful **10% Eldrin Discount** while browsing through him!) — removing the broken, horizontally clipped legacy shop panel completely.

---

## PILLAR 3 — HIGH-IMPACT HERO ABILITIES (DAMAGE + FEEL + CONTROL)

Scale all 4 Abilities with **Equipped Sword Damage** (`Common → Rare → Epic → Legendary`) + Shrine Attack upgrades so every sword upgrade supercharges your abilities, with snappy feel & smart auto-aim:

| Skill | Icon & Color | Upgraded Behavior & Feel |
|---|---|---|
| **1. Cyclone Spin** | Gold Spin | **Full movement control while spinning!** Hits **2× rapidly** in a wide `4.6m` radius (`~2.4×` sword DMG total), strong knockback + brief stagger, golden cyclone slash ring VFX. |
| **2. Meteor Fireball** | Flame Orb | **Smart auto-aim** toward the nearest visible enemy in front; launches a fast blazing meteor that explodes in a **`4.0m` AoE blast** (`~2.8×` sword DMG + heavy Burn) with punchy explosion VFX. |
| **3. Aegis Frost-Nova** | Cyan Shield | Grants a scaling **35% Max HP Absorb Shield**, **instantly cures Poison & Burn**, and unleashes a **`5.5m` Frost Shockwave** (`~2.0×` sword DMG + slows/stuns nearby enemies). |
| **4. Phantom Dash Strike** | Violet Dash | **Smart auto-target blink** toward the nearest visible enemy within `10m` (no walls in between!), slicing through with a **guaranteed Critical Strike (`~3.2×` sword DMG)**, i-frames during dash, and **35% cooldown refund on kill**! |

---

## PILLAR 4 — MULTI-TONE 3D GRAPHICS (ARMORS, SWORDS & ALL 6 BOSSES)

### 4.1 Layered Multi-Color Hero Armors & Distinct Swords (NO Solid Plastic Blobs!)
Preserve KayKit's original surface textures & armor seam details (`albedo_texture`), applying **part-by-part contrasting fantasy palettes** (Plate Armor vs. Helmet vs. Cape vs. Accent) with clean metallic PBR shading and ZERO muddy full-body glow:
- **Common Armor:** Brushed Silver-Steel Plate + **Classic Crimson Cape**.
- **Rare Armor:** Royal Cobalt-Steel Plate + **Crisp Frost-White Cape** + silver trim.
- **Epic Armor:** Deep Obsidian-Violet Plate + **Royal Amethyst & Gold-Sheen Cape** + subtle dark-metal luster.
- **Legendary Armor:** Regal **Polished Paladin Gold & Ivory-Silver Plate** + **Deep Royal Crimson Cape** (high-contrast royal paladin look — zero yellow-cheese blob!).
- **Swords:** Preserve metallic hilt/guard textures and distinct blade geometry (`1H_Sword` / `2H_Sword` / shield combos) with subtle crisp steel/sapphire/amethyst/sun-gold blade finish instead of opaque unshaded glowsticks.

### 4.2 Colorful, Layered Multi-Part Materials for All 6 Bosses
Stop overwriting every mesh on a boss with one single flat `material_override`! Preserve textures and tint **by mesh role** (Skull/Bones vs. Robes/Armor vs. Cape/Cloak vs. Weapon/Crown vs. Glowing Eyes):
1. **The Crypt Necrolord:** Pale Ivory Bones + Midnight-Emerald Necro Robes + Bright Toxic-Lime Eyes & Arcane Staff.
2. **The Frost Lich Sovereign:** Frost-White Bones + Deep Sapphire-Teal Glacial Robes + Shimmering Ice-Cyan Crown & Scepter.
3. **The Infernal Forge Golem:** Dark Volcanic Charcoal Iron + Molten-Orange Cracks/Core & Blazing Eyes + Burnished Bronze-Copper Hammer.
4. **The Blighted Matriarch:** Swamp-Sage Hood & Pale Cloak Trim + Rich Toxic-Purple & Emerald Robes + Glowing Acid-Green Lantern/Staff.
5. **The Astral Seraph:** Pearl-Ivory & Polished Gold Plate + Cosmic Deep-Indigo Cape + Radiant Starlight Cyan/Gold Wings & Greatspear.
6. **The Obsidian Warden (Final Boss):** Matte Volcanic Black Obsidian Plate + Fiery Royal Crimson-Gold Cape + Blazing Molten-Gold Crown, Eyes & Runic Greathammer.

---

## PILLAR 5 — SHRINE-BASED MAP TELEPORTATION

- **Remove the long scrolling list of `"Travel to Act I / II / III..."` buttons** from the Shrine Sanctuary popup.
- Add **ONE clear `Teleport (Open Map)` button** inside the Shrine Sanctuary popup (alongside the 4 clean Gold Upgrade / Potion buttons).
- Clicking `Teleport` opens `FullMapOverlay` in **Teleport Mode**:
  - Highlights ONLY your **7 real awakened Waystone Shrines** (`01, 07, 11, 24, 35, 43, 51`) with bright pulsing cyan teleport rings and `"Click / Tap Shrine to Teleport"`.
  - Clicking any unlocked Shrine teleports you instantly with a crisp portal burst & sound.
- **Fix the 4 fake cyan map squares:** Give the 4 NPC Guide rest rooms (`room_17`, `room_27`, `room_38`, `room_46`) a distinct warm **Guide Icon** (not a cyan Shrine diamond!), so every cyan diamond on the map is 100% guaranteed to be a working Waystone Shrine.
- Opening the regular Map (`[M]` / `Map` icon) while exploring is strictly for navigation & room info (clean RPG fast-travel from Shrines!).

---

## PILLAR 6 — DIFFICULTY MODES (`EASY` / `HARD` / `HELL`) FOR ALL MODES

- Add a clean, visual 3-pill Difficulty Selector (**`Easy`** • **`Hard`** • **`Hell`**) accessible on the Main Menu (or mode launch popup) applying across **Normal Dungeon**, **Boss Rush**, and **Endless Abyss**, saved in `SaveManager` / `GameManager`:
  - **Easy** *(Emerald badge)* — Chill & fun: `0.70×` enemy HP, `0.65×` enemy damage, `+25%` Gold drops.
  - **Hard** *(Amber badge, default)* — Classic balanced adventure: `1.00×` enemy HP & damage, `1.00×` Gold.
  - **Hell** *(Crimson Skull badge)* — Brutal challenge: `1.65×` enemy HP, `1.55×` enemy damage, `+15%` enemy attack/move speed, `+50%` Gold + special **`HELL CONQUEROR`** badge on Victory & Boss Rush medals!
- Clean up the leftover `"Bonus Chests & Runes"` text in Endless Abyss → `"Bonus Chests & Gold"`.

---

## PILLAR 7 — ULTRA-SHORT QUEST COPY, PLAYFUL VICTORY ENDINGS & DEVELOPER CREDIT (`Jinsu J`)

### 7.1 Ultra-Short, Friendly Quest & NPC Text
- Cut every NPC dialogue & quest card down to **3–6 simple words** (zero paragraphs, zero repeated bottom tip walls):
  - Example: `Hunt 6 Monsters (6/6)` • `+120 G  +2 Heal` • `[Claim]`
  - Example: `Beat Forge Golem (0/1)` • `+400 G  +2 Shield` • `[Active]`
  - Friendly 1-liner NPC greeting (`"Ready for loot, hero?"`).

### 7.2 Dedicated Playful Boss Rush Victory & Joyful Campaign Ending + `Jinsu J` Credit
- **Fix Boss Rush Victory Bug:** Give Boss Rush its own cheerful, celebratory **`BOSS RUSH CHAMPION!`** victory popup (NO `"Dungeon Escaped"` / `"New Game+"` copy!) showing:
  - Playful celebration line (*"All 6 bosses crushed in 69s! You're an absolute legend!"*), Difficulty badge (`Easy / Hard / Hell`), Medal (`Bronze / Silver / Gold / Mythic`), `Play Again` & `Main Menu`.
  - Proud footer credit: **`Game Developer: Jinsu J`**.
- **Normal Dungeon Victory (`EndingSequence`):** Keep the Dawn Ascension cutscene crisp and give the final epilogue card a joyful, friendly, upbeat celebration message with your Hero Grade, Difficulty badge, and **`Created by Jinsu J — Thank you for playing!`**.
- **Main Menu Credits:** Feature **`Game Developer: Jinsu J`** prominently at the top of Credits.

---

## PILLAR 8 — VERIFICATION, GIT WORKFLOW & DUAL RELEASES

1. **Zero Regressions:** Run `check_godot_project.py` (0 errors/warnings), `check_scripts_compile.gd` (0 broken), `check_audio_buses.gd` (0 unknown), updated `tests/test_suite.tscn`, and `tests/test_desktop_e2e.tscn` (100% pass).
2. **Live Vulkan GPU Visual QA (`tools/visual_qa.tscn`):** Capture and inspect live renders of:
   - Multi-tone Knight Armors & Swords (Common/Rare/Epic/Legendary) — zero plastic blobs!
   - Colorful multi-part Bosses (Necrolord, Forge Golem, Obsidian Warden) — zero flat cutouts!
   - New **7-button transparent Android HUD** on wide 20:9 phone aspect (`1600×720`) + Android Gear & Shop with zero clipping!
   - Shrine Teleport Map Mode (7 real Waystones highlighted, 4 NPC hubs distinct)!
   - Boss Rush & Campaign playful Victory cards showing **`Game Developer: Jinsu J`** & Difficulty badge!
3. **Clean Modular GitHub Commits:** Push all changes in logical feature commits to `https://github.com/jinsu-2005/Dungeon-Escape` (`main`).
4. **Export & Verify Both Builds:**
   - Windows Release: `builds/desktop/DungeonEscape_Windows.exe` + headless smoke test (`EXIT=0`).
   - Android APK: `builds/android/DungeonEscape_Android.apk` (aligned & signed, `EXIT=0`).
