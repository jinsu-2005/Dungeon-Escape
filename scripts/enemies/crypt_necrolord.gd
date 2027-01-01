class_name CryptNecrolord
extends EnemyBase

# MID-BOSS — THE CRYPT NECROLORD
# 2-phase arcane duel in the Ossuary Vault. Drops the radiant Sunforged Greatsword!

var current_phase: int = 1
var activated: bool = false
var _summoned: bool = false
var _move_choice: int = 0 # 0=Triple Volley, 1=Soul Nova, 2=Blink Barrage
var _aura_light: OmniLight3D


func _init() -> void:
	enemy_name = "The Crypt Necrolord"
	max_hp = 290.0
	max_poise = 110.0
	move_speed = 2.8
	chase_speed = 3.8
	attack_damage = 19.0
	attack_range = 12.0
	detect_range = 18.0
	windup_time = 0.65
	attack_active_time = 0.42
	recovery_time = 0.90
	gold_min = 95
	gold_max = 120
	potion_drop_chance = 0.0
	hit_radius = 0.95


func _setup_visuals() -> void:
	_setup_model_scene("res://assets/models/characters/Skeleton_Mage.glb", 1.46)
	_attach_to_bone("handslot.r", "res://assets/models/sculta/necrolord_staff.glb", 1.0, Vector3(90, 0, 0), Vector3(0, 0.08, 0.1))
	if model_node:
		var robe_mat := StandardMaterial3D.new()
		robe_mat.albedo_color = Color(0.18, 0.10, 0.28)
		robe_mat.metallic = 0.35
		robe_mat.roughness = 0.45
		robe_mat.emission_enabled = true
		robe_mat.emission = Color(0.42, 0.12, 0.68)
		robe_mat.emission_energy_multiplier = 0.45
		for child in model_node.find_children("*", "MeshInstance3D", true, false):
			var mi := child as MeshInstance3D
			if mi and not mi.name.contains("Eyes") and not mi.name.contains("staff"):
				mi.material_override = robe_mat
		var eyes := model_node.find_child("Skeleton_Mage_Eyes", true, false) as MeshInstance3D
		if eyes:
			var em := StandardMaterial3D.new()
			em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			em.albedo_color = Color(0.85, 0.32, 1.0)
			eyes.material_override = em

	_aura_light = OmniLight3D.new()
	_aura_light.position = Vector3(0.0, 2.0, 0.0)
	_aura_light.light_color = Color(0.75, 0.28, 1.0)
	_aura_light.light_energy = 2.6
	_aura_light.omni_range = 9.0
	_aura_light.shadow_enabled = false
	add_child(_aura_light)

	if hp_bar_root:
		hp_bar_root.visible = false


func activate_miniboss() -> void:
	if activated or ai_state == AIState.DEAD:
		return
	activated = true
	ai_active = true
	ai_state = AIState.CHASE
	AudioManager.play_sfx("boss_roar", 0.18, 1.0)
	AudioManager.play_music("combat", 1.0)
	GameManager.boss_started.emit(enemy_name, max_hp)
	GameManager.boss_health_changed.emit(health.current_hp, max_hp, current_phase)


func _tick_idle(delta: float, player: PlayerController) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
	_play_anim("Idle_Combat")
	if global_position.distance_to(player.global_position) < 14.0 and _has_los_to(player.global_position + Vector3(0.0, 1.0, 0.0)):
		activate_miniboss()


func _tick_chase(delta: float, player: PlayerController) -> void:
	var dist := global_position.distance_to(player.global_position)
	if dist <= attack_range and attack_cooldown_timer <= 0.0:
		_move_choice = 1 if (dist < 4.5 and randf() < 0.65) else (0 if randf() < 0.72 else 2)
		_start_windup(player)
		return
	_play_anim("Walking_A")
	_steer_towards(player.global_position, chase_speed, delta)


func _start_windup(_player: PlayerController) -> void:
	ai_state = AIState.WINDUP
	state_timer = 0.52 if current_phase == 2 else 0.68
	_did_hit_this_swing = false
	_play_anim("Spellcast_Raise")
	if _move_choice == 1:
		VFXManager.spawn_telegraph_ring(global_position, 4.8, state_timer + 0.12, Color(0.78, 0.25, 1.0))


func _start_attack(player: PlayerController) -> void:
	ai_state = AIState.ATTACK
	state_timer = attack_active_time
	_play_anim("Spellcast_Shoot", true)
	var origin := global_position + Vector3(0.0, 1.4, 0.0)
	var base_dir := ((player.global_position + Vector3(0.0, 1.0, 0.0)) - origin).normalized()
	match _move_choice:
		0: # Triple or Quint Arcane Fan Volley
			AudioManager.play_sfx("portal_activate", 0.12, 0.0)
			var angles: Array[float] = [-20.0, -10.0, 0.0, 10.0, 20.0] if current_phase == 2 else [-14.0, 0.0, 14.0]
			for ang: float in angles:
				var d := base_dir.rotated(Vector3.UP, deg_to_rad(ang))
				CombatProjectile.spawn_projectile(
					get_parent(), origin + d * 0.7, d, false, 13.0, attack_damage,
					Color(0.80, 0.25, 1.0), 0.0, player if ang == 0.0 else null, false, false, self
				)
		1: # Soul Nova Ring
			AudioManager.play_sfx("boss_slam", 0.10, 1.5)
			VFXManager.spawn_shockwave_ring(global_position, 5.0, Color(0.78, 0.25, 1.0), 0.52)
			GameManager.request_shake(0.45)
			if global_position.distance_to(player.global_position) <= 4.8:
				player.take_damage(attack_damage * 1.2, global_position, 9.0, self)
		2: # Blink & Blast
			var side := base_dir.rotated(Vector3.UP, deg_to_rad(110.0 if randf() < 0.5 else -110.0))
			var target := global_position + side * 4.5
			var hit := _ray_world(get_world_3d().direct_space_state, origin, target + Vector3(0, 1, 0))
			if hit.is_empty():
				VFXManager.spawn_burst(origin, Color(0.75, 0.25, 1.0), 14, 4.5, 0.15, 0.45)
				global_position = target
			CombatProjectile.spawn_projectile(
				get_parent(), global_position + Vector3(0, 1.4, 0), base_dir, false, 15.0, attack_damage * 1.1,
				Color(0.45, 0.96, 0.72), 1.8, player, false, false, self
			)


func _tick_attack(delta: float, _player: PlayerController) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
	state_timer -= delta
	if state_timer <= 0.0:
		ai_state = AIState.RECOVER
		state_timer = 0.65 if current_phase == 2 else 0.95
		attack_cooldown_timer = 1.05 if current_phase == 2 else 1.45


func _on_damaged(amount: float, source_pos: Vector3, poise_broken: bool) -> void:
	if not activated:
		activate_miniboss()
	super._on_damaged(amount, source_pos, poise_broken)
	if hp_bar_root:
		hp_bar_root.visible = false
	if current_phase == 1 and health.current_hp <= max_hp * 0.52:
		current_phase = 2
		AudioManager.play_sfx("boss_roar", 0.12, 2.0)
		GameManager.toast_requested.emit("The Crypt Necrolord Awakens Soul Surge!", Color(0.85, 0.42, 1.0))
		if _aura_light:
			_aura_light.light_energy = 4.5
		if not _summoned:
			_summoned = true
			for off: Vector3 in [Vector3(-2.6, 0, 1.5), Vector3(2.6, 0, 1.5)]:
				var m := SkeletonWarrior.new()
				m.enemy_name = "Ossuary Guard"
				m.max_hp = 46.0
				get_parent().add_child(m)
				m.global_position = global_position + off
				m.ai_state = AIState.CHASE
	GameManager.boss_health_changed.emit(health.current_hp, max_hp, current_phase)


func _on_died() -> void:
	GameManager.necrolord_defeated_flag = true
	GameManager.boss_health_changed.emit(0.0, max_hp, current_phase)
	GameManager.add_gold(140)
	GameManager.add_consumable("health_potion", 2)
	GameManager.notify_sub_boss_defeated()
	AudioManager.play_sfx("shrine_upgrade", 0.05, 3.0)
	AudioManager.play_music("explore", 1.8)
	super._on_died()
