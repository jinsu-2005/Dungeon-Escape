class_name SkillTreeSystem
extends RefCounted

# Player XP, Leveling & 3-Branch Specialization Skill Tree Engine
# Branches: Vanguard (Martial/Tank), Pyromancer (Arcane/Fire), Frostblade (Cryo/Crit/Agility)

const MAX_PLAYER_LEVEL := 35

const BRANCHES: Dictionary = {
	"vanguard": {
		"id": "vanguard",
		"title": "Vanguard",
		"subtitle": "High HP, Strong Blocks & Heavy Hits",
		"color": Color(0.96, 0.74, 0.28),
	},
	"pyromancer": {
		"id": "pyromancer",
		"title": "Pyromancer",
		"subtitle": "More Mana, Fire Spells & Burn Damage",
		"color": Color(1.0, 0.42, 0.16),
	},
	"frostblade": {
		"id": "frostblade",
		"title": "Frostblade",
		"subtitle": "Fast Moves, Ice Freeze & High Crits",
		"color": Color(0.38, 0.90, 1.0),
	},
}

const NODES_LIST: Array[Dictionary] = [
	# ================= VANGUARD (6 Nodes) =================
	{
		"id": "van_iron_blood",
		"branch": "vanguard",
		"tier": 1,
		"max_rank": 3,
		"req_branch_pts": 0,
		"prereq": "",
		"title": "Iron Blood",
		"description": "+30 Max HP and +6% Block Power.",
	},
	{
		"id": "van_cleaving_momentum",
		"branch": "vanguard",
		"tier": 1,
		"max_rank": 3,
		"req_branch_pts": 0,
		"prereq": "",
		"title": "Heavy Strikes",
		"description": "+10% Melee Damage and +15% Guard Break.",
	},
	{
		"id": "van_riposte_mastery",
		"branch": "vanguard",
		"tier": 2,
		"max_rank": 2,
		"req_branch_pts": 2,
		"prereq": "van_iron_blood",
		"title": "Perfect Guard",
		"description": "Easier Parries (+0.08s) and +25 Shield on Parry.",
	},
	{
		"id": "van_crimson_edge",
		"branch": "vanguard",
		"tier": 2,
		"max_rank": 3,
		"req_branch_pts": 2,
		"prereq": "van_cleaving_momentum",
		"title": "Crimson Edge",
		"description": "Heavy hits cause Bleed and heal +5 HP.",
	},
	{
		"id": "van_unstoppable_aegis",
		"branch": "vanguard",
		"tier": 3,
		"max_rank": 2,
		"req_branch_pts": 4,
		"prereq": "van_riposte_mastery",
		"title": "Thorns Shield",
		"description": "+25 Aegis Shield. Blocking hurts attackers back.",
	},
	{
		"id": "van_earthshatter",
		"branch": "vanguard",
		"tier": 4,
		"max_rank": 1,
		"req_branch_pts": 6,
		"prereq": "van_crimson_edge",
		"is_capstone": true,
		"title": "MASTER: Earthshatter",
		"description": "Whirlwind & Heavy Slams unleash a fiery stun wave.",
	},

	# ================= PYROMANCER (6 Nodes) =================
	{
		"id": "pyr_ember_well",
		"branch": "pyromancer",
		"tier": 1,
		"max_rank": 3,
		"req_branch_pts": 0,
		"prereq": "",
		"title": "Ember Well",
		"description": "+25 Max Mana and +18% Mana Regen.",
	},
	{
		"id": "pyr_searing_spells",
		"branch": "pyromancer",
		"tier": 1,
		"max_rank": 3,
		"req_branch_pts": 0,
		"prereq": "",
		"title": "Searing Spells",
		"description": "+12% Spell Damage. Fireballs & Staff hits Burn.",
	},
	{
		"id": "pyr_cinder_siphon",
		"branch": "pyromancer",
		"tier": 2,
		"max_rank": 2,
		"req_branch_pts": 2,
		"prereq": "pyr_ember_well",
		"title": "Mana Siphon",
		"description": "Melee hits give +5 Mana. Burning kills explode.",
	},
	{
		"id": "pyr_combustive_crit",
		"branch": "pyromancer",
		"tier": 2,
		"max_rank": 3,
		"req_branch_pts": 2,
		"prereq": "pyr_searing_spells",
		"title": "Blazing Crits",
		"description": "+6% Crit on debuffed foes. Crits set foes on fire.",
	},
	{
		"id": "pyr_molten_ward",
		"branch": "pyromancer",
		"tier": 3,
		"max_rank": 2,
		"req_branch_pts": 4,
		"prereq": "pyr_cinder_siphon",
		"title": "Fire Ward",
		"description": "+30% Fire Armor. Attackers get Burned.",
	},
	{
		"id": "pyr_meteor_surge",
		"branch": "pyromancer",
		"tier": 4,
		"max_rank": 1,
		"req_branch_pts": 6,
		"prereq": "pyr_combustive_crit",
		"is_capstone": true,
		"title": "MASTER: Meteor Volley",
		"description": "Fireball shoots 3 homing meteors at once.",
	},

	# ================= FROSTBLADE (6 Nodes) =================
	{
		"id": "fro_glacial_edge",
		"branch": "frostblade",
		"tier": 1,
		"max_rank": 3,
		"req_branch_pts": 0,
		"prereq": "",
		"title": "Ice Edge",
		"description": "Finishers & Crits freeze foes with Frostbite.",
	},
	{
		"id": "fro_assassin_reflex",
		"branch": "frostblade",
		"tier": 1,
		"max_rank": 3,
		"req_branch_pts": 0,
		"prereq": "",
		"title": "Quick Step",
		"description": "+6% Speed, cheaper Dodge & +5% Crit Chance.",
	},
	{
		"id": "fro_shatter_mastery",
		"branch": "frostblade",
		"tier": 2,
		"max_rank": 2,
		"req_branch_pts": 2,
		"prereq": "fro_glacial_edge",
		"title": "Ice Shatter",
		"description": "+40% Shatter Damage & faster Skill Cooldowns.",
	},
	{
		"id": "fro_venomous_precision",
		"branch": "frostblade",
		"tier": 2,
		"max_rank": 3,
		"req_branch_pts": 2,
		"prereq": "fro_assassin_reflex",
		"title": "Venom Strike",
		"description": "+18% Crit Damage. Daggers, Dash & Bolts Poison.",
	},
	{
		"id": "fro_phantom_step",
		"branch": "frostblade",
		"tier": 3,
		"max_rank": 2,
		"req_branch_pts": 4,
		"prereq": "fro_shatter_mastery",
		"title": "Shadow Speed",
		"description": "Dodging gives +25% Speed & +20% next-hit Crit.",
	},
	{
		"id": "fro_blizzard_tempest",
		"branch": "frostblade",
		"tier": 4,
		"max_rank": 1,
		"req_branch_pts": 6,
		"prereq": "fro_venomous_precision",
		"is_capstone": true,
		"title": "MASTER: Ice Storm",
		"description": "Dash & Aegis summon a spinning Frost Storm.",
	},
]

var player_level: int = 1
var player_xp: int = 0
var skill_points: int = 1
var total_xp_earned: int = 0
var allocated_ranks: Dictionary = {} # node_id -> int
var _nodes_by_id: Dictionary = {}


func _init() -> void:
	for nd: Dictionary in NODES_LIST:
		var nid: String = str(nd["id"])
		_nodes_by_id[nid] = nd
		allocated_ranks[nid] = 0


func reset() -> void:
	player_level = 1
	player_xp = 0
	skill_points = 1
	total_xp_earned = 0
	for k: String in _nodes_by_id.keys():
		allocated_ranks[k] = 0


func get_xp_for_next_level(lvl: int = -1) -> int:
	var target_lvl: int = lvl if lvl > 0 else player_level
	if target_lvl >= MAX_PLAYER_LEVEL:
		return 999999
	return 85 + (target_lvl - 1) * 45 + roundi(pow(float(target_lvl - 1), 1.42) * 18.0)


func grant_xp(amount: int) -> int:
	if amount <= 0:
		return 0
	total_xp_earned += amount
	if player_level >= MAX_PLAYER_LEVEL:
		return 0
	player_xp += amount
	var levels_gained: int = 0
	while player_level < MAX_PLAYER_LEVEL:
		var needed: int = get_xp_for_next_level(player_level)
		if player_xp < needed:
			break
		player_xp -= needed
		player_level += 1
		skill_points += 1
		levels_gained += 1
	return levels_gained


func get_node_def(node_id: String) -> Dictionary:
	if not _nodes_by_id.has(node_id):
		return {}
	return _nodes_by_id[node_id]


func get_branch_nodes(branch_id: String) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for nd: Dictionary in NODES_LIST:
		if str(nd.get("branch", "")) == branch_id:
			list.append(nd)
	return list


func get_rank(node_id: String) -> int:
	return int(allocated_ranks.get(node_id, 0))


func get_branch_points(branch_id: String) -> int:
	var sum: int = 0
	for nd: Dictionary in NODES_LIST:
		if str(nd.get("branch", "")) == branch_id:
			var nid: String = str(nd["id"])
			sum += int(allocated_ranks.get(nid, 0))
	return sum


func get_total_allocated_points() -> int:
	var sum: int = 0
	for k: String in allocated_ranks.keys():
		sum += int(allocated_ranks[k])
	return sum


func can_invest(node_id: String) -> bool:
	if skill_points <= 0 or not _nodes_by_id.has(node_id):
		return false
	var nd: Dictionary = _nodes_by_id[node_id]
	var cur_rank: int = get_rank(node_id)
	var max_rank: int = int(nd.get("max_rank", 1))
	if cur_rank >= max_rank:
		return false
	var branch_id: String = str(nd.get("branch", ""))
	if get_branch_points(branch_id) < int(nd.get("req_branch_pts", 0)):
		return false
	var prereq: String = str(nd.get("prereq", ""))
	if not prereq.is_empty() and get_rank(prereq) <= 0:
		return false
	return true


func invest_point(node_id: String) -> bool:
	if not can_invest(node_id):
		return false
	allocated_ranks[node_id] = get_rank(node_id) + 1
	skill_points -= 1
	return true


func respec_all() -> int:
	var refunded: int = get_total_allocated_points()
	if refunded <= 0:
		return 0
	for k: String in _nodes_by_id.keys():
		allocated_ranks[k] = 0
	skill_points += refunded
	return refunded


func has_capstone(node_id: String) -> bool:
	return get_rank(node_id) > 0


# ================= GAMEPLAY STAT MODIFIERS =================

func get_level_bonus_hp() -> float:
	return float(maxi(0, player_level - 1)) * 8.0 + float(get_rank("van_iron_blood")) * 30.0


func get_level_bonus_mana() -> float:
	return float(maxi(0, player_level - 1)) * 4.0 + float(get_rank("pyr_ember_well")) * 25.0


func get_level_bonus_stamina() -> float:
	return float(maxi(0, player_level - 1)) * 3.0


func get_melee_damage_bonus() -> float:
	return float(maxi(0, player_level - 1)) * 0.025 + float(get_rank("van_cleaving_momentum")) * 0.10


func get_poise_damage_mult() -> float:
	return 1.0 + float(get_rank("van_cleaving_momentum")) * 0.15


func get_spell_damage_bonus() -> float:
	return float(maxi(0, player_level - 1)) * 0.02 + float(get_rank("pyr_searing_spells")) * 0.12


func get_block_mitigation_bonus() -> float:
	return float(get_rank("van_iron_blood")) * 0.06


func get_parry_window_bonus() -> float:
	return float(get_rank("van_riposte_mastery")) * 0.08


func get_riposte_shield_grant() -> float:
	return float(get_rank("van_riposte_mastery")) * 25.0


func get_aegis_extra_shield() -> float:
	return float(get_rank("van_unstoppable_aegis")) * 25.0


func has_block_thorns() -> bool:
	return get_rank("van_unstoppable_aegis") > 0


func get_bleed_proc_chance() -> float:
	var r := get_rank("van_crimson_edge")
	if r <= 0:
		return 0.0
	return clampf(0.10 + float(r) * 0.30, 0.0, 1.0)


func get_bleed_proc_heal() -> float:
	return 5.0 if get_rank("van_crimson_edge") > 0 else 0.0


func get_mana_regen_bonus() -> float:
	return float(get_rank("pyr_ember_well")) * 0.18


func get_melee_mana_siphon_bonus() -> float:
	return float(get_rank("pyr_cinder_siphon")) * 5.0


func has_burning_kill_nova() -> bool:
	return get_rank("pyr_cinder_siphon") > 0


func get_afflicted_crit_bonus() -> float:
	return float(get_rank("pyr_combustive_crit")) * 0.06


func has_crit_burn_spread() -> bool:
	return get_rank("pyr_combustive_crit") > 0


func get_fire_resistance_bonus() -> float:
	return float(get_rank("pyr_molten_ward")) * 0.30


func has_molten_retaliation() -> bool:
	return get_rank("pyr_molten_ward") > 0


func get_frost_edge_chance() -> float:
	return float(get_rank("fro_glacial_edge")) * 0.30


func get_move_speed_bonus() -> float:
	return float(get_rank("fro_assassin_reflex")) * 0.06


func get_dodge_cost_mult() -> float:
	return maxf(0.55, 1.0 - float(get_rank("fro_assassin_reflex")) * 0.10)


func get_crit_chance_bonus() -> float:
	return float(get_rank("fro_assassin_reflex")) * 0.05


func get_crit_damage_bonus() -> float:
	return float(get_rank("fro_venomous_precision")) * 0.18


func has_venom_coating() -> bool:
	return get_rank("fro_venomous_precision") > 0


func get_shatter_damage_mult() -> float:
	return 1.0 + float(get_rank("fro_shatter_mastery")) * 0.40


func get_shatter_cooldown_refund() -> float:
	return float(get_rank("fro_shatter_mastery")) * 1.25


func get_phantom_step_rank() -> int:
	return get_rank("fro_phantom_step")


# ================= SERIALIZATION =================

func to_dict() -> Dictionary:
	return {
		"player_level": player_level,
		"player_xp": player_xp,
		"skill_points": skill_points,
		"total_xp_earned": total_xp_earned,
		"allocated_ranks": allocated_ranks.duplicate(true),
	}


func from_dict(data: Dictionary) -> void:
	reset()
	player_level = clampi(int(data.get("player_level", 1)), 1, MAX_PLAYER_LEVEL)
	player_xp = maxi(0, int(data.get("player_xp", 0)))
	skill_points = maxi(0, int(data.get("skill_points", 1)))
	total_xp_earned = maxi(0, int(data.get("total_xp_earned", 0)))
	var saved_ranks: Dictionary = data.get("allocated_ranks", {})
	for k: String in _nodes_by_id.keys():
		var nd: Dictionary = _nodes_by_id[k]
		var max_r: int = int(nd.get("max_rank", 1))
		allocated_ranks[k] = clampi(int(saved_ranks.get(k, 0)), 0, max_r)
