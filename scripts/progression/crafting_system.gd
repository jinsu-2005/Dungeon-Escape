class_name CraftingSystem
extends RefCounted

# Alchemy Brewing (6 Recipes from 5 Dungeon Materials) & Weapon Tempering Forge (+1..+5).

const MAX_TEMPER_LEVEL := 5
const TEMPER_DMG_PER_RANK := 0.08 # +8% weapon damage per temper level (+40% at +5)

const MATERIALS_DB: Dictionary = {
	"bone_dust": {
		"id": "bone_dust",
		"title": "Bone Dust",
		"description": "Dropped in Acts I–III.",
		"color": Color(0.86, 0.84, 0.74),
	},
	"frost_essence": {
		"id": "frost_essence",
		"title": "Frost Essence",
		"description": "Dropped in Act IV Ice Vaults.",
		"color": Color(0.42, 0.90, 1.0),
	},
	"obsidian_slag": {
		"id": "obsidian_slag",
		"title": "Molten Slag",
		"description": "Dropped in Act V Forge.",
		"color": Color(1.0, 0.46, 0.14),
	},
	"mire_spore": {
		"id": "mire_spore",
		"title": "Mire Spore",
		"description": "Dropped in Act VI Swamp.",
		"color": Color(0.36, 0.96, 0.34),
	},
	"astral_shard": {
		"id": "astral_shard",
		"title": "Astral Shard",
		"description": "Dropped in Act VII Citadel.",
		"color": Color(0.76, 0.56, 1.0),
	},
}

const ALCHEMY_RECIPES: Array[Dictionary] = [
	{
		"id": "brew_health_potion",
		"item_id": "health_potion",
		"title": "Health Potion",
		"description": "Restores 45+ HP fast.",
		"gold_cost": 15,
		"materials": {"bone_dust": 2},
		"qty": 1,
	},
	{
		"id": "brew_stamina_tonic",
		"item_id": "stamina_tonic",
		"title": "Stamina Tonic",
		"description": "Full Stamina + fast regen (15s).",
		"gold_cost": 20,
		"materials": {"bone_dust": 1, "mire_spore": 1},
		"qty": 1,
	},
	{
		"id": "brew_ironbark_elixir",
		"item_id": "ironbark_elixir",
		"title": "Ironbark Elixir",
		"description": "Take 35% less damage (20s).",
		"gold_cost": 28,
		"materials": {"frost_essence": 2},
		"qty": 1,
	},
	{
		"id": "brew_fury_draught",
		"item_id": "fury_draught",
		"title": "Fury Draught",
		"description": "+35% Melee & +25% Spell power (20s).",
		"gold_cost": 30,
		"materials": {"obsidian_slag": 2},
		"qty": 1,
	},
	{
		"id": "brew_cleansing_elixir",
		"item_id": "cleansing_elixir",
		"title": "Cleansing Elixir",
		"description": "Cures debuffs, +35 HP & +45 Shield.",
		"gold_cost": 32,
		"materials": {"mire_spore": 2, "frost_essence": 1},
		"qty": 1,
	},
	{
		"id": "brew_overdrive_draft",
		"item_id": "overdrive_draft",
		"title": "Overdrive Draft",
		"description": "+55% Overdrive & +45 Mana.",
		"gold_cost": 45,
		"materials": {"astral_shard": 2, "mire_spore": 1},
		"qty": 1,
	},
]

var materials: Dictionary = {} # mat_id -> int
var weapon_temper_levels: Dictionary = {} # weapon_id -> int (0..5)
var total_potions_brewed: int = 0
var total_weapons_tempered: int = 0


func reset() -> void:
	materials.clear()
	for raw_k in MATERIALS_DB.keys():
		materials[str(raw_k)] = 0
	# Starter satchel sample so players can test alchemy early
	materials["bone_dust"] = 3
	materials["mire_spore"] = 1
	weapon_temper_levels.clear()
	total_potions_brewed = 0
	total_weapons_tempered = 0


func get_material_count(mat_id: String) -> int:
	return int(materials.get(mat_id, 0))


func add_material(mat_id: String, amount: int = 1) -> int:
	if not MATERIALS_DB.has(mat_id) or amount <= 0:
		return 0
	var cur := get_material_count(mat_id)
	materials[mat_id] = cur + amount
	return amount


func has_materials(req: Dictionary) -> bool:
	for raw_k in req.keys():
		var k: String = str(raw_k)
		if get_material_count(k) < int(req[k]):
			return false
	return true


func consume_materials(req: Dictionary) -> bool:
	if not has_materials(req):
		return false
	for raw_k in req.keys():
		var k: String = str(raw_k)
		materials[k] = maxi(0, get_material_count(k) - int(req[k]))
	return true


func get_recipe(recipe_id: String) -> Dictionary:
	for r: Dictionary in ALCHEMY_RECIPES:
		if str(r.get("id", "")) == recipe_id:
			return r
	return {}


func can_brew_recipe(recipe_id: String, player_gold: int) -> bool:
	var r := get_recipe(recipe_id)
	if r.is_empty():
		return false
	if player_gold < int(r.get("gold_cost", 0)):
		return false
	return has_materials(r.get("materials", {}) as Dictionary)


func get_weapon_temper_level(weapon_id: String) -> int:
	return clampi(int(weapon_temper_levels.get(weapon_id, 0)), 0, MAX_TEMPER_LEVEL)


func get_weapon_temper_multiplier(weapon_id: String) -> float:
	return 1.0 + float(get_weapon_temper_level(weapon_id)) * TEMPER_DMG_PER_RANK


func get_temper_cost(weapon_id: String) -> Dictionary:
	var lvl := get_weapon_temper_level(weapon_id)
	if lvl >= MAX_TEMPER_LEVEL:
		return {}
	match lvl:
		0:
			return {"gold": 55, "materials": {"bone_dust": 2}}
		1:
			return {"gold": 95, "materials": {"bone_dust": 2, "frost_essence": 1}}
		2:
			return {"gold": 145, "materials": {"frost_essence": 2, "obsidian_slag": 1}}
		3:
			return {"gold": 210, "materials": {"obsidian_slag": 2, "mire_spore": 2}}
		_:
			return {"gold": 290, "materials": {"mire_spore": 2, "astral_shard": 2}}


func can_temper_weapon(weapon_id: String, player_gold: int) -> bool:
	var cost := get_temper_cost(weapon_id)
	if cost.is_empty():
		return false
	if player_gold < int(cost.get("gold", 0)):
		return false
	return has_materials(cost.get("materials", {}) as Dictionary)


func apply_weapon_temper(weapon_id: String) -> int:
	var lvl := get_weapon_temper_level(weapon_id)
	if lvl >= MAX_TEMPER_LEVEL:
		return lvl
	var cost := get_temper_cost(weapon_id)
	if not consume_materials(cost.get("materials", {}) as Dictionary):
		return lvl
	lvl += 1
	weapon_temper_levels[weapon_id] = lvl
	total_weapons_tempered += 1
	return lvl


func get_species_drop_material(species_id: String) -> String:
	match species_id:
		"frost_wraith", "frost_lich_sovereign":
			return "frost_essence"
		"cinder_juggernaut", "infernal_forge_golem", "obsidian_warden":
			return "obsidian_slag"
		"plague_stalker", "blighted_alchemist", "swamp_behemoth", "blighted_matriarch":
			return "mire_spore"
		"astral_sentinel", "void_weaver", "astral_seraph":
			return "astral_shard"
		_:
			return "bone_dust"


func to_dict() -> Dictionary:
	return {
		"materials": materials.duplicate(true),
		"weapon_temper_levels": weapon_temper_levels.duplicate(true),
		"total_potions_brewed": total_potions_brewed,
		"total_weapons_tempered": total_weapons_tempered,
	}


func from_dict(data: Dictionary) -> void:
	reset()
	var saved_m: Dictionary = data.get("materials", {})
	for raw_k in MATERIALS_DB.keys():
		var k: String = str(raw_k)
		if saved_m.has(k):
			materials[k] = maxi(0, int(saved_m[k]))
	var saved_t: Dictionary = data.get("weapon_temper_levels", {})
	weapon_temper_levels.clear()
	for raw_w in saved_t.keys():
		weapon_temper_levels[str(raw_w)] = clampi(int(saved_t[raw_w]), 0, MAX_TEMPER_LEVEL)
	total_potions_brewed = maxi(0, int(data.get("total_potions_brewed", 0)))
	total_weapons_tempered = maxi(0, int(data.get("total_weapons_tempered", 0)))
