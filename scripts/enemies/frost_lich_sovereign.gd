class_name FrostLichSovereign
extends EnemyBase

# ACT IV BOSS — THE FROST LICH SOVEREIGN
# 3-Phase Glacial Arch-Prelate wielding Sculta frost_crown_scepter.glb!
#   Phase 1 (100% - 67%): Ice Lance Fan & Rime Prison Eruption beneath the player
#   Phase 2 (66% - 34%):  Raises Permafrost Ward tethered to 2 destructible Glacial Obelisks + Blizzard Nova
#   Phase 3 (33% - 0%):   3 Glacial Obelisks + Quint-Lance Barrage + Rapid Rime Prisons
# Drops: Frostmourne Runeblade & Aegis ("frostmourne_blade") + Glacial Heart Key ("glacial_heart_key")

enum LichMove { LANCE_FAN, RIME_PRISON, BLIZZARD_NOVA }

var current_phase: int = 1
var boss_activated: bool = false
var _selected_move: LichMove = LichMove.LANCE_FAN
var _active_obelisks: Array[Node3D] = []
var _phase2_ward_cast: bool = false
var _phase3_ward_cast: bool = false
var _aura_light: OmniLight3D
var _shield_sphere: MeshInstance3D


func _init() -> void:
	species_id = "frost_lich_sovereign"
	enemy_name = "The Frost Lich Sovereign"
	is_boss_enemy = true
	max_hp = 430.0
	max_poise = 140.0
	move_speed = 2.7
	chase_speed = 4.0
	attack_damage = 21.0
	attack_range = 13.5
	detect_range = 24.0
	windup_time = 0.68
	attack_active_time = 0.42
	recovery_time = 0.88
	gold_min = 135
	gold_max = 170
	potion_drop_chance = 0.0
	hit_radius = 1.05


func _setup_visuals() -> void:
	_setup_model_scene("res://assets/models/characters/Skeleton_Mage.glb", 1.60)
	_attach_to_bone("head", "res://assets/models/sculta/warden_crown.glb", 1.02, Vector3.ZERO, Vector3(0.0, 0.36, 0.0))
	_attach_to_bone("handslot.r", "res://assets/models/sculta/frost_crown_scepter.glb", 1.0, Vector3(88.0, 0.0, 0.0), Vector3(0.0, 0.06, 0.10))

	if model_node:
		var rime_robe := StandardMaterial3D.new()
		rime_robe.albedo_color = Color(0.14, 0.34, 0.56)
		rime_robe.metallic = 0.55
		rime_robe.roughness = 0.24
		rime_robe.emission_enabled = true
		rime_robe.emission = Color(0.20, 0.72, 1.0)
		rime_robe.emission_energy_multiplier = 0.55
		for child in model_node.find_children("*", "MeshInstance3D", true, false):
			var mi := child as MeshInstance3D
			if mi and not mi.name.contains("scepter") and not mi.name.contains("Eyes"):
				mi.material_override = rime_robe
		var eyes := model_node.find_child("Skeleton_Mage_Eyes", true, false) as MeshInstance3D
		if eyes:
			var em := StandardMaterial3D.new()
			em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			em.albedo_color = Color(0.45, 0.96, 1.0)
			eyes.material_override = em

	_shield_sphere = MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 1.45
	sph.height = 2.9
	sph.radial_segments = 18
	sph.rings = 10
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	smat.albedo_color = Color(0.32, 0.90, 1.0, 0.34)
	sph.material = smat
	_shield_sphere.mesh = sph
	_shield_sphere.position = Vector3(0.0, 1.35, 0.0)
	_shield_sphere.visible = false
	add_child(_shield_sphere)

	_aura_light = OmniLight3D.new()
	_aura_light.position = Vector3(0.0, 2.2, 0.0)
	_aura_light.light_color = Color(0.36, 0.90, 1.0)
	_aura_light.light_energy = 2.8
	_aura_light.omni_range = 11.0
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
	AudioManager.play_sfx("boss_roar", 0.08, 2.5)
	AudioManager.play_music("boss", 1.0)
	GameManager.boss_started.emit(enemy_name, max_hp)
	GameManager.boss_health_changed.emit(health.current_hp, max_hp, current_phase)
	GameManager.request_shake(0.50)


func has_permafrost_ward() -> bool:
	var alive_list: Array[Node3D] = []
	for ob in _active_obelisks:
		if is_instance_valid(ob) and ob.is_inside_tree():
			alive_list.append(ob)
	_active_obelisks = alive_list
	var active := not _active_obelisks.is_empty()
	if _shield_sphere != null:
		_shield_sphere.visible = active
	return active


func _physics_process(delta: float) -> void:
	var had_ward := (_shield_sphere != null and _shield_sphere.visible)
	var now_ward := has_permafrost_ward()
	if had_ward and not now_ward and ai_state != AIState.DEAD:
		GameManager.toast_requested.emit("Permafrost Ward Shattered! The Frost Lich is Staggered!", Color(0.45, 0.96, 1.0))
		VFXManager.spawn_shockwave_ring(global_position, 5.2, Color(0.45, 0.96, 1.0), 0.55)
		apply_stagger(2.2)
	super._physics_process(delta)


func take_damage(amount: float, knockback: Vector3, poise_dmg: float, is_heavy: bool = false) -> void:
	if has_permafrost_ward():
		super.take_damage(amount * 0.25, knockback * 0.2, poise_dmg * 0.2, false)
		return
	super.take_damage(amount, knockback, poise_dmg, is_heavy)


func _tick_idle(delta: float, player: PlayerController) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
	_play_anim("Idle_Combat")
	if global_position.distance_to(player.global_position) < 16.5 and _has_los_to(player.global_position + Vector3(0.0, 1.0, 0.0)):
		activate_boss()


func _tick_chase(delta: float, player: PlayerController) -> void:
	var dist := global_position.distance_to(player.global_position)
	if dist <= attack_range and attack_cooldown_timer <= 0.0:
		var roll := randf()
		if dist < 5.0 and current_phase >= 2 and roll < 0.55:
			_selected_move = LichMove.BLIZZARD_NOVA
		elif roll < 0.42:
			_selected_move = LichMove.RIME_PRISON
		else:
			_selected_move = LichMove.LANCE_FAN
		_start_windup(player)
		return
	_play_anim("Walking_A")
	_steer_towards(player.global_position, chase_speed, delta)


func _start_windup(player: PlayerController) -> void:
	ai_state = AIState.WINDUP
	_did_hit_this_swing = false
	var cadence := 0.80 if current_phase == 3 else (0.90 if current_phase == 2 else 1.0)
	match _selected_move:
		LichMove.LANCE_FAN:
			state_timer = 0.58 * cadence
			_play_anim("Spellcast_Raise")
		LichMove.RIME_PRISON:
			state_timer = 0.72 * cadence
			_play_anim("Spellcast_Raise")
			var target_pos := player.global_position
			VFXManager.spawn_telegraph_ring(target_pos, 2.7, 0.85, Color(0.36, 0.92, 1.0))
			var host := get_parent()
			if host != null:
				get_tree().create_timer(0.85, false, false, false).timeout.connect(func() -> void:
					if not is_instance_valid(self) or ai_state == AIState.DEAD or not is_instance_valid(player):
						return
					VFXManager.spawn_shockwave_ring(target_pos, 2.8, Color(0.40, 0.95, 1.0), 0.42)
					VFXManager.spawn_burst(target_pos + Vector3(0.0, 0.9, 0.0), Color(0.65, 0.98, 1.0), 20, 6.2, 0.14, 0.45)
					AudioManager.play_sfx("block_parry", 0.12, 1.5)
					if player.global_position.distance_to(target_pos) <= 2.65:
						player.take_damage(attack_damage * 1.15, target_pos, 7.0, self)
						if player.status != null:
							player.status.apply_status("frostbite", 16.0, -1.0, 1, false)
				)
		LichMove.BLIZZARD_NOVA:
			state_timer = 0.86 * cadence
			_play_anim("Spellcast_Long")
			VFXManager.spawn_telegraph_ring(global_position, 5.6, state_timer + 0.12, Color(0.36, 0.92, 1.0))


func _start_attack(player: PlayerController) -> void:
	ai_state = AIState.ATTACK
	state_timer = attack_active_time
	_play_anim("Spellcast_Shoot", true)
	match _selected_move:
		LichMove.LANCE_FAN:
			AudioManager.play_sfx("portal_activate", 0.12, 2.0)
			var origin := global_position + Vector3(0.0, 1.45, 0.0)
			var base_dir := ((player.global_position + Vector3(0.0, 1.0, 0.0)) - origin).normalized()
			var angles: Array[float] = [-22.0, -11.0, 0.0, 11.0, 22.0] if current_phase >= 2 else [-13.0, 0.0, 13.0]
			for ang: float in angles:
				var d := base_dir.rotated(Vector3.UP, deg_to_rad(ang))
				var proj := CombatProjectile.spawn_projectile(
					get_parent(), origin + d * 0.75, d, false, 15.5, attack_damage,
					Color(0.38, 0.94, 1.0), 0.0, null, true, false, self
				)
				proj.configure_elemental("frostbite", 0.90, 15.0, 0)
		LichMove.RIME_PRISON:
			AudioManager.play_sfx("portal_activate", 0.12, 1.0)
		LichMove.BLIZZARD_NOVA:
			AudioManager.play_sfx("boss_slam", 0.08, 2.5)
			VFXManager.spawn_shockwave_ring(global_position, 5.8, Color(0.38, 0.94, 1.0), 0.55)
			GameManager.request_shake(0.65)
			if global_position.distance_to(player.global_position) <= 5.6:
				player.take_damage(attack_damage * 1.35, global_position, 10.5, self)
				if player.status != null:
					player.status.apply_status("frostbite", 18.0, -1.0, 2, false)


func _tick_attack(delta: float, _player: PlayerController) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
	state_timer -= delta
	if state_timer <= 0.0:
		ai_state = AIState.RECOVER
		state_timer = 0.65 if current_phase == 3 else 0.90
		attack_cooldown_timer = 0.80 if current_phase == 3 else 1.15


func _on_damaged(amount: float, source_pos: Vector3, poise_broken: bool) -> void:
	if not boss_activated:
		activate_boss()
	super._on_damaged(amount, source_pos, poise_broken)
	if hp_bar_root:
		hp_bar_root.visible = false
	var ratio := health.current_hp / maxf(1.0, health.max_hp)
	if current_phase == 1 and ratio <= 0.66:
		current_phase = 2
		if not _phase2_ward_cast:
			_phase2_ward_cast = true
			_summon_permafrost_obelisks(2)
	elif current_phase == 2 and ratio <= 0.33:
		current_phase = 3
		if not _phase3_ward_cast:
			_phase3_ward_cast = true
			_summon_permafrost_obelisks(3)
	GameManager.boss_health_changed.emit(health.current_hp, health.max_hp, current_phase)


func _summon_permafrost_obelisks(count: int) -> void:
	if get_parent() == null:
		return
	AudioManager.play_sfx("boss_roar", 0.05, 3.0)
	GameManager.toast_requested.emit("Permafrost Ward Raised! Destroy the %d Glacial Obelisks!" % count, Color(0.42, 0.94, 1.0))
	var radius := 4.4
	for i in range(count):
		var ang := (TAU / float(count)) * float(i)
		var cand := home_pos + Vector3(cos(ang) * radius, 0.0, sin(ang) * radius)
		var ob := GlacialObelisk.new()
		ob.max_hp = 46.0
		get_parent().add_child(ob)
		ob.global_position = cand
		_active_obelisks.append(ob)
		VFXManager.spawn_shockwave_ring(cand, 2.0, Color(0.42, 0.94, 1.0), 0.40)
	has_permafrost_ward()


func _on_died() -> void:
	for ob in _active_obelisks:
		if is_instance_valid(ob):
			ob.queue_free()
	_active_obelisks.clear()
	if _shield_sphere:
		_shield_sphere.visible = false
	GameManager.frost_lich_defeated_flag = true
	GameManager.boss_health_changed.emit(0.0, health.max_hp, current_phase)
	GameManager.add_gold(200)
	GameManager.add_consumable("health_potion", 2)
	GameManager.add_key("glacial_heart_key", "Glacial Heart Key")
	GameManager.boss_defeated.emit()
	GameManager.notify_sub_boss_defeated()
	VFXManager.spawn_shockwave_ring(global_position, 7.5, Color(0.42, 0.96, 1.0), 0.85)
	AudioManager.play_sfx("portal_activate", 0.05, 2.5)
	AudioManager.play_music("explore", 2.0)
	super._on_died()
