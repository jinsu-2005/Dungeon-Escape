extends Node

signal stats_changed
signal inventory_changed
signal weapon_changed(weapon_id: String)
signal relic_changed(relic_id: String)
signal armor_changed
signal runes_changed
signal skills_updated
signal xp_changed(level: int, current_xp: int, next_xp: int, skill_points: int)
signal level_up_achieved(new_level: int)
signal quests_updated
signal quest_dialogue_requested(npc_id: String)
signal character_tome_requested(initial_tab: int)
signal room_entered(room_id: String, room_title: String)
signal interact_prompt_changed(text: String)
signal toast_requested(message: String, color: Color)
signal boss_started(boss_name: String, max_hp: float)
signal boss_health_changed(current_hp: float, max_hp: float, phase: int)
signal boss_defeated
signal player_died
signal victory_achieved
signal shrine_opened
signal merchant_opened
signal lock_on_changed(target: Node3D)
signal screen_shake_requested(trauma: float)
signal style_updated
signal overdrive_triggered
signal achievement_unlocked(ach_data: Dictionary)
signal crafting_updated
signal familiar_stance_changed(stance: String)
signal waystones_updated
signal fast_travel_requested(room_id: String)
signal screen_fx_pulse(kind: String, intensity: float)
signal full_map_requested
signal sub_boss_seals_updated(count: int, total: int)
signal difficulty_changed(mode: String)

const DIFFICULTY_MODES: Array[String] = ["easy", "hard", "hell"]
const WEAPON_ORDER: Array[String] = ["common_sword", "rare_sword", "epic_sword", "legendary_sword"]
const POTION_ORDER: Array[String] = ["health_potion", "power_potion", "shield_potion"]
const SUB_BOSS_TOTAL := 5
const UPGRADE_COSTS: Array[int] = [40, 80, 140, 220, 320]
const MAX_UPGRADE_LEVEL := 5
const SKILL_NAMES: Array[String] = ["Whirlwind", "Fireball", "Aegis", "Dash Strike"]
const SKILL_MAX_COOLDOWNS: Array[float] = [5.0, 4.0, 9.0, 6.5]
const SKILL_MANA_COSTS: Array[float] = [20.0, 18.0, 28.0, 22.0]

var gold: int = 0
var keys: Dictionary = {} # key_id -> true
var consumables: Dictionary = {
	"health_potion": 3,
	"power_potion": 1,
	"shield_potion": 1,
}
var active_consumable_id: String = "health_potion"
var unlocked_weapons: Array[String] = ["common_sword"]
var equipped_weapon_id: String = "common_sword"
var _last_autosave_msec: int = 0
var owned_relics: Array[String] = []
var equipped_relic_id: String = ""

var upgrades: Dictionary = {
	"vitality": 0,
	"might": 0,
	"endurance": 0,
	"guard": 0,
	"alchemist": 0,
	"arcane": 0,
}

var skill_trees: SkillTreeSystem = SkillTreeSystem.new()
var equipment: EquipmentSystem = EquipmentSystem.new()
var quests: QuestSystem = QuestSystem.new()
var combo_style: ComboStyleSystem = ComboStyleSystem.new()
var crafting: CraftingSystem = CraftingSystem.new()
var achievements: AchievementSystem = AchievementSystem.new()
var familiar_stance: String = "ember" # "ember", "rime", "aegis"
var unlocked_waystones: Dictionary = {} # room_id -> true

var game_mode: String = "campaign" # "campaign", "endless_abyss", "boss_rush"
var difficulty_mode: String = "hard" # "easy", "hard", "hell"
var eldrin_discount_active: bool = false
var ng_plus_tier: int = 0
var abyss_current_floor: int = 1
var abyss_active_affixes: Array[String] = []

var cleared_rooms: Dictionary = {}
var discovered_rooms: Dictionary = {}
var opened_chests: Dictionary = {}
var unlocked_doors: Dictionary = {}
var pulled_levers: Dictionary = {}
var completed_arenas: Dictionary = {}

var current_room_id: String = "room_01_entrance"
var checkpoint_room_id: String = "room_01_entrance"
var run_seed: int = 133742
var elapsed_time: float = 0.0
var enemies_slain: int = 0
var secrets_found: int = 0
var boss_defeated_flag: bool = false
var necrolord_defeated_flag: bool = false
var frost_lich_defeated_flag: bool = false
var forge_golem_defeated_flag: bool = false
var matriarch_defeated_flag: bool = false
var astral_seraph_defeated_flag: bool = false
var run_active: bool = false
var pending_load_from_save: bool = false

var player_hp: float = 100.0
var player_stamina: float = 100.0
var player_mana: float = 100.0
var absorb_shield: float = 0.0
var defense_buff_time: float = 0.0
var fury_buff_time: float = 0.0
var stamina_buff_time: float = 0.0
var rime_shield_icd: float = 0.0
var skill_cooldowns: Array[float] = [0.0, 0.0, 0.0, 0.0]

var weapons_db: Dictionary = {} # id -> WeaponData
var consumables_db: Dictionary = {} # id -> ConsumableData
var relics_db: Dictionary = {} # id -> RelicData

# Real-time microsecond hit-stop state (single owner of Engine.time_scale)
var _hitstop_until_usec: int = 0
var _hitstop_prev_scale: float = 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	print("[DungeonEscape] v%s initialized (Godot %s | renderer=%s)" % [
		ProjectSettings.get_setting("application/config/version", "2.0.0"),
		Engine.get_version_info().get("string", "4.8"),
		RenderingServer.get_current_rendering_method(),
	])
	_init_databases()


func _init_databases() -> void:
	weapons_db.clear()
	consumables_db.clear()

	# 1. Common Sword (Starter)
	var sw_common := WeaponData.new()
	sw_common.id = "common_sword"
	sw_common.display_name = "Common Sword"
	sw_common.description = "Balanced steel sword & shield."
	sw_common.rarity = "common"
	sw_common.price = 0
	sw_common.find_hint = "Starter Weapon"
	sw_common.style = "1h_shield"
	sw_common.light_damage = 22.0
	sw_common.heavy_damage = 42.0
	sw_common.stamina_cost_light = 11.0
	sw_common.stamina_cost_heavy = 24.0
	sw_common.reach = 2.30
	sw_common.arc_degrees = 120.0
	sw_common.knockback = 5.5
	sw_common.poise_damage_light = 22.0
	sw_common.poise_damage_heavy = 52.0
	sw_common.crit_bonus = 0.04
	sw_common.block_reduction = 0.75
	sw_common.light_duration = 0.38
	sw_common.heavy_duration = 0.62
	sw_common.hit_window_start = 0.12
	sw_common.hit_window_end = 0.28
	sw_common.heavy_hit_start = 0.24
	sw_common.heavy_hit_end = 0.44
	sw_common.trail_color = Color(0.86, 0.88, 0.94, 0.90)
	weapons_db[sw_common.id] = sw_common

	# 2. Rare Sword (Act I Armory Chest or Buy 150 G)
	var sw_rare := WeaponData.new()
	sw_rare.id = "rare_sword"
	sw_rare.display_name = "Rare Sword"
	sw_rare.description = "Wide-arc sapphire blade with high damage."
	sw_rare.rarity = "rare"
	sw_rare.price = 150
	sw_rare.find_hint = "Act I Armory Chest or Buy"
	sw_rare.style = "2h_heavy"
	sw_rare.light_damage = 34.0
	sw_rare.heavy_damage = 64.0
	sw_rare.stamina_cost_light = 13.0
	sw_rare.stamina_cost_heavy = 26.0
	sw_rare.reach = 2.65
	sw_rare.arc_degrees = 140.0
	sw_rare.knockback = 7.5
	sw_rare.poise_damage_light = 34.0
	sw_rare.poise_damage_heavy = 80.0
	sw_rare.crit_bonus = 0.12
	sw_rare.block_reduction = 0.75
	sw_rare.light_duration = 0.40
	sw_rare.heavy_duration = 0.66
	sw_rare.hit_window_start = 0.14
	sw_rare.hit_window_end = 0.30
	sw_rare.heavy_hit_start = 0.26
	sw_rare.heavy_hit_end = 0.48
	sw_rare.trail_color = Color(0.30, 0.76, 1.0, 0.95)
	weapons_db[sw_rare.id] = sw_rare

	# 3. Epic Sword (Act III / IV Chest or Buy 350 G)
	var sw_epic := WeaponData.new()
	sw_epic.id = "epic_sword"
	sw_epic.display_name = "Epic Sword"
	sw_epic.description = "Fast amethyst runeblade that freezes foes."
	sw_epic.rarity = "epic"
	sw_epic.price = 350
	sw_epic.find_hint = "Act III / IV Chest or Buy"
	sw_epic.style = "1h_shield"
	sw_epic.light_damage = 46.0
	sw_epic.heavy_damage = 86.0
	sw_epic.stamina_cost_light = 11.0
	sw_epic.stamina_cost_heavy = 22.0
	sw_epic.reach = 2.80
	sw_epic.arc_degrees = 135.0
	sw_epic.knockback = 7.8
	sw_epic.poise_damage_light = 42.0
	sw_epic.poise_damage_heavy = 95.0
	sw_epic.crit_bonus = 0.18
	sw_epic.block_reduction = 0.80
	sw_epic.light_duration = 0.36
	sw_epic.heavy_duration = 0.58
	sw_epic.hit_window_start = 0.11
	sw_epic.hit_window_end = 0.26
	sw_epic.heavy_hit_start = 0.22
	sw_epic.heavy_hit_end = 0.42
	sw_epic.trail_color = Color(0.76, 0.36, 1.0, 0.96)
	sw_epic.status_id = "frostbite"
	sw_epic.status_chance_light = 0.45
	sw_epic.status_chance_heavy = 0.90
	sw_epic.status_power = 16.0
	weapons_db[sw_epic.id] = sw_epic

	# 4. Legendary Sword (Act VII Chest or Buy 650 G)
	var sw_leg := WeaponData.new()
	sw_leg.id = "legendary_sword"
	sw_leg.display_name = "Legendary Sword"
	sw_leg.description = "Radiant gold greatsword with fiery shockwaves."
	sw_leg.rarity = "legendary"
	sw_leg.price = 650
	sw_leg.find_hint = "Act VII Chest or Buy"
	sw_leg.style = "2h_heavy"
	sw_leg.light_damage = 62.0
	sw_leg.heavy_damage = 112.0
	sw_leg.stamina_cost_light = 13.0
	sw_leg.stamina_cost_heavy = 26.0
	sw_leg.reach = 3.05
	sw_leg.arc_degrees = 155.0
	sw_leg.knockback = 10.5
	sw_leg.poise_damage_light = 54.0
	sw_leg.poise_damage_heavy = 130.0
	sw_leg.crit_bonus = 0.25
	sw_leg.block_reduction = 0.82
	sw_leg.light_duration = 0.36
	sw_leg.heavy_duration = 0.60
	sw_leg.hit_window_start = 0.12
	sw_leg.hit_window_end = 0.27
	sw_leg.heavy_hit_start = 0.24
	sw_leg.heavy_hit_end = 0.44
	sw_leg.trail_color = Color(1.0, 0.78, 0.22, 0.98)
	sw_leg.status_id = "burn"
	sw_leg.status_chance_light = 0.55
	sw_leg.status_chance_heavy = 1.0
	sw_leg.status_power = 20.0
	sw_leg.heavy_explosive_aoe = 3.4
	weapons_db[sw_leg.id] = sw_leg

	# 3 Simple Potions (Max 10 each)
	var hp_pot := ConsumableData.new()
	hp_pot.id = "health_potion"
	hp_pot.display_name = "Health Potion"
	hp_pot.description = "Restores 55+ HP & cures Poison/Burn."
	hp_pot.rarity = "common"
	hp_pot.price = 25
	hp_pot.icon_color = Color(0.92, 0.22, 0.28)
	hp_pot.heal_amount = 55.0
	hp_pot.buff_type = "cleanse_basic"
	consumables_db[hp_pot.id] = hp_pot

	var pwr_pot := ConsumableData.new()
	pwr_pot.id = "power_potion"
	pwr_pot.display_name = "Power Potion"
	pwr_pot.description = "+35% Attack & Spell Damage (20s)."
	pwr_pot.rarity = "rare"
	pwr_pot.price = 40
	pwr_pot.icon_color = Color(0.76, 0.34, 1.0)
	pwr_pot.buff_type = "fury"
	pwr_pot.buff_duration = 20.0
	pwr_pot.buff_strength = 0.35
	consumables_db[pwr_pot.id] = pwr_pot

	var shd_pot := ConsumableData.new()
	shd_pot.id = "shield_potion"
	shd_pot.display_name = "Shield Potion"
	shd_pot.description = "-35% Damage Taken + Full Stamina (20s)."
	shd_pot.rarity = "epic"
	shd_pot.price = 40
	shd_pot.icon_color = Color(1.0, 0.74, 0.20)
	shd_pot.stamina_amount = 100.0
	shd_pot.buff_type = "defense"
	shd_pot.buff_duration = 20.0
	shd_pot.buff_strength = 0.35
	consumables_db[shd_pot.id] = shd_pot

	# Passive Equippable Relics
	var vamp := RelicData.new()
	vamp.id = "vampiric_fang"
	vamp.display_name = "Vampiric Fang"
	vamp.description = "+12 HP on every kill."
	vamp.price = 120
	vamp.icon_color = Color(0.92, 0.22, 0.32)
	vamp.life_on_kill = 12.0
	relics_db[vamp.id] = vamp

	var boots := RelicData.new()
	boots.id = "swift_boots"
	boots.display_name = "Windstep Greaves"
	boots.description = "+18% Speed & cheaper Dodges."
	boots.price = 110
	boots.icon_color = Color(0.32, 0.92, 0.62)
	boots.move_speed_bonus = 0.18
	boots.dodge_cost_mult = 0.80
	relics_db[boots.id] = boots

	var band := RelicData.new()
	band.id = "runic_band"
	band.display_name = "Archmage's Band"
	band.description = "+50% Mana Regen & +22% Spell Power."
	band.price = 110
	band.icon_color = Color(0.35, 0.72, 1.0)
	band.mana_regen_bonus = 0.50
	band.spell_power_bonus = 0.22
	relics_db[band.id] = band

	var sigil := RelicData.new()
	sigil.id = "titans_sigil"
	sigil.display_name = "Titan's Sigil"
	sigil.description = "+20% Crit Chance & +35% Crit Damage."
	sigil.price = 140
	sigil.icon_color = Color(1.0, 0.80, 0.22)
	sigil.crit_chance_bonus = 0.20
	sigil.crit_damage_bonus = 0.35
	relics_db[sigil.id] = sigil


func _process(delta: float) -> void:
	if _hitstop_until_usec > 0 and Time.get_ticks_usec() >= _hitstop_until_usec:
		_restore_hitstop()

	if run_active and not get_tree().paused:
		elapsed_time += delta
		if rime_shield_icd > 0.0:
			rime_shield_icd = maxf(0.0, rime_shield_icd - delta)
		var buff_changed := false
		if defense_buff_time > 0.0:
			defense_buff_time = maxf(0.0, defense_buff_time - delta)
			buff_changed = true
		if fury_buff_time > 0.0:
			fury_buff_time = maxf(0.0, fury_buff_time - delta)
			buff_changed = true
		if stamina_buff_time > 0.0:
			stamina_buff_time = maxf(0.0, stamina_buff_time - delta)
			buff_changed = true
		var cd_changed := false
		var cd_speed := equipment.get_cooldown_speed_mult() * combo_style.get_cooldown_speed_mult()
		for i in skill_cooldowns.size():
			if skill_cooldowns[i] > 0.0:
				skill_cooldowns[i] = maxf(0.0, skill_cooldowns[i] - delta * cd_speed)
				cd_changed = true
		if combo_style.tick(delta):
			style_updated.emit()
		if buff_changed:
			stats_changed.emit()
		if cd_changed:
			skills_updated.emit()


func _exit_tree() -> void:
	_restore_hitstop()


func hit_stop(duration: float = 0.055, slow: float = 0.06) -> void:
	if duration <= 0.0 or not is_inside_tree():
		return
	if _hitstop_until_usec == 0:
		_hitstop_prev_scale = Engine.time_scale
	_hitstop_until_usec = maxi(_hitstop_until_usec, Time.get_ticks_usec() + ceili(duration * 1_000_000.0))
	Engine.time_scale = minf(Engine.time_scale, maxf(slow, 0.01))


func _restore_hitstop() -> void:
	if _hitstop_until_usec > 0:
		Engine.time_scale = _hitstop_prev_scale
		_hitstop_until_usec = 0


func reset_new_game(custom_seed: int = -1, p_mode: String = "campaign") -> void:
	_restore_hitstop()
	game_mode = p_mode
	ng_plus_tier = 0
	abyss_current_floor = 1
	abyss_active_affixes.clear()
	gold = 35
	keys.clear()
	consumables = {
		"health_potion": 3,
		"power_potion": 1,
		"shield_potion": 1,
	}
	active_consumable_id = "health_potion"
	unlocked_weapons = ["common_sword"]
	equipped_weapon_id = "common_sword"
	owned_relics.clear()
	equipped_relic_id = ""
	upgrades = {
		"vitality": 0,
		"might": 0,
		"endurance": 0,
		"guard": 0,
		"alchemist": 0,
		"arcane": 0,
	}
	skill_trees.reset()
	equipment.reset()
	quests.reset()
	combo_style.reset()
	crafting.reset()
	achievements.reset()
	familiar_stance = "ember"
	unlocked_waystones = {"room_01_entrance": true}

	cleared_rooms.clear()
	discovered_rooms = {"room_01_entrance": true}
	opened_chests.clear()
	unlocked_doors.clear()
	pulled_levers.clear()
	completed_arenas.clear()
	current_room_id = "room_01_entrance"
	checkpoint_room_id = "room_01_entrance"
	run_seed = custom_seed if custom_seed > 0 else int(Time.get_unix_time_from_system()) % 999999 + 1000
	elapsed_time = 0.0
	enemies_slain = 0
	secrets_found = 0
	boss_defeated_flag = false
	necrolord_defeated_flag = false
	frost_lich_defeated_flag = false
	forge_golem_defeated_flag = false
	matriarch_defeated_flag = false
	astral_seraph_defeated_flag = false
	defense_buff_time = 0.0
	fury_buff_time = 0.0
	stamina_buff_time = 0.0
	rime_shield_icd = 0.0
	absorb_shield = 0.0
	skill_cooldowns = [0.0, 0.0, 0.0, 0.0]
	player_hp = get_max_hp()
	player_stamina = get_max_stamina()
	player_mana = get_max_mana()
	run_active = true
	pending_load_from_save = false
	_emit_all_state_signals()


func start_new_game_plus() -> void:
	_restore_hitstop()
	game_mode = "campaign"
	ng_plus_tier += 1
	keys.clear()
	cleared_rooms.clear()
	discovered_rooms = {"room_01_entrance": true}
	opened_chests.clear()
	unlocked_doors.clear()
	pulled_levers.clear()
	completed_arenas.clear()
	current_room_id = "room_01_entrance"
	checkpoint_room_id = "room_01_entrance"
	run_seed = int(Time.get_unix_time_from_system()) % 999999 + 1000 + ng_plus_tier * 777
	boss_defeated_flag = false
	necrolord_defeated_flag = false
	frost_lich_defeated_flag = false
	forge_golem_defeated_flag = false
	matriarch_defeated_flag = false
	astral_seraph_defeated_flag = false
	unlocked_waystones = {"room_01_entrance": true}
	defense_buff_time = 0.0
	fury_buff_time = 0.0
	stamina_buff_time = 0.0
	absorb_shield = 0.0
	skill_cooldowns = [0.0, 0.0, 0.0, 0.0]
	player_hp = get_max_hp()
	player_stamina = get_max_stamina()
	player_mana = get_max_mana()
	run_active = true
	pending_load_from_save = false
	_emit_all_state_signals()
	toast_requested.emit("Entered NEW GAME+ %d — Elite Foes & Mythic Rewards Await!" % ng_plus_tier, Color(1.0, 0.62, 0.16))


func _emit_all_state_signals() -> void:
	stats_changed.emit()
	inventory_changed.emit()
	weapon_changed.emit(equipped_weapon_id)
	relic_changed.emit(equipped_relic_id)
	armor_changed.emit()
	runes_changed.emit()
	skills_updated.emit()
	quests_updated.emit()
	style_updated.emit()
	crafting_updated.emit()
	familiar_stance_changed.emit(familiar_stance)
	waystones_updated.emit()
	xp_changed.emit(skill_trees.player_level, skill_trees.player_xp, skill_trees.get_xp_for_next_level(), skill_trees.skill_points)


# ================= DIFFICULTY, NG+ & MODE SCALING =================

func set_difficulty_mode(mode: String) -> void:
	var norm := mode.to_lower()
	if not DIFFICULTY_MODES.has(norm):
		norm = "hard"
	if difficulty_mode != norm:
		difficulty_mode = norm
		SaveManager.difficulty_mode = norm
		SaveManager.save_settings()
		difficulty_changed.emit(norm)


func get_difficulty_label(mode: String = "") -> String:
	var m := difficulty_mode if mode.is_empty() else mode.to_lower()
	match m:
		"easy":
			return "Easy"
		"hell":
			return "Hell"
		_:
			return "Hard"


func get_difficulty_color(mode: String = "") -> Color:
	var m := difficulty_mode if mode.is_empty() else mode.to_lower()
	match m:
		"easy":
			return Color(0.36, 0.94, 0.56)
		"hell":
			return Color(1.0, 0.28, 0.24)
		_:
			return Color(1.0, 0.78, 0.26)


func get_difficulty_enemy_hp_mult() -> float:
	match difficulty_mode:
		"easy":
			return 0.70
		"hell":
			return 1.65
		_:
			return 1.0


func get_difficulty_enemy_damage_mult() -> float:
	match difficulty_mode:
		"easy":
			return 0.65
		"hell":
			return 1.55
		_:
			return 1.0


func get_difficulty_enemy_speed_mult() -> float:
	return 1.15 if difficulty_mode == "hell" else 1.0


func get_difficulty_gold_mult() -> float:
	match difficulty_mode:
		"easy":
			return 1.25
		"hell":
			return 1.50
		_:
			return 1.0


func get_shop_price(base_price: int) -> int:
	if eldrin_discount_active:
		return maxi(1, roundi(float(base_price) * 0.90))
	return base_price


func get_ng_plus_hp_mult() -> float:
	var m := 1.0 + float(ng_plus_tier) * 0.45
	if game_mode == "endless_abyss":
		m *= (1.0 + float(maxi(0, abyss_current_floor - 1)) * 0.22)
	return m


func get_ng_plus_damage_mult() -> float:
	var m := 1.0 + float(ng_plus_tier) * 0.28
	if game_mode == "endless_abyss":
		m *= (1.0 + float(maxi(0, abyss_current_floor - 1)) * 0.14)
	return m


func get_ng_plus_reward_mult() -> float:
	var m := 1.0 + float(ng_plus_tier) * 0.45
	if game_mode == "endless_abyss":
		m *= (1.0 + float(maxi(0, abyss_current_floor - 1)) * 0.18)
	return m


# ================= AGGREGATED CHARACTER STATS =================

func get_max_hp() -> float:
	return 100.0 + float(int(upgrades.get("vitality", 0))) * 25.0 + skill_trees.get_level_bonus_hp() + equipment.get_total_hp_bonus()


func get_max_stamina() -> float:
	return 100.0 + float(int(upgrades.get("endurance", 0))) * 20.0 + skill_trees.get_level_bonus_stamina() + equipment.get_total_stamina_bonus()


func get_max_mana() -> float:
	return 100.0 + float(int(upgrades.get("arcane", 0))) * 20.0 + skill_trees.get_level_bonus_mana() + equipment.get_total_mana_bonus()


func get_stamina_regen() -> float:
	var base := 26.0 * (1.0 + float(int(upgrades.get("endurance", 0))) * 0.15)
	if stamina_buff_time > 0.0:
		base *= 1.60
	return base


func get_mana_regen() -> float:
	var base := 5.2 * (1.0 + float(int(upgrades.get("arcane", 0))) * 0.12 + skill_trees.get_mana_regen_bonus())
	var rel := get_equipped_relic()
	if rel:
		base *= (1.0 + rel.mana_regen_bonus)
	if game_mode == "endless_abyss" and abyss_active_affixes.has("arcane_surge"):
		base *= 1.50
	return base


func get_spell_power_multiplier() -> float:
	var mult := 1.0 + float(int(upgrades.get("arcane", 0))) * 0.18 + skill_trees.get_spell_damage_bonus() + equipment.get_total_spell_bonus() + combo_style.get_damage_bonus()
	var rel := get_equipped_relic()
	if rel:
		mult *= (1.0 + rel.spell_power_bonus)
	if fury_buff_time > 0.0:
		mult *= 1.25
	if game_mode == "endless_abyss" and abyss_active_affixes.has("arcane_surge"):
		mult *= 1.25
	return mult


func get_damage_multiplier() -> float:
	var mult := 1.0 + float(int(upgrades.get("might", 0))) * 0.18 + skill_trees.get_melee_damage_bonus() + equipment.get_total_melee_bonus()
	mult += equipment.get_weapon_rune_damage_bonus(equipped_weapon_id)
	mult += combo_style.get_damage_bonus()
	mult *= crafting.get_weapon_temper_multiplier(equipped_weapon_id)
	if fury_buff_time > 0.0:
		mult *= 1.35
	return mult


func get_damage_taken_multiplier() -> float:
	var guard_red := float(int(upgrades.get("guard", 0))) * 0.08 + equipment.get_total_defense_reduction()
	var mult := maxf(0.28, 1.0 - guard_red)
	if defense_buff_time > 0.0:
		mult *= 0.65
	return mult


func get_block_mitigation() -> float:
	var base := get_equipped_weapon().block_reduction + skill_trees.get_block_mitigation_bonus()
	if equipment.has_set_bonus("squire_iron", 3):
		base += 0.08
	return clampf(base, 0.30, 0.92)


func get_fire_resistance_bonus() -> float:
	var res := skill_trees.get_fire_resistance_bonus()
	if equipment.has_set_bonus("infernal_forged", 2):
		res += 0.45
	return clampf(res, 0.0, 0.90)


func get_shatter_damage_multiplier() -> float:
	var m := skill_trees.get_shatter_damage_mult()
	if equipment.has_set_bonus("glacial_runemail", 2):
		m += 0.25
	return m


func get_crit_chance(target: Node = null) -> float:
	var chance := 0.12 + get_equipped_weapon().crit_bonus + skill_trees.get_crit_chance_bonus() + equipment.get_total_crit_bonus()
	chance += equipment.get_weapon_rune_crit_bonus(equipped_weapon_id)
	var rel := get_equipped_relic()
	if rel:
		chance += rel.crit_chance_bonus
	if target != null:
		var sc := target.get_node_or_null("StatusComponent") as StatusComponent
		if sc != null:
			if sc.has_any_ailment():
				chance += skill_trees.get_afflicted_crit_bonus()
			chance += sc.get_incoming_crit_bonus()
	return clampf(chance, 0.0, 0.92)


func get_crit_damage_mult() -> float:
	var mult := 1.65 + skill_trees.get_crit_damage_bonus()
	var rel := get_equipped_relic()
	if rel:
		mult += rel.crit_damage_bonus
	return mult


func get_move_speed_mult() -> float:
	var rel := get_equipped_relic()
	var bonus := (rel.move_speed_bonus if rel else 0.0) + skill_trees.get_move_speed_bonus() + equipment.get_total_move_bonus() + combo_style.get_speed_bonus()
	return 1.0 + bonus


func get_dodge_stamina_mult() -> float:
	if combo_style.is_overdrive_active():
		return 0.0
	var rel := get_equipped_relic()
	var m := rel.dodge_cost_mult if rel else 1.0
	return m * skill_trees.get_dodge_cost_mult()


func get_max_potions() -> int:
	return 10


func get_potion_heal_multiplier() -> float:
	return 1.0 + float(int(upgrades.get("alchemist", 0))) * 0.15


func get_equipped_weapon() -> WeaponData:
	return weapons_db.get(equipped_weapon_id, weapons_db["common_sword"]) as WeaponData


func get_sub_bosses_defeated_count() -> int:
	return (
		int(necrolord_defeated_flag)
		+ int(frost_lich_defeated_flag)
		+ int(forge_golem_defeated_flag)
		+ int(matriarch_defeated_flag)
		+ int(astral_seraph_defeated_flag)
	)


func are_all_sub_bosses_defeated() -> bool:
	return get_sub_bosses_defeated_count() >= SUB_BOSS_TOTAL


func notify_sub_boss_defeated() -> void:
	var cnt := get_sub_bosses_defeated_count()
	sub_boss_seals_updated.emit(cnt, SUB_BOSS_TOTAL)
	if cnt >= SUB_BOSS_TOTAL:
		toast_requested.emit("All 5 Sub-Bosses Defeated! The Obsidian Warden's Gate is Open!", Color(1.0, 0.84, 0.24))
	else:
		toast_requested.emit("Sub-Boss Seal Broken (%d / %d)!" % [cnt, SUB_BOSS_TOTAL], Color(0.45, 0.94, 1.0))
	request_autosave(true)


func request_autosave(force: bool = false) -> void:
	if game_mode != "campaign" or not run_active:
		return
	var now := Time.get_ticks_msec()
	if not force and (now - _last_autosave_msec) < 3000:
		return
	_last_autosave_msec = now
	if is_instance_valid(SaveManager):
		SaveManager.save_game()


static func normalize_weapon_id(raw_id: String) -> String:
	match raw_id:
		"common_sword", "rare_sword", "epic_sword", "legendary_sword":
			return raw_id
		"broadsword":
			return "common_sword"
		"battleaxe", "greatsword", "twin_daggers":
			return "rare_sword"
		"ember_staff", "heavy_arbalest", "frostmourne_blade", "venomfang_cleaver":
			return "epic_sword"
		"vulcan_maul", "astral_greatspear":
			return "legendary_sword"
		_:
			return "common_sword"


static func normalize_consumable_id(raw_id: String) -> String:
	match raw_id:
		"health_potion", "power_potion", "shield_potion":
			return raw_id
		"stamina_tonic", "cleansing_elixir":
			return "health_potion"
		"fury_draught", "overdrive_draft":
			return "power_potion"
		"ironbark_elixir":
			return "shield_potion"
		_:
			return "health_potion"


func get_equipped_relic() -> RelicData:
	if equipped_relic_id.is_empty():
		return null
	return relics_db.get(equipped_relic_id, null) as RelicData


# ================= XP, LEVELING & SKILL TREE ACTIONS =================

func award_xp(raw_amount: int) -> void:
	if raw_amount <= 0:
		return
	var bonus := get_ng_plus_reward_mult() * combo_style.get_reward_multiplier() * (1.0 + achievements.get_passive_reward_bonus())
	var scaled: int = maxi(1, roundi(float(raw_amount) * bonus))
	var gained_levels := skill_trees.grant_xp(scaled)
	xp_changed.emit(skill_trees.player_level, skill_trees.player_xp, skill_trees.get_xp_for_next_level(), skill_trees.skill_points)
	if gained_levels > 0:
		player_hp = get_max_hp()
		player_stamina = get_max_stamina()
		player_mana = get_max_mana()
		stats_changed.emit()
		level_up_achieved.emit(skill_trees.player_level)
		AudioManager.play_sfx("shrine_upgrade", 0.04, 1.5)
		var p := get_tree().get_first_node_in_group("player") as Node3D
		if p != null:
			VFXManager.spawn_skill_burst(p.global_position, Color(1.0, 0.86, 0.28), 3.4)


func allocate_skill_node(node_id: String) -> bool:
	if not skill_trees.invest_point(node_id):
		return false
	player_hp = minf(get_max_hp(), player_hp + 20.0)
	player_mana = minf(get_max_mana(), player_mana + 15.0)
	stats_changed.emit()
	skills_updated.emit()
	xp_changed.emit(skill_trees.player_level, skill_trees.player_xp, skill_trees.get_xp_for_next_level(), skill_trees.skill_points)
	return true


func respec_skill_trees() -> int:
	var count := skill_trees.respec_all()
	if count > 0:
		player_hp = minf(player_hp, get_max_hp())
		player_mana = minf(player_mana, get_max_mana())
		stats_changed.emit()
		skills_updated.emit()
		xp_changed.emit(skill_trees.player_level, skill_trees.player_xp, skill_trees.get_xp_for_next_level(), skill_trees.skill_points)
		toast_requested.emit("Refunded %d Skill Points!" % count, Color(0.45, 0.90, 1.0))
	return count


# ================= ELEMENTAL ON-HIT & RUNE PROC ENGINE =================

func apply_player_on_hit_effects(
	target: Node3D,
	dealt_damage: float,
	is_heavy: bool,
	is_crit: bool,
	is_combo_finisher: bool,
	is_spell: bool
) -> void:
	if target == null or not is_instance_valid(target):
		return
	var sc := target.get_node_or_null("StatusComponent") as StatusComponent
	var w := get_equipped_weapon()
	var fire_mult := 1.25 if equipment.has_set_bonus("infernal_forged", 2) else 1.0

	# 1. Native weapon elemental/status proc
	if sc != null and not w.status_id.is_empty() and not is_spell:
		var chance := w.status_chance_heavy if is_heavy else w.status_chance_light
		if randf() <= chance:
			var pwr := w.status_power * (fire_mult if w.status_id == "burn" else 1.0)
			sc.apply_status(w.status_id, pwr, -1.0, 1, true)

	# 2. Skill Tree specialization procs
	if sc != null:
		if not is_spell and (is_heavy or is_combo_finisher):
			var bleed_c := skill_trees.get_bleed_proc_chance()
			if bleed_c > 0.0 and randf() <= bleed_c:
				sc.apply_status("bleed", 14.0, -1.0, 1, true)
		if (is_heavy or is_combo_finisher or is_crit) and not is_spell:
			var frost_c := skill_trees.get_frost_edge_chance()
			if frost_c > 0.0 and randf() <= frost_c:
				sc.apply_status("frostbite", 15.0, -1.0, 1, true)
		if is_spell and skill_trees.get_rank("pyr_searing_spells") > 0:
			sc.apply_status("burn", 14.0 * fire_mult, -1.0, 1, true)
		if is_crit and skill_trees.has_crit_burn_spread():
			sc.apply_status("burn", 13.0 * fire_mult, -1.0, 1, true)
		if skill_trees.has_venom_coating() and (w.style in ["dual_daggers", "crossbow_ranged"] or is_spell):
			if randf() <= 0.65:
				sc.apply_status("poison", 13.0, -1.0, 1, true)

	# 3. Infernal Forged 3-Piece Set Cinder Blast on Heavy Attacks / Spells
	if (is_heavy or is_spell) and equipment.has_set_bonus("infernal_forged", 3):
		VFXManager.spawn_burst(target.global_position + Vector3(0.0, 0.9, 0.0), Color(1.0, 0.38, 0.08), 12, 5.2, 0.13, 0.38)
		if sc != null:
			sc.apply_status("burn", 16.0 * fire_mult, -1.0, 1, true)

	# 3b. Blighted Stalker 3-Piece Set Mire Siphon heal on Poison/Bleed hits
	if equipment.has_set_bonus("blighted_stalker", 3) and sc != null:
		if sc.has_status("poison") or sc.has_status("bleed") or w.status_id in ["poison", "bleed"]:
			if player_hp > 0.0:
				player_hp = minf(get_max_hp(), player_hp + 6.0)
				stats_changed.emit()

	# 4. Socketed Weapon Runes
	var lifesteal := equipment.get_weapon_rune_lifesteal(equipped_weapon_id)
	if lifesteal > 0.0 and player_hp > 0.0 and not is_spell:
		player_hp = minf(get_max_hp(), player_hp + lifesteal)
		stats_changed.emit()

	for rune: Dictionary in equipment.get_socketed_runes(equipped_weapon_id):
		var rtype: String = str(rune.get("type", ""))
		var rmult: float = equipment.get_rarity_multiplier(str(rune.get("rarity", "common")))
		var tdef: Dictionary = EquipmentSystem.RUNE_TYPES.get(rtype, {})
		var proc_chance: float = float(tdef.get("base_proc_chance", 0.0)) * rmult
		if proc_chance <= 0.0 or randf() > proc_chance:
			continue
		if rtype == "thunder":
			_trigger_chain_lightning(target, float(tdef.get("base_chain_dmg", 16.0)) * rmult * get_damage_multiplier())
		elif sc != null:
			var sid: String = str(tdef.get("status_id", ""))
			if not sid.is_empty():
				sc.apply_status(sid, maxf(10.0, dealt_damage * 0.25 * rmult), -1.0, 1, true)


func _trigger_chain_lightning(first_target: Node3D, arc_damage: float) -> void:
	var visited: Dictionary = {first_target.get_instance_id(): true}
	var current_origin := first_target.global_position
	var first_sc := first_target.get_node_or_null("StatusComponent") as StatusComponent
	if first_sc != null:
		first_sc.apply_status("electrocuted", arc_damage, 3.8, 1, true)

	for _hop in range(2):
		var best: Node3D = null
		var best_d := 6.8
		for n in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(n) or not (n is Node3D):
				continue
			if visited.has(n.get_instance_id()):
				continue
			if n.has_method("is_alive") and not n.is_alive():
				continue
			var d := current_origin.distance_to((n as Node3D).global_position)
			if d < best_d:
				best_d = d
				best = n as Node3D
		if best == null:
			break
		visited[best.get_instance_id()] = true
		VFXManager.spawn_lightning_trail(current_origin, best.global_position, Color(0.68, 0.48, 1.0))
		if best.has_method("take_damage"):
			best.take_damage(arc_damage, Vector3.ZERO, 16.0, false)
		var bsc := best.get_node_or_null("StatusComponent") as StatusComponent
		if bsc != null:
			bsc.apply_status("electrocuted", arc_damage, 3.8, 1, true)
		current_origin = best.global_position


func notify_player_shatter_proc(_world_pos: Vector3, _damage: float) -> void:
	achievements.increment_counter("shatters", 1)
	register_style_action("shatter", 22.0, 10.0, false)
	screen_fx_pulse.emit("flash_ice", 0.55)
	var refund := skill_trees.get_shatter_cooldown_refund()
	if refund > 0.0:
		for i in skill_cooldowns.size():
			skill_cooldowns[i] = maxf(0.0, skill_cooldowns[i] - refund)
		skills_updated.emit()
	check_achievements()


func notify_parry_success() -> void:
	achievements.increment_counter("parries", 1)
	register_style_action("parry", 26.0, 14.0, true)
	screen_fx_pulse.emit("flash_gold", 0.65)
	check_achievements()


func register_style_action(action_tag: String, base_points: float, charge_gain: float, count_hit: bool = true) -> void:
	var c_mult := equipment.get_overdrive_charge_mult()
	combo_style.register_action(action_tag, base_points, charge_gain * c_mult, count_hit)
	style_updated.emit()
	check_achievements()


func try_trigger_overdrive() -> bool:
	if not combo_style.trigger_overdrive():
		return false
	player_hp = minf(get_max_hp(), player_hp + 28.0)
	restore_mana(35.0)
	player_stamina = get_max_stamina()
	for i in skill_cooldowns.size():
		skill_cooldowns[i] = maxf(0.0, skill_cooldowns[i] * 0.5)
	AudioManager.play_sfx("shrine_upgrade", 0.03, 3.0)
	request_shake(0.55)
	screen_fx_pulse.emit("overdrive", 1.0)
	overdrive_triggered.emit()
	style_updated.emit()
	stats_changed.emit()
	skills_updated.emit()
	toast_requested.emit("SOVEREIGN OVERDRIVE UNLEASHED! (+35% DMG, +22% SPD, Free Dodges 10s)", Color(1.0, 0.86, 0.28))
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if p != null:
		VFXManager.spawn_skill_burst(p.global_position, Color(1.0, 0.84, 0.28), 4.6)
		VFXManager.spawn_shockwave_ring(p.global_position, 5.2, Color(1.0, 0.82, 0.26), 0.52)
		if equipment.has_set_bonus("celestial_seraph", 3) and p.has_method("_aoe_damage_enemies"):
			p._aoe_damage_enemies(p.global_position, 6.2, 68.0 * get_spell_power_multiplier(), 110.0, 10.0, true, "electrocuted")
	check_achievements()
	return true


func brew_alchemy_recipe(recipe_id: String) -> bool:
	var r := crafting.get_recipe(recipe_id)
	if r.is_empty():
		return false
	var cost_gold: int = int(r.get("gold_cost", 0))
	var item_id: String = str(r.get("item_id", ""))
	if int(consumables.get(item_id, 0)) >= get_max_potions():
		toast_requested.emit("Satchel full for %s!" % _consumable_name(item_id), Color(0.95, 0.65, 0.30))
		return false
	if not crafting.can_brew_recipe(recipe_id, gold):
		toast_requested.emit("Missing gold or alchemy materials!", Color(0.95, 0.45, 0.38))
		return false
	gold -= cost_gold
	crafting.consume_materials(r.get("materials", {}) as Dictionary)
	crafting.total_potions_brewed += 1
	add_consumable(item_id, int(r.get("qty", 1)))
	AudioManager.play_sfx("potion", 0.06, 1.0)
	crafting_updated.emit()
	stats_changed.emit()
	toast_requested.emit("Brewed %s!" % str(r.get("title", item_id)), Color(0.42, 0.96, 0.56))
	check_achievements()
	return true


func temper_weapon(weapon_id: String) -> bool:
	if not unlocked_weapons.has(weapon_id):
		return false
	var cost := crafting.get_temper_cost(weapon_id)
	if cost.is_empty():
		toast_requested.emit("Weapon is already at maximum +5 Temper!", Color(1.0, 0.84, 0.32))
		return false
	var cost_gold: int = int(cost.get("gold", 0))
	if not crafting.can_temper_weapon(weapon_id, gold):
		toast_requested.emit("Need more Gold or Forge Materials to temper!", Color(0.95, 0.45, 0.38))
		return false
	gold -= cost_gold
	var new_lvl := crafting.apply_weapon_temper(weapon_id)
	AudioManager.play_sfx("shrine_upgrade", 0.05, 1.5)
	crafting_updated.emit()
	inventory_changed.emit()
	stats_changed.emit()
	var w: WeaponData = weapons_db[weapon_id]
	toast_requested.emit("Tempered %s to +%d (+%d%% DMG)!" % [w.display_name, new_lvl, new_lvl * 8], Color(1.0, 0.72, 0.24))
	check_achievements()
	return true


func set_familiar_stance(stance: String) -> bool:
	if not ArcaneFamiliar.STANCE_META.has(stance):
		return false
	familiar_stance = stance
	familiar_stance_changed.emit(stance)
	var meta: Dictionary = ArcaneFamiliar.STANCE_META[stance]
	toast_requested.emit("Familiar Stance: %s" % str(meta.get("title", stance)), meta.get("color", Color.WHITE))
	return true


func unlock_waystone(room_id: String, room_title: String = "") -> bool:
	var is_new := not bool(unlocked_waystones.get(room_id, false))
	unlocked_waystones[room_id] = true
	if is_new:
		waystones_updated.emit()
		if not room_title.is_empty():
			toast_requested.emit("Waystone Awakened: %s (Fast Travel Ready)" % room_title, Color(0.42, 0.90, 1.0))
	return is_new


func request_fast_travel(room_id: String) -> bool:
	if not bool(unlocked_waystones.get(room_id, false)):
		return false
	achievements.increment_counter("waystone_travels", 1)
	fast_travel_requested.emit(room_id)
	check_achievements()
	return true


func check_achievements() -> void:
	var unlocked_now := achievements.evaluate_all(self)
	for ach: Dictionary in unlocked_now:
		achievement_unlocked.emit(ach)
		AudioManager.play_sfx("shrine_upgrade", 0.02, 2.0)


func notify_player_bleed_proc(_world_pos: Vector3, _damage: float) -> void:
	var heal := skill_trees.get_bleed_proc_heal()
	if heal > 0.0 and player_hp > 0.0:
		player_hp = minf(get_max_hp(), player_hp + heal)
		stats_changed.emit()


# ================= MANA, KILLS, LOOT & QUEST PROGRESSION =================

func restore_mana(amount: float) -> void:
	if amount <= 0.0:
		return
	var before := player_mana
	player_mana = minf(get_max_mana(), player_mana + amount)
	if player_mana != before:
		stats_changed.emit()


func spend_mana(amount: float) -> bool:
	if player_mana < amount:
		return false
	player_mana = maxf(0.0, player_mana - amount)
	stats_changed.emit()
	return true


func on_enemy_killed() -> void:
	on_enemy_killed_detailed("skeleton_warrior", Vector3.ZERO, false, false)


func on_enemy_killed_detailed(species_id: String, world_pos: Vector3, was_burning: bool = false, is_boss: bool = false) -> void:
	enemies_slain += 1
	var rel := get_equipped_relic()
	if rel and rel.life_on_kill > 0.0 and player_hp > 0.0:
		player_hp = minf(get_max_hp(), player_hp + rel.life_on_kill)
		stats_changed.emit()

	# Abyssal Sovereign 3pc kill sustain
	if equipment.has_set_bonus("abyssal_sovereign", 3) and player_hp > 0.0:
		player_hp = minf(get_max_hp(), player_hp + 12.0)
		restore_mana(10.0)
		stats_changed.emit()

	# Pyromancer Cinder Siphon burning kill Ember Nova
	if was_burning and skill_trees.has_burning_kill_nova():
		restore_mana(14.0)
		if world_pos != Vector3.ZERO:
			VFXManager.spawn_skill_burst(world_pos, Color(1.0, 0.42, 0.10), 2.8)
			for n in get_tree().get_nodes_in_group("enemies"):
				if not is_instance_valid(n) or not (n is Node3D):
					continue
				if n.has_method("is_alive") and not n.is_alive():
					continue
				if (n as Node3D).global_position.distance_to(world_pos) <= 2.9 and n.has_method("take_damage"):
					n.take_damage(26.0 * get_spell_power_multiplier(), Vector3.ZERO, 20.0, false)

	# Award XP, crafting material drop, Style & Overdrive, & update Quests + Bestiary
	var drop_mat := crafting.get_species_drop_material(species_id)
	var drop_qty := 3 if is_boss else 1
	crafting.add_material(drop_mat, drop_qty)
	crafting_updated.emit()
	register_style_action("kill", 22.0 if is_boss else 14.0, 16.0 if is_boss else 7.5, false)

	var xp_val := quests.get_species_xp_reward(species_id)
	award_xp(xp_val)
	var ready_quests := quests.notify_enemy_killed(species_id, is_boss)
	quests_updated.emit()
	if not ready_quests.is_empty():
		AudioManager.play_sfx("shrine_upgrade", 0.04, 1.0)
		toast_requested.emit("Quest Ready! Tap Quest Icon to Claim!", Color(1.0, 0.86, 0.30))
	check_achievements()


func notify_room_entered_quests(room_id: String) -> void:
	var ready_quests := quests.notify_room_visited(room_id)
	quests_updated.emit()
	if not ready_quests.is_empty():
		AudioManager.play_sfx("shrine_upgrade", 0.04, 1.0)
		toast_requested.emit("Quest Ready! Tap Quest Icon to Claim!", Color(1.0, 0.86, 0.30))


func discover_lore_tome(tome_id: String) -> Dictionary:
	var tome := quests.notify_lore_discovered(tome_id)
	if tome.is_empty():
		return {}
	secrets_found += 1
	add_gold(35)
	award_xp(55)
	quests_updated.emit()
	toast_requested.emit("Read: %s (+35 Gold)" % str(tome.get("title", tome_id)), Color(0.55, 0.90, 1.0))
	return tome


func claim_quest(quest_id: String) -> bool:
	var q := quests.claim_quest_reward(quest_id)
	if q.is_empty():
		return false
	var rxp: int = int(q.get("reward_xp", 0))
	var rgold: int = int(q.get("reward_gold", 0))
	var rpot: String = str(q.get("reward_potion_id", ""))
	var rcnt: int = int(q.get("reward_potion_count", 0))

	if rgold > 0:
		add_gold(rgold)
	if rxp > 0:
		award_xp(rxp)
	var extra_msg := ""
	if not rpot.is_empty() and rcnt > 0:
		var added := add_consumable(rpot, rcnt)
		var overflow := rcnt - added
		if added > 0:
			extra_msg = " + %d %s" % [added, _consumable_name(rpot)]
		if overflow > 0:
			add_gold(overflow * 20)
			extra_msg += " (+%d G overflow)" % (overflow * 20)

	AudioManager.play_sfx("shrine_upgrade", 0.05, 1.0)
	quests_updated.emit()
	toast_requested.emit("Claimed %s: +%d Gold%s!" % [str(q.get("title", quest_id)), rgold, extra_msg], Color(1.0, 0.85, 0.30))
	request_autosave(true)
	return true


func grant_armor(armor_id: String, auto_equip: bool = false) -> bool:
	var nid := EquipmentSystem.normalize_armor_id(armor_id)
	if not EquipmentSystem.ARMOR_DB.has(nid):
		return false
	var adef: Dictionary = EquipmentSystem.ARMOR_DB[nid]
	var was_new := equipment.unlock_armor(nid, auto_equip)
	var col := equipment.get_rarity_color(str(adef.get("rarity", "common")))
	if was_new:
		toast_requested.emit("Armor Found: %s!" % str(adef.get("display_name", nid)), col.lightened(0.18))
	else:
		var bonus_g := maxi(60, int(adef.get("price", 120)) / 2)
		add_gold(bonus_g)
		toast_requested.emit("Already owned %s -> +%d Gold!" % [str(adef.get("display_name", nid)), bonus_g], Color(1.0, 0.84, 0.28))
	armor_changed.emit()
	inventory_changed.emit()
	stats_changed.emit()
	return was_new


func equip_armor_piece(armor_id: String) -> bool:
	if not equipment.equip_armor(armor_id):
		return false
	player_hp = minf(player_hp, get_max_hp())
	player_mana = minf(player_mana, get_max_mana())
	player_stamina = minf(player_stamina, get_max_stamina())
	armor_changed.emit()
	stats_changed.emit()
	check_achievements()
	return true


func purchase_armor(armor_id: String) -> bool:
	var nid := EquipmentSystem.normalize_armor_id(armor_id)
	if not EquipmentSystem.ARMOR_DB.has(nid) or equipment.owned_armor.has(nid):
		return false
	var adef: Dictionary = EquipmentSystem.ARMOR_DB[nid]
	var price: int = get_shop_price(int(adef.get("price", 180)))
	if gold < price:
		return false
	gold -= price
	equipment.unlock_armor(nid, false)
	equipment.equip_armor(nid)
	player_hp = minf(get_max_hp(), player_hp + 40.0)
	armor_changed.emit()
	inventory_changed.emit()
	stats_changed.emit()
	AudioManager.play_sfx("shrine_upgrade", 0.06)
	toast_requested.emit("Equipped %s!" % str(adef.get("display_name", nid)), equipment.get_rarity_color(str(adef.get("rarity", "common"))))
	request_autosave(true)
	return true


func purchase_weapon(weapon_id: String) -> bool:
	var wid := normalize_weapon_id(weapon_id)
	if not weapons_db.has(wid) or unlocked_weapons.has(wid):
		return false
	var w: WeaponData = weapons_db[wid]
	var price: int = get_shop_price(w.price)
	if gold < price:
		return false
	gold -= price
	unlocked_weapons.append(wid)
	equipped_weapon_id = wid
	AudioManager.play_sfx("shrine_upgrade", 0.06)
	weapon_changed.emit(equipped_weapon_id)
	inventory_changed.emit()
	stats_changed.emit()
	toast_requested.emit("Equipped %s!" % w.display_name, equipment.get_rarity_color(w.rarity))
	request_autosave(true)
	return true


func grant_rune(rune_type: String, rarity: String = "uncommon") -> Dictionary:
	var r := equipment.add_rune(rune_type, rarity)
	runes_changed.emit()
	inventory_changed.emit()
	return r


func socket_weapon_rune(weapon_id: String, slot_idx: int, rune_uid: String) -> bool:
	if not equipment.socket_rune(weapon_id, slot_idx, rune_uid):
		return false
	if not rune_uid.is_empty():
		var newly_ready := quests.notify_rune_socketed()
		if not newly_ready.is_empty():
			quests_updated.emit()
	runes_changed.emit()
	stats_changed.emit()
	return true


func forge_new_rune(gold_cost: int = 95) -> Dictionary:
	if gold < gold_cost:
		return {}
	gold -= gold_cost
	var types: Array = EquipmentSystem.RUNE_TYPES.keys()
	var chosen_type: String = str(types[randi() % types.size()])
	var roll := randf()
	var rar := "uncommon"
	if roll > 0.92:
		rar = "epic"
	elif roll > 0.62:
		rar = "rare"
	var created := grant_rune(chosen_type, rar)
	stats_changed.emit()
	return created


func add_gold(amount: int) -> void:
	if amount <= 0:
		return
	var bonus_mult := (1.0 + equipment.get_weapon_rune_gold_bonus(equipped_weapon_id)) * combo_style.get_reward_multiplier() * (1.0 + achievements.get_passive_reward_bonus())
	var final_amt := maxi(1, roundi(float(amount) * bonus_mult))
	gold += final_amt
	inventory_changed.emit()
	stats_changed.emit()


func add_key(key_id: String, key_name: String) -> void:
	keys[key_id] = true
	inventory_changed.emit()
	toast_requested.emit("Obtained %s!" % key_name, Color(1.0, 0.85, 0.30))


func has_key(key_id: String) -> bool:
	return bool(keys.get(key_id, false))


func add_consumable(item_id: String, count: int = 1) -> int:
	var nid := normalize_consumable_id(item_id)
	var cur: int = int(consumables.get(nid, 0))
	var cap: int = get_max_potions()
	var added: int = mini(count, maxi(0, cap - cur))
	if added > 0:
		consumables[nid] = cur + added
		inventory_changed.emit()
	return added


func use_consumable(item_id: String = "") -> bool:
	var target_id: String = normalize_consumable_id(item_id if not item_id.is_empty() else active_consumable_id)
	var count: int = int(consumables.get(target_id, 0))
	if count <= 0:
		toast_requested.emit("No %s left!" % _consumable_name(target_id), Color(0.95, 0.45, 0.40))
		return false
	var data: ConsumableData = consumables_db.get(target_id)
	if data == null:
		return false
	var p := get_tree().get_first_node_in_group("player")
	var sc: StatusComponent = (p.get_node_or_null("StatusComponent") as StatusComponent) if p != null else null
	var has_ailment: bool = (sc != null and sc.has_any_ailment())
	if data.heal_amount > 0.0 and player_hp >= get_max_hp() - 0.5 and not has_ailment and data.buff_type in ["", "cleanse_basic"]:
		toast_requested.emit("Health is already full.", Color(0.8, 0.85, 0.9))
		return false

	consumables[target_id] = count - 1
	if data.heal_amount > 0.0:
		var heal := data.heal_amount * get_potion_heal_multiplier()
		player_hp = minf(get_max_hp(), player_hp + heal)
	if data.stamina_amount > 0.0:
		player_stamina = minf(get_max_stamina(), player_stamina + data.stamina_amount)
	match data.buff_type:
		"cleanse_basic":
			if sc != null:
				sc.clear_debuffs()
		"defense":
			defense_buff_time = maxf(defense_buff_time, data.buff_duration)
		"fury":
			fury_buff_time = maxf(fury_buff_time, data.buff_duration)

	stats_changed.emit()
	inventory_changed.emit()
	toast_requested.emit("Used %s" % data.display_name, data.icon_color.lightened(0.25))
	return true


func _consumable_name(item_id: String) -> String:
	var d: ConsumableData = consumables_db.get(normalize_consumable_id(item_id))
	return d.display_name if d else item_id


func unlock_weapon(weapon_id: String) -> void:
	var wid := normalize_weapon_id(weapon_id)
	if not weapons_db.has(wid):
		return
	var w: WeaponData = weapons_db[wid]
	if not unlocked_weapons.has(wid):
		unlocked_weapons.append(wid)
		var col := equipment.get_rarity_color(w.rarity)
		toast_requested.emit("Sword Found: %s!" % w.display_name, col.lightened(0.20))
		inventory_changed.emit()
		check_achievements()
	else:
		var bonus_g := maxi(60, w.price / 2)
		add_gold(bonus_g)
		toast_requested.emit("Already owned %s -> +%d Gold!" % [w.display_name, bonus_g], Color(1.0, 0.84, 0.28))


func equip_weapon(weapon_id: String) -> bool:
	var wid := normalize_weapon_id(weapon_id)
	if not unlocked_weapons.has(wid):
		return false
	if equipped_weapon_id == wid:
		return false
	equipped_weapon_id = wid
	weapon_changed.emit(equipped_weapon_id)
	stats_changed.emit()
	return true


func swap_weapon() -> bool:
	if unlocked_weapons.size() <= 1:
		toast_requested.emit("Find or buy Rare, Epic & Legendary Swords!", Color(0.85, 0.78, 0.6))
		return false
	var idx: int = unlocked_weapons.find(equipped_weapon_id)
	var next_id: String = unlocked_weapons[(idx + 1) % unlocked_weapons.size()]
	return equip_weapon(next_id)


func unlock_relic(relic_id: String) -> void:
	if not relics_db.has(relic_id):
		return
	if not owned_relics.has(relic_id):
		owned_relics.append(relic_id)
		var r: RelicData = relics_db[relic_id]
		if equipped_relic_id.is_empty():
			equipped_relic_id = relic_id
			relic_changed.emit(equipped_relic_id)
		toast_requested.emit("Relic Acquired: %s!" % r.display_name, r.icon_color.lightened(0.25))
		inventory_changed.emit()
		stats_changed.emit()


func equip_relic(relic_id: String) -> bool:
	if not owned_relics.has(relic_id):
		return false
	equipped_relic_id = relic_id
	relic_changed.emit(equipped_relic_id)
	stats_changed.emit()
	return true


func purchase_relic(relic_id: String) -> bool:
	if not relics_db.has(relic_id) or owned_relics.has(relic_id):
		return false
	var r: RelicData = relics_db[relic_id]
	if gold < r.price:
		return false
	gold -= r.price
	unlock_relic(relic_id)
	return true


func purchase_consumable(item_id: String, price: int) -> bool:
	var nid := normalize_consumable_id(item_id)
	if not consumables_db.has(nid) or gold < price:
		return false
	var cur: int = int(consumables.get(nid, 0))
	if cur >= get_max_potions():
		toast_requested.emit("Max 10 %s carried!" % _consumable_name(nid), Color(0.95, 0.65, 0.30))
		return false
	gold -= price
	add_consumable(nid, 1)
	stats_changed.emit()
	return true


func get_upgrade_cost(stat_key: String) -> int:
	var lvl: int = int(upgrades.get(stat_key, 0))
	if lvl >= MAX_UPGRADE_LEVEL:
		return -1
	return UPGRADE_COSTS[lvl]


func purchase_upgrade(stat_key: String) -> bool:
	if not upgrades.has(stat_key):
		return false
	var cost: int = get_upgrade_cost(stat_key)
	if cost < 0 or gold < cost:
		return false
	gold -= cost
	upgrades[stat_key] = int(upgrades[stat_key]) + 1
	if stat_key == "vitality":
		player_hp = minf(get_max_hp(), player_hp + 35.0)
	elif stat_key == "endurance":
		upgrades["arcane"] = maxi(int(upgrades["arcane"]), int(upgrades["endurance"]))
		player_stamina = get_max_stamina()
		player_mana = get_max_mana()
	elif stat_key == "arcane":
		player_mana = get_max_mana()
	var ready_q := quests.notify_shrine_upgraded()
	quests_updated.emit()
	if not ready_q.is_empty():
		toast_requested.emit("Quest Ready! Tap Quest Icon to Claim!", Color(1.0, 0.86, 0.30))
	stats_changed.emit()
	inventory_changed.emit()
	request_autosave(true)
	return true


func rest_at_shrine(room_id: String) -> void:
	checkpoint_room_id = room_id
	player_hp = get_max_hp()
	player_stamina = get_max_stamina()
	player_mana = get_max_mana()
	var p := get_tree().get_first_node_in_group("player")
	if p != null:
		var sc := p.get_node_or_null("StatusComponent") as StatusComponent
		if sc != null:
			sc.clear_debuffs()
	stats_changed.emit()
	toast_requested.emit("Restored at Shrine — Ailments Cleansed & Progress Saved", Color(0.40, 0.90, 1.0))


func request_shake(trauma: float) -> void:
	screen_shake_requested.emit(trauma)


func capture_save_data() -> Dictionary:
	return {
		"version": 5,
		"difficulty_mode": difficulty_mode,
		"gold": gold,
		"keys": keys.duplicate(true),
		"consumables": consumables.duplicate(true),
		"active_consumable_id": active_consumable_id,
		"unlocked_weapons": unlocked_weapons.duplicate(),
		"equipped_weapon_id": equipped_weapon_id,
		"owned_relics": owned_relics.duplicate(),
		"equipped_relic_id": equipped_relic_id,
		"upgrades": upgrades.duplicate(true),
		"skill_trees": skill_trees.to_dict(),
		"equipment": equipment.to_dict(),
		"quests": quests.to_dict(),
		"combo_style": combo_style.to_dict(),
		"crafting": crafting.to_dict(),
		"achievements": achievements.to_dict(),
		"familiar_stance": familiar_stance,
		"unlocked_waystones": unlocked_waystones.duplicate(true),
		"ng_plus_tier": ng_plus_tier,
		"cleared_rooms": cleared_rooms.duplicate(true),
		"discovered_rooms": discovered_rooms.duplicate(true),
		"opened_chests": opened_chests.duplicate(true),
		"unlocked_doors": unlocked_doors.duplicate(true),
		"pulled_levers": pulled_levers.duplicate(true),
		"completed_arenas": completed_arenas.duplicate(true),
		"current_room_id": current_room_id,
		"checkpoint_room_id": checkpoint_room_id,
		"run_seed": str(run_seed),
		"elapsed_time": elapsed_time,
		"enemies_slain": enemies_slain,
		"secrets_found": secrets_found,
		"boss_defeated_flag": boss_defeated_flag,
		"necrolord_defeated_flag": necrolord_defeated_flag,
		"frost_lich_defeated_flag": frost_lich_defeated_flag,
		"forge_golem_defeated_flag": forge_golem_defeated_flag,
		"matriarch_defeated_flag": matriarch_defeated_flag,
		"astral_seraph_defeated_flag": astral_seraph_defeated_flag,
		"player_hp": player_hp,
		"player_stamina": player_stamina,
		"player_mana": player_mana,
	}


func apply_save_data(data: Dictionary) -> void:
	_restore_hitstop()
	game_mode = "campaign"
	var saved_diff := str(data.get("difficulty_mode", SaveManager.difficulty_mode)).to_lower()
	difficulty_mode = saved_diff if DIFFICULTY_MODES.has(saved_diff) else "hard"
	gold = int(data.get("gold", 25))
	keys = (data.get("keys", {}) as Dictionary).duplicate(true)
	var saved_cons: Dictionary = data.get("consumables", {})
	consumables = {"health_potion": 0, "power_potion": 0, "shield_potion": 0}
	for raw_k in saved_cons.keys():
		var nid := normalize_consumable_id(str(raw_k))
		consumables[nid] = mini(get_max_potions(), int(consumables.get(nid, 0)) + int(saved_cons[raw_k]))
	active_consumable_id = normalize_consumable_id(str(data.get("active_consumable_id", "health_potion")))
	unlocked_weapons.clear()
	for w in data.get("unlocked_weapons", ["common_sword"]):
		var wid := normalize_weapon_id(str(w))
		if weapons_db.has(wid) and not unlocked_weapons.has(wid):
			unlocked_weapons.append(wid)
	if not unlocked_weapons.has("common_sword"):
		unlocked_weapons.insert(0, "common_sword")
	equipped_weapon_id = normalize_weapon_id(str(data.get("equipped_weapon_id", "common_sword")))
	if not unlocked_weapons.has(equipped_weapon_id):
		equipped_weapon_id = unlocked_weapons[0]
	owned_relics.clear()
	for r in data.get("owned_relics", []):
		owned_relics.append(str(r))
	equipped_relic_id = str(data.get("equipped_relic_id", ""))
	var saved_up: Dictionary = data.get("upgrades", {})
	for k: String in upgrades.keys():
		upgrades[k] = clampi(int(saved_up.get(k, 0)), 0, MAX_UPGRADE_LEVEL)

	skill_trees.from_dict(data.get("skill_trees", {}) as Dictionary)
	equipment.from_dict(data.get("equipment", {}) as Dictionary)
	quests.from_dict(data.get("quests", {}) as Dictionary)
	combo_style.from_dict(data.get("combo_style", {}) as Dictionary)
	crafting.from_dict(data.get("crafting", {}) as Dictionary)
	achievements.from_dict(data.get("achievements", {}) as Dictionary)
	familiar_stance = str(data.get("familiar_stance", "ember"))
	if not ArcaneFamiliar.STANCE_META.has(familiar_stance):
		familiar_stance = "ember"
	unlocked_waystones = (data.get("unlocked_waystones", {"room_01_entrance": true}) as Dictionary).duplicate(true)
	if unlocked_waystones.is_empty():
		unlocked_waystones["room_01_entrance"] = true
	ng_plus_tier = maxi(0, int(data.get("ng_plus_tier", 0)))

	cleared_rooms = (data.get("cleared_rooms", {}) as Dictionary).duplicate(true)
	discovered_rooms = (data.get("discovered_rooms", {}) as Dictionary).duplicate(true)
	opened_chests = (data.get("opened_chests", {}) as Dictionary).duplicate(true)
	unlocked_doors = (data.get("unlocked_doors", {}) as Dictionary).duplicate(true)
	pulled_levers = (data.get("pulled_levers", {}) as Dictionary).duplicate(true)
	completed_arenas = (data.get("completed_arenas", {}) as Dictionary).duplicate(true)
	current_room_id = str(data.get("current_room_id", "room_01_entrance"))
	checkpoint_room_id = str(data.get("checkpoint_room_id", "room_01_entrance"))
	run_seed = int(str(data.get("run_seed", "133742")))
	elapsed_time = float(data.get("elapsed_time", 0.0))
	enemies_slain = int(data.get("enemies_slain", 0))
	secrets_found = int(data.get("secrets_found", 0))
	boss_defeated_flag = bool(data.get("boss_defeated_flag", false))
	necrolord_defeated_flag = bool(data.get("necrolord_defeated_flag", false))
	frost_lich_defeated_flag = bool(data.get("frost_lich_defeated_flag", false))
	forge_golem_defeated_flag = bool(data.get("forge_golem_defeated_flag", false))
	matriarch_defeated_flag = bool(data.get("matriarch_defeated_flag", false))
	astral_seraph_defeated_flag = bool(data.get("astral_seraph_defeated_flag", false))
	player_hp = clampf(float(data.get("player_hp", get_max_hp())), 10.0, get_max_hp())
	player_stamina = clampf(float(data.get("player_stamina", get_max_stamina())), 0.0, get_max_stamina())
	player_mana = clampf(float(data.get("player_mana", get_max_mana())), 0.0, get_max_mana())
	defense_buff_time = 0.0
	fury_buff_time = 0.0
	stamina_buff_time = 0.0
	rime_shield_icd = 0.0
	absorb_shield = 0.0
	skill_cooldowns = [0.0, 0.0, 0.0, 0.0]
	run_active = true
	_emit_all_state_signals()
