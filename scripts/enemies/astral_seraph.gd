class_name AstralSeraph
extends EnemyBase

# ACT VII BOSS — THE ASTRAL SERAPH
# 3-Phase Celestial Guardian wearing Sculta seraph_wings.glb & wielding astral_greatspear.glb:
#   Phase 1 (100% - 67%): Radiant Spear Lunge & Celestial Orb Fan
#   Phase 2 (66% - 34%):  Starfall Meteor Telegraphs (3 pillars) + Summons 1 Astral Sentinel
#   Phase 3 (33% - 0%):   Supernova Radiance Burst + 5-Pillar Starfall + Summons 2 Astral Sentinels
# Drops: Starlight Astral Greatspear ("astral_greatspear") + Starlight Sigil ("starlight_sigil")

enum SeraphMove { SPEAR_LUNGE, STARFALL_RAIN, RADIANCE_NOVA }

var current_phase: int = 1
var boss_activated: bool = false
var _selected_move: SeraphMove = SeraphMove.SPEAR_LUNGE
var _phase2_cast: bool = false
var _phase3_cast: bool = false
var _aura_light: OmniLight3D
var _hover_t: float = 0.0


func _init() -> void:
	species_id = "astral_seraph"
	enemy_name = "The Astral Seraph"
	is_boss_enemy = true
	max_hp = 620.0
	max_poise = 185.0
	move_speed = 3.4
	chase_speed = 5.2
	attack_damage = 28.0
	attack_range = 14.5
	detect_range = 26.0
	windup_time = 0.58
	attack_active_time = 0.44
	recovery_time = 0.78
	gold_min = 210
	gold_max = 260
	potion_drop_chance = 0.0
	hit_radius = 1.12


func _setup_visuals() -> void:
	_setup_model_scene("res://assets/models/characters/Knight.glb", 1.56)
	_attach_to_bone("handslot.r", "res://assets/models/sculta/astral_greatspear.glb", 1.10, Vector3(88.0, 0.0, 0.0), Vector3(0.0, 0.0, -0.65))
	_attach_to_bone("chest", "res://assets/models/sculta/seraph_wings.glb", 1.15, Vector3(0.0, 180.0, 0.0), Vector3(0.0, 0.25, -0.25))
	_attach_to_bone("head", "res://assets/models/sculta/warden_crown.glb", 1.05, Vector3.ZERO, Vector3(0.0, 0.34, 0.0))

	if model_node:
		for n_name: String in ["1H_Sword", "1H_Sword_Offhand", "2H_Sword", "Badge_Shield", "Rectangle_Shield", "Round_Shield", "Spike_Shield"]:
			var n := model_node.find_child(n_name, true, false) as Node3D
			if n:
				n.visible = false
		var seraph_mat := StandardMaterial3D.new()
		seraph_mat.albedo_color = Color(0.98, 0.90, 0.62)
		seraph_mat.metallic = 0.94
		seraph_mat.roughness = 0.16
		seraph_mat.emission_enabled = true
		seraph_mat.emission = Color(0.56, 0.88, 1.0)
		seraph_mat.emission_energy_multiplier = 0.60
		for child in model_node.find_children("*", "MeshInstance3D", true, false):
			var mi := child as MeshInstance3D
			if mi and not mi.name.to_lower().contains("spear") and not mi.name.to_lower().contains("wing"):
				mi.material_override = seraph_mat

	_aura_light = OmniLight3D.new()
	_aura_light.position = Vector3(0.0, 2.5, 0.0)
	_aura_light.light_color = Color(0.68, 0.88, 1.0)
	_aura_light.light_energy = 3.6
	_aura_light.omni_range = 14.0
	_aura_light.shadow_enabled = false
	add_child(_aura_light)

	if hp_bar_root:
		hp_bar_root.visible = false


func activate_boss() -> void:
	if boss_activated or ai_state == AIState.DEAD:
		return
	boss_activated = true
	ai_active = true
	ai_state = AIState.CHASE
	AudioManager.play_sfx("boss_roar", 0.05, 3.0)
	AudioManager.play_music("boss", 1.0)
	GameManager.boss_started.emit(enemy_name, max_hp)
	GameManager.boss_health_changed.emit(health.current_hp, max_hp, current_phase)
	GameManager.request_shake(0.58)


func _physics_process(delta: float) -> void:
	_hover_t += delta * 2.8
	if model_pivot != null and ai_state != AIState.DEAD:
		model_pivot.position.y = 0.25 + sin(_hover_t) * 0.14
	super._physics_process(delta)


func _tick_idle(delta: float, player: PlayerController) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
	_play_anim("Idle")
	if global_position.distance_to(player.global_position) < 18.0:
		activate_boss()


func _tick_chase(delta: float, player: PlayerController) -> void:
	var dist := global_position.distance_to(player.global_position)
	if dist <= attack_range and attack_cooldown_timer <= 0.0:
		var roll := randf()
		if dist < 5.6 and current_phase >= 2 and roll < 0.50:
			_selected_move = SeraphMove.RADIANCE_NOVA
		elif roll < 0.48:
			_selected_move = SeraphMove.STARFALL_RAIN
		else:
			_selected_move = SeraphMove.SPEAR_LUNGE
		_start_windup(player)
		return
	_play_anim("Running_A")
	_steer_towards(player.global_position, chase_speed, delta)


func _start_windup(player: PlayerController) -> void:
	ai_state = AIState.WINDUP
	_did_hit_this_swing = false
	var cadence := 0.78 if current_phase == 3 else (0.88 if current_phase == 2 else 1.0)
	match _selected_move:
		SeraphMove.SPEAR_LUNGE:
			state_timer = 0.52 * cadence
			_play_anim("2H_Melee_Attack_Slice")
		SeraphMove.STARFALL_RAIN:
			state_timer = 0.72 * cadence
			_play_anim("Spellcast_Raise")
			var pillars := 5 if current_phase == 3 else (3 if current_phase == 2 else 2)
			for i in range(pillars):
				var offset := Vector3.ZERO if i == 0 else Vector3(randf_range(-4.5, 4.5), 0.0, randf_range(-4.5, 4.5))
				var tpos := player.global_position + offset
				VFXManager.spawn_telegraph_ring(tpos, 2.6, 0.85, Color(0.64, 0.88, 1.0))
				get_tree().create_timer(0.85, false, false, false).timeout.connect(func() -> void:
					if not is_instance_valid(self) or ai_state == AIState.DEAD or not is_instance_valid(player):
						return
					VFXManager.spawn_shockwave_ring(tpos, 2.8, Color(1.0, 0.88, 0.42), 0.44)
					VFXManager.spawn_burst(tpos + Vector3(0.0, 1.2, 0.0), Color(0.66, 0.92, 1.0), 20, 6.8, 0.14, 0.46)
					AudioManager.play_sfx("portal_activate", 0.12, 2.5)
					if player.global_position.distance_to(tpos) <= 2.65:
						player.take_damage(attack_damage * 1.15, tpos, 7.5, self)
						if player.status != null:
							player.status.apply_status("electrocuted", 18.0, 4.0, 1, false)
				)
		SeraphMove.RADIANCE_NOVA:
			state_timer = 0.82 * cadence
			_play_anim("Spellcast_Long")
			VFXManager.spawn_telegraph_ring(global_position, 6.4, state_timer + 0.12, Color(1.0, 0.86, 0.36))


func _start_attack(player: PlayerController) -> void:
	ai_state = AIState.ATTACK
	state_timer = attack_active_time
	match _selected_move:
		SeraphMove.SPEAR_LUNGE:
			_play_anim("2H_Melee_Attack_Spin", true)
			AudioManager.play_sfx("swing_heavy", 0.08, 2.0)
			var origin := global_position + Vector3(0.0, 1.45, 0.0)
			var base_dir := ((player.global_position + Vector3(0.0, 1.0, 0.0)) - origin).normalized()
			var angles: Array[float] = [-20.0, -10.0, 0.0, 10.0, 20.0] if current_phase >= 2 else [-12.0, 0.0, 12.0]
			for ang: float in angles:
				var d := base_dir.rotated(Vector3.UP, deg_to_rad(ang))
				var proj := CombatProjectile.spawn_projectile(
					get_parent(), origin + d * 0.85, d, false, 18.0, attack_damage,
					Color(0.64, 0.90, 1.0), 0.0, null, true, false, self
				)
				proj.configure_elemental("electrocuted", 0.90, 17.0, 0)
		SeraphMove.STARFALL_RAIN:
			_play_anim("Spellcast_Shoot", true)
			AudioManager.play_sfx("portal_activate", 0.10, 2.0)
		SeraphMove.RADIANCE_NOVA:
			_play_anim("Spellcast_Shoot", true)
			AudioManager.play_sfx("boss_slam", 0.06, 3.0)
			VFXManager.spawn_shockwave_ring(global_position, 6.6, Color(1.0, 0.86, 0.36), 0.60)
			GameManager.request_shake(0.70)
			if global_position.distance_to(player.global_position) <= 6.4:
				player.take_damage(attack_damage * 1.42, global_position, 11.5, self)
				if player.status != null:
					player.status.apply_status("electrocuted", 20.0, 4.5, 2, false)


func _tick_attack(delta: float, player: PlayerController) -> void:
	if _selected_move == SeraphMove.SPEAR_LUNGE and state_timer > attack_active_time * 0.35:
		var fwd := Vector3(sin(model_pivot.rotation.y), 0.0, cos(model_pivot.rotation.y))
		velocity.x = fwd.x * 9.5
		velocity.z = fwd.z * 9.5
		if not _did_hit_this_swing and global_position.distance_to(player.global_position) <= 3.6:
			_did_hit_this_swing = true
			player.take_damage(attack_damage * 1.1, global_position, 8.5, self)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
	state_timer -= delta
	if state_timer <= 0.0:
		ai_state = AIState.RECOVER
		state_timer = 0.62 if current_phase == 3 else 0.84
		attack_cooldown_timer = 0.72 if current_phase == 3 else 1.05


func _on_damaged(amount: float, source_pos: Vector3, poise_broken: bool) -> void:
	if not boss_activated:
		activate_boss()
	super._on_damaged(amount, source_pos, poise_broken)
	if hp_bar_root:
		hp_bar_root.visible = false
	var ratio := health.current_hp / maxf(1.0, health.max_hp)
	if current_phase == 1 and ratio <= 0.66:
		current_phase = 2
		if not _phase2_cast:
			_phase2_cast = true
			_summon_sentinels(1)
	elif current_phase == 2 and ratio <= 0.33:
		current_phase = 3
		if not _phase3_cast:
			_phase3_cast = true
			_summon_sentinels(2)
	GameManager.boss_health_changed.emit(health.current_hp, health.max_hp, current_phase)


func _summon_sentinels(count: int) -> void:
	AudioManager.play_sfx("boss_roar", 0.05, 3.0)
	GameManager.request_shake(0.55)
	GameManager.toast_requested.emit("Phase %d: The Astral Seraph calls %d Celestial Sentinel(s)!" % [current_phase, count], Color(0.72, 0.88, 1.0))
	var host := get_parent()
	if host == null:
		return
	for i in range(count):
		var off := Vector3(-4.2 if i == 0 else 4.2, 0.1, 2.5)
		var s := AstralSentinel.new()
		s.max_hp = 92.0
		s.position = global_position + off
		host.add_child(s)
		s.ai_active = true
		VFXManager.spawn_skill_burst(s.position, Color(0.64, 0.88, 1.0), 2.5)


func _on_died() -> void:
	GameManager.astral_seraph_defeated_flag = true
	GameManager.boss_health_changed.emit(0.0, health.max_hp, current_phase)
	GameManager.boss_defeated.emit()
	if GameManager.game_mode == "campaign":
		GameManager.unlock_weapon("astral_greatspear")
		GameManager.add_key("starlight_sigil", "Starlight Sigil")
		GameManager.grant_armor("seraph_helm", true)
		GameManager.grant_rune("thunder", "mythic")
		AudioManager.play_music("explore", 1.5)
		GameManager.toast_requested.emit("THE ASTRAL SERAPH CONQUERED! Claimed Starlight Astral Greatspear!", Color(1.0, 0.88, 0.36))
	super._on_died()
