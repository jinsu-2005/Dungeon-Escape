class_name AstralSentinel
extends EnemyBase

# Act VII Astral Citadel gilded spear-knight wielding Sculta astral_greatspear.glb.
# Lunges forward with electrified spear thrusts that shock unwary defenders!

func _init() -> void:
	species_id = "astral_sentinel"
	enemy_name = "Astral Citadel Sentinel"
	max_hp = 148.0
	max_poise = 78.0
	move_speed = 3.2
	chase_speed = 5.0
	attack_damage = 25.0
	attack_range = 3.25
	detect_range = 16.0
	windup_time = 0.52
	attack_active_time = 0.36
	recovery_time = 0.72
	gold_min = 30
	gold_max = 48
	potion_drop_chance = 0.28
	rune_drop_chance = 0.26
	on_hit_status_id = "electrocuted"
	on_hit_status_chance = 0.85
	on_hit_status_power = 16.0
	hit_radius = 0.76


func _setup_visuals() -> void:
	_setup_model_scene("res://assets/models/characters/Knight.glb", 1.18)
	_attach_to_bone("handslot.r", "res://assets/models/sculta/astral_greatspear.glb", 0.90, Vector3(88.0, 0.0, 0.0), Vector3(0.0, 0.0, -0.55))
	if model_node:
		for n_name: String in ["1H_Sword", "1H_Sword_Offhand", "2H_Sword", "Badge_Shield", "Rectangle_Shield", "Round_Shield", "Spike_Shield"]:
			var n := model_node.find_child(n_name, true, false) as Node3D
			if n:
				n.visible = false
		var astral_mat := StandardMaterial3D.new()
		astral_mat.albedo_color = Color(0.92, 0.84, 0.52)
		astral_mat.metallic = 0.90
		astral_mat.roughness = 0.20
		astral_mat.emission_enabled = true
		astral_mat.emission = Color(0.46, 0.84, 1.0)
		astral_mat.emission_energy_multiplier = 0.45
		for child in model_node.find_children("*", "MeshInstance3D", true, false):
			var mi := child as MeshInstance3D
			if mi and not mi.name.to_lower().contains("spear"):
				mi.material_override = astral_mat


func _start_windup(_player: PlayerController) -> void:
	ai_state = AIState.WINDUP
	state_timer = windup_time
	_did_hit_this_swing = false
	_play_anim("2H_Melee_Attack_Slice")


func _tick_attack(delta: float, player: PlayerController) -> void:
	var fwd := Vector3(sin(model_pivot.rotation.y), 0.0, cos(model_pivot.rotation.y))
	if state_timer > attack_active_time * 0.45:
		velocity.x = fwd.x * 8.5
		velocity.z = fwd.z * 8.5
	else:
		velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 18.0 * delta)
	state_timer -= delta
	if not _did_hit_this_swing and state_timer <= attack_active_time * 0.62:
		_did_hit_this_swing = true
		VFXManager.spawn_burst(global_position + fwd * 1.6 + Vector3(0.0, 1.1, 0.0), Color(0.56, 0.88, 1.0), 10, 4.5, 0.10, 0.30)
		if global_position.distance_to(player.global_position) <= attack_range + 0.55 and _has_los_to(player.global_position + Vector3(0.0, 1.0, 0.0)):
			player.take_damage(attack_damage, global_position, 6.8, self)
			if player.status != null:
				player.status.apply_status("electrocuted", on_hit_status_power, 3.8, 1, false)
	if state_timer <= 0.0:
		ai_state = AIState.RECOVER
		state_timer = recovery_time
		attack_cooldown_timer = randf_range(0.82, 1.25)
