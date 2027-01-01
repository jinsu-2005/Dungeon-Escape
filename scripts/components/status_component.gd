class_name StatusComponent
extends Node

signal status_changed
signal status_applied(status_id: String, stacks: int)
signal status_expired(status_id: String)
signal status_proc_triggered(proc_name: String, damage: float, world_pos: Vector3)
signal dot_ticked(status_id: String, damage: float)

const STATUS_BURN := "burn"
const STATUS_FROSTBITE := "frostbite"
const STATUS_POISON := "poison"
const STATUS_BLEED := "bleed"
const STATUS_ELECTROCUTED := "electrocuted"
const STATUS_PHANTOM_HASTE := "phantom_haste"
const STATUS_CHILLED_GROUND := "chilled_ground"
const STATUS_SUPERHEATED := "superheated"

const STATUS_META: Dictionary = {
	"burn": {
		"title": "Burn",
		"short": "BRN",
		"is_buff": false,
		"max_stacks": 5,
		"default_duration": 4.5,
		"tick_interval": 0.50,
		"color": Color(1.0, 0.44, 0.12),
		"description": "Searing flames deal periodic Fire damage over time. Stacks intensify burn ticks.",
	},
	"frostbite": {
		"title": "Frostbite",
		"short": "FRZ",
		"is_buff": false,
		"max_stacks": 3,
		"default_duration": 4.8,
		"tick_interval": 0.0,
		"color": Color(0.38, 0.90, 1.0),
		"description": "Chills movement and attack speed. At 3 stacks, triggers SHATTER for massive burst damage and stagger.",
	},
	"poison": {
		"title": "Poison",
		"short": "PSN",
		"is_buff": false,
		"max_stacks": 3,
		"default_duration": 4.0,
		"tick_interval": 0.85,
		"color": Color(0.36, 0.94, 0.34),
		"description": "Mild toxin deals periodic damage. Cured instantly by Health Potions.",
	},
	"bleed": {
		"title": "Bleed",
		"short": "BLD",
		"is_buff": false,
		"max_stacks": 3,
		"default_duration": 5.0,
		"tick_interval": 0.75,
		"color": Color(0.94, 0.18, 0.24),
		"description": "Deep lacerations drain vitality. Reaching 3 stacks triggers HEMORRHAGE for heavy % Max HP physical burst.",
	},
	"electrocuted": {
		"title": "Shocked",
		"short": "SHK",
		"is_buff": false,
		"max_stacks": 3,
		"default_duration": 3.8,
		"tick_interval": 0.0,
		"color": Color(0.68, 0.46, 1.0),
		"description": "Crackling static increases incoming Critical Hit Chance and amplifies lightning chains.",
	},
	"phantom_haste": {
		"title": "Phantom Haste",
		"short": "HST",
		"is_buff": true,
		"max_stacks": 1,
		"default_duration": 3.2,
		"tick_interval": 0.0,
		"color": Color(0.56, 0.96, 0.86),
		"description": "Shadow momentum boosts Movement Speed and Attack Speed by 25%.",
	},
	"chilled_ground": {
		"title": "Rime Slick",
		"short": "ICE",
		"is_buff": false,
		"max_stacks": 1,
		"default_duration": 0.35,
		"tick_interval": 0.0,
		"color": Color(0.64, 0.94, 1.0),
		"description": "Standing on frozen catacomb ice reduces traction.",
	},
	"superheated": {
		"title": "Superheated",
		"short": "HOT",
		"is_buff": true,
		"max_stacks": 1,
		"default_duration": 6.0,
		"tick_interval": 0.0,
		"color": Color(1.0, 0.64, 0.16),
		"description": "Molten carapace hardens armor and radiates searing heat.",
	},
}

var is_player_owner: bool = false
var is_boss_owner: bool = false
var resistances: Dictionary = {} # status_id -> 0.0..0.95 reduction
var immunities: Dictionary = {} # status_id -> bool

# Active map: status_id -> { "stacks": int, "remaining": float, "max_duration": float, "power": float, "tick_accum": float, "source_is_player": bool }
var _active: Dictionary = {}
var _aura_ring: MeshInstance3D = null
var _aura_mat: StandardMaterial3D = null
var _mote_timer: float = 0.0


func _ready() -> void:
	_build_visual_indicator()


func _exit_tree() -> void:
	if is_instance_valid(_aura_ring) and _aura_ring.get_parent() == null:
		_aura_ring.queue_free()
	_aura_ring = null


func _build_visual_indicator() -> void:
	var parent_3d := get_parent() as Node3D
	if parent_3d == null:
		return
	_aura_ring = MeshInstance3D.new()
	_aura_ring.name = "StatusAuraRing"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.48
	torus.outer_radius = 0.58
	torus.rings = 20
	torus.ring_segments = 6
	_aura_mat = StandardMaterial3D.new()
	_aura_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_aura_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_aura_mat.albedo_color = Color(1.0, 0.45, 0.14, 0.65)
	_aura_mat.emission_enabled = true
	_aura_mat.emission = Color(1.0, 0.45, 0.14)
	_aura_mat.emission_energy_multiplier = 2.2
	torus.material = _aura_mat
	_aura_ring.mesh = torus
	_aura_ring.position = Vector3(0.0, 0.14, 0.0)
	_aura_ring.scale = Vector3(1.0, 0.35, 1.0)
	_aura_ring.visible = false
	parent_3d.call_deferred("add_child", _aura_ring)


func setup_owner(p_is_player: bool, p_is_boss: bool = false) -> void:
	is_player_owner = p_is_player
	is_boss_owner = p_is_boss


func set_resistance(status_id: String, value: float) -> void:
	resistances[status_id] = clampf(value, -1.0, 0.95)


func set_immune(status_id: String, immune: bool = true) -> void:
	immunities[status_id] = immune


func has_status(status_id: String) -> bool:
	return _active.has(status_id)


func get_stacks(status_id: String) -> int:
	if not _active.has(status_id):
		return 0
	var entry: Dictionary = _active[status_id]
	return int(entry.get("stacks", 0))


func get_remaining(status_id: String) -> float:
	if not _active.has(status_id):
		return 0.0
	var entry: Dictionary = _active[status_id]
	return float(entry.get("remaining", 0.0))


func has_any_ailment() -> bool:
	for k: String in _active.keys():
		var meta: Dictionary = STATUS_META.get(k, {})
		if not bool(meta.get("is_buff", false)) and k != STATUS_CHILLED_GROUND:
			return true
	return false


func clear_all() -> void:
	if _active.is_empty():
		return
	_active.clear()
	_sync_visual_indicator()
	status_changed.emit()


func clear_debuffs() -> void:
	var to_erase: Array[String] = []
	for k: String in _active.keys():
		var meta: Dictionary = STATUS_META.get(k, {})
		if not bool(meta.get("is_buff", false)):
			to_erase.append(k)
	if to_erase.is_empty():
		return
	for k: String in to_erase:
		_active.erase(k)
		status_expired.emit(k)
	_sync_visual_indicator()
	status_changed.emit()


func apply_status(
	status_id: String,
	base_power: float = 12.0,
	duration_override: float = -1.0,
	stacks_to_add: int = 1,
	source_is_player: bool = true
) -> bool:
	if not STATUS_META.has(status_id):
		return false
	if bool(immunities.get(status_id, false)):
		return false
	var host := get_parent()
	if host != null and host.has_method("is_alive") and not host.is_alive():
		return false
	if is_player_owner and host is PlayerController and (host as PlayerController).state == PlayerController.State.DEAD:
		return false

	var meta: Dictionary = STATUS_META[status_id]
	var resist: float = float(resistances.get(status_id, 0.0))
	if is_player_owner and status_id == STATUS_POISON and GameManager.equipment.is_poison_immune():
		return false
	if is_player_owner and status_id == STATUS_BURN:
		resist = clampf(resist + GameManager.get_fire_resistance_bonus(), 0.0, 0.90)
	if resist >= 0.95:
		return false

	var dur: float = duration_override if duration_override > 0.0 else float(meta.get("default_duration", 4.5))
	if is_boss_owner and not bool(meta.get("is_buff", false)):
		dur *= 0.78
	dur *= (1.0 - maxf(0.0, resist) * 0.45)

	var effective_power: float = maxf(1.0, base_power * (1.0 - resist))
	if source_is_player and not is_player_owner and status_id in [STATUS_POISON, STATUS_BLEED] and GameManager.equipment.has_set_bonus("blighted_stalker", 2):
		effective_power *= 1.25
	var max_stacks: int = int(meta.get("max_stacks", 3))
	if is_player_owner and status_id == STATUS_POISON:
		max_stacks = mini(max_stacks, 2)
		dur = minf(dur, 4.0)
	var prev_stacks: int = 0
	var tick_accum: float = 0.0

	if _active.has(status_id):
		var cur: Dictionary = _active[status_id]
		prev_stacks = int(cur.get("stacks", 1))
		tick_accum = float(cur.get("tick_accum", 0.0))
		effective_power = maxf(float(cur.get("power", effective_power)), effective_power)

	var new_stacks: int = clampi(prev_stacks + maxi(1, stacks_to_add), 1, max_stacks)
	_active[status_id] = {
		"stacks": new_stacks,
		"remaining": dur,
		"max_duration": dur,
		"power": effective_power,
		"tick_accum": tick_accum,
		"source_is_player": source_is_player,
	}

	status_applied.emit(status_id, new_stacks)

	# Check stack-threshold burst procs (Frostbite Shatter & Bleed Hemorrhage)
	if status_id == STATUS_FROSTBITE and new_stacks >= 3:
		_trigger_frost_shatter(effective_power, source_is_player)
	elif status_id == STATUS_BLEED and new_stacks >= 3:
		_trigger_bleed_hemorrhage(effective_power, source_is_player)

	_sync_visual_indicator()
	status_changed.emit()
	return true


func _trigger_frost_shatter(base_power: float, source_is_player: bool) -> void:
	_active.erase(STATUS_FROSTBITE)
	var host := get_parent() as Node3D
	if host == null:
		return
	var mult: float = 2.65
	if source_is_player:
		mult *= GameManager.get_shatter_damage_multiplier()
	if is_boss_owner:
		mult *= 0.85
	var burst_dmg: float = maxf(14.0, base_power * mult)
	var pos := host.global_position

	VFXManager.spawn_shockwave_ring(pos, 2.9, Color(0.38, 0.92, 1.0), 0.42)
	VFXManager.spawn_burst(pos + Vector3(0.0, 1.0, 0.0), Color(0.55, 0.96, 1.0), 22, 6.6, 0.14, 0.48)
	VFXManager.spawn_damage_number(pos + Vector3(0.0, 0.65, 0.0), "SHATTER! %d" % roundi(burst_dmg), Color(0.44, 0.96, 1.0), true)
	AudioManager.play_sfx("block_parry", 0.10, 1.5)

	_deliver_direct_status_damage(burst_dmg, STATUS_FROSTBITE, true)
	if not is_player_owner and host.has_method("apply_stagger"):
		host.apply_stagger(0.65 if is_boss_owner else 1.15)

	# Frostblade Shatter Mastery synergy + minor AoE chill splash
	if source_is_player:
		GameManager.notify_player_shatter_proc(pos, burst_dmg)
		for n in get_tree().get_nodes_in_group("enemies"):
			if n == host or not is_instance_valid(n) or not (n is Node3D):
				continue
			if n.has_method("is_alive") and not n.is_alive():
				continue
			var other := n as Node3D
			if other.global_position.distance_to(pos) <= 3.1 and other.has_method("take_damage"):
				other.take_damage(burst_dmg * 0.42, (other.global_position - pos).normalized() * 4.0, 24.0, false)

	status_proc_triggered.emit("shatter", burst_dmg, pos)


func _trigger_bleed_hemorrhage(base_power: float, _source_is_player: bool) -> void:
	if _active.has(STATUS_BLEED):
		var entry: Dictionary = _active[STATUS_BLEED]
		entry["stacks"] = 1
		entry["remaining"] = 3.2
		_active[STATUS_BLEED] = entry
	var host := get_parent() as Node3D
	if host == null:
		return
	var target_max_hp: float = _query_owner_max_hp()
	var pct_bonus: float = minf(target_max_hp * (0.045 if is_boss_owner else 0.085), 95.0)
	var burst_dmg: float = maxf(16.0, base_power * 2.15 + pct_bonus)
	var pos := host.global_position

	VFXManager.spawn_burst(pos + Vector3(0.0, 1.0, 0.0), Color(0.92, 0.14, 0.20), 20, 6.0, 0.13, 0.46)
	VFXManager.spawn_damage_number(pos + Vector3(0.0, 0.60, 0.0), "HEMORRHAGE! %d" % roundi(burst_dmg), Color(1.0, 0.24, 0.30), true)
	AudioManager.play_sfx("hit_heavy", 0.12, 0.5)

	_deliver_direct_status_damage(burst_dmg, STATUS_BLEED, true)
	if not is_player_owner:
		GameManager.notify_player_bleed_proc(pos, burst_dmg)
	status_proc_triggered.emit("hemorrhage", burst_dmg, pos)


func _query_owner_max_hp() -> float:
	if is_player_owner:
		return GameManager.get_max_hp()
	var host := get_parent()
	if host != null:
		var hc := host.get_node_or_null("HealthComponent") as HealthComponent
		if hc != null:
			return hc.max_hp
	return 100.0


func _process(delta: float) -> void:
	if _active.is_empty():
		return
	if get_tree().paused:
		return

	var host := get_parent() as Node3D
	if host == null or (host.has_method("is_alive") and not host.is_alive()):
		clear_all()
		return

	var expired: Array[String] = []
	var status_keys: Array = _active.keys()
	for raw_key in status_keys:
		var sid: String = str(raw_key)
		if not _active.has(sid):
			continue
		var entry: Dictionary = _active[sid]
		var rem: float = float(entry.get("remaining", 0.0)) - delta
		var meta: Dictionary = STATUS_META.get(sid, {})
		var interval: float = float(meta.get("tick_interval", 0.0))

		if interval > 0.0:
			var accum: float = float(entry.get("tick_accum", 0.0)) + delta
			while accum >= interval:
				accum -= interval
				_execute_dot_tick(sid, entry, meta)
				if not _active.has(sid):
					break
			if _active.has(sid):
				entry["tick_accum"] = accum

		if _active.has(sid):
			if rem <= 0.0:
				expired.append(sid)
			else:
				entry["remaining"] = rem
				_active[sid] = entry

	if not expired.is_empty():
		for sid: String in expired:
			_active.erase(sid)
			status_expired.emit(sid)
		_sync_visual_indicator()
		status_changed.emit()

	# Ambient elemental mote particles
	_mote_timer -= delta
	if _mote_timer <= 0.0 and not _active.is_empty():
		_mote_timer = 0.42
		var primary_col := get_dominant_status_color()
		if primary_col.a > 0.01:
			VFXManager.spawn_burst(host.global_position + Vector3(0.0, 0.95, 0.0), primary_col, 4, 1.8, 0.08, 0.30)

	if _aura_ring != null and _aura_ring.visible:
		_aura_ring.rotation.y += delta * 2.4


func _execute_dot_tick(status_id: String, entry: Dictionary, meta: Dictionary) -> void:
	var host := get_parent() as Node3D
	if host == null:
		return
	var stacks: int = int(entry.get("stacks", 1))
	var power: float = float(entry.get("power", 10.0))
	var dmg: float = 0.0

	match status_id:
		STATUS_BURN:
			dmg = power * (0.55 + 0.30 * float(stacks))
		STATUS_POISON:
			dmg = power * (0.45 + 0.25 * float(stacks))
			if is_player_owner:
				dmg *= 0.55
		STATUS_BLEED:
			dmg = power * (0.38 + 0.22 * float(stacks))
		_:
			dmg = power * 0.4

	dmg = maxf(1.0, dmg)
	var col: Color = meta.get("color", Color(1.0, 0.5, 0.2))
	var tag: String = str(meta.get("short", "DOT"))
	VFXManager.spawn_damage_number(
		host.global_position + Vector3(randf_range(-0.25, 0.25), 0.35, randf_range(-0.25, 0.25)),
		"%s %d" % [tag, maxi(1, roundi(dmg))],
		col,
		false
	)
	_deliver_direct_status_damage(dmg, status_id, false)
	dot_ticked.emit(status_id, dmg)


func _deliver_direct_status_damage(amount: float, _status_id: String, is_burst: bool) -> void:
	var host := get_parent()
	if host == null or amount <= 0.0:
		return
	if is_player_owner:
		if GameManager.player_hp <= 0.0:
			return
		var final_dmg := amount * GameManager.get_damage_taken_multiplier()
		if GameManager.absorb_shield > 0.0:
			var absorbed := minf(GameManager.absorb_shield, final_dmg)
			GameManager.absorb_shield -= absorbed
			final_dmg -= absorbed
		if final_dmg > 0.0:
			GameManager.player_hp = maxf(0.0, GameManager.player_hp - final_dmg)
			GameManager.stats_changed.emit()
			if GameManager.player_hp <= 0.0 and host.has_method("_die"):
				host._die()
	else:
		var hc := host.get_node_or_null("HealthComponent") as HealthComponent
		if hc != null and not hc.is_dead:
			var vuln := get_damage_taken_multiplier()
			hc.apply_damage(amount * vuln, (host as Node3D).global_position, 12.0 if is_burst else 0.0)


func get_move_speed_multiplier() -> float:
	var mult := 1.0
	if _active.has(STATUS_FROSTBITE):
		var st := get_stacks(STATUS_FROSTBITE)
		var slow := 0.18 + float(st - 1) * 0.12
		if is_boss_owner:
			slow *= 0.55
		mult *= maxf(0.45, 1.0 - slow)
	if _active.has(STATUS_PHANTOM_HASTE):
		mult *= 1.25
	return mult


func get_attack_speed_multiplier() -> float:
	var mult := 1.0
	if _active.has(STATUS_FROSTBITE):
		var st := get_stacks(STATUS_FROSTBITE)
		mult *= maxf(0.65, 1.0 - 0.10 * float(st))
	if _active.has(STATUS_PHANTOM_HASTE):
		mult *= 1.22
	return mult


func get_damage_taken_multiplier() -> float:
	var mult := 1.0
	if _active.has(STATUS_POISON):
		var st := get_stacks(STATUS_POISON)
		mult += (0.04 if is_player_owner else 0.08) * float(st)
	if _active.has(STATUS_SUPERHEATED):
		mult *= 0.72
	return mult


func get_incoming_crit_bonus() -> float:
	var bonus := 0.0
	if _active.has(STATUS_ELECTROCUTED):
		bonus += 0.08 * float(get_stacks(STATUS_ELECTROCUTED))
	return bonus


func get_healing_multiplier() -> float:
	return 1.0


func get_dominant_status_color() -> Color:
	for priority: String in [STATUS_FROSTBITE, STATUS_BURN, STATUS_POISON, STATUS_BLEED, STATUS_ELECTROCUTED, STATUS_PHANTOM_HASTE, STATUS_SUPERHEATED]:
		if _active.has(priority):
			var meta: Dictionary = STATUS_META.get(priority, {})
			return meta.get("color", Color.WHITE)
	return Color(0.0, 0.0, 0.0, 0.0)


func get_active_statuses_summary() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for raw_k in _active.keys():
		var sid: String = str(raw_k)
		var entry: Dictionary = _active[sid]
		var meta: Dictionary = STATUS_META.get(sid, {})
		out.append({
			"id": sid,
			"title": str(meta.get("title", sid)),
			"short": str(meta.get("short", sid.to_upper())),
			"stacks": int(entry.get("stacks", 1)),
			"remaining": float(entry.get("remaining", 0.0)),
			"max_duration": float(entry.get("max_duration", 1.0)),
			"color": meta.get("color", Color.WHITE),
			"is_buff": bool(meta.get("is_buff", false)),
		})
	return out


func _sync_visual_indicator() -> void:
	if _aura_ring == null or _aura_mat == null:
		return
	var col := get_dominant_status_color()
	if col.a <= 0.01:
		_aura_ring.visible = false
		return
	_aura_ring.visible = true
	_aura_mat.albedo_color = Color(col.r, col.g, col.b, 0.72)
	_aura_mat.emission = col
