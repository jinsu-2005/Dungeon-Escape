class_name BlightedMatriarch
extends EnemyBase

# ACT VI BOSS — THE BLIGHTED MATRIARCH
# 3-Phase Sovereign Alchemist of the Blighted Mire:
#   Phase 1 (100% - 67%): Toxic Flask Volley & Mire Geyser Eruptions
#   Phase 2 (66% - 34%):  Conjures 2 healing Sculta Plague Cauldrons + Venomous Miasma Nova
#   Phase 3 (33% - 0%):   Conjures 3 Plague Cauldrons + Quint-Venom Barrage & Rapid Geysers
# Drops: Venomfang Cleaver & Mire Shield ("venomfang_cleaver") + Mire Crown Key ("mire_crown_key")

enum MireMove { VENOM_VOLLEY, MIRE_GEYSER, MIASMA_NOVA }

var current_phase: int = 1
var boss_activated: bool = false
var _selected_move: MireMove = MireMove.VENOM_VOLLEY
var _active_cauldrons: Array[PlagueCauldron] = []
var _phase2_cast: bool = false
var _phase3_cast: bool = false
var _aura_light: OmniLight3D


func _init() -> void:
	species_id = "blighted_matriarch"
	enemy_name = "The Blighted Matriarch"
	is_boss_enemy = true
	max_hp = 520.0
	max_poise = 160.0
	move_speed = 2.9
	chase_speed = 4.3
	attack_damage = 24.0
	attack_range = 14.0
	detect_range = 24.0
	windup_time = 0.64
	attack_active_time = 0.42
	recovery_time = 0.86
	gold_min = 165
	gold_max = 210
	potion_drop_chance = 0.0
	hit_radius = 1.08


func _setup_visuals() -> void:
	_setup_model_scene("res://assets/models/characters/Mage.glb", 1.62)
	_attach_to_bone("head", "res://assets/models/sculta/warden_crown.glb", 1.0, Vector3.ZERO, Vector3(0.0, 0.36, 0.0))
	_attach_to_bone("handslot.r", "res://assets/models/sculta/necrolord_staff.glb", 1.02, Vector3(88.0, 0.0, 0.0), Vector3(0.0, 0.06, 0.10))

	if model_node:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.14, 0.38, 0.18)
		mat.metallic = 0.45
		mat.roughness = 0.28
		mat.emission_enabled = true
		mat.emission = Color(0.24, 0.92, 0.28)
		mat.emission_energy_multiplier = 0.65
		for child in model_node.find_children("*", "MeshInstance3D", true, false):
			var mi := child as MeshInstance3D
			if mi and not mi.name.to_lower().contains("staff"):
				mi.material_override = mat

	if status != null:
		status.set_resistance("poison", 0.90)

	_aura_light = OmniLight3D.new()
	_aura_light.position = Vector3(0.0, 2.2, 0.0)
	_aura_light.light_color = Color(0.32, 0.96, 0.36)
	_aura_light.light_energy = 3.0
	_aura_light.omni_range = 12.0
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
	AudioManager.play_sfx("boss_roar", 0.08, 2.0)
	AudioManager.play_music("boss", 1.0)
	GameManager.boss_started.emit(enemy_name, max_hp)
	GameManager.boss_health_changed.emit(health.current_hp, max_hp, current_phase)
	GameManager.request_shake(0.52)


func _count_alive_cauldrons() -> int:
	var kept: Array[PlagueCauldron] = []
	for c in _active_cauldrons:
		if is_instance_valid(c) and c.is_inside_tree():
			kept.append(c)
	_active_cauldrons = kept
	return _active_cauldrons.size()


func _physics_process(delta: float) -> void:
	var alive_c := _count_alive_cauldrons()
	if alive_c > 0 and boss_activated and ai_state != AIState.DEAD:
		var heal_amt := float(alive_c) * 6.5 * delta
		if health.current_hp < health.max_hp:
			health.current_hp = minf(health.max_hp, health.current_hp + heal_amt)
			GameManager.boss_health_changed.emit(health.current_hp, health.max_hp, current_phase)
	super._physics_process(delta)


func _tick_idle(delta: float, player: PlayerController) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
	_play_anim("Idle")
	if global_position.distance_to(player.global_position) < 16.5:
		activate_boss()


func _tick_chase(delta: float, player: PlayerController) -> void:
	var dist := global_position.distance_to(player.global_position)
	if dist <= attack_range and attack_cooldown_timer <= 0.0:
		var roll := randf()
		if dist < 5.2 and current_phase >= 2 and roll < 0.52:
			_selected_move = MireMove.MIASMA_NOVA
		elif roll < 0.44:
			_selected_move = MireMove.MIRE_GEYSER
		else:
			_selected_move = MireMove.VENOM_VOLLEY
		_start_windup(player)
		return
	_play_anim("Walking_A")
	_steer_towards(player.global_position, chase_speed, delta)


func _start_windup(player: PlayerController) -> void:
	ai_state = AIState.WINDUP
	_did_hit_this_swing = false
	var cadence := 0.80 if current_phase == 3 else (0.90 if current_phase == 2 else 1.0)
	match _selected_move:
		MireMove.VENOM_VOLLEY:
			state_timer = 0.56 * cadence
			_play_anim("Spellcast_Raise")
		MireMove.MIRE_GEYSER:
			state_timer = 0.70 * cadence
			_play_anim("Spellcast_Raise")
			var target_pos := player.global_position
			VFXManager.spawn_telegraph_ring(target_pos, 2.9, 0.82, Color(0.32, 0.96, 0.34))
			get_tree().create_timer(0.82, false, false, false).timeout.connect(func() -> void:
				if not is_instance_valid(self) or ai_state == AIState.DEAD or not is_instance_valid(player):
					return
				VFXManager.spawn_shockwave_ring(target_pos, 3.0, Color(0.32, 0.96, 0.34), 0.45)
				VFXManager.spawn_burst(target_pos + Vector3(0.0, 0.8, 0.0), Color(0.42, 0.98, 0.36), 22, 6.2, 0.14, 0.46)
				AudioManager.play_sfx("boss_slam", 0.14, 1.0)
				if player.global_position.distance_to(target_pos) <= 2.85:
					player.take_damage(attack_damage * 1.18, target_pos, 7.5, self)
					if player.status != null:
						player.status.apply_status("poison", 18.0, -1.0, 2, false)
			)
		MireMove.MIASMA_NOVA:
			state_timer = 0.84 * cadence
			_play_anim("Spellcast_Long")
			VFXManager.spawn_telegraph_ring(global_position, 5.8, state_timer + 0.12, Color(0.34, 0.96, 0.34))


func _start_attack(player: PlayerController) -> void:
	ai_state = AIState.ATTACK
	state_timer = attack_active_time
	_play_anim("Spellcast_Shoot", true)
	match _selected_move:
		MireMove.VENOM_VOLLEY:
			AudioManager.play_sfx("portal_activate", 0.12, 1.5)
			var origin := global_position + Vector3(0.0, 1.45, 0.0)
			var base_dir := ((player.global_position + Vector3(0.0, 1.0, 0.0)) - origin).normalized()
			var angles: Array[float] = [-24.0, -12.0, 0.0, 12.0, 24.0] if current_phase >= 2 else [-14.0, 0.0, 14.0]
			for ang: float in angles:
				var d := base_dir.rotated(Vector3.UP, deg_to_rad(ang))
				var proj := CombatProjectile.spawn_projectile(
					get_parent(), origin + d * 0.75, d, false, 15.0, attack_damage,
					Color(0.32, 0.98, 0.34), 1.9, null, false, true, self
				)
				proj.configure_elemental("poison", 0.95, 17.0, 0)
		MireMove.MIRE_GEYSER:
			AudioManager.play_sfx("portal_activate", 0.12, 0.5)
		MireMove.MIASMA_NOVA:
			AudioManager.play_sfx("boss_slam", 0.08, 2.0)
			VFXManager.spawn_shockwave_ring(global_position, 6.0, Color(0.34, 0.98, 0.36), 0.56)
			GameManager.request_shake(0.65)
			if global_position.distance_to(player.global_position) <= 5.8:
				player.take_damage(attack_damage * 1.35, global_position, 10.5, self)
				if player.status != null:
					player.status.apply_status("poison", 20.0, -1.0, 3, false)


func _tick_attack(delta: float, _player: PlayerController) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
	state_timer -= delta
	if state_timer <= 0.0:
		ai_state = AIState.RECOVER
		state_timer = 0.65 if current_phase == 3 else 0.88
		attack_cooldown_timer = 0.78 if current_phase == 3 else 1.12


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
			_summon_cauldrons(2)
	elif current_phase == 2 and ratio <= 0.33:
		current_phase = 3
		if not _phase3_cast:
			_phase3_cast = true
			_summon_cauldrons(3)
	GameManager.boss_health_changed.emit(health.current_hp, health.max_hp, current_phase)


func _summon_cauldrons(count: int) -> void:
	AudioManager.play_sfx("boss_roar", 0.06, 2.5)
	GameManager.request_shake(0.55)
	GameManager.toast_requested.emit("Phase %d: The Matriarch conjures %d Healing Plague Cauldrons — Smash them!" % [current_phase, count], Color(0.38, 0.98, 0.40))
	var host := get_parent()
	if host == null:
		return
	for i in range(count):
		var angle := float(i) * (TAU / float(count)) + 0.5
		var spawn_pos := global_position + Vector3(cos(angle) * 4.8, 0.0, sin(angle) * 4.8)
		var c := PlagueCauldron.new()
		c.is_boss_totem = true
		c.max_hp = 55.0
		c.position = spawn_pos
		host.add_child(c)
		_active_cauldrons.append(c)
		VFXManager.spawn_shockwave_ring(spawn_pos, 2.4, Color(0.32, 0.98, 0.34), 0.38)


func _on_died() -> void:
	for c in _active_cauldrons:
		if is_instance_valid(c):
			c.queue_free()
	_active_cauldrons.clear()

	GameManager.matriarch_defeated_flag = true
	GameManager.boss_health_changed.emit(0.0, health.max_hp, current_phase)
	GameManager.boss_defeated.emit()
	if GameManager.game_mode == "campaign":
		GameManager.unlock_weapon("venomfang_cleaver")
		GameManager.add_key("mire_crown_key", "Mire Crown Key")
		GameManager.grant_armor("blighted_helm", true)
		GameManager.grant_rune("venom", "epic")
		AudioManager.play_music("explore", 1.5)
		GameManager.toast_requested.emit("THE BLIGHTED MATRIARCH PURIFIED! Claimed Venomfang Cleaver!", Color(0.38, 0.98, 0.42))
	super._on_died()
