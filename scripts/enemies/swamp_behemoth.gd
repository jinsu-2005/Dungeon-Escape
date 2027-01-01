class_name SwampBehemoth
extends EnemyBase

# Act VI Blighted Mire heavy juggernaut: massive toxic brute delivering seismic mire slams
# that erupt in poisonous shockwaves!

var _slam_count: int = 0


func _init() -> void:
	species_id = "swamp_behemoth"
	enemy_name = "Swamp Mire Behemoth"
	max_hp = 165.0
	max_poise = 92.0
	move_speed = 2.4
	chase_speed = 3.7
	attack_damage = 27.0
	attack_range = 2.65
	detect_range = 14.0
	windup_time = 0.70
	attack_active_time = 0.38
	recovery_time = 0.92
	gold_min = 28
	gold_max = 46
	potion_drop_chance = 0.30
	rune_drop_chance = 0.24
	on_hit_status_id = "poison"
	on_hit_status_chance = 0.90
	on_hit_status_power = 17.0
	hit_radius = 0.90


func _setup_visuals() -> void:
	_setup_model_scene("res://assets/models/characters/Barbarian.glb", 1.38)
	_attach_to_bone("handslot.r", "res://assets/models/weapons/axe_2handed.gltf", 1.18, Vector3.ZERO, Vector3.ZERO)
	if model_node:
		var bog_mat := StandardMaterial3D.new()
		bog_mat.albedo_color = Color(0.18, 0.34, 0.18)
		bog_mat.metallic = 0.35
		bog_mat.roughness = 0.56
		bog_mat.emission_enabled = true
		bog_mat.emission = Color(0.24, 0.84, 0.28)
		bog_mat.emission_energy_multiplier = 0.38
		for child in model_node.find_children("*", "MeshInstance3D", true, false):
			var mi := child as MeshInstance3D
			if mi and not mi.name.to_lower().contains("axe"):
				mi.material_override = bog_mat
	if status != null:
		status.set_resistance("poison", 0.80)


func _start_windup(_player: PlayerController) -> void:
	ai_state = AIState.WINDUP
	state_timer = windup_time
	_did_hit_this_swing = false
	_slam_count += 1
	_play_anim("2H_Melee_Attack_Chop")
	if _slam_count % 2 == 0:
		VFXManager.spawn_telegraph_ring(global_position, 3.8, windup_time + 0.12, Color(0.32, 0.96, 0.34))


func _tick_attack(delta: float, player: PlayerController) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
	state_timer -= delta
	if not _did_hit_this_swing and state_timer <= attack_active_time * 0.55:
		_did_hit_this_swing = true
		if _slam_count % 2 == 0:
			AudioManager.play_sfx("boss_slam", 0.14, -1.0)
			VFXManager.spawn_shockwave_ring(global_position, 3.8, Color(0.32, 0.96, 0.34), 0.45)
			GameManager.request_shake(0.36)
			if global_position.distance_to(player.global_position) <= 3.7:
				player.take_damage(attack_damage * 1.12, global_position, 9.0, self)
				if player.status != null:
					player.status.apply_status("poison", 17.0, -1.0, 2, false)
		else:
			if global_position.distance_to(player.global_position) <= attack_range + 0.65 and _has_los_to(player.global_position + Vector3(0.0, 1.0, 0.0)):
				player.take_damage(attack_damage, global_position, 7.8, self)
				if player.status != null:
					player.status.apply_status("poison", on_hit_status_power, -1.0, 1, false)
	if state_timer <= 0.0:
		ai_state = AIState.RECOVER
		state_timer = recovery_time
		attack_cooldown_timer = randf_range(0.95, 1.45)
