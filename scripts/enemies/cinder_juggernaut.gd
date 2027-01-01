class_name CinderJuggernaut
extends EnemyBase

# Heavy molten-veined foundry enforcer of Act V (Abyssal Forge): high poise, wields a glowing
# magma greataxe, and slams the stone floor to erupt a searing Burn shockwave.


func _init() -> void:
	species_id = "cinder_juggernaut"
	enemy_name = "Cinder Foundry Juggernaut"
	max_hp = 148.0
	max_poise = 92.0
	move_speed = 2.1
	chase_speed = 3.5
	attack_damage = 25.0
	attack_range = 2.8
	detect_range = 14.0
	windup_time = 0.72
	attack_active_time = 0.36
	recovery_time = 0.92
	gold_min = 28
	gold_max = 46
	potion_drop_chance = 0.28
	rune_drop_chance = 0.24
	on_hit_status_id = "burn"
	on_hit_status_chance = 0.90
	on_hit_status_power = 16.0
	hit_radius = 0.88


func _setup_visuals() -> void:
	_setup_model_scene("res://assets/models/characters/Skeleton_Warrior.glb", 1.34)
	_attach_to_bone("handslot.r", "res://assets/models/weapons/axe_2handed.gltf", 1.15)
	if model_node:
		EnemyBase.apply_layered_boss_palette(model_node, {
			"head": Color(0.88, 0.76, 0.62),
			"hat": Color(0.92, 0.46, 0.16),
			"body": Color(0.36, 0.28, 0.30),
			"limbs": Color(0.78, 0.44, 0.24),
			"cape": Color(0.82, 0.22, 0.12),
			"eyes": Color(1.0, 0.62, 0.14),
			"accent_emit": Color(0.95, 0.34, 0.08),
			"accent_energy": 0.16,
			"metallic": 0.56,
			"roughness": 0.34,
		})


func _start_windup(player: PlayerController) -> void:
	ai_state = AIState.WINDUP
	state_timer = windup_time
	_did_hit_this_swing = false
	_play_anim("2H_Melee_Idle")
	var fwd := (player.global_position - global_position).normalized()
	var impact := global_position + Vector3(fwd.x, 0.0, fwd.z) * 1.8
	VFXManager.spawn_telegraph_ring(impact, 3.0, windup_time + 0.10, Color(1.0, 0.38, 0.08))


func _start_attack(_player: PlayerController) -> void:
	ai_state = AIState.ATTACK
	state_timer = attack_active_time
	_play_anim("2H_Melee_Attack_Chop", true)
	AudioManager.play_sfx("swing_heavy", 0.08, -1.5)


func _tick_attack(delta: float, player: PlayerController) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
	state_timer -= delta
	if not _did_hit_this_swing and state_timer <= attack_active_time * 0.55:
		_did_hit_this_swing = true
		var fwd := Vector3(sin(model_pivot.rotation.y), 0.0, cos(model_pivot.rotation.y))
		var impact := global_position + fwd * 1.8
		VFXManager.spawn_shockwave_ring(impact, 3.1, Color(1.0, 0.38, 0.08), 0.45)
		VFXManager.spawn_scorch_decal(impact, 1.7, 10.0)
		AudioManager.play_sfx("boss_slam", 0.12, 1.0)
		if player.global_position.distance_to(impact) <= 3.0:
			player.take_damage(attack_damage, impact, 8.0, self)
			if player.status != null:
				player.status.apply_status("burn", on_hit_status_power, -1.0, 1, false)
	if state_timer <= 0.0:
		ai_state = AIState.RECOVER
		state_timer = recovery_time
		attack_cooldown_timer = randf_range(0.95, 1.45)
