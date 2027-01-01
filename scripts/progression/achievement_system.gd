class_name AchievementSystem
extends RefCounted

# 20 Feats of Valor (Achievements) granting +2% passive Gold & XP bonus per unlocked feat.

const ACHIEVEMENTS_DB: Array[Dictionary] = [
	{
		"id": "ach_first_blood",
		"title": "First Victory",
		"category": "Combat",
		"description": "Defeat your first monster.",
		"goal": 1,
		"color": Color(0.92, 0.42, 0.36),
	},
	{
		"id": "ach_slayer_50",
		"title": "Monster Hunter",
		"category": "Combat",
		"description": "Defeat 50 monsters.",
		"goal": 50,
		"color": Color(0.96, 0.34, 0.28),
	},
	{
		"id": "ach_parry_master",
		"title": "Shield Master",
		"category": "Combat",
		"description": "Land 5 Perfect Parries.",
		"goal": 5,
		"color": Color(0.42, 0.90, 1.0),
	},
	{
		"id": "ach_shatter_savant",
		"title": "Ice Breaker",
		"category": "Combat",
		"description": "Trigger 5 Ice Shatters.",
		"goal": 5,
		"color": Color(0.48, 0.92, 1.0),
	},
	{
		"id": "ach_style_s",
		"title": "Style Rank S",
		"category": "Style",
		"description": "Reach Style Rank S in battle.",
		"goal": 1,
		"color": Color(1.0, 0.62, 0.20),
	},
	{
		"id": "ach_style_sss",
		"title": "Style Rank SSS",
		"category": "Style",
		"description": "Reach peak Style Rank SSS.",
		"goal": 1,
		"color": Color(1.0, 0.88, 0.28),
	},
	{
		"id": "ach_overdrive",
		"title": "Overdrive!",
		"category": "Style",
		"description": "Trigger Overdrive at 100%.",
		"goal": 1,
		"color": Color(1.0, 0.80, 0.24),
	},
	{
		"id": "ach_alchemist",
		"title": "Potion Brewer",
		"category": "Craft",
		"description": "Brew 5 potions.",
		"goal": 5,
		"color": Color(0.38, 0.94, 0.44),
	},
	{
		"id": "ach_blacksmith",
		"title": "Master Smith",
		"category": "Craft",
		"description": "Temper any weapon to +3.",
		"goal": 3,
		"color": Color(1.0, 0.52, 0.16),
	},
	{
		"id": "ach_arsenal",
		"title": "Weapon Collector",
		"category": "Gear",
		"description": "Unlock 6 weapons.",
		"goal": 6,
		"color": Color(0.95, 0.78, 0.34),
	},
	{
		"id": "ach_full_set",
		"title": "Full Armor Set",
		"category": "Gear",
		"description": "Wear a full Rare, Epic, or Mythic set.",
		"goal": 1,
		"color": Color(0.76, 0.46, 1.0),
	},
	{
		"id": "ach_explorer",
		"title": "Dungeon Explorer",
		"category": "Explore",
		"description": "Visit 25 dungeon rooms.",
		"goal": 25,
		"color": Color(0.45, 0.86, 0.96),
	},
	{
		"id": "ach_waystone",
		"title": "Fast Traveler",
		"category": "Explore",
		"description": "Use a Shrine Waystone to travel.",
		"goal": 1,
		"color": Color(0.40, 0.88, 1.0),
	},
	{
		"id": "ach_lore_scholar",
		"title": "Lore Reader",
		"category": "Explore",
		"description": "Read 10 Lore Books.",
		"goal": 10,
		"color": Color(0.56, 0.84, 1.0),
	},
	{
		"id": "ach_necrolord",
		"title": "Necrolord Slain",
		"category": "Boss",
		"description": "Beat the Crypt Necrolord.",
		"goal": 1,
		"color": Color(0.74, 0.42, 1.0),
	},
	{
		"id": "ach_frost_lich",
		"title": "Frost Lich Slain",
		"category": "Boss",
		"description": "Beat the Frost Lich in Act IV.",
		"goal": 1,
		"color": Color(0.38, 0.90, 1.0),
	},
	{
		"id": "ach_forge_golem",
		"title": "Forge Golem Slain",
		"category": "Boss",
		"description": "Beat the Forge Golem in Act V.",
		"goal": 1,
		"color": Color(1.0, 0.44, 0.12),
	},
	{
		"id": "ach_matriarch",
		"title": "Matriarch Slain",
		"category": "Boss",
		"description": "Beat the Blighted Matriarch in Act VI.",
		"goal": 1,
		"color": Color(0.34, 0.96, 0.36),
	},
	{
		"id": "ach_astral_seraph",
		"title": "Seraph Slain",
		"category": "Boss",
		"description": "Beat the Astral Seraph in Act VII.",
		"goal": 1,
		"color": Color(0.82, 0.66, 1.0),
	},
	{
		"id": "ach_warden",
		"title": "Dungeon Escaped!",
		"category": "Boss",
		"description": "Beat the Obsidian Warden.",
		"goal": 1,
		"color": Color(1.0, 0.84, 0.28),
	},
]

var unlocked: Dictionary = {} # ach_id -> true
var counters: Dictionary = {
	"parries": 0,
	"shatters": 0,
	"waystone_travels": 0,
}


func reset() -> void:
	unlocked.clear()
	counters = {
		"parries": 0,
		"shatters": 0,
		"waystone_travels": 0,
	}


func is_unlocked(ach_id: String) -> bool:
	return bool(unlocked.get(ach_id, false))


func get_unlocked_count() -> int:
	return unlocked.size()


func get_total_count() -> int:
	return ACHIEVEMENTS_DB.size()


func get_passive_reward_bonus() -> float:
	# +2% bonus Gold & XP per unlocked Feat of Valor (up to +40%)
	return float(unlocked.size()) * 0.02


func get_def(ach_id: String) -> Dictionary:
	for a: Dictionary in ACHIEVEMENTS_DB:
		if str(a.get("id", "")) == ach_id:
			return a
	return {}


func increment_counter(key: String, amount: int = 1) -> void:
	counters[key] = int(counters.get(key, 0)) + amount


func evaluate_all(gm: Node) -> Array[Dictionary]:
	var newly_unlocked: Array[Dictionary] = []
	var checks: Dictionary = {
		"ach_first_blood": gm.enemies_slain >= 1,
		"ach_slayer_50": gm.enemies_slain >= 50,
		"ach_parry_master": int(counters.get("parries", 0)) >= 5,
		"ach_shatter_savant": int(counters.get("shatters", 0)) >= 5,
		"ach_style_s": gm.combo_style.peak_rank_index >= 4,
		"ach_style_sss": gm.combo_style.peak_rank_index >= 6,
		"ach_overdrive": gm.combo_style.overdrives_triggered >= 1,
		"ach_alchemist": gm.crafting.total_potions_brewed >= 5,
		"ach_blacksmith": _max_temper_level(gm) >= 3,
		"ach_arsenal": gm.unlocked_weapons.size() >= 6,
		"ach_full_set": _has_non_starter_full_set(gm),
		"ach_explorer": gm.discovered_rooms.size() >= 25,
		"ach_waystone": int(counters.get("waystone_travels", 0)) >= 1,
		"ach_lore_scholar": gm.quests.discovered_lore.size() >= 10,
		"ach_necrolord": gm.necrolord_defeated_flag,
		"ach_frost_lich": gm.frost_lich_defeated_flag,
		"ach_forge_golem": gm.forge_golem_defeated_flag,
		"ach_matriarch": gm.matriarch_defeated_flag,
		"ach_astral_seraph": gm.astral_seraph_defeated_flag,
		"ach_warden": gm.boss_defeated_flag,
	}

	for a: Dictionary in ACHIEVEMENTS_DB:
		var aid: String = str(a.get("id", ""))
		if not is_unlocked(aid) and bool(checks.get(aid, false)):
			unlocked[aid] = true
			newly_unlocked.append(a)
	return newly_unlocked


func get_progress_text(ach_id: String, gm: Node) -> String:
	if is_unlocked(ach_id):
		return "UNLOCKED"
	match ach_id:
		"ach_first_blood":
			return "%d / 1" % mini(1, gm.enemies_slain)
		"ach_slayer_50":
			return "%d / 50" % mini(50, gm.enemies_slain)
		"ach_parry_master":
			return "%d / 5" % mini(5, int(counters.get("parries", 0)))
		"ach_shatter_savant":
			return "%d / 5" % mini(5, int(counters.get("shatters", 0)))
		"ach_alchemist":
			return "%d / 5" % mini(5, gm.crafting.total_potions_brewed)
		"ach_blacksmith":
			return "+%d / +3" % mini(3, _max_temper_level(gm))
		"ach_arsenal":
			return "%d / 6" % mini(6, gm.unlocked_weapons.size())
		"ach_explorer":
			return "%d / 25" % mini(25, gm.discovered_rooms.size())
		"ach_lore_scholar":
			return "%d / 10" % mini(10, gm.quests.discovered_lore.size())
		_:
			return "In Progress"


func _max_temper_level(gm: Node) -> int:
	var best := 0
	for raw_k in gm.crafting.weapon_temper_levels.keys():
		best = maxi(best, int(gm.crafting.weapon_temper_levels[raw_k]))
	return best


func _has_non_starter_full_set(gm: Node) -> bool:
	for raw_sid in EquipmentSystem.SET_DEFINITIONS.keys():
		var sid: String = str(raw_sid)
		if sid == "squire_iron":
			continue
		if gm.equipment.has_set_bonus(sid, 3):
			return true
	return false


func to_dict() -> Dictionary:
	return {
		"unlocked": unlocked.duplicate(true),
		"counters": counters.duplicate(true),
	}


func from_dict(data: Dictionary) -> void:
	reset()
	var u: Dictionary = data.get("unlocked", {})
	for raw_k in u.keys():
		if bool(u[raw_k]):
			unlocked[str(raw_k)] = true
	var c: Dictionary = data.get("counters", {})
	for raw_k in counters.keys():
		var k: String = str(raw_k)
		counters[k] = maxi(0, int(c.get(k, 0)))
