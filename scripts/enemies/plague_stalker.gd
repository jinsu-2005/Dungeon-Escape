class_name PlagueStalker
extends EnemyBase

# Blighted fast ambusher: lacerates with armor-shredding Venom and bursts into a
# telegraphed toxic spore cloud upon death.


func _init() -> void:
	species_id = "plague_stalker"
	enemy_name = "Blighted Plague Stalker"
	max_hp = 74.0
	max_poise = 36.0
	move_speed = 3.2
	chase_speed = 5.4
	attack_damage = 15.0
	attack_range = 2.15
	detect_range = 14.5
	windup_time = 0.34
	attack_active_time = 0.24
	recovery_time = 0.52
	gold_min = 16
	gold_max = 30
	potion_drop_chance = 0.25
	rune_drop_chance = 0.16
	on_hit_status_id = "poison"
	on_hit_status_chance = 0.90
	on_hit_status_power = 13.0
	hit_radius = 0.60


func _setup_visuals() -> void:
	_setup_model_scene("res://assets/models/characters/Skeleton_Minion.glb", 1.06)
	_attach_to_bone("handslot.r", "res://assets/models/weapons/dagger.gltf", 1.15)
	_attach_to_bone("handslot.l", "res://assets/models/weapons/dagger.gltf", 1.15)
	if model_node:
		var blight_mat := StandardMaterial3D.new()
		blight_mat.albedo_color = Color(0.24, 0.42, 0.22)
		blight_mat.roughness = 0.55
		blight_mat.emission_enabled = true
		blight_mat.emission = Color(0.18, 0.72, 0.20)
		blight_mat.emission_energy_multiplier = 0.38
		for child in model_node.find_children("*", "MeshInstance3D", true, false):
			var mi := child as MeshInstance3D
			if mi and not mi.name.contains("dagger"):
				mi.material_override = blight_mat


func _start_attack(_player: PlayerController) -> void:
	ai_state = AIState.ATTACK
	state_timer = attack_active_time
	_play_anim("1H_Melee_Attack_Stab", true)
	AudioManager.play_sfx("enemy_swing", 0.16, 2.0)


func _tick_attack(delta: float, player: PlayerController) -> void:
	var fwd := Vector3(sin(model_pivot.rotation.y), 0.0, cos(model_pivot.rotation.y))
	velocity.x = fwd.x * 5.2
	velocity.z = fwd.z * 5.2
	state_timer -= delta
	if not _did_hit_this_swing and state_timer <= attack_active_time * 0.7:
		_check_melee_hit_player(player, attack_range + 0.45, attack_damage, 4.0)
	if state_timer <= 0.0:
		ai_state = AIState.RECOVER
		state_timer = recovery_time
		attack_cooldown_timer = randf_range(0.55, 0.95)


func _on_died() -> void:
	var death_pos := global_position
	var host := get_parent()
	VFXManager.spawn_telegraph_ring(death_pos, 2.7, 0.85, Color(0.32, 0.95, 0.30))
	if host != null and is_inside_tree():
		get_tree().create_timer(0.85, false, false, false).timeout.connect(func() -> void:
			if not is_instance_valid(host):
				return
			VFXManager.spawn_shockwave_ring(death_pos, 2.8, Color(0.32, 0.96, 0.32), 0.42)
			VFXManager.spawn_slime_splash(death_pos + Vector3(0.0, 0.6, 0.0))
			var p := host.get_tree().get_first_node_in_group("player") as PlayerController
			if p != null and p.state != PlayerController.State.DEAD and p.global_position.distance_to(death_pos) <= 2.7:
				p.take_damage(14.0, death_pos, 4.0)
				if p.status != null:
					p.status.apply_status("poison", 13.0, -1.0, 1, false)
		)
	super._on_died()
