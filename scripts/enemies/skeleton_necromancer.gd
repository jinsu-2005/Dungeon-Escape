class_name SkeletonNecromancer
extends EnemyBase

# Ranged arcane caster: maintains mid-distance, fires homing violet orbs, blinks away if cornered!

var _blink_cooldown: float = 0.0


func _init() -> void:
	enemy_name = "Skeleton Necromancer"
	max_hp = 64.0
	max_poise = 30.0
	move_speed = 2.4
	chase_speed = 3.5
	attack_damage = 16.0
	attack_range = 11.5
	detect_range = 16.0
	windup_time = 0.62
	attack_active_time = 0.28
	recovery_time = 0.85
	gold_min = 20
	gold_max = 34
	potion_drop_chance = 0.28


func _setup_visuals() -> void:
	_setup_model_scene("res://assets/models/characters/Skeleton_Mage.glb", 1.0)
	_attach_to_bone("handslot.r", "res://assets/models/weapons/Skeleton_Staff.gltf", 1.0)
	if model_node:
		var eyes := model_node.find_child("Skeleton_Mage_Eyes", true, false) as MeshInstance3D
		if eyes:
			var em := StandardMaterial3D.new()
			em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			em.albedo_color = Color(0.82, 0.35, 1.0)
			eyes.material_override = em


func _physics_process(delta: float) -> void:
	if _blink_cooldown > 0.0:
		_blink_cooldown = maxf(0.0, _blink_cooldown - delta)
	super._physics_process(delta)


func _tick_chase(delta: float, player: PlayerController) -> void:
	var dist := global_position.distance_to(player.global_position)
	if dist < 3.4 and _blink_cooldown <= 0.0:
		_try_blink_away(player)
		return
	if dist > detect_range * 1.55:
		ai_state = AIState.PATROL
		patrol_target = home_pos
		return
	if dist <= attack_range and attack_cooldown_timer <= 0.0 and _has_los_to(player.global_position + Vector3(0, 1, 0)):
		_start_windup(player)
		return
	_face_target(player.global_position, delta)
	if dist < 6.0:
		var away := (global_position - player.global_position).normalized()
		away.y = 0.0
		velocity.x = move_toward(velocity.x, away.x * move_speed, 10.0 * delta)
		velocity.z = move_toward(velocity.z, away.z * move_speed, 10.0 * delta)
		_play_anim("Walking_A")
	else:
		_play_anim("Running_A")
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
	AudioManager.play_sfx("portal_activate", 0.14, -5.0)
	var origin := global_position + Vector3(0.0, 1.35, 0.0)
	var dir := ((player.global_position + Vector3(0.0, 1.0, 0.0)) - origin).normalized()
	CombatProjectile.spawn_projectile(
		get_parent(), origin + dir * 0.6, dir, false, 11.5, attack_damage,
		Color(0.76, 0.28, 1.0), 0.0, player, false, false, self
	)


func _tick_attack(delta: float, _player: PlayerController) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
	state_timer -= delta
	if state_timer <= 0.0:
		ai_state = AIState.RECOVER
		state_timer = recovery_time
		attack_cooldown_timer = 1.65


func _try_blink_away(player: PlayerController) -> void:
	_blink_cooldown = 6.5
	var away := (global_position - player.global_position).normalized()
	away.y = 0.0
	var space := get_world_3d().direct_space_state
	var origin := global_position + Vector3(0, 0.9, 0)
	var dest := origin + away * 5.2
	var hit := _ray_world(space, origin, dest)
	var final_pos: Vector3 = ((hit["position"] as Vector3) - away * 0.8) if not hit.is_empty() else dest
	VFXManager.spawn_burst(origin, Color(0.75, 0.25, 1.0), 14, 4.2, 0.14, 0.45)
	global_position = Vector3(final_pos.x, global_position.y, final_pos.z)
	VFXManager.spawn_burst(global_position + Vector3(0, 0.9, 0), Color(0.75, 0.25, 1.0), 14, 4.2, 0.14, 0.45)
	AudioManager.play_sfx("dodge", 0.2, -3.0)
