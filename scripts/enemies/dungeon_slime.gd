class_name DungeonSlime
extends EnemyBase

# Sculpted Sculta translucent emerald slime: squashes to coil, then leaps through air with splash AoE!

var _leap_vel: Vector3 = Vector3.ZERO
var _bob_phase: float = 0.0


func _init() -> void:
	enemy_name = "Dungeon Slime"
	max_hp = 84.0
	max_poise = 56.0
	move_speed = 1.9
	chase_speed = 2.8
	attack_damage = 13.0
	attack_range = 4.4
	detect_range = 12.0
	windup_time = 0.55
	attack_active_time = 0.62
	recovery_time = 0.90
	gold_min = 10
	gold_max = 20
	potion_drop_chance = 0.30
	hit_radius = 0.70


func _setup_visuals() -> void:
	_setup_model_scene("res://assets/models/sculta/dungeon_slime.glb", 1.15)
	# Give the translucent ooze a glossy emerald-glow material on Mobile renderer
	if model_node:
		var body := model_node.find_child("slime_body", true, false) as MeshInstance3D
		if body:
			var mat := StandardMaterial3D.new()
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color = Color(0.14, 0.85, 0.42, 0.76)
			mat.roughness = 0.14
			mat.emission_enabled = true
			mat.emission = Color(0.08, 0.48, 0.22)
			mat.emission_energy_multiplier = 0.8
			body.material_override = mat
	if hp_bar_root:
		hp_bar_root.position.y = 1.55


func _physics_process(delta: float) -> void:
	_bob_phase += delta * 5.2
	if model_node and ai_state != AIState.DEAD:
		if ai_state == AIState.WINDUP:
			# Compress flat in clear anticipation before leap!
			model_node.scale = model_node.scale.lerp(Vector3(1.50, 0.62, 1.50), minf(1.0, 10.0 * delta))
		elif ai_state == AIState.ATTACK:
			# Stretch vertically mid-leap
			model_node.scale = model_node.scale.lerp(Vector3(0.88, 1.55, 0.88), minf(1.0, 10.0 * delta))
		else:
			var pulse := sin(_bob_phase) * 0.08
			model_node.scale = model_node.scale.lerp(Vector3(1.15 + pulse, 1.15 - pulse, 1.15 + pulse), minf(1.0, 8.0 * delta))
	super._physics_process(delta)


func _start_windup(player: PlayerController) -> void:
	ai_state = AIState.WINDUP
	state_timer = windup_time
	_did_hit_this_swing = false
	VFXManager.spawn_telegraph_ring(player.global_position, 1.5, windup_time + 0.25, Color(0.22, 0.92, 0.45))


func _start_attack(player: PlayerController) -> void:
	ai_state = AIState.ATTACK
	state_timer = attack_active_time
	var to_p := player.global_position - global_position
	to_p.y = 0.0
	var dir := to_p.normalized() if to_p.length() > 0.1 else Vector3.FORWARD
	var dist := clampf(to_p.length(), 1.8, 5.0)
	_leap_vel = dir * (dist / maxf(0.3, attack_active_time))
	velocity.y = 7.4
	AudioManager.play_sfx("slime_jump", 0.15)


func _tick_attack(delta: float, player: PlayerController) -> void:
	velocity.x = _leap_vel.x
	velocity.z = _leap_vel.z
	state_timer -= delta
	if not _did_hit_this_swing and global_position.distance_to(player.global_position) < 1.35:
		_check_melee_hit_player(player, 1.55, attack_damage, 4.0)
	if (is_on_floor() and velocity.y <= 0.0 and state_timer < attack_active_time - 0.15) or state_timer <= 0.0:
		VFXManager.spawn_slime_splash(global_position + Vector3(0, 0.2, 0))
		if not _did_hit_this_swing:
			_check_melee_hit_player(player, 1.9, attack_damage, 4.5)
		ai_state = AIState.RECOVER
		state_timer = recovery_time
		attack_cooldown_timer = 1.15


func _on_died() -> void:
	VFXManager.spawn_slime_splash(global_position + Vector3(0.0, 0.4, 0.0))
	super._on_died()
