class_name BlightedAlchemist
extends EnemyBase

# Act VI Blighted Mire ranged bomber: throws explosive emerald venom flasks that burst on impact
# and leave foes coughing under stacked Poison!

func _init() -> void:
	species_id = "blighted_alchemist"
	enemy_name = "Blighted Alchemist"
	max_hp = 88.0
	max_poise = 42.0
	move_speed = 2.8
	chase_speed = 4.2
	attack_damage = 17.0
	attack_range = 10.2
	detect_range = 15.0
	windup_time = 0.56
	attack_active_time = 0.34
	recovery_time = 0.80
	gold_min = 22
	gold_max = 36
	potion_drop_chance = 0.28
	rune_drop_chance = 0.20
	on_hit_status_id = "poison"
	on_hit_status_chance = 0.92
	on_hit_status_power = 15.0
	hit_radius = 0.62


func _setup_visuals() -> void:
	_setup_model_scene("res://assets/models/characters/Rogue_Hooded.glb", 1.08)
	_attach_to_bone("handslot.r", "res://assets/models/weapons/smokebomb.gltf", 1.15, Vector3.ZERO, Vector3.ZERO)
	if model_node:
		var mire_mat := StandardMaterial3D.new()
		mire_mat.albedo_color = Color(0.22, 0.46, 0.24)
		mire_mat.metallic = 0.25
		mire_mat.roughness = 0.50
		mire_mat.emission_enabled = true
		mire_mat.emission = Color(0.18, 0.78, 0.24)
		mire_mat.emission_energy_multiplier = 0.42
		for child in model_node.find_children("*", "MeshInstance3D", true, false):
			var mi := child as MeshInstance3D
			if mi and not mi.name.to_lower().contains("smokebomb"):
				mi.material_override = mire_mat
	if status != null:
		status.set_resistance("poison", 0.85)


func _tick_chase(delta: float, player: PlayerController) -> void:
	var dist := global_position.distance_to(player.global_position)
	if dist < 3.6:
		var away := (global_position - player.global_position)
		away.y = 0.0
		if away.length() > 0.1:
			_play_anim("Walking_A")
			_steer_towards(global_position + away.normalized() * 4.0, chase_speed, delta)
			return
	if dist <= attack_range and attack_cooldown_timer <= 0.0 and _has_los_to(player.global_position + Vector3(0.0, 1.0, 0.0)):
		_start_windup(player)
		return
	_play_anim("Walking_A")
	_steer_towards(player.global_position, chase_speed, delta)


func _start_windup(_player: PlayerController) -> void:
	ai_state = AIState.WINDUP
	state_timer = windup_time
	_did_hit_this_swing = false
	_play_anim("Spellcast_Raise")


func _start_attack(player: PlayerController) -> void:
	ai_state = AIState.ATTACK
	state_timer = attack_active_time
	_play_anim("Spellcast_Shoot", true)
	AudioManager.play_sfx("swing_light", 0.14, -2.0)
	var origin := global_position + Vector3(0.0, 1.35, 0.0)
	var dir := ((player.global_position + Vector3(0.0, 0.85, 0.0)) - origin).normalized()
	var proj := CombatProjectile.spawn_projectile(
		get_parent(), origin + dir * 0.65, dir, false, 13.5, attack_damage,
		Color(0.32, 0.96, 0.32), 2.35, null, false, true, self
	)
	proj.configure_elemental("poison", 0.95, 16.0, 0)


func _tick_attack(delta: float, _player: PlayerController) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
	state_timer -= delta
	if state_timer <= 0.0:
		ai_state = AIState.RECOVER
		state_timer = recovery_time
		attack_cooldown_timer = randf_range(1.15, 1.65)
