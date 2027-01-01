class_name DungeonData
extends RefCounted

const TILE_SIZE := 4.0

# Authoritative 52-room handcrafted 7-Act Dungeon Campaign:
#   Act I   (Section 1, Rooms 01-04): Forgotten Entrance
#   Act II  (Section 2, Rooms 05-09, 13): Flooded Crypts & Ossuary
#   Act III (Section 3, Rooms 10-12, 14-16): Warden's Sanctum
#   Act IV  (Section 4, Rooms 17-26): The Frozen Catacombs (East Wing, x: 8..27)
#   Act V   (Section 5, Rooms 27-36): The Abyssal Forge (West Wing, x: -28..-9)
#   Act VI  (Section 6, Rooms 37-44): The Blighted Mire (South Wing, z: 3..13)
#   Act VII (Section 7, Rooms 45-52): The Astral Citadel (North-East Wing, x: 11..23, z: -32..-20)
const SUB_BOSS_ROOMS: Array[String] = [
	"room_13_ossuary_vault",
	"room_26_throne_of_permafrost",
	"room_36_core_crucible",
	"room_44_matriarch_bog",
	"room_52_astral_sanctum",
]

const WAYSTONE_ROOMS: Dictionary = {
	"room_01_entrance": "Act I — Sunken Entry",
	"room_07_shrine": "Act II — Shrine of Iron",
	"room_11_threshold": "Act III — Sanctum Shrine",
	"room_24_shrine_of_rime": "Act IV — Shrine of Eternal Rime",
	"room_35_crucible_approach": "Act V — Shrine of Embers",
	"room_43_shrine_of_blight": "Act VI — Shrine of Blight",
	"room_51_shrine_of_stars": "Act VII — Shrine of Stars",
}

const ROOMS: Dictionary = {
	# ================= ACT I — FORGOTTEN ENTRANCE =================
	"room_01_entrance": {
		"title": "The Sunken Entry",
		"section": 1,
		"beat_type": "teach",
		"intensity": 0.15,
		"x0": 0, "x1": 2, "z0": 0, "z1": 2,
		"floor_style": "stone",
		"theme_color": Color(1.0, 0.68, 0.34),
		"grants": [],
		"exits": [
			{"to": "room_02_barracks", "needs": ""},
			{"to": "room_03_trap_hall", "needs": ""},
		],
	},
	"room_02_barracks": {
		"title": "Guard Barracks",
		"section": 1,
		"beat_type": "combat",
		"intensity": 0.45,
		"x0": 0, "x1": 2, "z0": -4, "z1": -1,
		"floor_style": "stone",
		"theme_color": Color(1.0, 0.62, 0.28),
		"grants": [],
		"exits": [
			{"to": "room_01_entrance", "needs": ""},
			{"to": "room_04_armory", "needs": ""},
			{"to": "room_05_crossroads", "needs": "bronze_key"},
		],
	},
	"room_03_trap_hall": {
		"title": "Crumbling Trap Hall",
		"section": 1,
		"beat_type": "hazard",
		"intensity": 0.40,
		"x0": -3, "x1": -1, "z0": 0, "z1": 2,
		"floor_style": "grate",
		"theme_color": Color(0.95, 0.56, 0.24),
		"grants": [],
		"exits": [
			{"to": "room_01_entrance", "needs": ""},
			{"to": "room_04_armory", "needs": ""},
			{"to": "room_37_mire_descent", "needs": ""},
		],
	},
	"room_04_armory": {
		"title": "Forgotten Armory",
		"section": 1,
		"beat_type": "treasure",
		"intensity": 0.35,
		"x0": -3, "x1": -1, "z0": -4, "z1": -1,
		"floor_style": "wood",
		"theme_color": Color(1.0, 0.72, 0.32),
		"grants": ["bronze_key", "battleaxe"],
		"exits": [
			{"to": "room_03_trap_hall", "needs": ""},
			{"to": "room_02_barracks", "needs": ""},
		],
	},

	# ================= ACT II — FLOODED CRYPTS =================
	"room_05_crossroads": {
		"title": "Catacomb Crossroads",
		"section": 2,
		"beat_type": "combat",
		"intensity": 0.60,
		"x0": 0, "x1": 3, "z0": -8, "z1": -5,
		"floor_style": "crypt",
		"theme_color": Color(0.75, 0.62, 1.0),
		"grants": [],
		"exits": [
			{"to": "room_02_barracks", "needs": ""},
			{"to": "room_06_spike_gauntlet", "needs": ""},
			{"to": "room_07_shrine", "needs": ""},
			{"to": "room_10_puzzle", "needs": "crypt_key"},
		],
	},
	"room_06_spike_gauntlet": {
		"title": "Spike Gauntlet",
		"section": 2,
		"beat_type": "hazard",
		"intensity": 0.65,
		"x0": -4, "x1": -1, "z0": -8, "z1": -5,
		"floor_style": "grate",
		"theme_color": Color(0.95, 0.50, 0.25),
		"grants": [],
		"exits": [
			{"to": "room_05_crossroads", "needs": ""},
			{"to": "room_08_stalkers_lair", "needs": ""},
		],
	},
	"room_07_shrine": {
		"title": "Shrine of Iron",
		"section": 2,
		"beat_type": "rest",
		"intensity": 0.10,
		"x0": 4, "x1": 6, "z0": -8, "z1": -5,
		"floor_style": "stone",
		"theme_color": Color(0.35, 0.88, 1.0),
		"grants": ["secret_lever_reliquary"],
		"exits": [
			{"to": "room_05_crossroads", "needs": ""},
			{"to": "room_09_secret_reliquary", "needs": "secret_lever_reliquary"},
		],
	},
	"room_08_stalkers_lair": {
		"title": "Stalker's Lair",
		"section": 2,
		"beat_type": "combat",
		"intensity": 0.78,
		"x0": -4, "x1": -1, "z0": -12, "z1": -9,
		"floor_style": "dirt",
		"theme_color": Color(0.45, 0.92, 0.55),
		"grants": ["crypt_key"],
		"exits": [
			{"to": "room_06_spike_gauntlet", "needs": ""},
			{"to": "room_13_ossuary_vault", "needs": ""},
		],
	},
	"room_09_secret_reliquary": {
		"title": "Secret Reliquary",
		"section": 2,
		"beat_type": "treasure",
		"intensity": 0.30,
		"x0": 4, "x1": 6, "z0": -12, "z1": -9,
		"floor_style": "wood",
		"theme_color": Color(1.0, 0.82, 0.32),
		"grants": [],
		"exits": [
			{"to": "room_07_shrine", "needs": ""},
		],
	},
	"room_13_ossuary_vault": {
		"title": "Ossuary Vault",
		"section": 2,
		"beat_type": "miniboss",
		"intensity": 0.85,
		"x0": -8, "x1": -5, "z0": -12, "z1": -9,
		"floor_style": "crypt",
		"theme_color": Color(0.76, 0.30, 1.0),
		"grants": ["greatsword"],
		"exits": [
			{"to": "room_08_stalkers_lair", "needs": ""},
		],
	},

	# ================= ACT III — WARDEN'S SANCTUM =================
	"room_10_puzzle": {
		"title": "Runic Ante-Chamber",
		"section": 3,
		"beat_type": "puzzle",
		"intensity": 0.72,
		"x0": 0, "x1": 3, "z0": -12, "z1": -9,
		"floor_style": "crypt",
		"theme_color": Color(0.35, 0.82, 1.0),
		"grants": ["sanctum_puzzle"],
		"exits": [
			{"to": "room_05_crossroads", "needs": ""},
			{"to": "room_11_threshold", "needs": "sanctum_puzzle"},
		],
	},
	"room_11_threshold": {
		"title": "Sanctum Threshold",
		"section": 3,
		"beat_type": "rest",
		"intensity": 0.15,
		"x0": 0, "x1": 3, "z0": -15, "z1": -13,
		"floor_style": "stone",
		"theme_color": Color(0.45, 0.88, 1.0),
		"grants": [],
		"exits": [
			{"to": "room_10_puzzle", "needs": ""},
			{"to": "room_12_boss_arena", "needs": "five_boss_seals"},
			{"to": "room_14_molten_bridge", "needs": ""},
			{"to": "room_16_hall_of_champions", "needs": ""},
		],
	},
	"room_12_boss_arena": {
		"title": "Hall of the Obsidian Warden",
		"section": 3,
		"beat_type": "climax",
		"intensity": 1.0,
		"x0": -1, "x1": 4, "z0": -21, "z1": -16,
		"floor_style": "boss",
		"theme_color": Color(1.0, 0.34, 0.16),
		"grants": ["escape_sigil"],
		"exits": [
			{"to": "room_11_threshold", "needs": ""},
		],
	},
	"room_14_molten_bridge": {
		"title": "Molten Causeway",
		"section": 3,
		"beat_type": "hazard",
		"intensity": 0.72,
		"x0": -4, "x1": -1, "z0": -15, "z1": -13,
		"floor_style": "boss",
		"theme_color": Color(1.0, 0.42, 0.12),
		"grants": [],
		"exits": [
			{"to": "room_11_threshold", "needs": ""},
			{"to": "room_15_alchemist_study", "needs": ""},
		],
	},
	"room_15_alchemist_study": {
		"title": "Alchemist's Study",
		"section": 3,
		"beat_type": "treasure",
		"intensity": 0.55,
		"x0": -8, "x1": -5, "z0": -15, "z1": -13,
		"floor_style": "wood",
		"theme_color": Color(0.84, 0.46, 1.0),
		"grants": ["ember_staff", "titans_sigil"],
		"exits": [
			{"to": "room_14_molten_bridge", "needs": ""},
			{"to": "room_27_slag_intake", "needs": ""},
		],
	},
	"room_16_hall_of_champions": {
		"title": "Hall of Champions",
		"section": 3,
		"beat_type": "arena",
		"intensity": 0.90,
		"x0": 4, "x1": 7, "z0": -15, "z1": -13,
		"floor_style": "stone",
		"theme_color": Color(1.0, 0.68, 0.22),
		"grants": ["vampiric_fang"],
		"exits": [
			{"to": "room_11_threshold", "needs": ""},
			{"to": "room_17_glacial_vestibule", "needs": ""},
		],
	},

	# ================= ACT IV — THE FROZEN CATACOMBS (Rooms 17-26) =================
	"room_17_glacial_vestibule": {
		"title": "Glacial Vestibule",
		"section": 4,
		"beat_type": "rest",
		"intensity": 0.20,
		"x0": 8, "x1": 10, "z0": -15, "z1": -13,
		"floor_style": "ice",
		"theme_color": Color(0.42, 0.90, 1.0),
		"grants": [],
		"exits": [
			{"to": "room_16_hall_of_champions", "needs": ""},
			{"to": "room_18_permafrost_cloister", "needs": ""},
			{"to": "room_20_frostbite_crypt", "needs": ""},
		],
	},
	"room_18_permafrost_cloister": {
		"title": "Permafrost Cloister",
		"section": 4,
		"beat_type": "combat",
		"intensity": 0.65,
		"x0": 11, "x1": 14, "z0": -15, "z1": -13,
		"floor_style": "ice",
		"theme_color": Color(0.38, 0.86, 1.0),
		"grants": [],
		"exits": [
			{"to": "room_17_glacial_vestibule", "needs": ""},
			{"to": "room_19_mirror_ice_hall", "needs": ""},
			{"to": "room_21_pendulum_bridge", "needs": ""},
		],
	},
	"room_19_mirror_ice_hall": {
		"title": "Mirror-Ice Gallery",
		"section": 4,
		"beat_type": "hazard",
		"intensity": 0.70,
		"x0": 11, "x1": 14, "z0": -19, "z1": -16,
		"floor_style": "ice",
		"theme_color": Color(0.52, 0.94, 1.0),
		"grants": [],
		"exits": [
			{"to": "room_18_permafrost_cloister", "needs": ""},
			{"to": "room_23_frozen_archive", "needs": ""},
			{"to": "room_45_astral_gatehouse", "needs": ""},
		],
	},
	"room_20_frostbite_crypt": {
		"title": "Frostbite Ossuary",
		"section": 4,
		"beat_type": "combat",
		"intensity": 0.68,
		"x0": 8, "x1": 11, "z0": -12, "z1": -10,
		"floor_style": "crypt",
		"theme_color": Color(0.45, 0.82, 0.96),
		"grants": [],
		"exits": [
			{"to": "room_17_glacial_vestibule", "needs": ""},
			{"to": "room_22_icicle_ambush", "needs": ""},
		],
	},
	"room_21_pendulum_bridge": {
		"title": "Clockwork Pendulum Causeway",
		"section": 4,
		"beat_type": "hazard",
		"intensity": 0.76,
		"x0": 15, "x1": 18, "z0": -15, "z1": -13,
		"floor_style": "grate",
		"theme_color": Color(0.48, 0.88, 1.0),
		"grants": [],
		"exits": [
			{"to": "room_18_permafrost_cloister", "needs": ""},
			{"to": "room_22_icicle_ambush", "needs": ""},
			{"to": "room_23_frozen_archive", "needs": ""},
			{"to": "room_24_shrine_of_rime", "needs": "rime_seal_key"},
		],
	},
	"room_22_icicle_ambush": {
		"title": "Sub-Zero Catacomb",
		"section": 4,
		"beat_type": "combat",
		"intensity": 0.80,
		"x0": 12, "x1": 18, "z0": -12, "z1": -10,
		"floor_style": "ice",
		"theme_color": Color(0.36, 0.88, 1.0),
		"grants": ["rime_seal_key"],
		"exits": [
			{"to": "room_20_frostbite_crypt", "needs": ""},
			{"to": "room_21_pendulum_bridge", "needs": ""},
		],
	},
	"room_23_frozen_archive": {
		"title": "The Frozen Scriptorium",
		"section": 4,
		"beat_type": "puzzle",
		"intensity": 0.62,
		"x0": 15, "x1": 18, "z0": -19, "z1": -16,
		"floor_style": "wood",
		"theme_color": Color(0.50, 0.92, 1.0),
		"grants": ["rime_archive_lever"],
		"exits": [
			{"to": "room_19_mirror_ice_hall", "needs": ""},
			{"to": "room_21_pendulum_bridge", "needs": ""},
			{"to": "room_25_cryo_reliquary", "needs": "rime_archive_lever"},
		],
	},
	"room_24_shrine_of_rime": {
		"title": "Shrine of Eternal Rime",
		"section": 4,
		"beat_type": "rest",
		"intensity": 0.12,
		"x0": 19, "x1": 21, "z0": -15, "z1": -13,
		"floor_style": "ice",
		"theme_color": Color(0.42, 0.95, 1.0),
		"grants": [],
		"exits": [
			{"to": "room_21_pendulum_bridge", "needs": ""},
			{"to": "room_26_throne_of_permafrost", "needs": ""},
		],
	},
	"room_25_cryo_reliquary": {
		"title": "Hidden Cryo-Vault",
		"section": 4,
		"beat_type": "treasure",
		"intensity": 0.35,
		"x0": 19, "x1": 21, "z0": -19, "z1": -16,
		"floor_style": "ice",
		"theme_color": Color(0.58, 0.96, 1.0),
		"grants": [],
		"exits": [
			{"to": "room_23_frozen_archive", "needs": ""},
		],
	},
	"room_26_throne_of_permafrost": {
		"title": "Throne of Permafrost",
		"section": 4,
		"beat_type": "climax",
		"intensity": 0.96,
		"x0": 22, "x1": 27, "z0": -17, "z1": -12,
		"floor_style": "ice",
		"theme_color": Color(0.32, 0.92, 1.0),
		"grants": ["glacial_heart_key", "frostmourne_blade"],
		"exits": [
			{"to": "room_24_shrine_of_rime", "needs": ""},
		],
	},

	# ================= ACT V — THE ABYSSAL FORGE (Rooms 27-36) =================
	"room_27_slag_intake": {
		"title": "Slag Intake Conduit",
		"section": 5,
		"beat_type": "rest",
		"intensity": 0.22,
		"x0": -11, "x1": -9, "z0": -15, "z1": -13,
		"floor_style": "foundry",
		"theme_color": Color(1.0, 0.50, 0.16),
		"grants": [],
		"exits": [
			{"to": "room_15_alchemist_study", "needs": ""},
			{"to": "room_28_bellows_gallery", "needs": ""},
			{"to": "room_30_cinder_barracks", "needs": ""},
		],
	},
	"room_28_bellows_gallery": {
		"title": "Great Bellows Gallery",
		"section": 5,
		"beat_type": "combat",
		"intensity": 0.68,
		"x0": -15, "x1": -12, "z0": -15, "z1": -13,
		"floor_style": "foundry",
		"theme_color": Color(1.0, 0.44, 0.12),
		"grants": [],
		"exits": [
			{"to": "room_27_slag_intake", "needs": ""},
			{"to": "room_29_piston_foundry", "needs": ""},
			{"to": "room_31_flame_vent_walk", "needs": ""},
		],
	},
	"room_29_piston_foundry": {
		"title": "Stamper Piston Foundry",
		"section": 5,
		"beat_type": "hazard",
		"intensity": 0.76,
		"x0": -15, "x1": -12, "z0": -19, "z1": -16,
		"floor_style": "grate",
		"theme_color": Color(1.0, 0.48, 0.14),
		"grants": [],
		"exits": [
			{"to": "room_28_bellows_gallery", "needs": ""},
			{"to": "room_33_blueprint_vault", "needs": ""},
		],
	},
	"room_30_cinder_barracks": {
		"title": "Foundry Guardhouse",
		"section": 5,
		"beat_type": "combat",
		"intensity": 0.70,
		"x0": -12, "x1": -9, "z0": -12, "z1": -10,
		"floor_style": "foundry",
		"theme_color": Color(1.0, 0.42, 0.14),
		"grants": [],
		"exits": [
			{"to": "room_27_slag_intake", "needs": ""},
			{"to": "room_32_torin_smeltery", "needs": ""},
		],
	},
	"room_31_flame_vent_walk": {
		"title": "Infernal Vent Causeway",
		"section": 5,
		"beat_type": "hazard",
		"intensity": 0.78,
		"x0": -19, "x1": -16, "z0": -15, "z1": -13,
		"floor_style": "foundry",
		"theme_color": Color(1.0, 0.38, 0.10),
		"grants": [],
		"exits": [
			{"to": "room_28_bellows_gallery", "needs": ""},
			{"to": "room_32_torin_smeltery", "needs": ""},
			{"to": "room_33_blueprint_vault", "needs": ""},
			{"to": "room_35_crucible_approach", "needs": "foundry_master_key"},
		],
	},
	"room_32_torin_smeltery": {
		"title": "Ancestral Smeltery",
		"section": 5,
		"beat_type": "combat",
		"intensity": 0.82,
		"x0": -19, "x1": -13, "z0": -12, "z1": -10,
		"floor_style": "foundry",
		"theme_color": Color(1.0, 0.54, 0.16),
		"grants": ["foundry_master_key", "heavy_arbalest"],
		"exits": [
			{"to": "room_30_cinder_barracks", "needs": ""},
			{"to": "room_31_flame_vent_walk", "needs": ""},
		],
	},
	"room_33_blueprint_vault": {
		"title": "Dwarven Blueprint Vault",
		"section": 5,
		"beat_type": "puzzle",
		"intensity": 0.65,
		"x0": -19, "x1": -16, "z0": -19, "z1": -16,
		"floor_style": "wood",
		"theme_color": Color(1.0, 0.60, 0.20),
		"grants": ["forge_armory_lever"],
		"exits": [
			{"to": "room_29_piston_foundry", "needs": ""},
			{"to": "room_31_flame_vent_walk", "needs": ""},
			{"to": "room_34_obsidian_armory", "needs": "forge_armory_lever"},
		],
	},
	"room_34_obsidian_armory": {
		"title": "Secret Hellforge Armory",
		"section": 5,
		"beat_type": "treasure",
		"intensity": 0.35,
		"x0": -22, "x1": -20, "z0": -19, "z1": -16,
		"floor_style": "foundry",
		"theme_color": Color(1.0, 0.68, 0.22),
		"grants": [],
		"exits": [
			{"to": "room_33_blueprint_vault", "needs": ""},
		],
	},
	"room_35_crucible_approach": {
		"title": "Shrine of Embers",
		"section": 5,
		"beat_type": "rest",
		"intensity": 0.14,
		"x0": -22, "x1": -20, "z0": -15, "z1": -13,
		"floor_style": "foundry",
		"theme_color": Color(1.0, 0.56, 0.18),
		"grants": [],
		"exits": [
			{"to": "room_31_flame_vent_walk", "needs": ""},
			{"to": "room_36_core_crucible", "needs": ""},
		],
	},
	"room_36_core_crucible": {
		"title": "The Core Crucible",
		"section": 5,
		"beat_type": "climax",
		"intensity": 0.98,
		"x0": -28, "x1": -23, "z0": -17, "z1": -12,
		"floor_style": "boss",
		"theme_color": Color(1.0, 0.36, 0.08),
		"grants": ["abyssal_core_key", "vulcan_maul"],
		"exits": [
			{"to": "room_35_crucible_approach", "needs": ""},
		],
	},

	# ================= ACT VI — THE BLIGHTED MIRE (SOUTH WING, z: 3..13) =================
	"room_37_mire_descent": {
		"title": "Blighted Mire Descent",
		"section": 6,
		"beat_type": "rest",
		"intensity": 0.22,
		"x0": -3, "x1": -1, "z0": 3, "z1": 5,
		"floor_style": "mire",
		"theme_color": Color(0.32, 0.92, 0.36),
		"grants": [],
		"exits": [
			{"to": "room_03_trap_hall", "needs": ""},
			{"to": "room_38_sunken_graveyard", "needs": ""},
			{"to": "room_40_bone_orchard", "needs": ""},
		],
	},
	"room_38_sunken_graveyard": {
		"title": "Sunken Mire Graveyard",
		"section": 6,
		"beat_type": "combat",
		"intensity": 0.66,
		"x0": -7, "x1": -4, "z0": 3, "z1": 5,
		"floor_style": "mire",
		"theme_color": Color(0.28, 0.86, 0.34),
		"grants": [],
		"exits": [
			{"to": "room_37_mire_descent", "needs": ""},
			{"to": "room_39_cauldron_hollow", "needs": ""},
		],
	},
	"room_39_cauldron_hollow": {
		"title": "Cauldron Hollow",
		"section": 6,
		"beat_type": "hazard",
		"intensity": 0.72,
		"x0": -7, "x1": -4, "z0": 6, "z1": 8,
		"floor_style": "mire",
		"theme_color": Color(0.38, 0.96, 0.32),
		"grants": [],
		"exits": [
			{"to": "room_38_sunken_graveyard", "needs": ""},
			{"to": "room_40_bone_orchard", "needs": ""},
			{"to": "room_42_venom_aqueduct", "needs": ""},
		],
	},
	"room_40_bone_orchard": {
		"title": "Withered Bone Orchard",
		"section": 6,
		"beat_type": "combat",
		"intensity": 0.70,
		"x0": -3, "x1": -1, "z0": 6, "z1": 8,
		"floor_style": "dirt",
		"theme_color": Color(0.42, 0.88, 0.36),
		"grants": ["mire_grotto_lever"],
		"exits": [
			{"to": "room_37_mire_descent", "needs": ""},
			{"to": "room_39_cauldron_hollow", "needs": ""},
			{"to": "room_41_alchemists_grotto", "needs": "mire_grotto_lever"},
		],
	},
	"room_41_alchemists_grotto": {
		"title": "Secret Apothecary Grotto",
		"section": 6,
		"beat_type": "treasure",
		"intensity": 0.30,
		"x0": 0, "x1": 3, "z0": 6, "z1": 8,
		"floor_style": "mire",
		"theme_color": Color(0.46, 0.98, 0.50),
		"grants": [],
		"exits": [
			{"to": "room_40_bone_orchard", "needs": ""},
		],
	},
	"room_42_venom_aqueduct": {
		"title": "Venom Aqueduct",
		"section": 6,
		"beat_type": "combat",
		"intensity": 0.78,
		"x0": -11, "x1": -8, "z0": 6, "z1": 8,
		"floor_style": "mire",
		"theme_color": Color(0.30, 0.94, 0.34),
		"grants": ["mire_seal_key"],
		"exits": [
			{"to": "room_39_cauldron_hollow", "needs": ""},
			{"to": "room_43_shrine_of_blight", "needs": "mire_seal_key"},
		],
	},
	"room_43_shrine_of_blight": {
		"title": "Shrine of Blight",
		"section": 6,
		"beat_type": "rest",
		"intensity": 0.16,
		"x0": -11, "x1": -8, "z0": 9, "z1": 11,
		"floor_style": "stone",
		"theme_color": Color(0.36, 0.96, 0.48),
		"grants": [],
		"exits": [
			{"to": "room_42_venom_aqueduct", "needs": ""},
			{"to": "room_44_matriarch_bog", "needs": ""},
		],
	},
	"room_44_matriarch_bog": {
		"title": "The Matriarch's Bog",
		"section": 6,
		"beat_type": "climax",
		"intensity": 0.96,
		"x0": -16, "x1": -12, "z0": 8, "z1": 13,
		"floor_style": "mire",
		"theme_color": Color(0.28, 0.98, 0.34),
		"grants": ["mire_crown_key", "venomfang_cleaver"],
		"exits": [
			{"to": "room_43_shrine_of_blight", "needs": ""},
		],
	},

	# ================= ACT VII — THE ASTRAL CITADEL (NORTH-EAST WING, x: 11..23, z: -32..-20) =================
	"room_45_astral_gatehouse": {
		"title": "Astral Gatehouse",
		"section": 7,
		"beat_type": "rest",
		"intensity": 0.28,
		"x0": 11, "x1": 14, "z0": -22, "z1": -20,
		"floor_style": "astral",
		"theme_color": Color(0.62, 0.72, 1.0),
		"grants": [],
		"exits": [
			{"to": "room_19_mirror_ice_hall", "needs": ""},
			{"to": "room_46_prism_corridor", "needs": ""},
			{"to": "room_47_starlight_nave", "needs": ""},
		],
	},
	"room_46_prism_corridor": {
		"title": "Void Prism Corridor",
		"section": 7,
		"beat_type": "hazard",
		"intensity": 0.76,
		"x0": 15, "x1": 18, "z0": -22, "z1": -20,
		"floor_style": "astral",
		"theme_color": Color(0.56, 0.86, 1.0),
		"grants": [],
		"exits": [
			{"to": "room_45_astral_gatehouse", "needs": ""},
			{"to": "room_48_celestial_orrery", "needs": ""},
		],
	},
	"room_47_starlight_nave": {
		"title": "Starlight Nave",
		"section": 7,
		"beat_type": "combat",
		"intensity": 0.78,
		"x0": 11, "x1": 14, "z0": -26, "z1": -23,
		"floor_style": "astral",
		"theme_color": Color(0.68, 0.60, 1.0),
		"grants": [],
		"exits": [
			{"to": "room_45_astral_gatehouse", "needs": ""},
			{"to": "room_48_celestial_orrery", "needs": ""},
			{"to": "room_50_void_gallery", "needs": ""},
		],
	},
	"room_48_celestial_orrery": {
		"title": "Celestial Orrery",
		"section": 7,
		"beat_type": "combat",
		"intensity": 0.80,
		"x0": 15, "x1": 18, "z0": -26, "z1": -23,
		"floor_style": "astral",
		"theme_color": Color(0.84, 0.72, 1.0),
		"grants": ["astral_orrery_lever"],
		"exits": [
			{"to": "room_46_prism_corridor", "needs": ""},
			{"to": "room_47_starlight_nave", "needs": ""},
			{"to": "room_49_star_reliquary", "needs": "astral_orrery_lever"},
		],
	},
	"room_49_star_reliquary": {
		"title": "Starlight Reliquary",
		"section": 7,
		"beat_type": "treasure",
		"intensity": 0.32,
		"x0": 19, "x1": 21, "z0": -26, "z1": -23,
		"floor_style": "astral",
		"theme_color": Color(1.0, 0.88, 0.44),
		"grants": [],
		"exits": [
			{"to": "room_48_celestial_orrery", "needs": ""},
		],
	},
	"room_50_void_gallery": {
		"title": "Gallery of the Void",
		"section": 7,
		"beat_type": "combat",
		"intensity": 0.84,
		"x0": 11, "x1": 14, "z0": -30, "z1": -27,
		"floor_style": "astral",
		"theme_color": Color(0.62, 0.48, 1.0),
		"grants": ["astral_cipher_key"],
		"exits": [
			{"to": "room_47_starlight_nave", "needs": ""},
			{"to": "room_51_shrine_of_stars", "needs": "astral_cipher_key"},
		],
	},
	"room_51_shrine_of_stars": {
		"title": "Shrine of Stars",
		"section": 7,
		"beat_type": "rest",
		"intensity": 0.16,
		"x0": 15, "x1": 17, "z0": -30, "z1": -27,
		"floor_style": "astral",
		"theme_color": Color(0.72, 0.90, 1.0),
		"grants": [],
		"exits": [
			{"to": "room_50_void_gallery", "needs": ""},
			{"to": "room_52_astral_sanctum", "needs": ""},
		],
	},
	"room_52_astral_sanctum": {
		"title": "The Astral Sanctum",
		"section": 7,
		"beat_type": "climax",
		"intensity": 0.99,
		"x0": 18, "x1": 23, "z0": -32, "z1": -27,
		"floor_style": "astral",
		"theme_color": Color(0.96, 0.84, 0.46),
		"grants": ["starlight_sigil", "astral_greatspear"],
		"exits": [
			{"to": "room_51_shrine_of_stars", "needs": ""},
		],
	},
}

# Exact physical doorway specs placed on shared canonical grid edges:
const DOORS: Array[Dictionary] = [
	# Acts I - III
	{"id": "door_01_02", "orient": "H", "gx": 1, "gz": 0, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_01_03", "orient": "V", "gx": -1, "gz": 1, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_03_04", "orient": "H", "gx": -2, "gz": 0, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_02_04", "orient": "V", "gx": -1, "gz": -2, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_02_05", "orient": "H", "gx": 1, "gz": -4, "key": "bronze_key", "key_name": "Bronze Key", "mech": false, "hint": ""},
	{"id": "door_05_06", "orient": "V", "gx": -1, "gz": -6, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_05_07", "orient": "V", "gx": 3, "gz": -6, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_06_08", "orient": "H", "gx": -2, "gz": -8, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_07_09", "orient": "H", "gx": 5, "gz": -8, "key": "", "key_name": "", "mech": true, "hint": "Sealed — Look for a hidden lever in the Shrine of Iron."},
	{"id": "door_05_10", "orient": "H", "gx": 2, "gz": -8, "key": "crypt_key", "key_name": "Crypt Key", "mech": false, "hint": ""},
	{"id": "door_10_11", "orient": "H", "gx": 1, "gz": -12, "key": "", "key_name": "", "mech": true, "hint": "Step on BOTH Runic Pressure Plates in this chamber to unseal."},
	{"id": "door_11_12", "orient": "H", "gx": 1, "gz": -15, "key": "", "key_name": "", "mech": true, "hint": "Sealed — Defeat all 5 Sub-Bosses to unseal the Final Boss Gate!"},
	{"id": "door_08_13", "orient": "V", "gx": -5, "gz": -10, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_11_14", "orient": "V", "gx": -1, "gz": -14, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_14_15", "orient": "V", "gx": -5, "gz": -14, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_11_16", "orient": "V", "gx": 3, "gz": -14, "key": "", "key_name": "", "mech": false, "hint": ""},

	# Act IV — The Frozen Catacombs (East Wing)
	{"id": "door_16_17", "orient": "V", "gx": 7, "gz": -14, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_17_18", "orient": "V", "gx": 10, "gz": -14, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_17_20", "orient": "H", "gx": 9, "gz": -12, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_18_19", "orient": "H", "gx": 12, "gz": -15, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_18_21", "orient": "V", "gx": 14, "gz": -14, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_19_23", "orient": "V", "gx": 14, "gz": -17, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_20_22", "orient": "V", "gx": 11, "gz": -11, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_21_22", "orient": "H", "gx": 16, "gz": -12, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_21_23", "orient": "H", "gx": 16, "gz": -15, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_21_24", "orient": "V", "gx": 18, "gz": -14, "key": "rime_seal_key", "key_name": "Rime Seal Key", "mech": false, "hint": ""},
	{"id": "door_23_25", "orient": "V", "gx": 18, "gz": -17, "key": "", "key_name": "", "mech": true, "hint": "Sealed — Pull the Scriptorium Runic Lever to unseal the Cryo-Vault."},
	{"id": "door_24_26", "orient": "V", "gx": 21, "gz": -14, "key": "", "key_name": "", "mech": false, "hint": ""},

	# Act V — The Abyssal Forge (West Wing)
	{"id": "door_15_27", "orient": "V", "gx": -9, "gz": -14, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_27_28", "orient": "V", "gx": -12, "gz": -14, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_27_30", "orient": "H", "gx": -10, "gz": -12, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_28_29", "orient": "H", "gx": -13, "gz": -15, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_28_31", "orient": "V", "gx": -16, "gz": -14, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_29_33", "orient": "V", "gx": -16, "gz": -17, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_30_32", "orient": "V", "gx": -13, "gz": -11, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_31_32", "orient": "H", "gx": -17, "gz": -12, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_31_33", "orient": "H", "gx": -17, "gz": -15, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_31_35", "orient": "V", "gx": -20, "gz": -14, "key": "foundry_master_key", "key_name": "Foundry Master Key", "mech": false, "hint": ""},
	{"id": "door_33_34", "orient": "V", "gx": -20, "gz": -17, "key": "", "key_name": "", "mech": true, "hint": "Sealed — Pull the Blueprint Vault Lever to unseal the Hellforge Armory."},
	{"id": "door_35_36", "orient": "V", "gx": -23, "gz": -14, "key": "", "key_name": "", "mech": false, "hint": ""},

	# Act VI — The Blighted Mire (South Wing)
	{"id": "door_03_37", "orient": "H", "gx": -2, "gz": 3, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_37_38", "orient": "V", "gx": -4, "gz": 4, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_38_39", "orient": "H", "gx": -6, "gz": 6, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_37_40", "orient": "H", "gx": -2, "gz": 6, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_39_40", "orient": "V", "gx": -4, "gz": 7, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_40_41", "orient": "V", "gx": -1, "gz": 7, "key": "", "key_name": "", "mech": true, "hint": "Sealed — Pull the Bone Orchard Lever to unseal the Secret Apothecary Grotto."},
	{"id": "door_39_42", "orient": "V", "gx": -8, "gz": 7, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_42_43", "orient": "H", "gx": -10, "gz": 9, "key": "mire_seal_key", "key_name": "Mire Seal Key", "mech": false, "hint": ""},
	{"id": "door_43_44", "orient": "V", "gx": -12, "gz": 10, "key": "", "key_name": "", "mech": false, "hint": ""},

	# Act VII — The Astral Citadel (North-East Wing)
	{"id": "door_19_45", "orient": "H", "gx": 12, "gz": -19, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_45_46", "orient": "V", "gx": 14, "gz": -21, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_45_47", "orient": "H", "gx": 12, "gz": -22, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_46_48", "orient": "H", "gx": 16, "gz": -22, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_47_48", "orient": "V", "gx": 14, "gz": -24, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_48_49", "orient": "V", "gx": 18, "gz": -24, "key": "", "key_name": "", "mech": true, "hint": "Sealed — Pull the Celestial Orrery Lever to unseal the Starlight Reliquary."},
	{"id": "door_47_50", "orient": "H", "gx": 12, "gz": -26, "key": "", "key_name": "", "mech": false, "hint": ""},
	{"id": "door_50_51", "orient": "V", "gx": 14, "gz": -28, "key": "astral_cipher_key", "key_name": "Astral Cipher Key", "mech": false, "hint": ""},
	{"id": "door_51_52", "orient": "V", "gx": 17, "gz": -28, "key": "", "key_name": "", "mech": false, "hint": ""},
]

const CRITICAL_BEATS: Array[String] = [
	"room_01_entrance",
	"room_02_barracks",
	"room_04_armory",
	"room_05_crossroads",
	"room_06_spike_gauntlet",
	"room_08_stalkers_lair",
	"room_07_shrine",
	"room_10_puzzle",
	"room_11_threshold",
	"room_12_boss_arena",
]


static func room_center_world(room_id: String) -> Vector3:
	var r: Dictionary = ROOMS.get(room_id, ROOMS["room_01_entrance"])
	var cx := (float(int(r["x0"]) + int(r["x1"])) * 0.5) * TILE_SIZE
	var cz := (float(int(r["z0"]) + int(r["z1"])) * 0.5) * TILE_SIZE
	return Vector3(cx, 0.1, cz)


static func is_boss_room_defeated(rid: String) -> bool:
	if not is_instance_valid(GameManager):
		return false
	match rid:
		"room_13_ossuary_vault":
			return GameManager.necrolord_defeated_flag
		"room_26_throne_of_permafrost":
			return GameManager.frost_lich_defeated_flag
		"room_36_core_crucible":
			return GameManager.forge_golem_defeated_flag
		"room_44_matriarch_bog":
			return GameManager.matriarch_defeated_flag
		"room_52_astral_sanctum":
			return GameManager.astral_seraph_defeated_flag
		"room_12_boss_arena":
			return GameManager.boss_defeated_flag
		_:
			return false


static func goal_reachable(start_room: String, goal_room: String) -> bool:
	var pending: Array[Dictionary] = [{"room": start_room, "keys": {}}]
	var visited: Dictionary = {}
	while not pending.is_empty():
		var st: Dictionary = pending.pop_back()
		var room: String = st["room"]
		var have: Dictionary = (st["keys"] as Dictionary).duplicate()
		var info: Dictionary = ROOMS.get(room, {})
		for g in info.get("grants", []):
			have[str(g)] = true
		if SUB_BOSS_ROOMS.has(room):
			have["seal_" + room] = true
			var seals := 0
			for sb_rid: String in SUB_BOSS_ROOMS:
				if have.has("seal_" + sb_rid):
					seals += 1
			if seals >= SUB_BOSS_ROOMS.size():
				have["five_boss_seals"] = true
		var key_names := PackedStringArray()
		for k in have.keys():
			key_names.append(str(k))
		key_names.sort()
		var sig := room + "|" + ",".join(key_names)
		if visited.has(sig):
			continue
		visited[sig] = true
		if room == goal_room:
			return true
		for ex in info.get("exits", []):
			var needs: String = str(ex.get("needs", ""))
			if needs.is_empty() or have.has(needs):
				pending.append({"room": str(ex["to"]), "keys": have})
	return false


static func check_all_rooms_reachable(start_room: String = "room_01_entrance") -> PackedStringArray:
	var unreachable := PackedStringArray()
	for rid: String in ROOMS.keys():
		if not goal_reachable(start_room, rid):
			unreachable.append(rid)
	return unreachable


static func check_room_overlaps() -> PackedStringArray:
	var errors := PackedStringArray()
	var occupied: Dictionary = {}
	for rid: String in ROOMS.keys():
		var r: Dictionary = ROOMS[rid]
		for gx in range(int(r["x0"]), int(r["x1"]) + 1):
			for gz in range(int(r["z0"]), int(r["z1"]) + 1):
				var cell := "%d,%d" % [gx, gz]
				if occupied.has(cell):
					errors.append("Cell %s overlapped by %s and %s" % [cell, occupied[cell], rid])
				else:
					occupied[cell] = rid
	return errors


static func pacing_problems() -> PackedStringArray:
	var problems := PackedStringArray()
	var high_run := 0
	for i in CRITICAL_BEATS.size():
		var rid: String = CRITICAL_BEATS[i]
		var info: Dictionary = ROOMS[rid]
		var inten := float(info["intensity"])
		high_run = high_run + 1 if inten >= 0.72 else 0
		if high_run > 2:
			problems.append("%s: %d high-intensity beats in a row" % [rid, high_run])
		if str(info["beat_type"]) == "climax" and (i == 0 or str(ROOMS[CRITICAL_BEATS[i - 1]]["beat_type"]) != "rest"):
			problems.append("%s: no rest beat before climax" % rid)
	if str(ROOMS[CRITICAL_BEATS[0]]["beat_type"]) != "teach":
		problems.append("First room is not a teach beat")
	return problems


static func find_bfs_path(from_room: String, to_room: String) -> Array[String]:
	var out: Array[String] = []
	if not ROOMS.has(from_room) or not ROOMS.has(to_room):
		return out
	if from_room == to_room:
		out.append(from_room)
		return out
	var queue: Array[String] = [from_room]
	var parent_map: Dictionary = {from_room: ""}
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		if cur == to_room:
			break
		var info: Dictionary = ROOMS.get(cur, {})
		for ex in info.get("exits", []):
			var nxt: String = str(ex["to"])
			if not parent_map.has(nxt):
				parent_map[nxt] = cur
				queue.append(nxt)
	if not parent_map.has(to_room):
		return out
	var step := to_room
	while not step.is_empty():
		out.push_front(step)
		step = str(parent_map.get(step, ""))
	return out


static func get_active_goal_info() -> Dictionary:
	if is_instance_valid(GameManager):
		if not GameManager.has_key("bronze_key") and not GameManager.unlocked_doors.get("door_02_05", false):
			return {"goal_room": "room_04_armory", "goal_title": "Get Bronze Key"}
		if not GameManager.has_key("crypt_key") and not GameManager.unlocked_doors.get("door_05_10", false):
			return {"goal_room": "room_08_stalkers_lair", "goal_title": "Get Crypt Key"}
		if not GameManager.unlocked_doors.get("door_10_11", false):
			return {"goal_room": "room_10_puzzle", "goal_title": "Step on 2 Plates"}
		var sub_done := GameManager.get_sub_bosses_defeated_count()
		if sub_done < GameManager.SUB_BOSS_TOTAL:
			var next_boss_room := "room_13_ossuary_vault"
			for sb_rid: String in SUB_BOSS_ROOMS:
				if not is_boss_room_defeated(sb_rid):
					next_boss_room = sb_rid
					break
			return {"goal_room": next_boss_room, "goal_title": "Sub-Bosses: %d / %d" % [sub_done, GameManager.SUB_BOSS_TOTAL]}
		if not GameManager.boss_defeated_flag:
			return {"goal_room": "room_12_boss_arena", "goal_title": "Beat Obsidian Warden"}
		return {"goal_room": "room_12_boss_arena", "goal_title": "Enter Escape Portal!"}

	return {"goal_room": "room_04_armory", "goal_title": "Get Bronze Key"}


static func get_wayfinder_step(from_room: String) -> Dictionary:
	var goal := get_active_goal_info()
	var goal_room: String = str(goal.get("goal_room", "room_04_armory"))
	var goal_title: String = str(goal.get("goal_title", "Explore"))
	var path := find_bfs_path(from_room, goal_room)
	if path.is_empty():
		return {}
	if path.size() == 1:
		return {
			"goal_room": goal_room,
			"goal_title": goal_title,
			"next_room": goal_room,
			"next_title": str((ROOMS[goal_room] as Dictionary).get("title", goal_room)),
			"direction": "Here",
			"world_target": room_center_world(goal_room),
			"at_goal": true,
		}
	var next_room: String = path[1]
	var cur_c := room_center_world(from_room)
	var nxt_c := room_center_world(next_room)
	var delta := nxt_c - cur_c
	var dir_txt := "North"
	if absf(delta.x) > absf(delta.z):
		dir_txt = "East" if delta.x > 0.0 else "West"
	else:
		dir_txt = "South" if delta.z > 0.0 else "North"
	return {
		"goal_room": goal_room,
		"goal_title": goal_title,
		"next_room": next_room,
		"next_title": str((ROOMS[next_room] as Dictionary).get("title", next_room)),
		"direction": dir_txt,
		"world_target": cur_c.lerp(nxt_c, 0.52),
		"at_goal": false,
	}
