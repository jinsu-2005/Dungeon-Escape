class_name QuestSystem
extends RefCounted

# Branching NPC Dialogue Engine, 12 Quests & Bounties across 3 Hub NPCs
# (Master Blacksmith Torin, Archivist Lyra, Relic Hunter Vex),
# 16 Collectible Dungeon Lore Tomes, and 14-Species Bestiary & Mastery Codex.

const NPC_DB: Dictionary = {
	"torin": {
		"id": "torin",
		"name": "Blacksmith Torin",
		"title": "Master Forger",
		"model": "res://assets/models/characters/Barbarian.glb",
		"accent": Color(1.0, 0.52, 0.18),
		"greeting": "Need stronger gear? Help me clear the Abyssal Forge and I will craft you fiery armor!",
		"quests": ["q_torin_forge_scout", "q_torin_rune_craft", "q_torin_magma_cull", "q_torin_golem_heart"],
	},
	"lyra": {
		"id": "lyra",
		"name": "Archivist Lyra",
		"title": "Lore Keeper",
		"model": "res://assets/models/characters/Mage.glb",
		"accent": Color(0.42, 0.88, 1.0),
		"greeting": "Find the glowing Lore Books and stop the Frost Lich in the eastern ice halls.",
		"quests": ["q_lyra_first_tomes", "q_lyra_rime_expedition", "q_lyra_wraith_banish", "q_lyra_lich_sovereign"],
	},
	"vex": {
		"id": "vex",
		"name": "Hunter Vex",
		"title": "Bounty Broker",
		"model": "res://assets/models/characters/Rogue_Hooded.glb",
		"accent": Color(0.56, 0.94, 0.48),
		"greeting": "Ready for bounties? Defeat monsters and bosses for fast weapons and Mythic gear.",
		"quests": ["q_vex_crypt_cull", "q_vex_shadow_hunt", "q_vex_endless_trial", "q_vex_boss_gauntlet"],
	},
	"morwen": {
		"id": "morwen",
		"name": "Alchemist Morwen",
		"title": "Mire & Star Seer",
		"model": "res://assets/models/characters/Rogue.glb",
		"accent": Color(0.36, 0.96, 0.44),
		"greeting": "Clear the Blighted Mire to the south, then climb to the Astral Citadel in the north!",
		"quests": ["q_morwen_mire_descent", "q_morwen_matriarch_purge", "q_morwen_astral_ascent", "q_morwen_seraph_crown"],
	},
}

const QUEST_ORDER: Array[String] = [
	"q_vex_crypt_cull",
	"q_lyra_first_tomes",
	"q_torin_rune_craft",
	"q_lyra_rime_expedition",
	"q_lyra_wraith_banish",
	"q_lyra_lich_sovereign",
	"q_torin_forge_scout",
	"q_torin_magma_cull",
	"q_torin_golem_heart",
	"q_vex_shadow_hunt",
	"q_vex_endless_trial",
	"q_vex_boss_gauntlet",
	"q_morwen_mire_descent",
	"q_morwen_matriarch_purge",
	"q_morwen_astral_ascent",
	"q_morwen_seraph_crown",
]

const QUEST_DB: Dictionary = {
	# --- Hunter Vex Quests ---
	"q_vex_crypt_cull": {
		"id": "q_vex_crypt_cull",
		"npc_id": "vex",
		"title": "Clear 6 Monsters",
		"description": "Defeat any 6 monsters in the dungeon.",
		"objective_type": "any_kills",
		"target_id": "",
		"goal": 6,
		"offer_line": "Defeat 6 monsters and I will give you my Twin Daggers.",
		"complete_line": "Nice work! Take these fast Twin Daggers.",
		"reward_xp": 110,
		"reward_gold": 85,
		"reward_weapon": "twin_daggers",
		"reward_armor": "",
		"reward_rune_type": "blood",
		"reward_rune_rarity": "uncommon",
	},
	"q_vex_shadow_hunt": {
		"id": "q_vex_shadow_hunt",
		"npc_id": "vex",
		"title": "Hunt 4 Stalkers",
		"description": "Defeat 4 Shadow Assassins or Plague Stalkers.",
		"objective_type": "group_kills",
		"target_id": "shadow_assassin,plague_stalker",
		"goal": 4,
		"offer_line": "Take down 4 Stalkers or Assassins in the deep halls.",
		"complete_line": "Great aim! Take this piercing Siege Crossbow.",
		"reward_xp": 210,
		"reward_gold": 160,
		"reward_weapon": "heavy_arbalest",
		"reward_armor": "vanguard_greaves",
		"reward_rune_type": "venom",
		"reward_rune_rarity": "rare",
	},
	"q_vex_endless_trial": {
		"id": "q_vex_endless_trial",
		"npc_id": "vex",
		"title": "Defeat 25 Monsters",
		"description": "Defeat 25 monsters or reach Abyss Floor 3.",
		"objective_type": "abyss_or_kills",
		"target_id": "",
		"goal": 25,
		"offer_line": "Defeat 25 monsters or brave Endless Abyss Floor 3.",
		"complete_line": "Impressive! These Voidstep Greaves are yours.",
		"reward_xp": 320,
		"reward_gold": 250,
		"reward_weapon": "",
		"reward_armor": "abyssal_greaves",
		"reward_rune_type": "fortune",
		"reward_rune_rarity": "epic",
	},
	"q_vex_boss_gauntlet": {
		"id": "q_vex_boss_gauntlet",
		"npc_id": "vex",
		"title": "Defeat 2 Bosses",
		"description": "Defeat any 2 major dungeon bosses.",
		"objective_type": "boss_kills",
		"target_id": "",
		"goal": 2,
		"offer_line": "Defeat 2 dungeon bosses to earn the Mythic Crown-Helm.",
		"complete_line": "Two bosses down! Wear this Mythic Helm with pride.",
		"reward_xp": 460,
		"reward_gold": 360,
		"reward_weapon": "",
		"reward_armor": "abyssal_helm",
		"reward_rune_type": "thunder",
		"reward_rune_rarity": "mythic",
	},

	# --- Archivist Lyra Quests ---
	"q_lyra_first_tomes": {
		"id": "q_lyra_first_tomes",
		"npc_id": "lyra",
		"title": "Read 3 Lore Books",
		"description": "Find and read 3 glowing Lore Books.",
		"objective_type": "lore_count",
		"target_id": "",
		"goal": 3,
		"offer_line": "Read 3 glowing Lore Books nearby so I can copy them.",
		"complete_line": "Thank you! Take this Frost Rune and Crusader Helm.",
		"reward_xp": 130,
		"reward_gold": 95,
		"reward_weapon": "",
		"reward_armor": "vanguard_helm",
		"reward_rune_type": "frost",
		"reward_rune_rarity": "rare",
	},
	"q_lyra_rime_expedition": {
		"id": "q_lyra_rime_expedition",
		"npc_id": "lyra",
		"title": "Enter Frozen Catacombs",
		"description": "Go east of Hall of Champions into Act IV.",
		"objective_type": "visit_room",
		"target_id": "room_17_glacial_vestibule",
		"goal": 1,
		"offer_line": "Scout the icy halls east of the Hall of Champions.",
		"complete_line": "Cold down there! Wear these spiked ice boots.",
		"reward_xp": 175,
		"reward_gold": 130,
		"reward_weapon": "",
		"reward_armor": "glacial_greaves",
		"reward_rune_type": "frost",
		"reward_rune_rarity": "rare",
	},
	"q_lyra_wraith_banish": {
		"id": "q_lyra_wraith_banish",
		"npc_id": "lyra",
		"title": "Defeat 4 Frost Wraiths",
		"description": "Defeat 4 Frost Wraiths in Act IV.",
		"objective_type": "species_kills",
		"target_id": "frost_wraith",
		"goal": 4,
		"offer_line": "Banish 4 Frost Wraiths in the Frozen Catacombs.",
		"complete_line": "Well done! Take this Glacial Armor.",
		"reward_xp": 260,
		"reward_gold": 195,
		"reward_weapon": "",
		"reward_armor": "glacial_cuirass",
		"reward_rune_type": "thunder",
		"reward_rune_rarity": "epic",
	},
	"q_lyra_lich_sovereign": {
		"id": "q_lyra_lich_sovereign",
		"npc_id": "lyra",
		"title": "Defeat the Frost Lich",
		"description": "Smash the ice pillars and beat the Frost Lich.",
		"objective_type": "species_kills",
		"target_id": "frost_lich_sovereign",
		"goal": 1,
		"offer_line": "Break the Lich's glowing ice pillars first, then strike!",
		"complete_line": "The eternal winter is over! Take Frostmourne Blade!",
		"reward_xp": 480,
		"reward_gold": 350,
		"reward_weapon": "frostmourne_blade",
		"reward_armor": "glacial_helm",
		"reward_rune_type": "frost",
		"reward_rune_rarity": "mythic",
	},

	# --- Blacksmith Torin Quests ---
	"q_torin_rune_craft": {
		"id": "q_torin_rune_craft",
		"npc_id": "torin",
		"title": "Socket a Weapon Rune",
		"description": "Add any Rune to your weapon in the Hero Book.",
		"objective_type": "socket_rune",
		"target_id": "",
		"goal": 1,
		"offer_line": "Open your Hero Book and place a Rune into your weapon.",
		"complete_line": "Now that blade glows! Take this Crusader Chestplate.",
		"reward_xp": 125,
		"reward_gold": 90,
		"reward_weapon": "",
		"reward_armor": "vanguard_cuirass",
		"reward_rune_type": "ember",
		"reward_rune_rarity": "rare",
	},
	"q_torin_forge_scout": {
		"id": "q_torin_forge_scout",
		"npc_id": "torin",
		"title": "Enter Abyssal Forge",
		"description": "Go west of the Alchemist's Study into Act V.",
		"objective_type": "visit_room",
		"target_id": "room_27_slag_intake",
		"goal": 1,
		"offer_line": "Find my clan's lost Forge west of the Alchemist's Study.",
		"complete_line": "You found it! Take these fire-proof boots.",
		"reward_xp": 185,
		"reward_gold": 140,
		"reward_weapon": "",
		"reward_armor": "infernal_greaves",
		"reward_rune_type": "ember",
		"reward_rune_rarity": "rare",
	},
	"q_torin_magma_cull": {
		"id": "q_torin_magma_cull",
		"npc_id": "torin",
		"title": "Defeat 4 Cinder Hulks",
		"description": "Defeat 4 Cinder Juggernauts in Act V.",
		"objective_type": "species_kills",
		"target_id": "cinder_juggernaut",
		"goal": 4,
		"offer_line": "Smash 4 Cinder Juggernauts guarding the Forge.",
		"complete_line": "Great steel! I forged this Infernal Breastplate for you.",
		"reward_xp": 280,
		"reward_gold": 210,
		"reward_weapon": "",
		"reward_armor": "infernal_cuirass",
		"reward_rune_type": "ember",
		"reward_rune_rarity": "epic",
	},
	"q_torin_golem_heart": {
		"id": "q_torin_golem_heart",
		"npc_id": "torin",
		"title": "Defeat the Forge Golem",
		"description": "Beat the Infernal Forge Golem in Act V.",
		"objective_type": "species_kills",
		"target_id": "infernal_forge_golem",
		"goal": 1,
		"offer_line": "Defeat the giant Forge Golem and claim Vulcan's Maul!",
		"complete_line": "The Forge is free! Take this Mythic Armor and Ember Rune!",
		"reward_xp": 520,
		"reward_gold": 400,
		"reward_weapon": "vulcan_maul",
		"reward_armor": "abyssal_cuirass",
		"reward_rune_type": "ember",
		"reward_rune_rarity": "mythic",
	},

	# --- Alchemist Morwen Quests (Acts VI & VII) ---
	"q_morwen_mire_descent": {
		"id": "q_morwen_mire_descent",
		"npc_id": "morwen",
		"title": "Clear 4 Swamp Foes",
		"description": "Defeat 4 Alchemists or Behemoths in Act VI.",
		"objective_type": "group_kills",
		"target_id": "blighted_alchemist,swamp_behemoth",
		"goal": 4,
		"offer_line": "Defeat 4 swamp monsters south of the Trap Hall.",
		"complete_line": "Well done! Take these Bogstrider Boots.",
		"reward_xp": 290,
		"reward_gold": 220,
		"reward_weapon": "",
		"reward_armor": "blighted_greaves",
		"reward_rune_type": "venom",
		"reward_rune_rarity": "epic",
	},
	"q_morwen_matriarch_purge": {
		"id": "q_morwen_matriarch_purge",
		"npc_id": "morwen",
		"title": "Defeat the Matriarch",
		"description": "Smash her cauldrons and beat the Blighted Matriarch.",
		"objective_type": "species_kills",
		"target_id": "blighted_matriarch",
		"goal": 1,
		"offer_line": "Smash her green cauldrons fast so she cannot heal!",
		"complete_line": "The swamp is clean! Take Venomfang Cleaver & Armor.",
		"reward_xp": 540,
		"reward_gold": 420,
		"reward_weapon": "venomfang_cleaver",
		"reward_armor": "blighted_cuirass",
		"reward_rune_type": "venom",
		"reward_rune_rarity": "mythic",
	},
	"q_morwen_astral_ascent": {
		"id": "q_morwen_astral_ascent",
		"npc_id": "morwen",
		"title": "Clear 4 Star Guards",
		"description": "Defeat 4 Astral Sentinels or Void Weavers in Act VII.",
		"objective_type": "group_kills",
		"target_id": "astral_sentinel,void_weaver",
		"goal": 4,
		"offer_line": "Explore north of the Mirror-Ice Hall and beat 4 Star Guards.",
		"complete_line": "Amazing! Wear these fast Starstrider Boots.",
		"reward_xp": 380,
		"reward_gold": 290,
		"reward_weapon": "",
		"reward_armor": "seraph_greaves",
		"reward_rune_type": "thunder",
		"reward_rune_rarity": "epic",
	},
	"q_morwen_seraph_crown": {
		"id": "q_morwen_seraph_crown",
		"npc_id": "morwen",
		"title": "Defeat the Astral Seraph",
		"description": "Beat the Astral Seraph at the top of Act VII.",
		"objective_type": "species_kills",
		"target_id": "astral_seraph",
		"goal": 1,
		"offer_line": "Challenge the winged Astral Seraph at the Citadel's peak!",
		"complete_line": "Incredible! Claim the Mythic Astral Greatspear & Starplate!",
		"reward_xp": 640,
		"reward_gold": 520,
		"reward_weapon": "astral_greatspear",
		"reward_armor": "seraph_cuirass",
		"reward_rune_type": "fortune",
		"reward_rune_rarity": "mythic",
	},
}

const LORE_TOMES_DB: Array[Dictionary] = [
	{
		"id": "tome_01_oath", "act": "Act I — Entrance", "room_id": "room_01_entrance",
		"title": "I. The Five Seals",
		"text": "Five orders sealed this deep vault after a star fell on Mount Morvath.",
	},
	{
		"id": "tome_02_crossroads", "act": "Act I — Entrance", "room_id": "room_05_crossroads",
		"title": "II. Safe Shrines",
		"text": "Blue Runic Shrines heal your wounds, save your game, and let you fast-travel.",
	},
	{
		"id": "tome_03_armory", "act": "Act I — Entrance", "room_id": "room_04_armory",
		"title": "III. Shield Parry",
		"text": "Raise your shield right before a hit lands to stun the monster!",
	},
	{
		"id": "tome_04_crypts", "act": "Act II — Crypts", "room_id": "room_06_spike_gauntlet",
		"title": "IV. The Necrolord",
		"text": "When the lower crypts flooded, the Necrolord raised an undead army.",
	},
	{
		"id": "tome_05_ossuary", "act": "Act II — Crypts", "room_id": "room_13_ossuary_vault",
		"title": "V. Sunforged Blade",
		"text": "Paladin Vaelen's golden greatsword still shines inside the Ossuary.",
	},
	{
		"id": "tome_06_alchemist", "act": "Act II — Crypts", "room_id": "room_15_alchemist_study",
		"title": "VI. Magic Effects",
		"text": "Frost slows and shatters foes. Poison weakens armor. Bleed drains HP fast.",
	},
	{
		"id": "tome_07_champions", "act": "Act III — Sanctum", "room_id": "room_16_hall_of_champions",
		"title": "VII. Two Hidden Paths",
		"text": "Go East for the Frozen Catacombs, or West from the Study for the Abyssal Forge.",
	},
	{
		"id": "tome_08_reliquary", "act": "Act III — Sanctum", "room_id": "room_11_threshold",
		"title": "VIII. The Obsidian Warden",
		"text": "Lord Malakor guarded this vault for ages until darkness took his mind.",
	},
	{
		"id": "tome_09_rime_gate", "act": "Act IV — Ice Vaults", "room_id": "room_17_glacial_vestibule",
		"title": "IX. The Frozen Pact",
		"text": "Prelate Kaldr froze these halls to trap a plague, becoming the Frost Lich.",
	},
	{
		"id": "tome_10_mirror_ice", "act": "Act IV — Ice Vaults", "room_id": "room_19_mirror_ice_hall",
		"title": "X. Ice Pillars",
		"text": "Smash the Frost Lich's glowing ice pillars first to break his shield!",
	},
	{
		"id": "tome_11_pendulum", "act": "Act IV — Ice Vaults", "room_id": "room_21_pendulum_bridge",
		"title": "XI. Swinging Blades",
		"text": "Watch the shadow of each blade and dash right as it swings high.",
	},
	{
		"id": "tome_12_frost_archive", "act": "Act IV — Ice Vaults", "room_id": "room_23_frozen_archive",
		"title": "XII. Frostmourne Blade",
		"text": "Tempered in eternal ice, this runeblade freezes foes with every swing.",
	},
	{
		"id": "tome_13_slag_intake", "act": "Act V — Forge", "room_id": "room_27_slag_intake",
		"title": "XIII. The Deep Forge",
		"text": "Torin's clan built huge magma furnaces deep beneath the mountain.",
	},
	{
		"id": "tome_14_piston_gauntlet", "act": "Act V — Forge", "room_id": "room_29_piston_foundry",
		"title": "XIV. Heavy Pistons",
		"text": "Foundry crushers shake before slamming down. Keep moving past the scorched tiles!",
	},
	{
		"id": "tome_15_smeltery", "act": "Act V — Forge", "room_id": "room_32_torin_smeltery",
		"title": "XV. Rune Fusion",
		"text": "Combine 3 matching Runes in your Hero Book to forge a stronger tier.",
	},
	{
		"id": "tome_16_crucible", "act": "Act V — Forge", "room_id": "room_35_crucible_approach",
		"title": "XVI. The Forge Golem",
		"text": "Dodge the Golem's lava waves, then strike while its giant hammer cools.",
	},
	{
		"id": "tome_17_mire_descent", "act": "Act VI — Swamp", "room_id": "room_37_mire_descent",
		"title": "XVII. Sunken Gardens",
		"text": "Leaking potions turned the old royal gardens into the toxic Blighted Mire.",
	},
	{
		"id": "tome_18_cauldron_rite", "act": "Act VI — Swamp", "room_id": "room_43_shrine_of_blight",
		"title": "XVIII. Healing Cauldrons",
		"text": "Smash the Matriarch's green cauldrons right away so she cannot heal!",
	},
	{
		"id": "tome_19_astral_gate", "act": "Act VII — Citadel", "room_id": "room_45_astral_gatehouse",
		"title": "XIX. Star Citadel",
		"text": "Ancient mages carved this starry palace north of the Frozen Catacombs.",
	},
	{
		"id": "tome_20_seraph_oath", "act": "Act VII — Citadel", "room_id": "room_51_shrine_of_stars",
		"title": "XX. The Astral Seraph",
		"text": "Use Overdrive and fast dodges to overcome the Seraph's falling stars.",
	},
]

const BESTIARY_DB: Dictionary = {
	"skeleton_warrior": {
		"id": "skeleton_warrior", "name": "Skeleton Footman", "category": "Undead",
		"weakness": "Fire / Heavy", "resistance": "Bleed",
		"xp": 22, "summary": "Sword-and-shield guard. Block its swings and counter.",
	},
	"crypt_rogue": {
		"id": "crypt_rogue", "name": "Crypt Skirmisher", "category": "Undead",
		"weakness": "Ice / Shield", "resistance": "Poison",
		"xp": 26, "summary": "Fast dagger enemy that jumps in and leaps back.",
	},
	"dungeon_slime": {
		"id": "dungeon_slime", "name": "Acid Slime", "category": "Ooze",
		"weakness": "Ice", "resistance": "Slash",
		"xp": 24, "summary": "Bouncing slime that leaps at you and splashes acid.",
	},
	"ironclad_brute": {
		"id": "ironclad_brute", "name": "Ironclad Brute", "category": "Heavy",
		"weakness": "Poison / Heavy", "resistance": "Light Hits",
		"xp": 42, "summary": "Big axe warrior. Dodge its slow, powerful slams.",
	},
	"skeleton_necromancer": {
		"id": "skeleton_necromancer", "name": "Necromancer", "category": "Mage",
		"weakness": "Dash / Bleed", "resistance": "Magic",
		"xp": 38, "summary": "Shoots purple magic orbs and teleports away.",
	},
	"crypt_crossbowman": {
		"id": "crypt_crossbowman", "name": "Crypt Marksman", "category": "Ranged",
		"weakness": "Parry / Rush", "resistance": "Ranged",
		"xp": 34, "summary": "Aims a red laser before shooting fast bolts.",
	},
	"frost_wraith": {
		"id": "frost_wraith", "name": "Frost Wraith", "category": "Ice",
		"weakness": "Fire", "resistance": "Ice",
		"xp": 48, "summary": "Floating ice ghost that shoots freezing shards.",
	},
	"plague_stalker": {
		"id": "plague_stalker", "name": "Plague Stalker", "category": "Toxic",
		"weakness": "Fire", "resistance": "Poison",
		"xp": 46, "summary": "Fast poison hunter. Bursts into green mist when beaten.",
	},
	"shadow_assassin": {
		"id": "shadow_assassin", "name": "Shadow Assassin", "category": "Fast",
		"weakness": "Aegis / Ice", "resistance": "Dodge",
		"xp": 54, "summary": "Blinks behind you for quick Bleed strikes.",
	},
	"cinder_juggernaut": {
		"id": "cinder_juggernaut", "name": "Cinder Hulk", "category": "Fire",
		"weakness": "Ice", "resistance": "Fire",
		"xp": 62, "summary": "Fiery giant whose ground slam leaves burning lava.",
	},
	"crypt_necrolord": {
		"id": "crypt_necrolord", "name": "Crypt Necrolord", "category": "Boss",
		"weakness": "Fast Rush", "resistance": "Poison",
		"xp": 180, "is_boss": true,
		"summary": "Ossuary Boss. Dodge his magic volleys and bone waves.",
	},
	"frost_lich_sovereign": {
		"id": "frost_lich_sovereign", "name": "Frost Lich", "category": "Act IV Boss",
		"weakness": "Fire", "resistance": "Ice",
		"xp": 340, "is_boss": true,
		"summary": "Ice Boss. Smash his glowing ice pillars to break his shield.",
	},
	"infernal_forge_golem": {
		"id": "infernal_forge_golem", "name": "Forge Golem", "category": "Act V Boss",
		"weakness": "Ice / Poison", "resistance": "Fire",
		"xp": 380, "is_boss": true,
		"summary": "Lava Boss. Dodge fire waves and strike after hammer slams.",
	},
	"obsidian_warden": {
		"id": "obsidian_warden", "name": "Obsidian Warden", "category": "Final Boss",
		"weakness": "Parry & All Skills", "resistance": "Stagger",
		"xp": 500, "is_boss": true,
		"summary": "Final Boss guarding the Exit Portal. Three fierce phases!",
	},
	"blighted_alchemist": {
		"id": "blighted_alchemist", "name": "Swamp Alchemist", "category": "Toxic",
		"weakness": "Fire", "resistance": "Poison",
		"xp": 56, "summary": "Throws exploding poison bottles from afar.",
	},
	"swamp_behemoth": {
		"id": "swamp_behemoth", "name": "Swamp Behemoth", "category": "Toxic",
		"weakness": "Fire / Heavy", "resistance": "Poison",
		"xp": 68, "summary": "Huge bog monster with poison shockwave slams.",
	},
	"astral_sentinel": {
		"id": "astral_sentinel", "name": "Astral Sentinel", "category": "Star",
		"weakness": "Poison / Parry", "resistance": "Shock",
		"xp": 74, "summary": "Golden knight that lunges with an electric spear.",
	},
	"void_weaver": {
		"id": "void_weaver", "name": "Void Weaver", "category": "Star",
		"weakness": "Bleed / Dash", "resistance": "Magic",
		"xp": 70, "summary": "Blinking star mage that fires 3 void bolts at once.",
	},
	"blighted_matriarch": {
		"id": "blighted_matriarch", "name": "Blighted Matriarch", "category": "Act VI Boss",
		"weakness": "Fire", "resistance": "Poison",
		"xp": 440, "is_boss": true,
		"summary": "Swamp Boss. Smash her green cauldrons before they heal her!",
	},
	"astral_seraph": {
		"id": "astral_seraph", "name": "Astral Seraph", "category": "Act VII Boss",
		"weakness": "Overdrive", "resistance": "Shock",
		"xp": 520, "is_boss": true,
		"summary": "Star Boss. Dodge falling meteors and use Overdrive!",
	},
}

# Quest states: "available", "active", "ready_to_claim", "completed"
var quest_states: Dictionary = {}
var quest_progress: Dictionary = {}
var active_tracked_quest_id: String = "q_vex_crypt_cull"
var discovered_lore: Dictionary = {} # tome_id -> true
var bestiary_kills: Dictionary = {} # species_id -> int
var highest_abyss_floor: int = 0
var boss_kills_total: int = 0
var socketed_any_rune: bool = false


func _init() -> void:
	reset()


func reset() -> void:
	quest_states.clear()
	quest_progress.clear()
	for qid: String in QUEST_ORDER:
		quest_states[qid] = "available"
		quest_progress[qid] = 0
	# Start with the 3 introductory hub quests automatically active so exploration immediately counts!
	for starter_q: String in ["q_vex_crypt_cull", "q_lyra_first_tomes", "q_torin_rune_craft"]:
		quest_states[starter_q] = "active"
	active_tracked_quest_id = "q_vex_crypt_cull"
	discovered_lore.clear()
	bestiary_kills.clear()
	highest_abyss_floor = 0
	boss_kills_total = 0
	socketed_any_rune = false


func accept_quest(quest_id: String) -> bool:
	if not QUEST_DB.has(quest_id):
		return false
	var st: String = str(quest_states.get(quest_id, "available"))
	if st != "available":
		return false
	quest_states[quest_id] = "active"
	active_tracked_quest_id = quest_id
	_recompute_all_active_quests()
	return true


func get_quest_state(quest_id: String) -> String:
	return str(quest_states.get(quest_id, "available"))


func get_quest_progress(quest_id: String) -> int:
	return int(quest_progress.get(quest_id, 0))


func get_quest_goal(quest_id: String) -> int:
	var q: Dictionary = QUEST_DB.get(quest_id, {})
	return maxi(1, int(q.get("goal", 1)))


func can_claim_quest(quest_id: String) -> bool:
	return get_quest_state(quest_id) == "ready_to_claim"


func claim_quest_reward(quest_id: String) -> Dictionary:
	if not can_claim_quest(quest_id):
		return {}
	quest_states[quest_id] = "completed"
	var q: Dictionary = QUEST_DB[quest_id]

	# Auto-activate the next available quest from this NPC so chain flows seamlessly
	var npc_id: String = str(q.get("npc_id", ""))
	if NPC_DB.has(npc_id):
		var npc: Dictionary = NPC_DB[npc_id]
		var qlist: Array = npc.get("quests", [])
		for raw_next in qlist:
			var nqid: String = str(raw_next)
			if get_quest_state(nqid) == "available":
				accept_quest(nqid)
				break

	_pick_next_tracked_quest()
	return q


func _pick_next_tracked_quest() -> void:
	if get_quest_state(active_tracked_quest_id) in ["active", "ready_to_claim"]:
		return
	for qid: String in QUEST_ORDER:
		if get_quest_state(qid) == "ready_to_claim":
			active_tracked_quest_id = qid
			return
	for qid: String in QUEST_ORDER:
		if get_quest_state(qid) == "active":
			active_tracked_quest_id = qid
			return
	active_tracked_quest_id = ""


func get_tracked_quest_summary() -> Dictionary:
	_pick_next_tracked_quest()
	if active_tracked_quest_id.is_empty() or not QUEST_DB.has(active_tracked_quest_id):
		return {}
	var q: Dictionary = QUEST_DB[active_tracked_quest_id]
	return {
		"id": active_tracked_quest_id,
		"title": str(q.get("title", "")),
		"state": get_quest_state(active_tracked_quest_id),
		"progress": get_quest_progress(active_tracked_quest_id),
		"goal": get_quest_goal(active_tracked_quest_id),
		"npc_id": str(q.get("npc_id", "")),
	}


func get_npc_dialogue_payload(npc_id: String) -> Dictionary:
	if not NPC_DB.has(npc_id):
		return {}
	var npc: Dictionary = NPC_DB[npc_id]
	var qlist: Array = npc.get("quests", [])
	var claimable: Array[String] = []
	var available: Array[String] = []
	var active_list: Array[String] = []
	for raw_q in qlist:
		var qid: String = str(raw_q)
		match get_quest_state(qid):
			"ready_to_claim":
				claimable.append(qid)
			"available":
				available.append(qid)
			"active":
				active_list.append(qid)
	return {
		"npc": npc,
		"claimable": claimable,
		"available": available,
		"active": active_list,
	}


# ================= EVENT NOTIFICATIONS =================

func notify_enemy_killed(species_id: String, is_boss: bool = false) -> Array[String]:
	if not species_id.is_empty():
		bestiary_kills[species_id] = int(bestiary_kills.get(species_id, 0)) + 1
	if is_boss or bool((BESTIARY_DB.get(species_id, {}) as Dictionary).get("is_boss", false)):
		boss_kills_total += 1

	var newly_ready: Array[String] = []
	for qid: String in QUEST_ORDER:
		if get_quest_state(qid) != "active":
			continue
		var q: Dictionary = QUEST_DB[qid]
		var otype: String = str(q.get("objective_type", ""))
		var target: String = str(q.get("target_id", ""))
		var inc: int = 0
		match otype:
			"any_kills", "abyss_or_kills":
				inc = 1
			"species_kills":
				if species_id == target:
					inc = 1
			"group_kills":
				var valid_targets: PackedStringArray = target.split(",")
				if valid_targets.has(species_id):
					inc = 1
			"boss_kills":
				if is_boss or bool((BESTIARY_DB.get(species_id, {}) as Dictionary).get("is_boss", false)):
					inc = 1
		if inc > 0:
			var next_p := mini(get_quest_goal(qid), get_quest_progress(qid) + inc)
			quest_progress[qid] = next_p
			if next_p >= get_quest_goal(qid):
				quest_states[qid] = "ready_to_claim"
				newly_ready.append(qid)
	return newly_ready


func notify_room_visited(room_id: String) -> Array[String]:
	var newly_ready: Array[String] = []
	for qid: String in QUEST_ORDER:
		if get_quest_state(qid) not in ["active", "available"]:
			continue
		var q: Dictionary = QUEST_DB[qid]
		if str(q.get("objective_type", "")) == "visit_room" and str(q.get("target_id", "")) == room_id:
			quest_progress[qid] = 1
			if get_quest_state(qid) == "active":
				quest_states[qid] = "ready_to_claim"
				newly_ready.append(qid)
	return newly_ready


func notify_lore_discovered(tome_id: String) -> Dictionary:
	if discovered_lore.has(tome_id):
		return {}
	var found_tome: Dictionary = {}
	for t: Dictionary in LORE_TOMES_DB:
		if str(t.get("id", "")) == tome_id:
			found_tome = t
			break
	if found_tome.is_empty():
		return {}
	discovered_lore[tome_id] = true
	_recompute_all_active_quests()
	return found_tome


func notify_rune_socketed() -> Array[String]:
	socketed_any_rune = true
	return _recompute_all_active_quests()


func notify_abyss_floor_reached(floor_num: int) -> Array[String]:
	highest_abyss_floor = maxi(highest_abyss_floor, floor_num)
	return _recompute_all_active_quests()


func _recompute_all_active_quests() -> Array[String]:
	var newly_ready: Array[String] = []
	for qid: String in QUEST_ORDER:
		if get_quest_state(qid) != "active":
			continue
		var q: Dictionary = QUEST_DB[qid]
		var otype: String = str(q.get("objective_type", ""))
		var goal: int = get_quest_goal(qid)
		var cur: int = get_quest_progress(qid)
		match otype:
			"lore_count":
				cur = mini(goal, discovered_lore.size())
			"socket_rune":
				cur = 1 if socketed_any_rune else 0
			"abyss_or_kills":
				if highest_abyss_floor >= 3:
					cur = goal
			"boss_kills":
				cur = mini(goal, boss_kills_total)
			"species_kills":
				var sp: String = str(q.get("target_id", ""))
				cur = mini(goal, maxi(cur, int(bestiary_kills.get(sp, 0))))
		quest_progress[qid] = cur
		if cur >= goal:
			quest_states[qid] = "ready_to_claim"
			newly_ready.append(qid)
	return newly_ready


# ================= BESTIARY MASTERY =================

func get_species_kills(species_id: String) -> int:
	return int(bestiary_kills.get(species_id, 0))


func get_species_xp_reward(species_id: String) -> int:
	var b: Dictionary = BESTIARY_DB.get(species_id, {})
	return int(b.get("xp", 25))


func has_bestiary_mastery(species_id: String) -> bool:
	if not BESTIARY_DB.has(species_id):
		return false
	var b: Dictionary = BESTIARY_DB[species_id]
	var threshold: int = 1 if bool(b.get("is_boss", false)) else 8
	return get_species_kills(species_id) >= threshold


func get_bestiary_damage_multiplier(species_id: String) -> float:
	return 1.08 if has_bestiary_mastery(species_id) else 1.0


# ================= SERIALIZATION =================

func to_dict() -> Dictionary:
	return {
		"quest_states": quest_states.duplicate(true),
		"quest_progress": quest_progress.duplicate(true),
		"active_tracked_quest_id": active_tracked_quest_id,
		"discovered_lore": discovered_lore.duplicate(true),
		"bestiary_kills": bestiary_kills.duplicate(true),
		"highest_abyss_floor": highest_abyss_floor,
		"boss_kills_total": boss_kills_total,
		"socketed_any_rune": socketed_any_rune,
	}


func from_dict(data: Dictionary) -> void:
	reset()
	var saved_st: Dictionary = data.get("quest_states", {})
	for qid: String in QUEST_ORDER:
		if saved_st.has(qid):
			quest_states[qid] = str(saved_st[qid])
	var saved_pr: Dictionary = data.get("quest_progress", {})
	for qid: String in QUEST_ORDER:
		if saved_pr.has(qid):
			quest_progress[qid] = clampi(int(saved_pr[qid]), 0, get_quest_goal(qid))
	active_tracked_quest_id = str(data.get("active_tracked_quest_id", "q_vex_crypt_cull"))
	discovered_lore = (data.get("discovered_lore", {}) as Dictionary).duplicate(true)
	bestiary_kills = (data.get("bestiary_kills", {}) as Dictionary).duplicate(true)
	highest_abyss_floor = int(data.get("highest_abyss_floor", 0))
	boss_kills_total = int(data.get("boss_kills_total", 0))
	socketed_any_rune = bool(data.get("socketed_any_rune", false))
	_pick_next_tracked_quest()
