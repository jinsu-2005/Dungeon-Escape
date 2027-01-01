class_name ObsidianWarden
extends EnemyBase

# FINAL BOSS — THE OBSIDIAN WARDEN
# 3 distinct combat phases:
#   Phase 1 (100% - 66%): Sweeping Cleave & Runic Overhead Slam
#   Phase 2 (65% - 31%):  Adds Warden's Bull Charge & Expanding Ember Shockwave Ring
#   Phase 3 (30% - 0%):   Enraged glowing aura, faster cadence, Triple Slam, summons 2 Skeleton Minions once!

enum BossMove { CLEAVE, RUNIC_SLAM, BULL_CHARGE, EMBER_NOVA }

var current_phase: int = 1
var boss_activated: bool = false
var _selected_move: BossMove = BossMove.CLEAVE
var _charge_dir: Vector3 = Vector3.FORWARD
var _summoned_adds: bool = false
var _aura_light: OmniLight3D


func _init() -> void:
	enemy_name = "The Obsidian Warden"
	max_hp = 460.0
	max_poise = 160.0
	move_speed = 2.6
	chase_speed = 4.4
	attack_damage = 22.0
	attack_range = 3.4
	detect_range = 24.0
	windup_time = 0.72
	attack_active_time = 0.42
	recovery_time = 0.90
	gold_min = 120
	gold_max = 150
	potion_drop_chance = 0.0
	hit_radius = 1.15


func _setup_visuals() -> void:
	_setup_model_scene("res://assets/models/characters/Skeleton_Warrior.glb", 1.65)
	# Apply signature Obsidian & Molten-Ember armor material
	if model_node:
		var obs_mat := StandardMaterial3D.new()
		obs_mat.albedo_color = Color(0.11, 0.10, 0.15)
		obs_mat.metallic = 0.85
		obs_mat.roughness = 0.28
		obs_mat.emission_enabled = true
		obs_mat.emission = Color(0.55, 0.12, 0.05)
		obs_mat.emission_energy_multiplier = 0.35
		for child in model_node.find_children("*", "MeshInstance3D", true, false):
			var mi := child as MeshInstance3D
			if mi and not mi.name.contains("Eyes"):
				mi.material_override = obs_mat
		var eyes := model_node.find_child("Skeleton_Warrior_Eyes", true, false) as MeshInstance3D
		if eyes:
			var eye_mat := StandardMaterial3D.new()
			eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			eye_mat.albedo_color = Color(1.0, 0.30, 0.10)
			eye_mat.emission_enabled = true
			eye_mat.emission = Color(1.0, 0.25, 0.05)
			eye_mat.emission_energy_multiplier = 3.0
			eyes.material_override = eye_mat

	# Attach bespoke Sculta Runic Crown & Colossal Runic Greathammer!
	_attach_to_bone("head", "res://assets/models/sculta/warden_crown.glb", 1.05, Vector3(0, 0, 0), Vector3(0, 0.38, 0))
	_attach_to_bone("handslot.r", "res://assets/models/sculta/warden_greathammer.glb", 0.95, Vector3(85, 0, 0), Vector3(0, 0.05, 0.12))

	_aura_light = OmniLight3D.new()
	_aura_light.position = Vector3(0.0, 2.2, 0.0)
	_aura_light.light_color = Color(1.0, 0.32, 0.12)
	_aura_light.light_energy = 2.4
	_aura_light.omni_range = 10.0
	_aura_light.shadow_enabled = false
	add_child(_aura_light)

	# Boss uses the dedicated HUD Boss Health Bar instead of small overhead bar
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
	GameManager.request_shake(0.55)


func _tick_idle(delta: float, player: PlayerController) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
	_play_anim("Idle_Combat")
	if global_position.distance_to(player.global_position) < 16.5 and _has_los_to(player.global_position + Vector3(0.0, 1.0, 0.0)):
		activate_boss()


func _tick_chase(delta: float, player: PlayerController) -> void:
	var dist := global_position.distance_to(player.global_position)
	# Allow mid-range Bull Charge in Phase 2/3!
	if current_phase >= 2 and dist > 5.5 and dist < 13.5 and attack_cooldown_timer <= 0.0 and randf() < 0.04:
		_selected_move = BossMove.BULL_CHARGE
		_start_windup(player)
		return
	if dist <= attack_range and attack_cooldown_timer <= 0.0:
		_pick_close_move()
		_start_windup(player)
		return
	_play_anim("Running_A")
	var spd := chase_speed * (1.22 if current_phase == 3 else (1.10 if current_phase == 2 else 1.0))
	_steer_towards(player.global_position, spd, delta)


func _pick_close_move() -> void:
	var roll := randf()
	if current_phase == 1:
		_selected_move = BossMove.RUNIC_SLAM if roll < 0.48 else BossMove.CLEAVE
	elif current_phase == 2:
		if roll < 0.35:
			_selected_move = BossMove.EMBER_NOVA
		elif roll < 0.70:
			_selected_move = BossMove.RUNIC_SLAM
		else:
			_selected_move = BossMove.CLEAVE
	else:
		if roll < 0.42:
			_selected_move = BossMove.EMBER_NOVA
		elif roll < 0.75:
			_selected_move = BossMove.RUNIC_SLAM
		else:
			_selected_move = BossMove.CLEAVE


func _start_windup(player: PlayerController) -> void:
	ai_state = AIState.WINDUP
	_did_hit_this_swing = false
	var speed_mult := 0.78 if current_phase == 3 else (0.90 if current_phase == 2 else 1.0)
	match _selected_move:
		BossMove.CLEAVE:
			state_timer = 0.58 * speed_mult
			_play_anim("2H_Melee_Idle")
		BossMove.RUNIC_SLAM:
			state_timer = 0.85 * speed_mult
			_play_anim("Taunt")
			var fwd := (player.global_position - global_position).normalized()
			VFXManager.spawn_telegraph_ring(global_position + Vector3(fwd.x, 0.0, fwd.z) * 2.2, 3.8, state_timer + 0.15, Color(1.0, 0.25, 0.08))
		BossMove.BULL_CHARGE:
			state_timer = 0.80 * speed_mult
			_play_anim("Taunt_Longer")
			AudioManager.play_sfx("boss_roar", 0.08, 1.0)
			var to_p := player.global_position - global_position
			to_p.y = 0.0
			_charge_dir = to_p.normalized() if to_p.length() > 0.1 else Vector3.FORWARD
			VFXManager.spawn_telegraph_ring(player.global_position, 2.2, state_timer, Color(1.0, 0.45, 0.12))
		BossMove.EMBER_NOVA:
			state_timer = 0.95 * speed_mult
			_play_anim("Spellcast_Raise")
			VFXManager.spawn_telegraph_ring(global_position, 5.4, state_timer + 0.15, Color(1.0, 0.18, 0.08))


func _start_attack(_player: PlayerController) -> void:
	ai_state = AIState.ATTACK
	match _selected_move:
		BossMove.CLEAVE:
			state_timer = 0.36
			_play_anim("2H_Melee_Attack_Spin", true)
			AudioManager.play_sfx("swing_heavy", 0.06, 2.0)
		BossMove.RUNIC_SLAM:
			state_timer = 0.42
			_play_anim("2H_Melee_Attack_Chop", true)
			AudioManager.play_sfx("swing_heavy", 0.05, 2.5)
		BossMove.BULL_CHARGE:
			state_timer = 0.72
			_play_anim("Running_A", true)
			AudioManager.play_sfx("boss_slam", 0.10, 1.0)
		BossMove.EMBER_NOVA:
			state_timer = 0.48
			_play_anim("2H_Melee_Attack_Chop", true)
			AudioManager.play_sfx("boss_roar", 0.06, 2.0)


func _tick_attack(delta: float, player: PlayerController) -> void:
	state_timer -= delta
	match _selected_move:
		BossMove.CLEAVE:
			velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)
			if not _did_hit_this_swing and state_timer <= 0.22:
				_check_melee_hit_player(player, 3.85, attack_damage, 7.5)
		BossMove.RUNIC_SLAM:
			velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
			if not _did_hit_this_swing and state_timer <= 0.22:
				_did_hit_this_swing = true
				var fwd := Vector3(sin(model_pivot.rotation.y), 0.0, cos(model_pivot.rotation.y))
				var impact := global_position + fwd * 2.2
				VFXManager.spawn_shockwave_ring(impact, 4.1, Color(1.0, 0.28, 0.08), 0.50)
				AudioManager.play_sfx("boss_slam", 0.06, 3.0)
				GameManager.request_shake(0.65)
				if player.global_position.distance_to(impact) <= 4.0:
					player.take_damage(attack_damage * 1.35, impact, 10.0, self)
		BossMove.BULL_CHARGE:
			velocity.x = _charge_dir.x * 13.5
			velocity.z = _charge_dir.z * 13.5
			model_pivot.rotation.y = atan2(_charge_dir.x, _charge_dir.z)
			if not _did_hit_this_swing and global_position.distance_to(player.global_position) <= 2.3:
				_did_hit_this_swing = true
				player.take_damage(attack_damage * 1.25, global_position, 11.0, self)
				GameManager.request_shake(0.55)
		BossMove.EMBER_NOVA:
			velocity.x = 0.0
			velocity.z = 0.0
			if not _did_hit_this_swing and state_timer <= 0.25:
				_did_hit_this_swing = true
				VFXManager.spawn_shockwave_ring(global_position, 5.8, Color(1.0, 0.20, 0.05), 0.60)
				AudioManager.play_sfx("boss_slam", 0.04, 3.5)
				GameManager.request_shake(0.75)
				var d := global_position.distance_to(player.global_position)
				if d <= 5.5 and player.global_position.y < global_position.y + 1.15:
					player.take_damage(attack_damage * 1.40, global_position, 11.5, self)

	if state_timer <= 0.0:
		ai_state = AIState.RECOVER
		state_timer = 0.65 if current_phase == 3 else 0.95
		attack_cooldown_timer = 0.65 if current_phase == 3 else 1.05


func _on_damaged(amount: float, source_pos: Vector3, poise_broken: bool) -> void:
	if not boss_activated:
		activate_boss()
	super._on_damaged(amount, source_pos, poise_broken)
	if hp_bar_root:
		hp_bar_root.visible = false
	_check_phase_transition()
	GameManager.boss_health_changed.emit(health.current_hp, max_hp, current_phase)


func _check_phase_transition() -> void:
	var ratio := health.current_hp / maxf(1.0, max_hp)
	if current_phase == 1 and ratio <= 0.65:
		current_phase = 2
		AudioManager.play_sfx("boss_roar", 0.04, 3.0)
		VFXManager.spawn_shockwave_ring(global_position, 6.2, Color(1.0, 0.35, 0.08), 0.65)
		GameManager.request_shake(0.75)
		GameManager.toast_requested.emit("The Obsidian Warden enters Phase II — Molten Fury!", Color(1.0, 0.45, 0.15))
		if _aura_light:
			_aura_light.light_energy = 3.8
	elif current_phase == 2 and ratio <= 0.32:
		current_phase = 3
		AudioManager.play_sfx("boss_roar", 0.03, 4.0)
		VFXManager.spawn_shockwave_ring(global_position, 7.2, Color(1.0, 0.14, 0.05), 0.70)
		GameManager.request_shake(0.90)
		GameManager.toast_requested.emit("Phase III — The Warden Summons the Fallen!", Color(1.0, 0.25, 0.18))
		if _aura_light:
			_aura_light.light_energy = 5.2
			_aura_light.light_color = Color(1.0, 0.15, 0.08)
		if not _summoned_adds:
			_summoned_adds = true
			_summon_minions()


func _summon_minions() -> void:
	for offset: Vector3 in [Vector3(-3.5, 0.0, 2.0), Vector3(3.5, 0.0, 2.0)]:
		var minion := SkeletonWarrior.new()
		minion.enemy_name = "Warden's Thrall"
		minion.max_hp = 42.0
		minion.attack_damage = 10.0
		get_parent().add_child(minion)
		minion.global_position = global_position + offset
		minion.ai_state = AIState.CHASE
		VFXManager.spawn_burst(minion.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.25, 0.12), 14, 4.5, 0.14, 0.5)


func _on_died() -> void:
	GameManager.boss_defeated_flag = true
	GameManager.boss_health_changed.emit(0.0, max_hp, current_phase)
	GameManager.add_key("escape_sigil", "Warden's Escape Sigil")
	GameManager.boss_defeated.emit()
	GameManager.toast_requested.emit("THE OBSIDIAN WARDEN HAS FALLEN! Enter the Escape Portal!", Color(0.45, 0.95, 1.0))
	VFXManager.spawn_shockwave_ring(global_position, 8.0, Color(0.35, 0.92, 1.0), 0.90)
	AudioManager.play_sfx("portal_activate", 0.05, 3.0)
	AudioManager.play_music("explore", 2.0)
	super._on_died()
