class_name EquipmentSystem
extends RefCounted

# 3-Slot Equippable Armor (Helm, Cuirass, Greaves across 5 Sets = 15 Pieces),
# 5 Loot Rarity Tiers, and 2-Socket Weapon Rune Enchanting & Forging System.

const RARITY_ORDER: Array[String] = ["common", "uncommon", "rare", "epic", "mythic"]

const RARITY_META: Dictionary = {
	"common": {
		"title": "Common",
		"mult": 1.00,
		"color": Color(0.80, 0.82, 0.86),
		"beam_height": 0.0,
	},
	"uncommon": {
		"title": "Uncommon",
		"mult": 1.15,
		"color": Color(0.32, 0.90, 0.46),
		"beam_height": 1.5,
	},
	"rare": {
		"title": "Rare",
		"mult": 1.32,
		"color": Color(0.30, 0.70, 1.0),
		"beam_height": 2.2,
	},
	"epic": {
		"title": "Epic",
		"mult": 1.52,
		"color": Color(0.78, 0.36, 1.0),
		"beam_height": 3.0,
	},
	"mythic": {
		"title": "Mythic",
		"mult": 1.80,
		"color": Color(1.0, 0.62, 0.14),
		"beam_height": 4.0,
	},
}

const ARMOR_SLOTS: Array[String] = ["helm", "cuirass", "greaves"]

const SET_DEFINITIONS: Dictionary = {
	"squire_iron": {
		"title": "Squire's Iron",
		"rarity": "common",
		"bonus_2pc": "+20 HP & +15 Stamina",
		"bonus_3pc": "+8% Block & +6% Armor",
		"color": Color(0.78, 0.80, 0.85),
	},
	"vanguard_crusader": {
		"title": "Vanguard Crusader",
		"rarity": "rare",
		"bonus_2pc": "+15% Melee & +20% Guard Break",
		"bonus_3pc": "Parries heal +16 HP & stun nearby foes",
		"color": Color(0.98, 0.82, 0.36),
	},
	"glacial_runemail": {
		"title": "Glacial Runemail",
		"rarity": "epic",
		"bonus_2pc": "+25% Ice Power & strong ice grip",
		"bonus_3pc": "Taking hits chills foes & adds +25 Shield",
		"color": Color(0.42, 0.90, 1.0),
	},
	"infernal_forged": {
		"title": "Infernal Forged",
		"rarity": "epic",
		"bonus_2pc": "+25% Fire Power & +45% Fire Armor",
		"bonus_3pc": "Heavy Slams & Fireballs cause extra blasts",
		"color": Color(1.0, 0.44, 0.14),
	},
	"abyssal_sovereign": {
		"title": "Abyssal Sovereign",
		"rarity": "mythic",
		"bonus_2pc": "+16% All Damage & +10% Crit",
		"bonus_3pc": "+20% Faster Skills; +12 HP & +10 Mana on kill",
		"color": Color(0.84, 0.38, 1.0),
	},
	"blighted_stalker": {
		"title": "Blighted Stalker",
		"rarity": "epic",
		"bonus_2pc": "+25% Poison/Bleed & Poison Immunity",
		"bonus_3pc": "Poison & Bleed hits heal +6 HP",
		"color": Color(0.32, 0.94, 0.36),
	},
	"celestial_seraph": {
		"title": "Celestial Seraph",
		"rarity": "mythic",
		"bonus_2pc": "+18% All Damage & +25% Overdrive Gain",
		"bonus_3pc": "+14% Crit, +25% Faster Skills & Star Nova",
		"color": Color(0.98, 0.88, 0.46),
	},
}

const ARMOR_DB: Dictionary = {
	# --- Set 1: Squire's Iron (Starter) ---
	"iron_helm": {
		"id": "iron_helm", "slot": "helm", "set_id": "squire_iron", "rarity": "common",
		"display_name": "Squire's Iron Greathelm",
		"description": "Dependable riveted iron visor worn by dungeon watchmen.",
		"price": 0, "hp_bonus": 10.0, "defense": 0.03, "mana_bonus": 0.0, "stamina_bonus": 5.0,
		"melee_bonus": 0.0, "spell_bonus": 0.0, "crit_bonus": 0.0, "move_bonus": 0.0,
		"tint": Color(0.95, 0.96, 1.0), "metallic": 0.55, "roughness": 0.48, "emission": Color(0, 0, 0), "emission_energy": 0.0,
	},
	"iron_cuirass": {
		"id": "iron_cuirass", "slot": "cuirass", "set_id": "squire_iron", "rarity": "common",
		"display_name": "Squire's Iron Brigandine",
		"description": "Steel breastplate over padded gambeson.",
		"price": 0, "hp_bonus": 15.0, "defense": 0.05, "mana_bonus": 0.0, "stamina_bonus": 5.0,
		"melee_bonus": 0.0, "spell_bonus": 0.0, "crit_bonus": 0.0, "move_bonus": 0.0,
		"tint": Color(0.95, 0.96, 1.0), "metallic": 0.55, "roughness": 0.48, "emission": Color(0, 0, 0), "emission_energy": 0.0,
	},
	"iron_greaves": {
		"id": "iron_greaves", "slot": "greaves", "set_id": "squire_iron", "rarity": "common",
		"display_name": "Squire's Iron Sabatons",
		"description": "Sturdy iron-shod greaves suited for damp stone vaults.",
		"price": 0, "hp_bonus": 10.0, "defense": 0.02, "mana_bonus": 0.0, "stamina_bonus": 10.0,
		"melee_bonus": 0.0, "spell_bonus": 0.0, "crit_bonus": 0.0, "move_bonus": 0.02,
		"tint": Color(0.95, 0.96, 1.0), "metallic": 0.55, "roughness": 0.48, "emission": Color(0, 0, 0), "emission_energy": 0.0,
	},

	# --- Set 2: Vanguard Crusader (Rare) ---
	"vanguard_helm": {
		"id": "vanguard_helm", "slot": "helm", "set_id": "vanguard_crusader", "rarity": "rare",
		"display_name": "Crusader's Sun-Crest Helm",
		"description": "Gilded paladin helm blessed in the Sanctum Reliquary.",
		"price": 150, "hp_bonus": 25.0, "defense": 0.06, "mana_bonus": 10.0, "stamina_bonus": 10.0,
		"melee_bonus": 0.05, "spell_bonus": 0.0, "crit_bonus": 0.03, "move_bonus": 0.0,
		"tint": Color(1.0, 0.88, 0.56), "metallic": 0.86, "roughness": 0.26, "emission": Color(1.0, 0.78, 0.24), "emission_energy": 0.14,
	},
	"vanguard_cuirass": {
		"id": "vanguard_cuirass", "slot": "cuirass", "set_id": "vanguard_crusader", "rarity": "rare",
		"display_name": "Crusader's Sunplate Cuirass",
		"description": "Fluted golden steel breastplate built to weather bone-shattering blows.",
		"price": 190, "hp_bonus": 40.0, "defense": 0.09, "mana_bonus": 10.0, "stamina_bonus": 15.0,
		"melee_bonus": 0.07, "spell_bonus": 0.0, "crit_bonus": 0.0, "move_bonus": 0.0,
		"tint": Color(1.0, 0.88, 0.56), "metallic": 0.86, "roughness": 0.26, "emission": Color(1.0, 0.78, 0.24), "emission_energy": 0.14,
	},
	"vanguard_greaves": {
		"id": "vanguard_greaves", "slot": "greaves", "set_id": "vanguard_crusader", "rarity": "rare",
		"display_name": "Crusader's March Greaves",
		"description": "Articulated war greaves balancing unyielding stance with swift footwork.",
		"price": 145, "hp_bonus": 22.0, "defense": 0.05, "mana_bonus": 0.0, "stamina_bonus": 20.0,
		"melee_bonus": 0.04, "spell_bonus": 0.0, "crit_bonus": 0.0, "move_bonus": 0.06,
		"tint": Color(1.0, 0.88, 0.56), "metallic": 0.86, "roughness": 0.26, "emission": Color(1.0, 0.78, 0.24), "emission_energy": 0.14,
	},

	# --- Set 3: Glacial Runemail (Epic — Act IV Frozen Catacombs) ---
	"glacial_helm": {
		"id": "glacial_helm", "slot": "helm", "set_id": "glacial_runemail", "rarity": "epic",
		"display_name": "Crownplate of Eternal Rime",
		"description": "Silvered runemail etched with crystalline frost sigils.",
		"price": 240, "hp_bonus": 32.0, "defense": 0.07, "mana_bonus": 25.0, "stamina_bonus": 10.0,
		"melee_bonus": 0.04, "spell_bonus": 0.08, "crit_bonus": 0.05, "move_bonus": 0.0,
		"tint": Color(0.62, 0.90, 1.0), "metallic": 0.78, "roughness": 0.18, "emission": Color(0.24, 0.80, 1.0), "emission_energy": 0.26,
	},
	"glacial_cuirass": {
		"id": "glacial_cuirass", "slot": "cuirass", "set_id": "glacial_runemail", "rarity": "epic",
		"display_name": "Glacial Runemail Hauberk",
		"description": "Drinks in the bitter cold of the Catacombs to harden like diamond ice.",
		"price": 280, "hp_bonus": 48.0, "defense": 0.11, "mana_bonus": 30.0, "stamina_bonus": 15.0,
		"melee_bonus": 0.05, "spell_bonus": 0.10, "crit_bonus": 0.04, "move_bonus": 0.0,
		"tint": Color(0.62, 0.90, 1.0), "metallic": 0.78, "roughness": 0.18, "emission": Color(0.24, 0.80, 1.0), "emission_energy": 0.26,
	},
	"glacial_greaves": {
		"id": "glacial_greaves", "slot": "greaves", "set_id": "glacial_runemail", "rarity": "epic",
		"display_name": "Rimewalker Spiked Treads",
		"description": "Crampon-cleated frost greaves that bite effortlessly into slick ice.",
		"price": 230, "hp_bonus": 28.0, "defense": 0.06, "mana_bonus": 15.0, "stamina_bonus": 25.0,
		"melee_bonus": 0.0, "spell_bonus": 0.06, "crit_bonus": 0.04, "move_bonus": 0.10,
		"tint": Color(0.62, 0.90, 1.0), "metallic": 0.78, "roughness": 0.18, "emission": Color(0.24, 0.80, 1.0), "emission_energy": 0.26,
	},

	# --- Set 4: Infernal Forged (Epic — Act V Abyssal Forge) ---
	"infernal_helm": {
		"id": "infernal_helm", "slot": "helm", "set_id": "infernal_forged", "rarity": "epic",
		"display_name": "Hellforge Dread Visor",
		"description": "Quenched in molten slag by Master Torin's ancestors; glows with inner embers.",
		"price": 250, "hp_bonus": 38.0, "defense": 0.08, "mana_bonus": 18.0, "stamina_bonus": 12.0,
		"melee_bonus": 0.08, "spell_bonus": 0.08, "crit_bonus": 0.03, "move_bonus": 0.0,
		"tint": Color(0.38, 0.26, 0.24), "metallic": 0.88, "roughness": 0.30, "emission": Color(1.0, 0.36, 0.06), "emission_energy": 0.32,
	},
	"infernal_cuirass": {
		"id": "infernal_cuirass", "slot": "cuirass", "set_id": "infernal_forged", "rarity": "epic",
		"display_name": "Infernal Furnace Breastplate",
		"description": "Blackened foundry steel veined with searing magma channels.",
		"price": 295, "hp_bonus": 55.0, "defense": 0.12, "mana_bonus": 20.0, "stamina_bonus": 18.0,
		"melee_bonus": 0.10, "spell_bonus": 0.10, "crit_bonus": 0.0, "move_bonus": 0.0,
		"tint": Color(0.38, 0.26, 0.24), "metallic": 0.88, "roughness": 0.30, "emission": Color(1.0, 0.36, 0.06), "emission_energy": 0.32,
	},
	"infernal_greaves": {
		"id": "infernal_greaves", "slot": "greaves", "set_id": "infernal_forged", "rarity": "epic",
		"display_name": "Cinderstrider Sabatons",
		"description": "Allows the wearer to stride over superheated foundry grates unhindered.",
		"price": 240, "hp_bonus": 34.0, "defense": 0.07, "mana_bonus": 10.0, "stamina_bonus": 22.0,
		"melee_bonus": 0.06, "spell_bonus": 0.05, "crit_bonus": 0.03, "move_bonus": 0.07,
		"tint": Color(0.38, 0.26, 0.24), "metallic": 0.88, "roughness": 0.30, "emission": Color(1.0, 0.36, 0.06), "emission_energy": 0.32,
	},

	# --- Set 5: Abyssal Sovereign (Mythic — Endgame / Endless Abyss / Boss Rush) ---
	"abyssal_helm": {
		"id": "abyssal_helm", "slot": "helm", "set_id": "abyssal_sovereign", "rarity": "mythic",
		"display_name": "Diadem-Helm of the Sovereign",
		"description": "Mythic obsidian war-crown humming with conquered void energy.",
		"price": 420, "hp_bonus": 50.0, "defense": 0.10, "mana_bonus": 35.0, "stamina_bonus": 20.0,
		"melee_bonus": 0.10, "spell_bonus": 0.10, "crit_bonus": 0.06, "move_bonus": 0.04,
		"tint": Color(0.46, 0.32, 0.62), "metallic": 0.92, "roughness": 0.20, "emission": Color(0.76, 0.28, 1.0), "emission_energy": 0.36,
	},
	"abyssal_cuirass": {
		"id": "abyssal_cuirass", "slot": "cuirass", "set_id": "abyssal_sovereign", "rarity": "mythic",
		"display_name": "Aegis-Mantle of the Abyss",
		"description": "Forged from Warden obsidian, Frost Lich crystal, and Golem heart-iron.",
		"price": 480, "hp_bonus": 75.0, "defense": 0.15, "mana_bonus": 40.0, "stamina_bonus": 25.0,
		"melee_bonus": 0.12, "spell_bonus": 0.12, "crit_bonus": 0.05, "move_bonus": 0.04,
		"tint": Color(0.46, 0.32, 0.62), "metallic": 0.92, "roughness": 0.20, "emission": Color(0.76, 0.28, 1.0), "emission_energy": 0.36,
	},
	"abyssal_greaves": {
		"id": "abyssal_greaves", "slot": "greaves", "set_id": "abyssal_sovereign", "rarity": "mythic",
		"display_name": "Voidstep Sovereign Greaves",
		"description": "Feather-light obsidian greaves that blur with astral swiftness.",
		"price": 400, "hp_bonus": 45.0, "defense": 0.09, "mana_bonus": 25.0, "stamina_bonus": 30.0,
		"melee_bonus": 0.08, "spell_bonus": 0.08, "crit_bonus": 0.05, "move_bonus": 0.12,
		"tint": Color(0.46, 0.32, 0.62), "metallic": 0.92, "roughness": 0.20, "emission": Color(0.76, 0.28, 1.0), "emission_energy": 0.36,
	},

	# --- Set 6: Blighted Stalker (Epic — Act VI Blighted Mire) ---
	"blighted_helm": {
		"id": "blighted_helm", "slot": "helm", "set_id": "blighted_stalker", "rarity": "epic",
		"display_name": "Alchemist's Plague Mask",
		"description": "Herb-packed emerald visor filtering the deadliest Blighted Mire spores.",
		"price": 260, "hp_bonus": 36.0, "defense": 0.07, "mana_bonus": 22.0, "stamina_bonus": 16.0,
		"melee_bonus": 0.06, "spell_bonus": 0.08, "crit_bonus": 0.05, "move_bonus": 0.04,
		"tint": Color(0.32, 0.56, 0.36), "metallic": 0.68, "roughness": 0.34, "emission": Color(0.24, 0.92, 0.32), "emission_energy": 0.28,
	},
	"blighted_cuirass": {
		"id": "blighted_cuirass", "slot": "cuirass", "set_id": "blighted_stalker", "rarity": "epic",
		"display_name": "Mirestalker Venom Mail",
		"description": "Acid-etched scaleplate steeped in alchemical ichor.",
		"price": 310, "hp_bonus": 52.0, "defense": 0.11, "mana_bonus": 24.0, "stamina_bonus": 20.0,
		"melee_bonus": 0.08, "spell_bonus": 0.09, "crit_bonus": 0.04, "move_bonus": 0.03,
		"tint": Color(0.32, 0.56, 0.36), "metallic": 0.68, "roughness": 0.34, "emission": Color(0.24, 0.92, 0.32), "emission_energy": 0.28,
	},
	"blighted_greaves": {
		"id": "blighted_greaves", "slot": "greaves", "set_id": "blighted_stalker", "rarity": "epic",
		"display_name": "Bogstrider Fen Treads",
		"description": "Silent hunter boots designed to glide effortlessly over mire pools.",
		"price": 250, "hp_bonus": 32.0, "defense": 0.07, "mana_bonus": 14.0, "stamina_bonus": 24.0,
		"melee_bonus": 0.05, "spell_bonus": 0.05, "crit_bonus": 0.04, "move_bonus": 0.10,
		"tint": Color(0.32, 0.56, 0.36), "metallic": 0.68, "roughness": 0.34, "emission": Color(0.24, 0.92, 0.32), "emission_energy": 0.28,
	},

	# --- Set 7: Celestial Seraph (Mythic — Act VII Astral Citadel) ---
	"seraph_helm": {
		"id": "seraph_helm", "slot": "helm", "set_id": "celestial_seraph", "rarity": "mythic",
		"display_name": "Astral Halo Greathelm",
		"description": "Star-forged gold helm crowned with a crystalline celestial crest.",
		"price": 460, "hp_bonus": 56.0, "defense": 0.11, "mana_bonus": 42.0, "stamina_bonus": 24.0,
		"melee_bonus": 0.11, "spell_bonus": 0.12, "crit_bonus": 0.07, "move_bonus": 0.05,
		"tint": Color(1.0, 0.90, 0.56), "metallic": 0.92, "roughness": 0.20, "emission": Color(0.96, 0.80, 0.32), "emission_energy": 0.14,
	},
	"seraph_cuirass": {
		"id": "seraph_cuirass", "slot": "cuirass", "set_id": "celestial_seraph", "rarity": "mythic",
		"display_name": "Seraphic Starplate Cuirass",
		"description": "Luminous citadel armor humming with harmonic astral energy.",
		"price": 520, "hp_bonus": 82.0, "defense": 0.16, "mana_bonus": 48.0, "stamina_bonus": 28.0,
		"melee_bonus": 0.13, "spell_bonus": 0.14, "crit_bonus": 0.06, "move_bonus": 0.05,
		"tint": Color(1.0, 0.90, 0.56), "metallic": 0.92, "roughness": 0.20, "emission": Color(0.96, 0.80, 0.32), "emission_energy": 0.14,
	},
	"seraph_greaves": {
		"id": "seraph_greaves", "slot": "greaves", "set_id": "celestial_seraph", "rarity": "mythic",
		"display_name": "Starstrider Celestial Greaves",
		"description": "Weightless gilded sabatons forged for traversing the Astral Sanctum.",
		"price": 440, "hp_bonus": 50.0, "defense": 0.10, "mana_bonus": 30.0, "stamina_bonus": 32.0,
		"melee_bonus": 0.09, "spell_bonus": 0.10, "crit_bonus": 0.06, "move_bonus": 0.14,
		"tint": Color(1.0, 0.90, 0.56), "metallic": 0.92, "roughness": 0.20, "emission": Color(0.96, 0.80, 0.32), "emission_energy": 0.14,
	},
}

const RUNE_TYPES: Dictionary = {
	"ember": {
		"id": "ember",
		"title": "Ember Rune",
		"color": Color(1.0, 0.42, 0.12),
		"base_damage_pct": 0.07,
		"base_proc_chance": 0.28,
		"status_id": "burn",
		"summary": "+%d%% Damage & %d%% Burn chance.",
	},
	"frost": {
		"id": "frost",
		"title": "Frost Rune",
		"color": Color(0.38, 0.90, 1.0),
		"base_damage_pct": 0.06,
		"base_proc_chance": 0.30,
		"status_id": "frostbite",
		"summary": "+%d%% Damage & %d%% Freeze chance.",
	},
	"venom": {
		"id": "venom",
		"title": "Venom Rune",
		"color": Color(0.36, 0.94, 0.36),
		"base_damage_pct": 0.06,
		"base_proc_chance": 0.34,
		"status_id": "poison",
		"summary": "+%d%% Damage & %d%% Poison chance.",
	},
	"blood": {
		"id": "blood",
		"title": "Blood Rune",
		"color": Color(0.94, 0.20, 0.28),
		"base_lifesteal": 2.2,
		"base_proc_chance": 0.28,
		"status_id": "bleed",
		"summary": "Heals %.1f HP on hit & %d%% Bleed chance.",
	},
	"thunder": {
		"id": "thunder",
		"title": "Storm Rune",
		"color": Color(0.70, 0.46, 1.0),
		"base_chain_dmg": 16.0,
		"base_proc_chance": 0.26,
		"status_id": "electrocuted",
		"summary": "%d%% chance to chain Lightning (%d dmg).",
	},
	"fortune": {
		"id": "fortune",
		"title": "Gold Rune",
		"color": Color(1.0, 0.84, 0.24),
		"base_crit_pct": 0.05,
		"base_gold_pct": 0.14,
		"status_id": "",
		"summary": "+%d%% Crit Chance & +%d%% Bonus Gold.",
	},
}

var owned_armor: Array[String] = ["iron_helm", "iron_cuirass", "iron_greaves"]
var equipped_armor: Dictionary = {
	"helm": "iron_helm",
	"cuirass": "iron_cuirass",
	"greaves": "iron_greaves",
}

# Each rune entry: { "uid": "rune_1", "type": "ember", "rarity": "rare" }
var owned_runes: Array[Dictionary] = []
# weapon_id -> Array[String] of length 2 (empty string "" means empty socket)
var weapon_sockets: Dictionary = {}
var _next_rune_seq: int = 1


func reset() -> void:
	owned_armor = ["iron_helm", "iron_cuirass", "iron_greaves"]
	equipped_armor = {
		"helm": "iron_helm",
		"cuirass": "iron_cuirass",
		"greaves": "iron_greaves",
	}
	owned_runes.clear()
	weapon_sockets.clear()
	_next_rune_seq = 1


func get_rarity_color(rarity: String) -> Color:
	var meta: Dictionary = RARITY_META.get(rarity, RARITY_META["common"])
	return meta.get("color", Color.WHITE)


func get_rarity_title(rarity: String) -> String:
	var meta: Dictionary = RARITY_META.get(rarity, RARITY_META["common"])
	return str(meta.get("title", "Common"))


func get_rarity_multiplier(rarity: String) -> float:
	var meta: Dictionary = RARITY_META.get(rarity, RARITY_META["common"])
	return float(meta.get("mult", 1.0))


# ================= ARMOR MANAGEMENT =================

func unlock_armor(armor_id: String, auto_equip_if_better: bool = false) -> bool:
	if not ARMOR_DB.has(armor_id):
		return false
	var is_new := not owned_armor.has(armor_id)
	if is_new:
		owned_armor.append(armor_id)
	if auto_equip_if_better:
		var item: Dictionary = ARMOR_DB[armor_id]
		var slot: String = str(item.get("slot", "helm"))
		var cur_id: String = str(equipped_armor.get(slot, ""))
		if cur_id.is_empty() or _rarity_rank(str(item.get("rarity", "common"))) > _rarity_rank(get_armor_rarity(cur_id)):
			equipped_armor[slot] = armor_id
	return is_new


func equip_armor(armor_id: String) -> bool:
	if not owned_armor.has(armor_id) or not ARMOR_DB.has(armor_id):
		return false
	var item: Dictionary = ARMOR_DB[armor_id]
	var slot: String = str(item.get("slot", ""))
	if not ARMOR_SLOTS.has(slot):
		return false
	equipped_armor[slot] = armor_id
	return true


func get_equipped_armor_id(slot: String) -> String:
	return str(equipped_armor.get(slot, ""))


func get_armor_def(armor_id: String) -> Dictionary:
	return ARMOR_DB.get(armor_id, {})


func get_armor_rarity(armor_id: String) -> String:
	var d: Dictionary = ARMOR_DB.get(armor_id, {})
	return str(d.get("rarity", "common"))


func _rarity_rank(rarity: String) -> int:
	var idx := RARITY_ORDER.find(rarity)
	return idx if idx >= 0 else 0


func get_set_piece_count(set_id: String) -> int:
	var cnt: int = 0
	for slot: String in ARMOR_SLOTS:
		var aid: String = str(equipped_armor.get(slot, ""))
		if ARMOR_DB.has(aid):
			var d: Dictionary = ARMOR_DB[aid]
			if str(d.get("set_id", "")) == set_id:
				cnt += 1
	return cnt


func has_set_bonus(set_id: String, min_pieces: int) -> bool:
	return get_set_piece_count(set_id) >= min_pieces


func get_active_set_summaries() -> Array[String]:
	var lines: Array[String] = []
	for raw_sid in SET_DEFINITIONS.keys():
		var sid: String = str(raw_sid)
		var cnt: int = get_set_piece_count(sid)
		if cnt >= 2:
			var sdef: Dictionary = SET_DEFINITIONS[sid]
			var stitle: String = str(sdef.get("title", sid))
			lines.append("%s (2pc): %s" % [stitle, str(sdef.get("bonus_2pc", ""))])
			if cnt >= 3:
				lines.append("%s (3pc): %s" % [stitle, str(sdef.get("bonus_3pc", ""))])
	return lines


# ================= ARMOR AGGREGATE STATS =================

func get_total_hp_bonus() -> float:
	var total: float = 0.0
	for slot: String in ARMOR_SLOTS:
		var d: Dictionary = ARMOR_DB.get(str(equipped_armor.get(slot, "")), {})
		total += float(d.get("hp_bonus", 0.0))
	if has_set_bonus("squire_iron", 2):
		total += 20.0
	return total


func get_total_mana_bonus() -> float:
	var total: float = 0.0
	for slot: String in ARMOR_SLOTS:
		var d: Dictionary = ARMOR_DB.get(str(equipped_armor.get(slot, "")), {})
		total += float(d.get("mana_bonus", 0.0))
	return total


func get_total_stamina_bonus() -> float:
	var total: float = 0.0
	for slot: String in ARMOR_SLOTS:
		var d: Dictionary = ARMOR_DB.get(str(equipped_armor.get(slot, "")), {})
		total += float(d.get("stamina_bonus", 0.0))
	if has_set_bonus("squire_iron", 2):
		total += 15.0
	return total


func get_total_defense_reduction() -> float:
	var total: float = 0.0
	for slot: String in ARMOR_SLOTS:
		var d: Dictionary = ARMOR_DB.get(str(equipped_armor.get(slot, "")), {})
		total += float(d.get("defense", 0.0))
	if has_set_bonus("squire_iron", 3):
		total += 0.06
	return clampf(total, 0.0, 0.48)


func get_total_melee_bonus() -> float:
	var total: float = 0.0
	for slot: String in ARMOR_SLOTS:
		var d: Dictionary = ARMOR_DB.get(str(equipped_armor.get(slot, "")), {})
		total += float(d.get("melee_bonus", 0.0))
	if has_set_bonus("vanguard_crusader", 2):
		total += 0.15
	if has_set_bonus("abyssal_sovereign", 2):
		total += 0.16
	if has_set_bonus("celestial_seraph", 2):
		total += 0.18
	return total


func get_total_spell_bonus() -> float:
	var total: float = 0.0
	for slot: String in ARMOR_SLOTS:
		var d: Dictionary = ARMOR_DB.get(str(equipped_armor.get(slot, "")), {})
		total += float(d.get("spell_bonus", 0.0))
	if has_set_bonus("abyssal_sovereign", 2):
		total += 0.16
	if has_set_bonus("celestial_seraph", 2):
		total += 0.18
	return total


func get_total_crit_bonus() -> float:
	var total: float = 0.0
	for slot: String in ARMOR_SLOTS:
		var d: Dictionary = ARMOR_DB.get(str(equipped_armor.get(slot, "")), {})
		total += float(d.get("crit_bonus", 0.0))
	if has_set_bonus("abyssal_sovereign", 2):
		total += 0.10
	if has_set_bonus("celestial_seraph", 3):
		total += 0.14
	return total


func get_total_move_bonus() -> float:
	var total: float = 0.0
	for slot: String in ARMOR_SLOTS:
		var d: Dictionary = ARMOR_DB.get(str(equipped_armor.get(slot, "")), {})
		total += float(d.get("move_bonus", 0.0))
	return total


func get_cooldown_speed_mult() -> float:
	var m := 1.0
	if has_set_bonus("abyssal_sovereign", 3):
		m += 0.20
	if has_set_bonus("celestial_seraph", 3):
		m += 0.25
	return m


func get_overdrive_charge_mult() -> float:
	return 1.25 if has_set_bonus("celestial_seraph", 2) else 1.0


func is_poison_immune() -> bool:
	return has_set_bonus("blighted_stalker", 2)


func get_ice_traction_mult() -> float:
	return 0.80 if has_set_bonus("glacial_runemail", 2) else 0.24


# ================= 3D KNIGHT ARMOR VISUAL SYNC =================

func apply_armor_visuals_to_knight(knight_root: Node3D) -> void:
	if knight_root == null:
		return
	var slot_mesh_map: Dictionary = {
		"helm": ["Knight_Helmet"],
		"cuirass": ["Knight_Body", "Knight_ArmLeft", "Knight_ArmRight", "Knight_Cape"],
		"greaves": ["Knight_LegLeft", "Knight_LegRight"],
	}
	for slot: String in ARMOR_SLOTS:
		var aid: String = str(equipped_armor.get(slot, ""))
		var adef: Dictionary = ARMOR_DB.get(aid, ARMOR_DB["iron_" + slot])
		var tint: Color = adef.get("tint", Color.WHITE)
		var met: float = float(adef.get("metallic", 0.55))
		var rough: float = float(adef.get("roughness", 0.48))
		var emis: Color = adef.get("emission", Color.BLACK)
		var emis_e: float = float(adef.get("emission_energy", 0.0))
		var mesh_names: Array = slot_mesh_map[slot]
		for raw_mname in mesh_names:
			var mname: String = str(raw_mname)
			var mi := knight_root.find_child(mname, true, false) as MeshInstance3D
			if mi == null or mi.mesh == null or mi.mesh.get_surface_count() == 0:
				continue
			if not mi.has_meta("orig_surface_mat"):
				var base_mat := mi.get_active_material(0)
				if base_mat != null:
					mi.set_meta("orig_surface_mat", base_mat.duplicate())
			var orig := mi.get_meta("orig_surface_mat", null) as StandardMaterial3D
			var styled := (orig.duplicate() as StandardMaterial3D) if orig != null else StandardMaterial3D.new()
			styled.albedo_color = tint
			styled.metallic = met
			styled.roughness = rough
			if emis_e > 0.01:
				styled.emission_enabled = true
				styled.emission = emis
				styled.emission_energy_multiplier = emis_e
			else:
				styled.emission_enabled = false
			mi.set_surface_override_material(0, styled)


# ================= WEAPON RUNE ENCHANTING & FORGING =================

func add_rune(rune_type: String, rarity: String = "uncommon") -> Dictionary:
	if not RUNE_TYPES.has(rune_type):
		rune_type = "ember"
	if not RARITY_META.has(rarity):
		rarity = "common"
	var uid := "rune_%d" % _next_rune_seq
	_next_rune_seq += 1
	var entry: Dictionary = {
		"uid": uid,
		"type": rune_type,
		"rarity": rarity,
	}
	owned_runes.append(entry)
	return entry


func get_rune_by_uid(uid: String) -> Dictionary:
	if uid.is_empty():
		return {}
	for r: Dictionary in owned_runes:
		if str(r.get("uid", "")) == uid:
			return r
	return {}


func is_rune_socketed(uid: String) -> String:
	if uid.is_empty():
		return ""
	for raw_wid in weapon_sockets.keys():
		var wid: String = str(raw_wid)
		var arr: Array = weapon_sockets[wid]
		for s in arr:
			if str(s) == uid:
				return wid
	return ""


func ensure_weapon_sockets(weapon_id: String) -> Array[String]:
	if not weapon_sockets.has(weapon_id):
		var fresh: Array[String] = ["", ""]
		weapon_sockets[weapon_id] = fresh
		return fresh
	var existing: Array = weapon_sockets[weapon_id]
	var typed: Array[String] = [
		str(existing[0]) if existing.size() > 0 else "",
		str(existing[1]) if existing.size() > 1 else "",
	]
	weapon_sockets[weapon_id] = typed
	return typed


func socket_rune(weapon_id: String, slot_index: int, rune_uid: String) -> bool:
	if slot_index < 0 or slot_index > 1:
		return false
	if not rune_uid.is_empty() and get_rune_by_uid(rune_uid).is_empty():
		return false
	# Unsocket from any previous slot first
	if not rune_uid.is_empty():
		for raw_wid in weapon_sockets.keys():
			var wid: String = str(raw_wid)
			var s_arr := ensure_weapon_sockets(wid)
			for i in range(2):
				if s_arr[i] == rune_uid:
					s_arr[i] = ""
			weapon_sockets[wid] = s_arr

	var target_arr := ensure_weapon_sockets(weapon_id)
	target_arr[slot_index] = rune_uid
	weapon_sockets[weapon_id] = target_arr
	return true


func unsocket_rune(weapon_id: String, slot_index: int) -> void:
	if slot_index < 0 or slot_index > 1:
		return
	var arr := ensure_weapon_sockets(weapon_id)
	arr[slot_index] = ""
	weapon_sockets[weapon_id] = arr


func get_socketed_runes(weapon_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var arr := ensure_weapon_sockets(weapon_id)
	for uid: String in arr:
		if not uid.is_empty():
			var r := get_rune_by_uid(uid)
			if not r.is_empty():
				out.append(r)
	return out


func format_rune_title(rune: Dictionary) -> String:
	if rune.is_empty():
		return "Empty Socket"
	var rtype: String = str(rune.get("type", "ember"))
	var rar: String = str(rune.get("rarity", "common"))
	var tdef: Dictionary = RUNE_TYPES.get(rtype, RUNE_TYPES["ember"])
	return "[%s] %s" % [get_rarity_title(rar), str(tdef.get("title", rtype))]


func format_rune_description(rune: Dictionary) -> String:
	if rune.is_empty():
		return "Socket a mystical rune to imbue this weapon."
	var rtype: String = str(rune.get("type", "ember"))
	var rar: String = str(rune.get("rarity", "common"))
	var mult: float = get_rarity_multiplier(rar)
	var tdef: Dictionary = RUNE_TYPES.get(rtype, RUNE_TYPES["ember"])
	var tmpl: String = str(tdef.get("summary", ""))
	match rtype:
		"blood":
			return tmpl % [
				float(tdef.get("base_lifesteal", 2.2)) * mult,
				roundi(float(tdef.get("base_proc_chance", 0.28)) * mult * 100.0)
			]
		"thunder":
			return tmpl % [
				roundi(float(tdef.get("base_proc_chance", 0.26)) * mult * 100.0),
				roundi(float(tdef.get("base_chain_dmg", 16.0)) * mult)
			]
		"fortune":
			return tmpl % [
				roundi(float(tdef.get("base_crit_pct", 0.05)) * mult * 100.0),
				roundi(float(tdef.get("base_gold_pct", 0.14)) * mult * 100.0)
			]
		_:
			return tmpl % [
				roundi(float(tdef.get("base_damage_pct", 0.06)) * mult * 100.0),
				roundi(float(tdef.get("base_proc_chance", 0.28)) * mult * 100.0)
			]


func combine_three_runes(uid_a: String, uid_b: String, uid_c: String) -> Dictionary:
	if uid_a == uid_b or uid_b == uid_c or uid_a == uid_c:
		return {}
	var ra := get_rune_by_uid(uid_a)
	var rb := get_rune_by_uid(uid_b)
	var rc := get_rune_by_uid(uid_c)
	if ra.is_empty() or rb.is_empty() or rc.is_empty():
		return {}
	var rar: String = str(ra.get("rarity", "common"))
	if str(rb.get("rarity", "")) != rar or str(rc.get("rarity", "")) != rar:
		return {}
	var r_idx := _rarity_rank(rar)
	if r_idx >= RARITY_ORDER.size() - 1:
		return {} # Already Mythic

	# Unsocket and consume the 3 input runes
	for uid: String in [uid_a, uid_b, uid_c]:
		var sw := is_rune_socketed(uid)
		if not sw.is_empty():
			var s_arr := ensure_weapon_sockets(sw)
			for i in range(2):
				if s_arr[i] == uid:
					s_arr[i] = ""
			weapon_sockets[sw] = s_arr
		for idx in range(owned_runes.size() - 1, -1, -1):
			if str((owned_runes[idx] as Dictionary).get("uid", "")) == uid:
				owned_runes.remove_at(idx)
				break

	var candidate_types: Array[String] = [
		str(ra.get("type", "ember")),
		str(rb.get("type", "ember")),
		str(rc.get("type", "ember")),
	]
	var chosen_type: String = candidate_types[randi() % candidate_types.size()]
	var upgraded_rarity: String = RARITY_ORDER[r_idx + 1]
	return add_rune(chosen_type, upgraded_rarity)


# ================= RUNE COMBAT MODIFIERS FOR EQUIPPED WEAPON =================

func get_weapon_rune_damage_bonus(weapon_id: String) -> float:
	var bonus: float = 0.0
	for r: Dictionary in get_socketed_runes(weapon_id):
		var rtype: String = str(r.get("type", ""))
		var mult: float = get_rarity_multiplier(str(r.get("rarity", "common")))
		var tdef: Dictionary = RUNE_TYPES.get(rtype, {})
		bonus += float(tdef.get("base_damage_pct", 0.0)) * mult
	return bonus


func get_weapon_rune_crit_bonus(weapon_id: String) -> float:
	var bonus: float = 0.0
	for r: Dictionary in get_socketed_runes(weapon_id):
		if str(r.get("type", "")) == "fortune":
			var mult: float = get_rarity_multiplier(str(r.get("rarity", "common")))
			bonus += 0.05 * mult
	return bonus


func get_weapon_rune_gold_bonus(weapon_id: String) -> float:
	var bonus: float = 0.0
	for r: Dictionary in get_socketed_runes(weapon_id):
		if str(r.get("type", "")) == "fortune":
			var mult: float = get_rarity_multiplier(str(r.get("rarity", "common")))
			bonus += 0.14 * mult
	return bonus


func get_weapon_rune_lifesteal(weapon_id: String) -> float:
	var heal: float = 0.0
	for r: Dictionary in get_socketed_runes(weapon_id):
		if str(r.get("type", "")) == "blood":
			var mult: float = get_rarity_multiplier(str(r.get("rarity", "common")))
			heal += 2.2 * mult
	return heal


# ================= SERIALIZATION =================

func to_dict() -> Dictionary:
	return {
		"owned_armor": owned_armor.duplicate(),
		"equipped_armor": equipped_armor.duplicate(true),
		"owned_runes": owned_runes.duplicate(true),
		"weapon_sockets": weapon_sockets.duplicate(true),
		"next_rune_seq": _next_rune_seq,
	}


func from_dict(data: Dictionary) -> void:
	reset()
	var saved_armor: Array = data.get("owned_armor", ["iron_helm", "iron_cuirass", "iron_greaves"])
	owned_armor.clear()
	for a in saved_armor:
		var aid := str(a)
		if ARMOR_DB.has(aid) and not owned_armor.has(aid):
			owned_armor.append(aid)
	for starter: String in ["iron_helm", "iron_cuirass", "iron_greaves"]:
		if not owned_armor.has(starter):
			owned_armor.append(starter)

	var saved_eq: Dictionary = data.get("equipped_armor", {})
	for slot: String in ARMOR_SLOTS:
		var cand: String = str(saved_eq.get(slot, "iron_" + slot))
		equipped_armor[slot] = cand if owned_armor.has(cand) else ("iron_" + slot)

	owned_runes.clear()
	var saved_runes: Array = data.get("owned_runes", [])
	for r in saved_runes:
		if r is Dictionary:
			var rd := r as Dictionary
			owned_runes.append({
				"uid": str(rd.get("uid", "")),
				"type": str(rd.get("type", "ember")),
				"rarity": str(rd.get("rarity", "common")),
			})

	weapon_sockets.clear()
	var saved_socks: Dictionary = data.get("weapon_sockets", {})
	for raw_wid in saved_socks.keys():
		var wid: String = str(raw_wid)
		var raw_arr: Array = saved_socks[wid]
		var clean_arr: Array[String] = [
			str(raw_arr[0]) if raw_arr.size() > 0 else "",
			str(raw_arr[1]) if raw_arr.size() > 1 else "",
		]
		weapon_sockets[wid] = clean_arr

	_next_rune_seq = maxi(1, int(data.get("next_rune_seq", owned_runes.size() + 1)))
