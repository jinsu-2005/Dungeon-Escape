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

const UPGRADE_COSTS: Array[int] = [40, 80, 140, 220, 320]
const MAX_UPGRADE_LEVEL := 5
const SKILL_NAMES: Array[String] = ["Whirlwind", "Fireball", "Aegis", "Dash Strike"]
const SKILL_MAX_COOLDOWNS: Array[float] = [5.0, 4.0, 9.0, 6.5]
const SKILL_MANA_COSTS: Array[float] = [20.0, 18.0, 28.0, 22.0]

var gold: int = 0
var keys: Dictionary = {} # key_id -> true
var consumables: Dictionary = {
	"health_potion": 3,
	"stamina_tonic": 1,
	"ironbark_elixir": 0,
	"fury_draught": 0,
	"cleansing_elixir": 0,
	"overdrive_draft": 0,
}
var active_consumable_id: String = "health_potion"
var unlocked_weapons: Array[String] = ["broadsword"]
var equipped_weapon_id: String = "broadsword"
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
	# 1. Knight's Broadsword & Shield
	var sword := WeaponData.new()
	sword.id = "broadsword"
	sword.display_name = "Knight's Broadsword & Shield"
	sword.description = "Fast 3-hit sword & sturdy shield (75% block)."
	sword.rarity = "common"
	sword.style = "1h_shield"
	sword.light_damage = 20.0
	sword.heavy_damage = 38.0
	sword.stamina_cost_light = 12.0
	sword.stamina_cost_heavy = 25.0
	sword.reach = 2.25
	sword.arc_degrees = 115.0
	sword.knockback = 5.5
	sword.poise_damage_light = 22.0
	sword.poise_damage_heavy = 52.0
	sword.crit_bonus = 0.0
	sword.block_reduction = 0.75
	sword.light_duration = 0.40
	sword.heavy_duration = 0.64
	sword.hit_window_start = 0.13
	sword.hit_window_end = 0.29
	sword.heavy_hit_start = 0.26
	sword.heavy_hit_end = 0.46
	sword.trail_color = Color(0.95, 0.86, 0.56, 0.9)
	weapons_db[sword.id] = sword

	# 2. Obsidian Battleaxe
	var axe := WeaponData.new()
	axe.id = "battleaxe"
	axe.display_name = "Obsidian Battleaxe"
	axe.description = "Heavy two-handed axe. High damage & strong stagger."
	axe.rarity = "uncommon"
	axe.style = "2h_heavy"
	axe.light_damage = 32.0
	axe.heavy_damage = 58.0
	axe.stamina_cost_light = 18.0
	axe.stamina_cost_heavy = 34.0
	axe.reach = 2.65
	axe.arc_degrees = 140.0
	axe.knockback = 9.0
	axe.poise_damage_light = 40.0
	axe.poise_damage_heavy = 95.0
	axe.crit_bonus = 0.06
	axe.block_reduction = 0.52
	axe.light_duration = 0.54
	axe.heavy_duration = 0.84
	axe.hit_window_start = 0.20
	axe.hit_window_end = 0.38
	axe.heavy_hit_start = 0.36
	axe.heavy_hit_end = 0.60
	axe.trail_color = Color(1.0, 0.42, 0.18, 0.95)
	weapons_db[axe.id] = axe

	# 3. Sunforged Greatsword
	var gs := WeaponData.new()
	gs.id = "greatsword"
	gs.display_name = "Sunforged Greatsword"
	gs.description = "Golden greatsword with wide swings & +18% Crit."
	gs.rarity = "rare"
	gs.style = "2h_heavy"
	gs.light_damage = 36.0
	gs.heavy_damage = 66.0
	gs.stamina_cost_light = 16.0
	gs.stamina_cost_heavy = 30.0
	gs.reach = 2.90
	gs.arc_degrees = 150.0
	gs.knockback = 8.5
	gs.poise_damage_light = 44.0
	gs.poise_damage_heavy = 100.0
	gs.crit_bonus = 0.18
	gs.block_reduction = 0.58
	gs.light_duration = 0.48
	gs.heavy_duration = 0.76
	gs.hit_window_start = 0.18
	gs.hit_window_end = 0.35
	gs.heavy_hit_start = 0.32
	gs.heavy_hit_end = 0.54
	gs.trail_color = Color(1.0, 0.94, 0.62, 0.95)
	weapons_db[gs.id] = gs

	# 4. Archmage's Ember Staff
	var staff := WeaponData.new()
	staff.id = "ember_staff"
	staff.display_name = "Archmage's Ember Staff"
	staff.description = "Shoots homing magic bolts & fiery blasts."
	staff.rarity = "rare"
	staff.style = "staff_ranged"
	staff.light_damage = 25.0
	staff.heavy_damage = 50.0
	staff.stamina_cost_light = 8.0
	staff.stamina_cost_heavy = 16.0
	staff.mana_cost_light = 6.0
	staff.mana_cost_heavy = 20.0
	staff.reach = 2.3
	staff.arc_degrees = 120.0
	staff.knockback = 5.0
	staff.poise_damage_light = 18.0
	staff.poise_damage_heavy = 58.0
	staff.crit_bonus = 0.10
	staff.block_reduction = 0.45
	staff.light_duration = 0.40
	staff.heavy_duration = 0.66
	staff.hit_window_start = 0.16
	staff.hit_window_end = 0.24
	staff.heavy_hit_start = 0.28
	staff.heavy_hit_end = 0.42
	staff.trail_color = Color(0.84, 0.40, 1.0, 0.95)
	staff.status_id = "burn"
	staff.status_chance_light = 0.45
	staff.status_chance_heavy = 0.90
	staff.status_power = 13.0
	weapons_db[staff.id] = staff

	# 5. Twin Shadowfang Daggers
	var daggers := WeaponData.new()
	daggers.id = "twin_daggers"
	daggers.display_name = "Twin Shadowfang Daggers"
	daggers.description = "Very fast twin blades (+22% Crit) that cause Bleed."
	daggers.rarity = "rare"
	daggers.style = "dual_daggers"
	daggers.light_damage = 19.0
	daggers.heavy_damage = 42.0
	daggers.stamina_cost_light = 8.0
	daggers.stamina_cost_heavy = 18.0
	daggers.reach = 2.05
	daggers.arc_degrees = 125.0
	daggers.knockback = 3.6
	daggers.poise_damage_light = 16.0
	daggers.poise_damage_heavy = 44.0
	daggers.crit_bonus = 0.22
	daggers.block_reduction = 0.48
	daggers.light_duration = 0.28
	daggers.heavy_duration = 0.50
	daggers.hit_window_start = 0.08
	daggers.hit_window_end = 0.21
	daggers.heavy_hit_start = 0.16
	daggers.heavy_hit_end = 0.36
	daggers.trail_color = Color(0.96, 0.26, 0.36, 0.92)
	daggers.status_id = "bleed"
	daggers.status_chance_light = 0.45
	daggers.status_chance_heavy = 1.0
	daggers.status_power = 14.0
	weapons_db[daggers.id] = daggers

	# 6. Dwarven Siege Arbalest
	var crossbow := WeaponData.new()
	crossbow.id = "heavy_arbalest"
	crossbow.display_name = "Dwarven Siege Arbalest"
	crossbow.description = "Shoots piercing bolts & a 3-bolt explosive spread."
	crossbow.rarity = "epic"
	crossbow.style = "crossbow_ranged"
	crossbow.light_damage = 31.0
	crossbow.heavy_damage = 26.0
	crossbow.stamina_cost_light = 11.0
	crossbow.stamina_cost_heavy = 24.0
	crossbow.reach = 2.2
	crossbow.arc_degrees = 90.0
	crossbow.knockback = 6.8
	crossbow.poise_damage_light = 28.0
	crossbow.poise_damage_heavy = 45.0
	crossbow.crit_bonus = 0.16
	crossbow.block_reduction = 0.42
	crossbow.light_duration = 0.38
	crossbow.heavy_duration = 0.62
	crossbow.hit_window_start = 0.13
	crossbow.hit_window_end = 0.22
	crossbow.heavy_hit_start = 0.22
	crossbow.heavy_hit_end = 0.36
	crossbow.trail_color = Color(0.92, 0.82, 0.42, 0.90)
	crossbow.status_id = "bleed"
	crossbow.status_chance_light = 0.30
	crossbow.status_chance_heavy = 0.45
	crossbow.status_power = 13.0
	crossbow.projectile_pierce = 2
	weapons_db[crossbow.id] = crossbow

	# 7. Frostmourne Runeblade & Spiked Aegis
	var frost := WeaponData.new()
	frost.id = "frostmourne_blade"
	frost.display_name = "Frostmourne Runeblade & Aegis"
	frost.description = "Ice sword & shield (80% block). Freezes & shatters foes."
	frost.rarity = "epic"
	frost.style = "1h_shield"
	frost.light_damage = 33.0
	frost.heavy_damage = 60.0
	frost.stamina_cost_light = 12.0
	frost.stamina_cost_heavy = 24.0
	frost.reach = 2.45
	frost.arc_degrees = 125.0
	frost.knockback = 6.2
	frost.poise_damage_light = 28.0
	frost.poise_damage_heavy = 68.0
	frost.crit_bonus = 0.14
	frost.block_reduction = 0.80
	frost.light_duration = 0.37
	frost.heavy_duration = 0.60
	frost.hit_window_start = 0.12
	frost.hit_window_end = 0.27
	frost.heavy_hit_start = 0.24
	frost.heavy_hit_end = 0.44
	frost.trail_color = Color(0.38, 0.92, 1.0, 0.96)
	frost.status_id = "frostbite"
	frost.status_chance_light = 0.55
	frost.status_chance_heavy = 1.0
	frost.status_power = 16.0
	weapons_db[frost.id] = frost

	# 8. Vulcan's Mythic Anvil Maul
	var maul := WeaponData.new()
	maul.id = "vulcan_maul"
	maul.display_name = "Vulcan's Mythic Anvil Maul"
	maul.description = "Giant lava hammer. Heavy hits trigger fire shockwaves."
	maul.rarity = "mythic"
	maul.style = "2h_heavy"
	maul.light_damage = 46.0
	maul.heavy_damage = 86.0
	maul.stamina_cost_light = 20.0
	maul.stamina_cost_heavy = 36.0
	maul.reach = 2.95
	maul.arc_degrees = 155.0
	maul.knockback = 11.5
	maul.poise_damage_light = 56.0
	maul.poise_damage_heavy = 135.0
	maul.crit_bonus = 0.15
	maul.block_reduction = 0.62
	maul.light_duration = 0.54
	maul.heavy_duration = 0.84
	maul.hit_window_start = 0.20
	maul.hit_window_end = 0.38
	maul.heavy_hit_start = 0.35
	maul.heavy_hit_end = 0.58
	maul.trail_color = Color(1.0, 0.46, 0.08, 0.98)
	maul.status_id = "burn"
	maul.status_chance_light = 0.55
	maul.status_chance_heavy = 1.0
	maul.status_power = 19.0
	maul.heavy_explosive_aoe = 3.4
	weapons_db[maul.id] = maul

	# 9. Venomfang Cleaver & Mire Shield (Act VI Blighted Matriarch drop)
	var venom := WeaponData.new()
	venom.id = "venomfang_cleaver"
	venom.display_name = "Venomfang Cleaver & Mire Shield"
	venom.description = "Toxic blade & shield (78% block). Poisons fast."
	venom.rarity = "epic"
	venom.style = "1h_shield"
	venom.light_damage = 36.0
	venom.heavy_damage = 64.0
	venom.stamina_cost_light = 11.0
	venom.stamina_cost_heavy = 23.0
	venom.reach = 2.40
	venom.arc_degrees = 128.0
	venom.knockback = 6.0
	venom.poise_damage_light = 30.0
	venom.poise_damage_heavy = 68.0
	venom.crit_bonus = 0.18
	venom.block_reduction = 0.78
	venom.light_duration = 0.35
	venom.heavy_duration = 0.58
	venom.hit_window_start = 0.11
	venom.hit_window_end = 0.25
	venom.heavy_hit_start = 0.22
	venom.heavy_hit_end = 0.42
	venom.trail_color = Color(0.32, 0.96, 0.34, 0.96)
	venom.status_id = "poison"
	venom.status_chance_light = 0.65
	venom.status_chance_heavy = 1.0
	venom.status_power = 18.0
	weapons_db[venom.id] = venom

	# 10. Astral Greatspear (Act VII Astral Seraph Mythic drop)
	var spear := WeaponData.new()
	spear.id = "astral_greatspear"
	spear.display_name = "Starlight Astral Greatspear"
	spear.description = "Long starlight spear (+24% Crit) with Starfall shockwaves."
	spear.rarity = "mythic"
	spear.style = "2h_heavy"
	spear.light_damage = 44.0
	spear.heavy_damage = 84.0
	spear.stamina_cost_light = 15.0
	spear.stamina_cost_heavy = 30.0
	spear.reach = 3.25
	spear.arc_degrees = 135.0
	spear.knockback = 10.0
	spear.poise_damage_light = 48.0
	spear.poise_damage_heavy = 120.0
	spear.crit_bonus = 0.24
	spear.block_reduction = 0.65
	spear.light_duration = 0.44
	spear.heavy_duration = 0.72
	spear.hit_window_start = 0.15
	spear.hit_window_end = 0.32
	spear.heavy_hit_start = 0.28
	spear.heavy_hit_end = 0.50
	spear.trail_color = Color(0.62, 0.88, 1.0, 0.98)
	spear.status_id = "electrocuted"
	spear.status_chance_light = 0.55
	spear.status_chance_heavy = 1.0
	spear.status_power = 20.0
	spear.heavy_explosive_aoe = 3.6
	weapons_db[spear.id] = spear

	# Consumables
	var hp_pot := ConsumableData.new()
	hp_pot.id = "health_potion"
	hp_pot.display_name = "Health Potion"
	hp_pot.description = "Restores 45+ HP fast."
	hp_pot.icon_color = Color(0.90, 0.20, 0.25)
	hp_pot.heal_amount = 45.0
	consumables_db[hp_pot.id] = hp_pot

	var stam_pot := ConsumableData.new()
	stam_pot.id = "stamina_tonic"
	stam_pot.display_name = "Stamina Tonic"
	stam_pot.description = "Full Stamina + fast regen (15s)."
	stam_pot.icon_color = Color(0.20, 0.85, 0.45)
	stam_pot.stamina_amount = 100.0
	stam_pot.buff_type = "stamina_regen"
	stam_pot.buff_duration = 15.0
	stam_pot.buff_strength = 0.60
	consumables_db[stam_pot.id] = stam_pot

	var def_pot := ConsumableData.new()
	def_pot.id = "ironbark_elixir"
	def_pot.display_name = "Ironbark Elixir"
	def_pot.description = "Take 35% less damage (20s)."
	def_pot.icon_color = Color(0.90, 0.65, 0.20)
	def_pot.buff_type = "defense"
	def_pot.buff_duration = 20.0
	def_pot.buff_strength = 0.35
	consumables_db[def_pot.id] = def_pot

	var fury_pot := ConsumableData.new()
	fury_pot.id = "fury_draught"
	fury_pot.display_name = "Fury Draught"
	fury_pot.description = "+35% melee damage (20s)."
	fury_pot.icon_color = Color(0.75, 0.25, 0.95)
	fury_pot.buff_type = "fury"
	fury_pot.buff_duration = 20.0
	fury_pot.buff_strength = 0.35
	consumables_db[fury_pot.id] = fury_pot

	var cleanse_pot := ConsumableData.new()
	cleanse_pot.id = "cleansing_elixir"
	cleanse_pot.display_name = "Purifying Mire Elixir"
	cleanse_pot.description = "Cures debuffs, +35 HP & +45 Shield."
	cleanse_pot.icon_color = Color(0.32, 0.96, 0.54)
	cleanse_pot.heal_amount = 35.0
	cleanse_pot.buff_type = "cleanse"
	cleanse_pot.buff_duration = 1.0
	cleanse_pot.buff_strength = 45.0
	consumables_db[cleanse_pot.id] = cleanse_pot

	var od_pot := ConsumableData.new()
	od_pot.id = "overdrive_draft"
	od_pot.display_name = "Astral Overdrive Draft"
	od_pot.description = "+55% Overdrive & +45 Mana."
	od_pot.icon_color = Color(1.0, 0.82, 0.26)
	od_pot.buff_type = "overdrive_charge"
	od_pot.buff_duration = 1.0
	od_pot.buff_strength = 55.0
	consumables_db[od_pot.id] = od_pot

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
		"stamina_tonic": 1,
		"ironbark_elixir": 0,
		"fury_draught": 0,
		"cleansing_elixir": 0,
		"overdrive_draft": 0,
	}
	active_consumable_id = "health_potion"
	unlocked_weapons = ["broadsword"]
	equipped_weapon_id = "broadsword"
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
	# Grant 1 starter Common Ember Rune so players can immediately try Rune Socketing for Torin's quest!
	equipment.add_rune("ember", "common")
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


# ================= NG+ & MODE DIFFICULTY SCALING =================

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
	return 5 + int(upgrades.get("alchemist", 0))


func get_potion_heal_multiplier() -> float:
	return 1.0 + float(int(upgrades.get("alchemist", 0))) * 0.15


func get_equipped_weapon() -> WeaponData:
	return weapons_db.get(equipped_weapon_id, weapons_db["broadsword"]) as WeaponData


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
		toast_requested.emit("LEVEL UP! Reached Level %d (+%d Skill Point — Press [U] Tome)" % [skill_trees.player_level, gained_levels], Color(1.0, 0.88, 0.30))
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
		if not combo_style.is_overdrive_active():
			toast_requested.emit("Overdrive Charge: %d%% (Needs 100%%)" % roundi(combo_style.overdrive_charge), Color(1.0, 0.78, 0.32))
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
	for qid: String in ready_quests:
		var q: Dictionary = QuestSystem.QUEST_DB.get(qid, {})
		toast_requested.emit("Quest Complete: %s! (Claim in Tome [U] or NPC)" % str(q.get("title", qid)), Color(0.45, 1.0, 0.58))
	check_achievements()


func notify_room_entered_quests(room_id: String) -> void:
	var ready_quests := quests.notify_room_visited(room_id)
	if not ready_quests.is_empty():
		quests_updated.emit()
		for qid: String in ready_quests:
			var q: Dictionary = QuestSystem.QUEST_DB.get(qid, {})
			toast_requested.emit("Quest Complete: %s!" % str(q.get("title", qid)), Color(0.45, 1.0, 0.58))


func discover_lore_tome(tome_id: String) -> Dictionary:
	var tome := quests.notify_lore_discovered(tome_id)
	if tome.is_empty():
		return {}
	secrets_found += 1
	add_gold(35)
	award_xp(55)
	quests_updated.emit()
	toast_requested.emit("Lore Codex Unlocked: %s (+55 XP)" % str(tome.get("title", tome_id)), Color(0.55, 0.90, 1.0))
	return tome


func claim_quest(quest_id: String) -> bool:
	var q := quests.claim_quest_reward(quest_id)
	if q.is_empty():
		return false
	var rxp: int = int(q.get("reward_xp", 0))
	var rgold: int = int(q.get("reward_gold", 0))
	var rwep: String = str(q.get("reward_weapon", ""))
	var rarm: String = str(q.get("reward_armor", ""))
	var rtype: String = str(q.get("reward_rune_type", ""))
	var rrar: String = str(q.get("reward_rune_rarity", "uncommon"))

	if rgold > 0:
		add_gold(rgold)
	if rxp > 0:
		award_xp(rxp)
	if not rwep.is_empty():
		unlock_weapon(rwep)
	if not rarm.is_empty():
		grant_armor(rarm, true)
	if not rtype.is_empty():
		grant_rune(rtype, rrar)

	AudioManager.play_sfx("shrine_upgrade", 0.05, 1.0)
	quests_updated.emit()
	toast_requested.emit("Claimed Reward: %s!" % str(q.get("title", quest_id)), Color(1.0, 0.85, 0.30))
	return true


func grant_armor(armor_id: String, auto_equip: bool = false) -> bool:
	if not EquipmentSystem.ARMOR_DB.has(armor_id):
		return false
	var was_new := equipment.unlock_armor(armor_id, auto_equip)
	var adef: Dictionary = EquipmentSystem.ARMOR_DB[armor_id]
	var col := equipment.get_rarity_color(str(adef.get("rarity", "common")))
	if was_new:
		toast_requested.emit("Armor Acquired: %s!" % str(adef.get("display_name", armor_id)), col.lightened(0.18))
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
	if not EquipmentSystem.ARMOR_DB.has(armor_id) or equipment.owned_armor.has(armor_id):
		return false
	var adef: Dictionary = EquipmentSystem.ARMOR_DB[armor_id]
	var price: int = int(adef.get("price", 150))
	if gold < price:
		return false
	gold -= price
	grant_armor(armor_id, true)
	return true


func grant_rune(rune_type: String, rarity: String = "uncommon") -> Dictionary:
	var r := equipment.add_rune(rune_type, rarity)
	var col := equipment.get_rarity_color(str(r.get("rarity", "common")))
	toast_requested.emit("Rune Found: %s" % equipment.format_rune_title(r), col.lightened(0.15))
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


func add_consumable(item_id: String, count: int = 1) -> void:
	var cur: int = int(consumables.get(item_id, 0))
	var cap: int = get_max_potions()
	var added: int = mini(count, maxi(0, cap - cur))
	if added > 0:
		consumables[item_id] = cur + added
		inventory_changed.emit()


func use_consumable(item_id: String = "") -> bool:
	var target_id: String = item_id if not item_id.is_empty() else active_consumable_id
	var count: int = int(consumables.get(target_id, 0))
	if count <= 0:
		toast_requested.emit("No %s left!" % _consumable_name(target_id), Color(0.95, 0.45, 0.40))
		return false
	var data: ConsumableData = consumables_db.get(target_id)
	if data == null:
		return false
	if data.heal_amount > 0.0 and player_hp >= get_max_hp() - 0.5 and data.buff_type.is_empty():
		toast_requested.emit("Health is already full.", Color(0.8, 0.85, 0.9))
		return false

	var heal_status_mult := 1.0
	var p := get_tree().get_first_node_in_group("player")
	if p != null:
		var sc := p.get_node_or_null("StatusComponent") as StatusComponent
		if sc != null:
			heal_status_mult = sc.get_healing_multiplier()

	consumables[target_id] = count - 1
	if data.heal_amount > 0.0:
		var heal := data.heal_amount * get_potion_heal_multiplier() * heal_status_mult
		player_hp = minf(get_max_hp(), player_hp + heal)
	if data.stamina_amount > 0.0:
		player_stamina = minf(get_max_stamina(), player_stamina + data.stamina_amount)
	match data.buff_type:
		"stamina_regen":
			stamina_buff_time = maxf(stamina_buff_time, data.buff_duration)
		"defense":
			defense_buff_time = maxf(defense_buff_time, data.buff_duration)
		"fury":
			fury_buff_time = maxf(fury_buff_time, data.buff_duration)
		"cleanse":
			absorb_shield = maxf(absorb_shield, data.buff_strength)
			if p != null:
				var sc2 := p.get_node_or_null("StatusComponent") as StatusComponent
				if sc2 != null:
					sc2.clear_debuffs()
		"overdrive_charge":
			combo_style.add_overdrive_charge(data.buff_strength)
			restore_mana(45.0)
			style_updated.emit()

	stats_changed.emit()
	inventory_changed.emit()
	toast_requested.emit("Used %s" % data.display_name, data.icon_color.lightened(0.25))
	return true


func _consumable_name(item_id: String) -> String:
	var d: ConsumableData = consumables_db.get(item_id)
	return d.display_name if d else item_id


func unlock_weapon(weapon_id: String) -> void:
	if not weapons_db.has(weapon_id):
		return
	if not unlocked_weapons.has(weapon_id):
		unlocked_weapons.append(weapon_id)
		var w: WeaponData = weapons_db[weapon_id]
		var col := equipment.get_rarity_color(w.rarity)
		toast_requested.emit("Weapon Acquired: %s!" % w.display_name, col.lightened(0.20))
		inventory_changed.emit()
		check_achievements()


func equip_weapon(weapon_id: String) -> bool:
	if not unlocked_weapons.has(weapon_id):
		return false
	if equipped_weapon_id == weapon_id:
		return false
	equipped_weapon_id = weapon_id
	weapon_changed.emit(equipped_weapon_id)
	stats_changed.emit()
	return true


func swap_weapon() -> bool:
	if unlocked_weapons.size() <= 1:
		toast_requested.emit("Explore Vaults & Quests to unlock up to 10 weapons!", Color(0.85, 0.78, 0.6))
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
	if not consumables_db.has(item_id) or gold < price:
		return false
	var cur: int = int(consumables.get(item_id, 0))
	if cur >= get_max_potions():
		toast_requested.emit("Satchel full for this item!", Color(0.95, 0.65, 0.30))
		return false
	gold -= price
	add_consumable(item_id, 1)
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
		player_stamina = get_max_stamina()
	elif stat_key == "arcane":
		player_mana = get_max_mana()
	stats_changed.emit()
	inventory_changed.emit()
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
		"version": 4,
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
	gold = int(data.get("gold", 25))
	keys = (data.get("keys", {}) as Dictionary).duplicate(true)
	var saved_cons: Dictionary = data.get("consumables", {})
	for k: String in consumables.keys():
		consumables[k] = int(saved_cons.get(k, 0))
	active_consumable_id = str(data.get("active_consumable_id", "health_potion"))
	unlocked_weapons.clear()
	for w in data.get("unlocked_weapons", ["broadsword"]):
		var wid := str(w)
		if weapons_db.has(wid):
			unlocked_weapons.append(wid)
	if unlocked_weapons.is_empty():
		unlocked_weapons.append("broadsword")
	equipped_weapon_id = str(data.get("equipped_weapon_id", "broadsword"))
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
