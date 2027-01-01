class_name IroncladBrute
extends EnemyBase

# Heavy armored warrior (Orc/Ironclad archetype): high HP & poise, slow relentless march,
# devastating telegraphed overhead axe slam with ground shockwave!


func _init() -> void:
	enemy_name = "Ironclad Brute"
	max_hp = 135.0
	max_poise = 90.0
	move_speed = 1.9
	chase_speed = 3.2
	attack_damage = 24.0
	attack_range = 2.65
	detect_range = 13.5
	windup_time = 0.78
	attack_active_time = 0.34
	recovery_time = 1.05
	gold_min = 24
	gold_max = 40
	potion_drop_chance = 0.35
	hit_radius = 0.85


func _setup_visuals() -> void:
	_setup_model_scene("res://assets/models/characters/Barbarian.glb", 1.22)
	if model_node:
		for n_name: String in ["1H_Axe", "1H_Axe_Offhand", "Barbarian_Round_Shield", "Mug"]:
			var node := model_node.find_child(n_name, true, false) as Node3D
			if node:
				node.visible = false
		var axe_2h := model_node.find_child("2H_Axe", true, false) as Node3D
		if axe_2h:
			axe_2h.visible = true
		# Tint dark iron-crimson armor palette to distinguish cleanly as an enemy brute
		var body_mesh := model_node.find_child("Barbarian_Body", true, false) as MeshInstance3D
		if body_mesh and body_mesh.get_surface_override_material_count() >= 0:
			var tint := StandardMaterial3D.new()
			tint.albedo_color = Color(0.28, 0.20, 0.22)
			tint.metallic = 0.55
			tint.roughness = 0.45
			body_mesh.material_override = tint
	if hp_bar_root:
		hp_bar_root.position.y = 2.75


func _start_windup(_player: PlayerController) -> void:
	ai_state = AIState.WINDUP
	state_timer = windup_time
	_did_hit_this_swing = false
	_play_anim("2H_Melee_Idle")
	var fwd := Vector3(sin(model_pivot.rotation.y), 0.0, cos(model_pivot.rotation.y))
	VFXManager.spawn_telegraph_ring(global_position + fwd * 1.35, 2.55, windup_time + 0.12, Color(1.0, 0.38, 0.12))


func _start_attack(_player: PlayerController) -> void:
	ai_state = AIState.ATTACK
	state_timer = attack_active_time
	_play_anim("2H_Melee_Attack_Chop", true)
	AudioManager.play_sfx("swing_heavy", 0.08, 1.0)


func _tick_attack(delta: float, player: PlayerController) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
	state_timer -= delta
	if not _did_hit_this_swing and state_timer <= attack_active_time * 0.55:
		_did_hit_this_swing = true
		var fwd := Vector3(sin(model_pivot.rotation.y), 0.0, cos(model_pivot.rotation.y))
		var slam_pos := global_position + fwd * 1.35
		VFXManager.spawn_shockwave_ring(slam_pos, 2.75, Color(1.0, 0.45, 0.15), 0.42)
		AudioManager.play_sfx("boss_slam", 0.12, -3.0)
		GameManager.request_shake(0.32)
		if player.global_position.distance_to(slam_pos) <= 2.75 and _has_los_to(player.global_position + Vector3(0.0, 1.0, 0.0)):
			player.take_damage(attack_damage, slam_pos, 8.5, self)
	if state_timer <= 0.0:
		ai_state = AIState.RECOVER
		state_timer = recovery_time
		attack_cooldown_timer = 1.25
