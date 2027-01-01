# Dungeon Escape — Game Design Document (v3.1.0 Dual-Platform & Cinematic Ending Edition)

## 1. High Concept & 7-Act Premise
**Dungeon Escape** (*Vaults of the Obsidian Warden — Blighted & Astral Edition*) is a 3D third-person dark-fantasy action-RPG dungeon crawler.

Cast into the subterranean **Sunken Vaults of Kael'Mor**, you play as **Alden, an Oathbound Knight** fighting across **seven interconnected Acts (52 handcrafted rooms)** to master elemental steel, Sovereign Overdrive, Alchemy, Weapon Tempering, and an orbiting Arcane Familiar; assist four surviving dungeon allies (*Relic Hunter Vex*, *Archivist Lyra*, *Master Blacksmith Torin*, *Alchemist Morwen*); vanquish six multi-phase Sovereign Bosses; and shatter the Obsidian Warden's seal on the Escape Portal.

## 2. Core Gameplay Loop & Endgame Replayability
1. **Explore** 52 handcrafted rooms across 7 Acts with ice physics, slag conveyors, toxic mire pools, sweeping void prism lasers, secret levers, 7 Waystone Fast-Travel Hubs, and 20 illuminated Lore Tomes.
2. **Fight with Style & Overdrive** against 20 monster/boss species using 3-hit combos, heavy attacks, dodge rolls, Perfect-Parry Ripostes (`2.2x`), 4 Active Skills, Elemental Status Effects (*Burn*, *Frostbite/Shatter*, *Poison*, *Bleed/Hemorrhage*, *Electrocuted*), an orbiting **Arcane Familiar**, and **Combat Style Ranks (`D → SSS`)** fueling **Sovereign Overdrive (`[5]` / `[B]` / `ULT`)**.
3. **Craft, Temper & Specialize** via XP/Leveling (Lv 1–35), 18-node 3-branch Skill Trees, 6 Shrine upgrade tracks, **10 Playable Weapons** (temperable up to **+5 / `+40%` DMG**), **21 Armor Pieces across 7 Sets**, 4 Passive Relics, 6 Alchemy Brewing recipes, 2-Socket Weapon Rune Enchanting + 3-to-1 Fusion, and **20 Feats of Valor** granting up to `+40%` passive Gold & XP.
4. **Master Endgame Modes:**
   - **5-Biome Endless Abyss Mode:** Seeded procedural floors rotating across *Vault*, *Ice*, *Foundry*, *Mire*, and *Astral* with 5 randomized Floor Affixes, Boss floors every 3rd floor, and persistent leaderboard.
   - **6-Boss Rush Gauntlet:** Back-to-back 6-Boss Colosseum (*Crypt Necrolord* → *Frost Lich Sovereign* → *Infernal Forge Golem* → *Blighted Matriarch* → *Astral Seraph* → *Obsidian Warden*) with Inter-Round Shrine, Split Timer, and **Bronze / Silver / Gold / Mythic** medals.
   - **New Game+:** Carry forward your Level, Skill Trees, Tempered Weapons, Armor, Runes, Crafting Materials, and Achievements into escalating Elite tiers.

## 3. Seven-Act World Topology (52 Rooms, 58 DoorGates, 7 Waystones)
- **Act I — Forgotten Entrance (Rooms 01–04):** Sunken Entry (*Vex* Hub + Waystone), Guard Barracks, Crumbling Trap Hall, Forgotten Armory (*Bronze Key*, *Battleaxe*).
- **Act II — Flooded Crypts (Rooms 05–09, 13):** Catacomb Crossroads, Spike Gauntlet, Shrine of Iron (*Eldrin* Shop + Waystone + Secret Lever), Stalker's Lair (*Crypt Key*), Secret Reliquary, Ossuary Vault (**Boss 1: Crypt Necrolord** → *Sunforged Greatsword*).
- **Act III — Warden's Sanctum (Rooms 10–12, 14–16):** Runic Ante-Chamber (Twin Pressure Plates), Sanctum Threshold (Shrine + Waystone), Molten Causeway, Alchemist's Study (*Ember Staff*), Hall of Champions (3-Wave Arena), Hall of the Obsidian Warden (**Final Boss: Obsidian Warden** → *Escape Portal*).
- **Act IV — The Frozen Catacombs (Rooms 17–26, East of Hall of Champions):** Glacial Vestibule (*Archivist Lyra*), Mirror-Ice Gallery, Pendulum Causeway, Shrine of Eternal Rime (+Waystone), Throne of Permafrost (**Act IV Boss: Frost Lich Sovereign** → *Frostmourne Runeblade*).
- **Act V — The Abyssal Forge (Rooms 27–36, West of Alchemist's Study):** Slag Intake (*Master Torin*), Bellows Gallery, Stamper Piston Foundry, Infernal Vent Causeway, Ancestral Smeltery (*Heavy Arbalest*), Shrine of Embers (+Waystone), The Core Crucible (**Act V Boss: Infernal Forge Golem** → *Vulcan's Mythic Maul*).
- **Act VI — The Blighted Mire (Rooms 37–44, South of Trap Hall):** Blighted Mire Descent (*Alchemist Morwen*), Sunken Graveyard, Cauldron Hollow (`PlagueCauldron`), Withered Bone Orchard (Grotto Lever), Secret Apothecary Grotto, Venom Aqueduct (*Mire Seal Key*), Shrine of Blight (+Waystone), The Matriarch's Bog (**Act VI Boss: Blighted Matriarch** → *Venomfang Cleaver & Mire Shield*).
- **Act VII — The Astral Citadel (Rooms 45–52, North of Mirror-Ice Gallery):** Astral Gatehouse, Void Prism Corridor (`VoidLaserTrap`), Starlight Nave, Celestial Orrery (Reliquary Lever), Starlight Reliquary, Gallery of the Void (*Astral Cipher Key*), Shrine of Stars (+Waystone), The Astral Sanctum (**Act VII Boss: Astral Seraph** → *Starlight Astral Greatspear*).

## 4. All-Ages UX, Wayfinder Guidance & Dual-Platform Separation (v3.1.0)
- **Simple All-Ages Writing Standard:** All UI labels, skill nodes, gear descriptions, quests, lore entries, and bestiary tips use minimal, plain, high-contrast English with platform-scaled typography (`+3px` on Android) and gradient section headers.
- **Wayfinder & Full Map System:**
  - Shortest-path BFS Wayfinder continuously computes the player's next critical goal (*Bronze Key*, *Crypt Key*, *Obsidian Warden*, *Escape Portal*, or active quest) and displays a 2-line clickable Guide Card (`GOAL` + cardinal direction), a pulsing Gold Star on the upgraded Minimap and Full Map (`[M]` / `MAP`), and a glowing 3D Floor Guide Chevron at Alden's feet.
- **Strict Windows vs. Android Experience:**
  - Windows Desktop uses keyboard/mouse/gamepad prompts, `Low–Ultra` graphics, `[F3]` telemetry, and key rebinding without referencing Touch or Android.
  - Android uses ergonomic zero-overlap Touch Controls, clickable `"Tap to ..."` prompts, `Battery Saver / Balanced / High` graphics, and hides all Desktop-only controls and settings.

## 5. Cinematic Dawn Ending & True 6-Boss Secret Ending
- Entering the unsealed Escape Portal triggers a HUD-free 3.4-second live 3D **Golden Dawn Ascension Cutscene** (`Skip >>`) followed by a 3-slide epilogue:
  1. **Freedom Card:** *Dawn of Freedom* (Normal Ending) or *Sovereign of the Seven Vaults* (**True Secret Ending** unlocked when all 6 Dungeon Bosses are defeated).
  2. **Allies Reunited Card:** Dynamic epilogue lines reflecting the fates of *Vex*, *Eldrin*, *Lyra*, *Torin*, and *Morwen* based on conquered Acts.
  3. **Hero Legend & Grade Card (`S+ / S / A / B`):** Summarizes playthrough stats with three clear choices: **Keep Exploring** (returns to playable free-roam in the dungeon), **New Game+**, or **Main Menu**.
