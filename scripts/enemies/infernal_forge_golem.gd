class_name InfernalForgeGolem
extends EnemyBase

# ACT V BOSS — THE INFERNAL FORGE GOLEM
# Colossal 3-Phase Dwarven Furnace Automaton wielding Sculta forge_golem_core.glb!
#   Phase 1 (100% - 66%): Anvil Quake Slam & Molten Slag Wave
#   Phase 2 (65% - 33%):  Ignites Superheated Carapace (cooled by Frostbite!) + Furnace Overdrive Charge
#   Phase 3 (32% - 0%):   Triple Slag Barrage + Summons 2 Foundry Cinder Thralls
# Drops: Vulcan's Mythic Anvil Maul ("vulcan_maul") + Abyssal Core Key ("abyssal_core_key")

enum GolemMove { ANVIL_QUAKE, SLAG_WAVE, OVERDRIVE_CHARGE }

var current_phase: int = 1
var boss_activated: bool = false
var _selected_move: GolemMove = GolemMove.ANVIL_QUAKE
var _charge_dir: Vector3 = Vector3.FORWARD
var _summoned_thralls: bool = false
var _aura_light: OmniLight3D


func _init() -> void:
	species_id = "infernal_forge_golem"
	enemy_name = "The Infernal Forge Golem"
	is_boss_enemy = true
	max_hp = 510.0
	max_poise = 180.0
	move_speed = 2.4
	chase_speed = 4.1
	attack_damage = 25.0
	attack_range = 3.6
	detect_range = 24.0
	windup_time = 0.78
	attack_active_time = 0.44
	recovery_time = 0.94
	gold_min = 155
	gold_max = 195
	potion_drop_chance = 0.0
	hit_radius = 1.20


func _setup_visuals() -> void:
	_setup_model_scene("res://assets/models/characters/Skeleton_Warrior.glb", 1.78)
	_attach_to_bone("handslot.r", "res://assets/models/sculta/forge_golem_core.glb", 1.02, Vector3(86.0, 0.0, 0.0), Vector3(0.0, 0.06, 0.12))

	if model_node:
		var steel_mat := StandardMaterial3D.new()
		steel_mat.albedo_color = Color(0.16, 0.13, 0.14)
		steel_mat.metallic = 0.92
		steel_mat.roughness = 0.24
		steel_mat.emission_enabled = true
		steel_mat.emission = Color(1.0, 0.36, 0.05)
		steel_mat.emission_energy_multiplier = 0.60
		for child in model_node.find_children("*", "MeshInstance3D", true, false):
			var mi := child as MeshInstance3D
			if mi and not mi.name.contains("maul") and not mi.name.contains("Eyes"):
				mi.material_override = steel_mat
		var eyes := model_node.find_child("Skeleton_Warrior_Eyes", true, false) as MeshInstance3D
		if eyes:
			var em := StandardMaterial3D.new()
			em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			em.albedo_color = Color(1.0, 0.55, 0.10)
			eyes.material_override = em

	_aura_light = OmniLight3D.new()
	_aura_light.position = Vector3(0.0, 2.3, 0.0)
	_aura_light.light_color = Color(1.0, 0.42, 0.10)
	_aura_light.light_energy = 2.9
	_aura_light.omni_range = 11.5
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
	AudioManager.play_sfx("boss_roar", 0.04, 2.0)
	AudioManager.play_music("boss", 1.0)
	GameManager.boss_started.emit(enemy_name, health.max_hp)
	GameManager.boss_health_changed.emit(health.current_hp, health.max_hp, current_phase)
	GameManager.request_shake(0.60)


func _physics_process(delta: float) -> void:
	# Elemental Counterplay: Frostbite quenches Superheated Carapace!
	if status != null and status.has_status(StatusComponent.STATUS_SUPERHEATED) and status.has_status(StatusComponent.STATUS_FROSTBITE):
		status._active.erase(StatusComponent.STATUS_SUPERHEATED)
		GameManager.toast_requested.emit("Frostbite Quenched the Golem's Superheated Armor!", Color(0.45, 0.94, 1.0))
		apply_stagger(1.5)
	super._physics_process(delta)


func _tick_idle(delta: float, player: PlayerController) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
	_play_anim("Idle_Combat")
	if global_position.distance_to(player.global_position) < 16.5 and _has_los_to(player.global_position + Vector3(0.0, 1.0, 0.0)):
		activate_boss()


func _tick_chase(delta: float, player: PlayerController) -> void:
	var dist := global_position.distance_to(player.global_position)
	if dist > 5.0 and dist < 14.0 and attack_cooldown_timer <= 0.0 and randf() < 0.055:
		_selected_move = GolemMove.OVERDRIVE_CHARGE if (current_phase >= 2 and randf() < 0.5) else GolemMove.SLAG_WAVE
		_start_windup(player)
		return
	if dist <= attack_range and attack_cooldown_timer <= 0.0:
		_selected_move = GolemMove.SLAG_WAVE if randf() < 0.36 else GolemMove.ANVIL_QUAKE
		_start_windup(player)
		return
	_play_anim("Running_A")
	var spd := chase_speed * (1.20 if current_phase == 3 else 1.0)
	_steer_towards(player.global_position, spd, delta)


func _start_windup(player: PlayerController) -> void:
	ai_state = AIState.WINDUP
	_did_hit_this_swing = false
	var cadence := 0.80 if current_phase == 3 else (0.90 if current_phase == 2 else 1.0)
	match _selected_move:
		GolemMove.ANVIL_QUAKE:
			state_timer = 0.82 * cadence
			_play_anim("Taunt")
			var fwd := (player.global_position - global_position).normalized()
			VFXManager.spawn_telegraph_ring(global_position + Vector3(fwd.x, 0.0, fwd.z) * 2.3, 4.2, state_timer + 0.12, Color(1.0, 0.36, 0.06))
		GolemMove.SLAG_WAVE:
			state_timer = 0.68 * cadence
			_play_anim("2H_Melee_Idle")
		GolemMove.OVERDRIVE_CHARGE:
			state_timer = 0.78 * cadence
			_play_anim("Taunt_Longer")
			AudioManager.play_sfx("boss_roar", 0.06, 0.5)
			var to_p := player.global_position - global_position
			to_p.y = 0.0
			_charge_dir = to_p.normalized() if to_p.length() > 0.1 else Vector3.FORWARD
			VFXManager.spawn_telegraph_ring(player.global_position, 2.4, state_timer, Color(1.0, 0.45, 0.10))


func _start_attack(player: PlayerController) -> void:
	ai_state = AIState.ATTACK
	match _selected_move:
		GolemMove.ANVIL_QUAKE:
			state_timer = 0.44
			_play_anim("2H_Melee_Attack_Chop", true)
			AudioManager.play_sfx("swing_heavy", 0.05, 1.5)
		GolemMove.SLAG_WAVE:
			state_timer = 0.40
			_play_anim("2H_Melee_Attack_Slice", true)
			AudioManager.play_sfx("boss_slam", 0.10, 1.0)
			var origin := global_position + Vector3(0.0, 0.85, 0.0)
			var base_dir := ((player.global_position + Vector3(0.0, 0.75, 0.0)) - origin).normalized()
			var angles: Array[float] = [-16.0, 0.0, 16.0] if current_phase < 3 else [-24.0, -12.0, 0.0, 12.0, 24.0]
			for ang: float in angles:
				var d := base_dir.rotated(Vector3.UP, deg_to_rad(ang))
				var proj := CombatProjectile.spawn_projectile(
					get_parent(), origin + d * 1.0, d, false, 12.8, attack_damage * 0.92,
					Color(1.0, 0.40, 0.06), 1.7, null, false, true, self
				)
				proj.configure_elemental("burn", 0.95, 16.0, 0)
		GolemMove.OVERDRIVE_CHARGE:
			state_timer = 0.75
			_play_anim("Running_A", true)
			AudioManager.play_sfx("boss_slam", 0.08, 0.8)


func _tick_attack(delta: float, player: PlayerController) -> void:
	state_timer -= delta
	match _selected_move:
		GolemMove.ANVIL_QUAKE:
			velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
			if not _did_hit_this_swing and state_timer <= 0.22:
				_did_hit_this_swing = true
				var fwd := Vector3(sin(model_pivot.rotation.y), 0.0, cos(model_pivot.rotation.y))
				var impact := global_position + fwd * 2.3
				VFXManager.spawn_shockwave_ring(impact, 4.4, Color(1.0, 0.36, 0.06), 0.50)
				VFXManager.spawn_scorch_decal(impact, 2.5, 14.0)
				AudioManager.play_sfx("boss_slam", 0.05, 3.0)
				GameManager.request_shake(0.75)
				if player.global_position.distance_to(impact) <= 4.3:
					player.take_damage(attack_damage * 1.35, impact, 11.0, self)
					if player.status != null:
						player.status.apply_status("burn", 18.0, -1.0, 1, false)
		GolemMove.SLAG_WAVE:
			velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
		GolemMove.OVERDRIVE_CHARGE:
			velocity.x = _charge_dir.x * 13.8
			velocity.z = _charge_dir.z * 13.8
			model_pivot.rotation.y = atan2(_charge_dir.x, _charge_dir.z)
			if not _did_hit_this_swing and global_position.distance_to(player.global_position) <= 2.45:
				_did_hit_this_swing = true
				player.take_damage(attack_damage * 1.25, global_position, 12.0, self)
				if player.status != null:
					player.status.apply_status("burn", 17.0, -1.0, 1, false)
				GameManager.request_shake(0.60)

	if state_timer <= 0.0:
		ai_state = AIState.RECOVER
		state_timer = 0.68 if current_phase == 3 else 0.94
		attack_cooldown_timer = 0.72 if current_phase == 3 else 1.10


func _on_damaged(amount: float, source_pos: Vector3, poise_broken: bool) -> void:
	if not boss_activated:
		activate_boss()
	super._on_damaged(amount, source_pos, poise_broken)
	if hp_bar_root:
		hp_bar_root.visible = false
	var ratio := health.current_hp / maxf(1.0, health.max_hp)
	if current_phase == 1 and ratio <= 0.65:
		current_phase = 2
		AudioManager.play_sfx("boss_roar", 0.04, 2.5)
		VFXManager.spawn_shockwave_ring(global_position, 6.0, Color(1.0, 0.42, 0.06), 0.60)
		if status != null:
			status.apply_status(StatusComponent.STATUS_SUPERHEATED, 1.0, 16.0, 1, false)
		GameManager.toast_requested.emit("Infernal Forge Golem Ignites Superheated Carapace! (Frostbite Quenches It!)", Color(1.0, 0.50, 0.14))
		if _aura_light:
			_aura_light.light_energy = 4.2
	elif current_phase == 2 and ratio <= 0.32:
		current_phase = 3
		AudioManager.play_sfx("boss_roar", 0.03, 3.5)
		VFXManager.spawn_shockwave_ring(global_position, 7.0, Color(1.0, 0.24, 0.04), 0.68)
		if status != null:
			status.apply_status(StatusComponent.STATUS_SUPERHEATED, 1.0, 20.0, 1, false)
		GameManager.toast_requested.emit("Phase III — Core Meltdown! Foundry Thralls Awaken!", Color(1.0, 0.30, 0.12))
		if not _summoned_thralls and get_parent() != null:
			_summoned_thralls = true
			for off: Vector3 in [Vector3(-3.6, 0.0, 2.0), Vector3(3.6, 0.0, 2.0)]:
				var cj := CinderJuggernaut.new()
				cj.enemy_name = "Foundry Cinder Thrall"
				cj.max_hp = 72.0
				get_parent().add_child(cj)
				cj.global_position = global_position + off
				cj.ai_state = AIState.CHASE
	GameManager.boss_health_changed.emit(health.current_hp, health.max_hp, current_phase)


func _on_died() -> void:
	GameManager.forge_golem_defeated_flag = true
	GameManager.boss_health_changed.emit(0.0, health.max_hp, current_phase)
	GameManager.add_gold(240)
	GameManager.add_consumable("power_potion", 2)
	GameManager.add_key("abyssal_core_key", "Abyssal Core Key")
	GameManager.boss_defeated.emit()
	GameManager.notify_sub_boss_defeated()
	VFXManager.spawn_shockwave_ring(global_position, 8.0, Color(1.0, 0.45, 0.10), 0.90)
	AudioManager.play_sfx("portal_activate", 0.05, 2.5)
	AudioManager.play_music("explore", 2.0)
	super._on_died()
