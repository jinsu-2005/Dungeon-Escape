class_name ArenaBrazier
extends StaticBody3D

@export var arena_id: String = "hall_of_champions"

var active_wave: int = 0
var arena_running: bool = false
var completed: bool = false
var _alive_in_wave: int = 0
var _flame_light: OmniLight3D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.0
	cyl.height = 1.5
	col.shape = cyl
	col.position = Vector3(0.0, 0.75, 0.0)
	add_child(col)

	if ResourceLoader.exists("res://assets/models/sculta/champion_brazier.glb"):
		var ps := load("res://assets/models/sculta/champion_brazier.glb") as PackedScene
		if ps:
			add_child(ps.instantiate())

	var area := Area3D.new()
	area.collision_layer = 1 << 5
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = true
	var acol := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 2.4
	acol.shape = sph
	acol.position = Vector3(0.0, 1.0, 0.0)
	area.add_child(acol)
	add_child(area)

	_flame_light = OmniLight3D.new()
	_flame_light.position = Vector3(0.0, 2.0, 0.0)
	_flame_light.light_color = Color(1.0, 0.45, 0.14)
	_flame_light.light_energy = 1.8
	_flame_light.omni_range = 10.0
	_flame_light.shadow_enabled = false
	add_child(_flame_light)

	if GameManager.completed_arenas.get(arena_id, false):
		completed = true
		_flame_light.light_color = Color(0.32, 0.92, 1.0)


func can_interact() -> bool:
	return not arena_running and not completed


func get_interact_prompt() -> String:
	if completed:
		return "Trial Complete!"
	if arena_running:
		return "Wave %d / 3..." % active_wave
	return SaveManager.format_prompt("interact", "Start Arena Trial (3 Waves)")


func interact(_player: Node) -> void:
	if arena_running or completed:
		return
	arena_running = true
	active_wave = 0
	AudioManager.play_sfx("boss_roar", 0.08, 1.5)
	AudioManager.play_music("combat", 1.0)
	GameManager.request_shake(0.50)
	_spawn_next_wave()


func _spawn_next_wave() -> void:
	active_wave += 1
	var wave_defs: Array = [
		[["warrior", Vector3(-4.0, 0.1, -3.5)], ["warrior", Vector3(4.0, 0.1, -3.5)], ["rogue", Vector3(0.0, 0.1, 4.0)]],
		[["slime", Vector3(-3.5, 0.1, -3.5)], ["slime", Vector3(3.5, 0.1, -3.5)], ["crossbow", Vector3(-4.0, 0.1, 3.0)], ["necromancer", Vector3(4.0, 0.1, 3.0)]],
		[["brute", Vector3(0.0, 0.1, -4.0)], ["necromancer", Vector3(-4.0, 0.1, 2.5)], ["rogue", Vector3(4.0, 0.1, 2.5)]],
	]
	if active_wave > wave_defs.size():
		_finish_arena()
		return
	GameManager.toast_requested.emit("Trial of Champions — WAVE %d / 3!" % active_wave, Color(1.0, 0.62, 0.22))
	VFXManager.spawn_shockwave_ring(global_position, 6.0, Color(1.0, 0.42, 0.12), 0.65)
	var defs: Array = wave_defs[active_wave - 1]
	_alive_in_wave = defs.size()
	for entry in defs:
		var kind: String = str(entry[0])
		var off: Vector3 = entry[1]
		var e: EnemyBase = null
		match kind:
			"warrior":
				e = SkeletonWarrior.new()
			"rogue":
				e = CryptRogue.new()
			"slime":
				e = DungeonSlime.new()
			"brute":
				e = IroncladBrute.new()
			"crossbow":
				e = CryptCrossbowman.new()
			"necromancer":
				e = SkeletonNecromancer.new()
		if e:
			get_parent().add_child(e)
			e.global_position = global_position + off
			e.ai_state = EnemyBase.AIState.CHASE
			e.enemy_died.connect(_on_wave_enemy_died)


func _on_wave_enemy_died(_e: EnemyBase) -> void:
	_alive_in_wave -= 1
	if _alive_in_wave <= 0:
		get_tree().create_timer(1.2, false, false, false).timeout.connect(func() -> void:
			if is_instance_valid(self) and arena_running:
				_spawn_next_wave()
		)


func _finish_arena() -> void:
	arena_running = false
	completed = true
	GameManager.completed_arenas[arena_id] = true
	GameManager.add_gold(200)
	GameManager.unlock_relic("vampiric_fang")
	AudioManager.play_sfx("portal_activate", 0.05, 3.0)
	AudioManager.play_music("explore", 1.8)
	if _flame_light:
		_flame_light.light_color = Color(0.32, 0.92, 1.0)
		_flame_light.light_energy = 3.2
	GameManager.toast_requested.emit("TRIAL CONQUERED! +200 Gold & Vampiric Fang Relic!", Color(1.0, 0.88, 0.30))
	SaveManager.save_game()
