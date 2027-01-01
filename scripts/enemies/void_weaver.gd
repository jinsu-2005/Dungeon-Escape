class_name VoidWeaver
extends EnemyBase

# Act VII Astral Citadel cosmic spellcaster: hovers above starlit marble, fires Tri-Star Void Orbs
# that inflict Shocked, and phase-blinks away when cornered!

var _hover_t: float = 0.0
var _blink_cd: float = 0.0


func _init() -> void:
	species_id = "void_weaver"
	enemy_name = "Astral Void Weaver"
	max_hp = 104.0
	max_poise = 46.0
	move_speed = 2.8
	chase_speed = 4.3
	attack_damage = 20.0
	attack_range = 12.0
	detect_range = 16.5
	windup_time = 0.54
	attack_active_time = 0.36
	recovery_time = 0.78
	gold_min = 28
	gold_max = 46
	potion_drop_chance = 0.28
	rune_drop_chance = 0.28
	on_hit_status_id = "electrocuted"
	on_hit_status_chance = 0.90
	on_hit_status_power = 16.0
	hit_radius = 0.65


func _setup_visuals() -> void:
	_setup_model_scene("res://assets/models/characters/Mage.glb", 1.10)
	_attach_to_bone("handslot.l", "res://assets/models/weapons/spellbook_closed.gltf", 1.05, Vector3.ZERO, Vector3.ZERO)
	if model_node:
		var void_mat := StandardMaterial3D.new()
		void_mat.albedo_color = Color(0.18, 0.14, 0.42)
		void_mat.metallic = 0.42
		void_mat.roughness = 0.22
		void_mat.emission_enabled = true
		void_mat.emission = Color(0.54, 0.36, 1.0)
		void_mat.emission_energy_multiplier = 0.72
		for child in model_node.find_children("*", "MeshInstance3D", true, false):
			var mi := child as MeshInstance3D
			if mi and not mi.name.to_lower().contains("spellbook"):
				mi.material_override = void_mat


func _physics_process(delta: float) -> void:
	_hover_t += delta * 3.4
	if _blink_cd > 0.0:
		_blink_cd = maxf(0.0, _blink_cd - delta)
	if model_pivot != null and ai_state != AIState.DEAD:
		model_pivot.position.y = 0.22 + sin(_hover_t) * 0.14
	super._physics_process(delta)


func _tick_chase(delta: float, player: PlayerController) -> void:
	var dist := global_position.distance_to(player.global_position)
	if dist < 4.0 and _blink_cd <= 0.0:
		_blink_cd = 4.6
		var away := (global_position - player.global_position)
		away.y = 0.0
		if away.length() < 0.1:
			away = Vector3.BACK
		away = away.normalized().rotated(Vector3.UP, deg_to_rad(randf_range(-50.0, 50.0)))
		var cand := global_position + away * 5.6
		var space := get_world_3d().direct_space_state
		VFXManager.spawn_burst(global_position + Vector3(0.0, 1.0, 0.0), Color(0.68, 0.46, 1.0), 14, 5.2, 0.12, 0.36)
		if _ray_world(space, global_position + Vector3(0.0, 1.0, 0.0), cand + Vector3(0.0, 1.0, 0.0)).is_empty():
			global_position = cand
		VFXManager.spawn_burst(global_position + Vector3(0.0, 1.0, 0.0), Color(0.56, 0.88, 1.0), 14, 5.2, 0.12, 0.36)
		return
	if dist <= attack_range and attack_cooldown_timer <= 0.0 and _has_los_to(player.global_position + Vector3(0.0, 1.0, 0.0)):
		_start_windup(player)
		return
	_play_anim("Walking_A")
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
	AudioManager.play_sfx("portal_activate", 0.14, 2.5)
	var origin := global_position + Vector3(0.0, 1.38, 0.0)
	var base_dir := ((player.global_position + Vector3(0.0, 1.0, 0.0)) - origin).normalized()
	for ang: float in [-12.0, 0.0, 12.0]:
		var d := base_dir.rotated(Vector3.UP, deg_to_rad(ang))
		var proj := CombatProjectile.spawn_projectile(
			get_parent(), origin + d * 0.65, d, false, 16.0, attack_damage,
			Color(0.68, 0.50, 1.0), 0.0, null, true, false, self
		)
		proj.configure_elemental("electrocuted", 0.90, 16.0, 0)


func _tick_attack(delta: float, _player: PlayerController) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
	state_timer -= delta
	if state_timer <= 0.0:
		ai_state = AIState.RECOVER
		state_timer = recovery_time
		attack_cooldown_timer = randf_range(0.95, 1.45)
