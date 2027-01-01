class_name CryptRogue
extends EnemyBase

# Fast Goblin-style skirmisher: rushes in, executes quick dual-blade strike, then backflips away!

var _retreat_dir: Vector3 = Vector3.ZERO


func _init() -> void:
	enemy_name = "Crypt Stalker"
	max_hp = 78.0
	max_poise = 52.0
	move_speed = 3.2
	chase_speed = 6.0
	attack_damage = 11.0
	attack_range = 2.0
	detect_range = 15.0
	windup_time = 0.28
	attack_active_time = 0.22
	recovery_time = 0.55
	gold_min = 16
	gold_max = 28
	potion_drop_chance = 0.24


func _setup_visuals() -> void:
	_setup_model_scene("res://assets/models/characters/Skeleton_Rogue.glb", 0.94)
	_attach_to_bone("handslot.r", "res://assets/models/weapons/dagger.gltf", 1.15)
	_attach_to_bone("handslot.l", "res://assets/models/weapons/dagger.gltf", 1.15)


func _start_attack(player: PlayerController) -> void:
	ai_state = AIState.ATTACK
	state_timer = attack_active_time
	_play_anim("Dualwield_Melee_Attack_Slice", true)
	AudioManager.play_sfx("swing_light", 0.18, -2.0)
	var diff := player.global_position - global_position
	diff.y = 0.0
	_retreat_dir = -diff.normalized() if diff.length() > 0.1 else Vector3.BACK


func _tick_attack(delta: float, player: PlayerController) -> void:
	var fwd := Vector3(sin(model_pivot.rotation.y), 0.0, cos(model_pivot.rotation.y))
	velocity.x = fwd.x * 5.8
	velocity.z = fwd.z * 5.8
	state_timer -= delta
	if not _did_hit_this_swing and state_timer <= attack_active_time * 0.7:
		_check_melee_hit_player(player, attack_range + 0.5, attack_damage, 3.0)
	if state_timer <= 0.0:
		ai_state = AIState.RECOVER
		state_timer = recovery_time
		attack_cooldown_timer = 0.85
		_play_anim("Dodge_Backward", true)


func _tick_recover(delta: float, player: PlayerController) -> void:
	_face_target(player.global_position, delta)
	# Agile darting backstep away from player after striking!
	var retreat_speed := 6.8 * clampf(state_timer / recovery_time, 0.2, 1.0)
	velocity.x = _retreat_dir.x * retreat_speed
	velocity.z = _retreat_dir.z * retreat_speed
	state_timer -= delta
	if state_timer <= 0.0:
		ai_state = AIState.CHASE
