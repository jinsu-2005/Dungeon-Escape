class_name ShadowAssassin
extends EnemyBase

# Cloaked humanoid killer (Rogue_Hooded.glb): shadow-steps behind the player before unleashing
# a twin-dagger Bleed flurry.

var _shadowstep_cd: float = 1.5


func _init() -> void:
	species_id = "shadow_assassin"
	enemy_name = "Catacomb Shadow Assassin"
	max_hp = 88.0
	max_poise = 42.0
	move_speed = 3.4
	chase_speed = 5.6
	attack_damage = 18.0
	attack_range = 2.2
	detect_range = 15.0
	windup_time = 0.36
	attack_active_time = 0.28
	recovery_time = 0.58
	gold_min = 22
	gold_max = 38
	potion_drop_chance = 0.22
	rune_drop_chance = 0.22
	on_hit_status_id = "bleed"
	on_hit_status_chance = 0.85
	on_hit_status_power = 15.0
	hit_radius = 0.60


func _setup_visuals() -> void:
	_setup_model_scene("res://assets/models/characters/Rogue_Hooded.glb", 1.0)
	if model_node:
		for hide_name: String in ["1H_Crossbow", "2H_Crossbow", "Throwable"]:
			var n := model_node.find_child(hide_name, true, false) as Node3D
			if n:
				n.visible = false
		for show_name: String in ["Knife", "Knife_Offhand"]:
			var kn := model_node.find_child(show_name, true, false) as Node3D
			if kn:
				kn.visible = true
		var cloak_mat := StandardMaterial3D.new()
		cloak_mat.albedo_color = Color(0.22, 0.16, 0.30)
		cloak_mat.metallic = 0.25
		cloak_mat.roughness = 0.48
		cloak_mat.emission_enabled = true
		cloak_mat.emission = Color(0.54, 0.16, 0.42)
		cloak_mat.emission_energy_multiplier = 0.25
		for mname: String in ["Rogue_Cape", "Rogue_Body", "Rogue_Head_Hooded"]:
			var mi := model_node.find_child(mname, true, false) as MeshInstance3D
			if mi:
				mi.material_override = cloak_mat


func _physics_process(delta: float) -> void:
	if _shadowstep_cd > 0.0:
		_shadowstep_cd = maxf(0.0, _shadowstep_cd - delta)
	super._physics_process(delta)


func _tick_chase(delta: float, player: PlayerController) -> void:
	var dist := global_position.distance_to(player.global_position)
	if dist > 3.6 and dist < 10.5 and _shadowstep_cd <= 0.0 and _has_los_to(player.global_position + Vector3(0.0, 1.0, 0.0)):
		_perform_shadowstep(player)
		return
	super._tick_chase(delta, player)


func _perform_shadowstep(player: PlayerController) -> void:
	_shadowstep_cd = 5.8
	var p_fwd := Vector3(sin(player.model_pivot.rotation.y), 0.0, cos(player.model_pivot.rotation.y))
	var flank := (-p_fwd).rotated(Vector3.UP, deg_to_rad(randf_range(-40.0, 40.0))).normalized()
	var dest := player.global_position + flank * 1.85
	var space := get_world_3d().direct_space_state
	var hit := _ray_world(space, player.global_position + Vector3(0.0, 1.0, 0.0), dest + Vector3(0.0, 1.0, 0.0))
	VFXManager.spawn_burst(global_position + Vector3(0.0, 0.9, 0.0), Color(0.68, 0.22, 0.88), 14, 5.0, 0.13, 0.36)
	if hit.is_empty():
		global_position = dest
		_face_target(player.global_position, 1.0)
	AudioManager.play_sfx("dodge", 0.12, 3.0)
	VFXManager.spawn_burst(global_position + Vector3(0.0, 0.9, 0.0), Color(0.92, 0.20, 0.36), 14, 5.0, 0.13, 0.36)
	_start_windup(player)


func _start_attack(_player: PlayerController) -> void:
	ai_state = AIState.ATTACK
	state_timer = attack_active_time
	if anim_player and anim_player.has_animation("Dualwield_Melee_Attack_Slice"):
		_play_anim("Dualwield_Melee_Attack_Slice", true)
	else:
		_play_anim("1H_Melee_Attack_Slice_Diagonal", true)
	AudioManager.play_sfx("enemy_swing", 0.12, 3.5)
