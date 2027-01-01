class_name CryptCrossbowman
extends EnemyBase

# Tactical ranged marksman: telegraphs aim line clearly, then fires a fast crossbow bolt!

var _aim_line: MeshInstance3D


func _init() -> void:
	enemy_name = "Crypt Crossbowman"
	max_hp = 54.0
	max_poise = 26.0
	move_speed = 2.6
	chase_speed = 3.8
	attack_damage = 15.0
	attack_range = 14.0
	detect_range = 17.0
	windup_time = 0.68
	attack_active_time = 0.22
	recovery_time = 0.95
	gold_min = 16
	gold_max = 28
	potion_drop_chance = 0.22


func _setup_visuals() -> void:
	_setup_model_scene("res://assets/models/characters/Skeleton_Minion.glb", 0.98)
	_attach_to_bone("handslot.r", "res://assets/models/weapons/Skeleton_Crossbow.gltf", 1.0)

	# Thin telegraph aim laser visible only during WINDUP
	_aim_line = MeshInstance3D.new()
	var beam := BoxMesh.new()
	beam.size = Vector3(0.035, 0.035, 10.0)
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.albedo_color = Color(1.0, 0.20, 0.14, 0.72)
	beam.material = bmat
	_aim_line.mesh = beam
	_aim_line.position = Vector3(0.0, 1.25, 5.2)
	_aim_line.visible = false
	model_pivot.add_child(_aim_line)


func _tick_chase(delta: float, player: PlayerController) -> void:
	var dist := global_position.distance_to(player.global_position)
	if dist > detect_range * 1.55:
		ai_state = AIState.PATROL
		patrol_target = home_pos
		return
	if dist <= attack_range and attack_cooldown_timer <= 0.0 and _has_los_to(player.global_position + Vector3(0, 1, 0)):
		_start_windup(player)
		return
	_play_anim("Walking_A")
	if dist < 4.5:
		var back := (global_position - player.global_position).normalized()
		back.y = 0.0
		velocity.x = move_toward(velocity.x, back.x * move_speed, 10.0 * delta)
		velocity.z = move_toward(velocity.z, back.z * move_speed, 10.0 * delta)
		_face_target(player.global_position, delta)
	else:
		_steer_towards(player.global_position, chase_speed, delta)


func _start_windup(_player: PlayerController) -> void:
	ai_state = AIState.WINDUP
	state_timer = windup_time
	_did_hit_this_swing = false
	_play_anim("1H_Ranged_Aiming")
	if _aim_line:
		_aim_line.visible = true


func _start_attack(player: PlayerController) -> void:
	if _aim_line:
		_aim_line.visible = false
	ai_state = AIState.ATTACK
	state_timer = attack_active_time
	_play_anim("1H_Ranged_Shoot", true)
	AudioManager.play_sfx("swing_light", 0.22, -1.0)
	var origin := global_position + Vector3(0.0, 1.25, 0.0)
	var dir := ((player.global_position + Vector3(0.0, 0.95, 0.0)) - origin).normalized()
	CombatProjectile.spawn_projectile(
		get_parent(), origin + dir * 0.6, dir, false, 22.0, attack_damage,
		Color(1.0, 0.36, 0.16), 0.0, null, true, false, self
	)


func _tick_attack(delta: float, _player: PlayerController) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
	state_timer -= delta
	if state_timer <= 0.0:
		ai_state = AIState.RECOVER
		state_timer = recovery_time
		attack_cooldown_timer = 1.9


func apply_stagger(duration: float = 0.85, force_stagger: bool = false) -> void:
	if _aim_line:
		_aim_line.visible = false
	super.apply_stagger(duration, force_stagger)


func _on_died() -> void:
	if _aim_line:
		_aim_line.visible = false
	super._on_died()
