class_name FrostWraith
extends EnemyBase

# Spectral cryo-caster of Act IV (Frozen Catacombs): hovers over rime, fires Twin Frostbite Shards,
# and blinks away in a freezing mist when rushed.

var _hover_time: float = 0.0
var _blink_cooldown: float = 0.0


func _init() -> void:
	species_id = "frost_wraith"
	enemy_name = "Glacial Frost Wraith"
	max_hp = 78.0
	max_poise = 38.0
	move_speed = 2.6
	chase_speed = 3.9
	attack_damage = 16.0
	attack_range = 10.5
	detect_range = 15.0
	windup_time = 0.55
	attack_active_time = 0.34
	recovery_time = 0.78
	gold_min = 18
	gold_max = 32
	potion_drop_chance = 0.24
	rune_drop_chance = 0.18
	on_hit_status_id = "frostbite"
	on_hit_status_chance = 0.85
	on_hit_status_power = 14.0
	hit_radius = 0.62


func _setup_visuals() -> void:
	_setup_model_scene("res://assets/models/characters/Skeleton_Mage.glb", 1.05)
	_attach_to_bone("handslot.r", "res://assets/models/weapons/wand.gltf", 1.15, Vector3.ZERO, Vector3.ZERO)
	if model_node:
		var wraith_mat := StandardMaterial3D.new()
		wraith_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wraith_mat.albedo_color = Color(0.32, 0.82, 1.0, 0.84)
		wraith_mat.metallic = 0.25
		wraith_mat.roughness = 0.18
		wraith_mat.emission_enabled = true
		wraith_mat.emission = Color(0.20, 0.72, 1.0)
		wraith_mat.emission_energy_multiplier = 0.75
		for child in model_node.find_children("*", "MeshInstance3D", true, false):
			var mi := child as MeshInstance3D
			if mi and not mi.name.contains("wand"):
				mi.material_override = wraith_mat


func _physics_process(delta: float) -> void:
	_hover_time += delta * 3.1
	if _blink_cooldown > 0.0:
		_blink_cooldown = maxf(0.0, _blink_cooldown - delta)
	if model_pivot != null and ai_state != AIState.DEAD:
		model_pivot.position.y = 0.18 + sin(_hover_time) * 0.12
	super._physics_process(delta)


func _tick_chase(delta: float, player: PlayerController) -> void:
	var dist := global_position.distance_to(player.global_position)
	if dist < 3.4 and _blink_cooldown <= 0.0:
		_try_frost_blink(player)
		return
	if dist <= attack_range and attack_cooldown_timer <= 0.0 and _has_los_to(player.global_position + Vector3(0.0, 1.0, 0.0)):
		_start_windup(player)
		return
	_play_anim("Walking_A")
	_steer_towards(player.global_position, chase_speed, delta)


func _try_frost_blink(player: PlayerController) -> void:
	_blink_cooldown = 5.2
	var away := (global_position - player.global_position)
	away.y = 0.0
	if away.length() < 0.1:
		away = Vector3.BACK
	away = away.normalized().rotated(Vector3.UP, deg_to_rad(randf_range(-45.0, 45.0)))
	var candidate := global_position + away * 5.0
	var space := get_world_3d().direct_space_state
	var hit := _ray_world(space, global_position + Vector3(0.0, 1.0, 0.0), candidate + Vector3(0.0, 1.0, 0.0))
	VFXManager.spawn_burst(global_position + Vector3(0.0, 1.0, 0.0), Color(0.42, 0.94, 1.0), 14, 4.6, 0.13, 0.40)
	if hit.is_empty():
		global_position = candidate
	VFXManager.spawn_burst(global_position + Vector3(0.0, 1.0, 0.0), Color(0.42, 0.94, 1.0), 14, 4.6, 0.13, 0.40)


func _start_windup(_player: PlayerController) -> void:
	ai_state = AIState.WINDUP
	state_timer = windup_time
	_did_hit_this_swing = false
	_play_anim("Spellcast_Raise")


func _start_attack(player: PlayerController) -> void:
	ai_state = AIState.ATTACK
	state_timer = attack_active_time
	_play_anim("Spellcast_Shoot", true)
	AudioManager.play_sfx("portal_activate", 0.15, 2.0)
	var origin := global_position + Vector3(0.0, 1.35, 0.0)
	var base_dir := ((player.global_position + Vector3(0.0, 1.0, 0.0)) - origin).normalized()
	for ang: float in [-7.5, 7.5]:
		var d := base_dir.rotated(Vector3.UP, deg_to_rad(ang))
		var proj := CombatProjectile.spawn_projectile(
			get_parent(), origin + d * 0.6, d, false, 14.5, attack_damage,
			Color(0.38, 0.92, 1.0), 0.0, null, true, false, self
		)
		proj.configure_elemental("frostbite", 0.85, 14.0, 0)


func _tick_attack(delta: float, _player: PlayerController) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
	state_timer -= delta
	if state_timer <= 0.0:
		ai_state = AIState.RECOVER
		state_timer = recovery_time
		attack_cooldown_timer = randf_range(1.0, 1.55)
