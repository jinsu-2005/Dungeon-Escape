class_name EnemyBase
extends CharacterBody3D

signal enemy_died(enemy: EnemyBase)

const GRAVITY := 21.0
const LOOPING_ANIMS: PackedStringArray = ["Idle", "Idle_Combat", "Walking_A", "Running_A"]

enum AIState { IDLE, PATROL, CHASE, WINDUP, ATTACK, RECOVER, STAGGER, DEAD }

@export var species_id: String = ""
@export var enemy_name: String = "Dungeon Monster"
@export var is_boss_enemy: bool = false
@export var is_elite: bool = false
@export var max_hp: float = 70.0
@export var max_poise: float = 45.0
@export var move_speed: float = 2.4
@export var chase_speed: float = 4.2
@export var attack_damage: float = 14.0
@export var attack_range: float = 2.1
@export var detect_range: float = 13.0
@export var windup_time: float = 0.45
@export var attack_active_time: float = 0.25
@export var recovery_time: float = 0.65
@export var gold_min: int = 12
@export var gold_max: int = 24
@export var potion_drop_chance: float = 0.22
@export var rune_drop_chance: float = 0.12
@export var on_hit_status_id: String = ""
@export var on_hit_status_chance: float = 0.0
@export var on_hit_status_power: float = 12.0
@export var hit_radius: float = 0.65

var ai_state: AIState = AIState.IDLE
var health: HealthComponent
var status: StatusComponent
var model_pivot: Node3D
var model_node: Node3D
var anim_player: AnimationPlayer
var hp_bar_root: Node3D
var hp_bar_fill: MeshInstance3D

var home_pos: Vector3 = Vector3.ZERO
var patrol_target: Vector3 = Vector3.ZERO
var state_timer: float = 0.0
var attack_cooldown_timer: float = 0.0
var ai_active: bool = true
var conveyor_velocity: Vector3 = Vector3.ZERO
var _did_hit_this_swing: bool = false
var _current_anim: String = ""
var _knockback_vel: Vector3 = Vector3.ZERO
var _strafe_sign: float = 1.0
var _stagger_immunity_timer: float = 0.0


func _ready() -> void:
	add_to_group("enemies")
	_resolve_species_metadata()
	_apply_difficulty_scaling()
	set_meta("hit_radius", hit_radius)
	collision_layer = 1 << 2 # layer 3: enemy
	collision_mask = (1 << 0) | (1 << 1) | (1 << 2)
	home_pos = global_position
	patrol_target = home_pos
	_strafe_sign = -1.0 if (randi() % 2 == 0) else 1.0

	health = HealthComponent.new()
	health.name = "HealthComponent"
	add_child(health)
	health.setup(max_hp, max_poise)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)

	status = StatusComponent.new()
	status.name = "StatusComponent"
	add_child(status)
	status.setup_owner(false, is_boss_enemy)
	_configure_status_resistances()

	_build_collision()
	model_pivot = Node3D.new()
	model_pivot.name = "ModelPivot"
	add_child(model_pivot)
	_setup_visuals()
	_build_overhead_hp_bar()
	if is_elite:
		_apply_elite_visuals()


func _resolve_species_metadata() -> void:
	if not species_id.is_empty():
		var bdef: Dictionary = QuestSystem.BESTIARY_DB.get(species_id, {})
		if bool(bdef.get("is_boss", false)):
			is_boss_enemy = true
		return
	var lower := enemy_name.to_lower()
	if lower.contains("obsidian warden"):
		species_id = "obsidian_warden"
		is_boss_enemy = true
	elif lower.contains("necrolord"):
		species_id = "crypt_necrolord"
		is_boss_enemy = true
	elif lower.contains("frost lich"):
		species_id = "frost_lich_sovereign"
		is_boss_enemy = true
	elif lower.contains("forge golem"):
		species_id = "infernal_forge_golem"
		is_boss_enemy = true
	elif lower.contains("necromancer"):
		species_id = "skeleton_necromancer"
	elif lower.contains("crossbow") or lower.contains("marksman"):
		species_id = "crypt_crossbowman"
	elif lower.contains("brute"):
		species_id = "ironclad_brute"
	elif lower.contains("slime"):
		species_id = "dungeon_slime"
	elif lower.contains("rogue") or lower.contains("skirmisher"):
		species_id = "crypt_rogue"
	else:
		species_id = "skeleton_warrior"


func _apply_difficulty_scaling() -> void:
	var hp_mult := GameManager.get_ng_plus_hp_mult() * GameManager.get_difficulty_enemy_hp_mult()
	var dmg_mult := GameManager.get_ng_plus_damage_mult() * GameManager.get_difficulty_enemy_damage_mult()
	var spd_mult := GameManager.get_difficulty_enemy_speed_mult()
	if absf(hp_mult - 1.0) > 0.001:
		max_hp = maxf(10.0, max_hp * hp_mult)
	if absf(dmg_mult - 1.0) > 0.001:
		attack_damage = maxf(4.0, attack_damage * dmg_mult)
	if absf(spd_mult - 1.0) > 0.001:
		move_speed *= spd_mult
		chase_speed *= spd_mult
		windup_time = maxf(0.28, windup_time / spd_mult)
		recovery_time = maxf(0.35, recovery_time / spd_mult)
	if GameManager.game_mode == "endless_abyss":
		if GameManager.abyss_active_affixes.has("swift_foes"):
			move_speed *= 1.28
			chase_speed *= 1.28
		if GameManager.abyss_active_affixes.has("juggernaut_horde"):
			max_poise *= 1.45


func _configure_status_resistances() -> void:
	if status == null:
		return
	match species_id:
		"frost_wraith", "frost_lich_sovereign":
			status.set_resistance("frostbite", 0.75)
			status.set_resistance("burn", -0.25) # Weak to fire!
		"cinder_juggernaut", "infernal_forge_golem":
			status.set_resistance("burn", 0.75)
			status.set_resistance("frostbite", -0.25) # Weak to frost!
		"plague_stalker", "dungeon_slime":
			status.set_resistance("poison", 0.70)
		"skeleton_warrior", "skeleton_necromancer", "crypt_crossbowman":
			status.set_resistance("bleed", 0.35)


func promote_to_elite(prefix: String = "Elite") -> void:
	if is_elite or is_boss_enemy:
		return
	is_elite = true
	enemy_name = "%s %s" % [prefix, enemy_name]
	max_hp *= 1.65
	max_poise *= 1.45
	attack_damage *= 1.25
	gold_min = roundi(float(gold_min) * 1.9)
	gold_max = roundi(float(gold_max) * 1.9)
	rune_drop_chance = 0.85
	if health != null:
		health.setup(max_hp, max_poise)
	if model_pivot != null:
		_apply_elite_visuals()


func _apply_elite_visuals() -> void:
	model_pivot.scale = Vector3.ONE * 1.15
	var elite_light := OmniLight3D.new()
	elite_light.name = "EliteAuraLight"
	elite_light.position = Vector3(0.0, 1.4, 0.0)
	elite_light.light_color = Color(1.0, 0.68, 0.18)
	elite_light.light_energy = 1.65
	elite_light.omni_range = 4.6
	elite_light.shadow_enabled = false
	add_child(elite_light)


func _build_collision() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.44 * clampf(hit_radius / 0.65, 0.85, 2.0)
	cap.height = 1.75 * clampf(hit_radius / 0.65, 0.7, 1.8)
	col.shape = cap
	col.position = Vector3(0.0, cap.height * 0.5, 0.0)
	add_child(col)


func _setup_visuals() -> void:
	pass


func _setup_model_scene(scene_path: String, model_scale: float = 1.0) -> void:
	if not ResourceLoader.exists(scene_path):
		push_error("[Enemy] Missing model: %s" % scene_path)
		return
	var ps := load(scene_path) as PackedScene
	if ps == null:
		return
	model_node = ps.instantiate()
	model_node.scale = Vector3.ONE * model_scale
	model_pivot.add_child(model_node)
	anim_player = model_node.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim_player:
		for clip: String in LOOPING_ANIMS:
			if anim_player.has_animation(clip):
				anim_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		_play_anim("Idle")


func _attach_to_bone(bone_name: String, scene_path: String, local_scale: float = 1.0, local_rot_deg: Vector3 = Vector3.ZERO, local_pos: Vector3 = Vector3.ZERO) -> Node3D:
	if model_node == null or not ResourceLoader.exists(scene_path):
		return null
	var skel := model_node.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null:
		return null
	var ba := BoneAttachment3D.new()
	ba.bone_name = bone_name
	skel.add_child(ba)
	var ps := load(scene_path) as PackedScene
	if ps == null:
		return null
	var item := ps.instantiate() as Node3D
	item.scale = Vector3.ONE * local_scale
	item.rotation_degrees = local_rot_deg
	item.position = local_pos
	ba.add_child(item)
	return item


func _build_overhead_hp_bar() -> void:
	hp_bar_root = Node3D.new()
	hp_bar_root.name = "HPBar"
	hp_bar_root.position = Vector3(0.0, 2.35, 0.0)
	hp_bar_root.visible = false
	add_child(hp_bar_root)

	var bg := MeshInstance3D.new()
	var bg_mesh := QuadMesh.new()
	bg_mesh.size = Vector2(1.25, 0.14)
	var bg_mat := StandardMaterial3D.new()
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bg_mat.albedo_color = Color(0.08, 0.07, 0.10, 0.85)
	bg_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bg_mesh.material = bg_mat
	bg.mesh = bg_mesh
	hp_bar_root.add_child(bg)

	hp_bar_fill = MeshInstance3D.new()
	var fg_mesh := QuadMesh.new()
	fg_mesh.size = Vector2(1.18, 0.09)
	var fg_mat := StandardMaterial3D.new()
	fg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fg_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fg_mat.no_depth_test = true
	fg_mat.albedo_color = Color(1.0, 0.72, 0.18) if is_elite else Color(0.92, 0.22, 0.20)
	fg_mesh.material = fg_mat
	hp_bar_fill.mesh = fg_mesh
	hp_bar_root.add_child(hp_bar_fill)


func is_alive() -> bool:
	return ai_state != AIState.DEAD


func _get_player() -> PlayerController:
	var p := get_tree().get_first_node_in_group("player")
	return p as PlayerController


func _physics_process(delta: float) -> void:
	if not ai_active and ai_state != AIState.DEAD:
		return

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	if _stagger_immunity_timer > 0.0:
		_stagger_immunity_timer = maxf(0.0, _stagger_immunity_timer - delta)
	if attack_cooldown_timer > 0.0:
		var atk_rate := status.get_attack_speed_multiplier() if status != null else 1.0
		attack_cooldown_timer = maxf(0.0, attack_cooldown_timer - delta * atk_rate)

	_knockback_vel = _knockback_vel.move_toward(Vector3.ZERO, 22.0 * delta)

	if ai_state == AIState.DEAD:
		velocity.x = _knockback_vel.x
		velocity.z = _knockback_vel.z
		move_and_slide()
		return

	var player := _get_player()
	if player == null or player.state == PlayerController.State.DEAD:
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
		_play_anim("Idle")
		move_and_slide()
		return

	var status_rate := status.get_attack_speed_multiplier() if status != null else 1.0
	var eff_delta := delta * status_rate if ai_state in [AIState.WINDUP, AIState.RECOVER] else delta

	match ai_state:
		AIState.IDLE:
			_tick_idle(delta, player)
		AIState.PATROL:
			_tick_patrol(delta, player)
		AIState.CHASE:
			_tick_chase(delta, player)
		AIState.WINDUP:
			_tick_windup(eff_delta, player)
		AIState.ATTACK:
			_tick_attack(delta, player)
		AIState.RECOVER:
			_tick_recover(eff_delta, player)
		AIState.STAGGER:
			_tick_stagger(delta)

	velocity.x += _knockback_vel.x + conveyor_velocity.x
	velocity.z += _knockback_vel.z + conveyor_velocity.z
	conveyor_velocity = conveyor_velocity.move_toward(Vector3.ZERO, 16.0 * delta)
	move_and_slide()


func _can_detect_player(player: PlayerController) -> bool:
	var dist := global_position.distance_to(player.global_position)
	if dist > detect_range:
		return false
	return _has_los_to(player.global_position + Vector3(0.0, 1.0, 0.0))


func _has_los_to(target_pos: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0.0, 1.0, 0.0), target_pos)
	q.collision_mask = 1 # world layer only
	q.exclude = [get_rid()]
	return space.intersect_ray(q).is_empty()


func _steer_towards(target_pos: Vector3, speed: float, delta: float) -> void:
	var move_mult := status.get_move_speed_multiplier() if status != null else 1.0
	var eff_speed := speed * move_mult
	var diff := target_pos - global_position
	diff.y = 0.0
	if diff.length() < 0.12:
		velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)
		return
	var desired := diff.normalized()
	var space := get_world_3d().direct_space_state
	var origin := global_position + Vector3(0.0, 0.75, 0.0)
	var fwd_hit := _ray_world(space, origin, origin + desired * 1.45)
	if not fwd_hit.is_empty():
		var left_dir := desired.rotated(Vector3.UP, deg_to_rad(52.0))
		var right_dir := desired.rotated(Vector3.UP, deg_to_rad(-52.0))
		var l_clear := _ray_world(space, origin, origin + left_dir * 1.6).is_empty()
		var r_clear := _ray_world(space, origin, origin + right_dir * 1.6).is_empty()
		if l_clear and not r_clear:
			desired = left_dir
		elif r_clear and not l_clear:
			desired = right_dir
		else:
			desired = desired.rotated(Vector3.UP, deg_to_rad(65.0 * _strafe_sign))

	velocity.x = move_toward(velocity.x, desired.x * eff_speed, 14.0 * delta)
	velocity.z = move_toward(velocity.z, desired.z * eff_speed, 14.0 * delta)
	model_pivot.rotation.y = lerp_angle(model_pivot.rotation.y, atan2(desired.x, desired.z), minf(1.0, 9.0 * delta))


func _ray_world(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = 1
	q.exclude = [get_rid()]
	return space.intersect_ray(q)


func _face_target(target_pos: Vector3, delta: float) -> void:
	var d := target_pos - global_position
	d.y = 0.0
	if d.length() > 0.05:
		model_pivot.rotation.y = lerp_angle(model_pivot.rotation.y, atan2(d.x, d.z), minf(1.0, 10.0 * delta))


func _tick_idle(delta: float, player: PlayerController) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)
	_play_anim("Idle")
	if _can_detect_player(player):
		ai_state = AIState.CHASE
		AudioManager.play_sfx("monster_aggro", 0.14, -5.0)
		return
	state_timer -= delta
	if state_timer <= 0.0:
		var ang := randf() * TAU
		var r := randf_range(1.6, 3.6)
		patrol_target = home_pos + Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		state_timer = randf_range(2.2, 4.0)
		ai_state = AIState.PATROL


func _tick_patrol(delta: float, player: PlayerController) -> void:
	if _can_detect_player(player):
		ai_state = AIState.CHASE
		AudioManager.play_sfx("monster_aggro", 0.14, -5.0)
		return
	_play_anim("Walking_A")
	_steer_towards(patrol_target, move_speed, delta)
	state_timer -= delta
	if global_position.distance_to(patrol_target) < 0.7 or state_timer <= 0.0:
		state_timer = randf_range(1.5, 3.0)
		ai_state = AIState.IDLE


func _tick_chase(delta: float, player: PlayerController) -> void:
	var dist := global_position.distance_to(player.global_position)
	if dist > detect_range * 1.65:
		ai_state = AIState.PATROL
		patrol_target = home_pos
		return
	if dist <= attack_range and attack_cooldown_timer <= 0.0 and _has_los_to(player.global_position + Vector3(0.0, 1.0, 0.0)):
		_start_windup(player)
		return
	_play_anim("Running_A")
	_steer_towards(player.global_position, chase_speed, delta)


func _start_windup(_player: PlayerController) -> void:
	ai_state = AIState.WINDUP
	state_timer = windup_time
	_did_hit_this_swing = false
	_play_anim("Idle_Combat")
	if model_pivot != null:
		HealthComponent.flash_meshes(model_pivot, Color(1.0, 0.78, 0.25), 0.14)


func _tick_windup(delta: float, player: PlayerController) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 16.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 16.0 * delta)
	_face_target(player.global_position, delta)
	state_timer -= delta
	if state_timer <= 0.0:
		_start_attack(player)


func _start_attack(_player: PlayerController) -> void:
	ai_state = AIState.ATTACK
	state_timer = attack_active_time
	_play_anim("1H_Melee_Attack_Slice_Diagonal", true)
	AudioManager.play_sfx("enemy_swing", 0.14, -2.0)


func _tick_attack(delta: float, player: PlayerController) -> void:
	var fwd := Vector3(sin(model_pivot.rotation.y), 0.0, cos(model_pivot.rotation.y))
	velocity.x = fwd.x * 2.2
	velocity.z = fwd.z * 2.2
	state_timer -= delta
	if not _did_hit_this_swing and state_timer <= attack_active_time * 0.65:
		_check_melee_hit_player(player, attack_range + 0.45, attack_damage)
	if state_timer <= 0.0:
		ai_state = AIState.RECOVER
		state_timer = recovery_time
		attack_cooldown_timer = randf_range(0.65, 1.15)


func _check_melee_hit_player(player: PlayerController, reach: float, dmg: float, kb: float = 4.5) -> bool:
	var dist := global_position.distance_to(player.global_position)
	if dist <= reach and _has_los_to(player.global_position + Vector3(0.0, 1.0, 0.0)):
		_did_hit_this_swing = true
		player.take_damage(dmg, global_position, kb, self)
		if not on_hit_status_id.is_empty() and on_hit_status_chance > 0.0 and randf() <= on_hit_status_chance:
			if player.status != null:
				player.status.apply_status(on_hit_status_id, on_hit_status_power, -1.0, 1, false)
		return true
	return false


func _tick_recover(delta: float, player: PlayerController) -> void:
	_face_target(player.global_position, delta)
	var right := Vector3(cos(model_pivot.rotation.y), 0.0, -sin(model_pivot.rotation.y)) * _strafe_sign
	velocity.x = move_toward(velocity.x, right.x * move_speed * 0.65, 10.0 * delta)
	velocity.z = move_toward(velocity.z, right.z * move_speed * 0.65, 10.0 * delta)
	_play_anim("Walking_A")
	state_timer -= delta
	if state_timer <= 0.0:
		_strafe_sign = -_strafe_sign
		ai_state = AIState.CHASE


func _tick_stagger(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 16.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 16.0 * delta)
	state_timer -= delta
	if state_timer <= 0.0:
		ai_state = AIState.CHASE


func take_damage(amount: float, knockback: Vector3, poise_dmg: float, is_heavy: bool = false) -> void:
	if ai_state == AIState.DEAD:
		return
	# Prevent cheesing dormant bosses/enemies through locked doors or solid walls!
	if not ai_active or ai_state == AIState.IDLE:
		var player := get_tree().get_first_node_in_group("player") as Node3D
		if player != null and is_instance_valid(player):
			if not _has_los_to(player.global_position + Vector3(0.0, 1.0, 0.0)):
				return
	# Wake up immediately so enemies NEVER die frozen when struck in an open doorway
	ai_active = true
	if ai_state == AIState.IDLE or ai_state == AIState.PATROL:
		ai_state = AIState.CHASE
	_alert_nearby_allies(7.5)
	var vuln := status.get_damage_taken_multiplier() if status != null else 1.0
	var mastery := GameManager.quests.get_bestiary_damage_multiplier(species_id)
	var scaled_amount := amount * vuln * mastery
	var dealt := health.apply_damage(scaled_amount, global_position - knockback, poise_dmg)
	if dealt <= 0.0:
		return
	_knockback_vel = Vector3(knockback.x, 0.0, knockback.z) * 0.65
	VFXManager.spawn_damage_number(
		global_position + Vector3(0.0, 0.25, 0.0),
		str(maxi(1, roundi(dealt))),
		Color(1.0, 0.55, 0.18) if is_heavy else Color(1.0, 0.94, 0.45),
		is_heavy
	)


func _alert_nearby_allies(radius: float) -> void:
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group("enemies"):
		if n == self or not is_instance_valid(n) or not (n is EnemyBase):
			continue
		var ally := n as EnemyBase
		if ally.ai_state == AIState.DEAD or ally.is_boss_enemy:
			continue
		if ally.global_position.distance_to(global_position) <= radius:
			ally.ai_active = true
			if ally.ai_state == AIState.IDLE or ally.ai_state == AIState.PATROL:
				ally.ai_state = AIState.CHASE


func apply_stagger(duration: float = 0.85, force_stagger: bool = false) -> void:
	if ai_state == AIState.DEAD:
		return
	if not force_stagger and _stagger_immunity_timer > 0.0:
		return
	_stagger_immunity_timer = 2.8
	ai_state = AIState.STAGGER
	state_timer = duration
	_play_anim("Hit_A", true)


func _on_damaged(_amount: float, _source_pos: Vector3, poise_broken: bool) -> void:
	if ai_state == AIState.IDLE or ai_state == AIState.PATROL:
		ai_state = AIState.CHASE
	if not is_boss_enemy:
		AudioManager.notify_combat_engagement(8.5)
	HealthComponent.flash_meshes(model_pivot, Color(1.0, 0.35, 0.25), 0.14)
	AudioManager.play_sfx("monster_hit", 0.14, -3.0)
	_update_hp_bar()
	if poise_broken and ai_state != AIState.DEAD:
		apply_stagger(0.75)


func _update_hp_bar() -> void:
	if hp_bar_root == null or hp_bar_fill == null:
		return
	var ratio := clampf(health.current_hp / maxf(1.0, health.max_hp), 0.0, 1.0)
	hp_bar_root.visible = ratio < 0.999 and ratio > 0.0
	hp_bar_fill.scale.x = maxf(0.001, ratio)


func _on_died() -> void:
	var was_burning := (status != null and status.has_status(StatusComponent.STATUS_BURN))
	if status != null:
		status.clear_all()
	ai_state = AIState.DEAD
	if hp_bar_root:
		hp_bar_root.visible = false
	collision_layer = 0
	collision_mask = 1 # keep floor only
	GameManager.on_enemy_killed_detailed(species_id, global_position, was_burning, is_boss_enemy)
	AudioManager.play_sfx("monster_death", 0.12)
	VFXManager.spawn_death_burst(global_position)
	_play_anim("Death_A", true)
	_drop_loot()
	enemy_died.emit(self)
	_apply_dissolve_death()
	get_tree().create_timer(2.4, false, false, false).timeout.connect(func() -> void:
		if is_instance_valid(self):
			queue_free()
	)


func _apply_dissolve_death() -> void:
	if model_pivot == null or DisplayServer.get_name() == "headless":
		return
	if not ResourceLoader.exists("res://assets/shaders/dissolve_death.gdshader"):
		return
	var dmat := ShaderMaterial.new()
	dmat.shader = load("res://assets/shaders/dissolve_death.gdshader") as Shader
	dmat.set_shader_parameter("base_color", Color(0.55, 0.50, 0.46))
	dmat.set_shader_parameter("edge_color", Color(1.0, 0.42, 0.10))
	dmat.set_shader_parameter("dissolve_amount", 0.0)
	for child in model_pivot.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi and mi.visible:
			mi.material_override = dmat
	var tw := create_tween()
	tw.tween_interval(0.75)
	tw.tween_property(dmat, "shader_parameter/dissolve_amount", 1.0, 1.45).set_ease(Tween.EASE_IN)


func _drop_loot() -> void:
	var reward_mult := GameManager.get_ng_plus_reward_mult() * GameManager.get_difficulty_gold_mult()
	var gold_amt := roundi(float(randi_range(gold_min, gold_max)) * reward_mult)
	if gold_amt > 0:
		var pickup := PickupItem.create_pickup("gold", gold_amt)
		get_parent().add_child(pickup)
		pickup.global_position = global_position + Vector3(randf_range(-0.4, 0.4), 0.35, randf_range(-0.4, 0.4))
	if randf() < potion_drop_chance:
		var roll := randf()
		var pot_type := "health_potion" if roll < 0.72 else ("power_potion" if roll < 0.86 else "shield_potion")
		var pot := PickupItem.create_pickup(pot_type, 1)
		get_parent().add_child(pot)
		pot.global_position = global_position + Vector3(randf_range(-0.5, 0.5), 0.35, randf_range(-0.5, 0.5))


func _play_anim(clip_name: String, force_restart: bool = false) -> void:
	if anim_player == null or not anim_player.has_animation(clip_name):
		return
	if _current_anim == clip_name and anim_player.is_playing() and not force_restart:
		return
	_current_anim = clip_name
	if force_restart:
		anim_player.stop()
	anim_player.play(clip_name, 0.10)


static func apply_layered_boss_palette(root: Node3D, palette: Dictionary) -> void:
	if root == null:
		return
	var head_col: Color = palette.get("head", Color(0.95, 0.92, 0.86)) as Color
	var hat_col: Color = palette.get("hat", Color(0.55, 0.55, 0.65)) as Color
	var body_col: Color = palette.get("body", Color(0.45, 0.45, 0.55)) as Color
	var limb_col: Color = palette.get("limbs", Color(0.55, 0.55, 0.62)) as Color
	var cape_col: Color = palette.get("cape", Color(0.70, 0.16, 0.18)) as Color
	var eye_col: Color = palette.get("eyes", Color(1.0, 0.35, 0.15)) as Color
	var accent_emit: Color = palette.get("accent_emit", Color.BLACK) as Color
	var accent_e: float = float(palette.get("accent_energy", 0.0))
	var met: float = float(palette.get("metallic", 0.55))
	var rough: float = float(palette.get("roughness", 0.35))

	for child in root.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi == null or mi.mesh == null or mi.mesh.get_surface_count() == 0:
			continue
		var low := mi.name.to_lower()
		# Preserve bespoke weapons, shields, books, wings, and crowns with their native multi-part materials!
		if low.contains("staff") or low.contains("scepter") or low.contains("maul") or low.contains("hammer") or low.contains("spear") or low.contains("wing") or low.contains("crown") or low.contains("core") or low.contains("spellbook") or low.contains("smokebomb") or low.contains("dagger") or low.contains("wand") or low.contains("axe") or low.contains("knife") or low.contains("shield") or low.contains("sword") or low.contains("mug"):
			continue
		if low.contains("eyes"):
			var em := StandardMaterial3D.new()
			em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			em.albedo_color = eye_col
			em.emission_enabled = true
			em.emission = eye_col
			em.emission_energy_multiplier = 2.8
			mi.set_surface_override_material(0, em)
			continue
		if low.contains("cloak") or low.contains("cape"):
			var cmat := StandardMaterial3D.new()
			cmat.albedo_color = cape_col
			cmat.metallic = 0.08
			cmat.roughness = 0.56
			mi.set_surface_override_material(0, cmat)
			continue
		var base_mat := mi.get_active_material(0)
		var mat := (base_mat.duplicate() as StandardMaterial3D) if (base_mat is StandardMaterial3D) else StandardMaterial3D.new()
		if low.contains("skull") or low.contains("head") or low.contains("jaw"):
			mat.albedo_color = head_col
			mat.metallic = 0.12
			mat.roughness = 0.55
			mat.emission_enabled = false
		elif low.contains("helmet") or low.contains("hat"):
			mat.albedo_color = hat_col
			mat.metallic = met
			mat.roughness = rough
			if accent_e > 0.01:
				mat.emission_enabled = true
				mat.emission = accent_emit
				mat.emission_energy_multiplier = accent_e
			else:
				mat.emission_enabled = false
		elif low.contains("body"):
			mat.albedo_color = body_col
			mat.metallic = met
			mat.roughness = rough
			if accent_e > 0.01:
				mat.emission_enabled = true
				mat.emission = accent_emit
				mat.emission_energy_multiplier = accent_e * 0.65
			else:
				mat.emission_enabled = false
		else:
			mat.albedo_color = limb_col
			mat.metallic = met * 0.85
			mat.roughness = rough + 0.08
			mat.emission_enabled = false
		mi.set_surface_override_material(0, mat)
