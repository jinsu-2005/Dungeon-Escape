class_name PlayerController
extends CharacterBody3D

signal interacted_with(target: Node)

const KNIGHT_SCENE := "res://assets/models/characters/Knight.glb"
const BATTLEAXE_SCENE := "res://assets/models/weapons/axe_2handed.gltf"
const STAFF_SCENE := "res://assets/models/weapons/staff.gltf"
const DAGGER_SCENE := "res://assets/models/weapons/dagger.gltf"
const CROSSBOW_SCENE := "res://assets/models/weapons/crossbow_2handed.gltf"
const QUIVER_SCENE := "res://assets/models/weapons/quiver.gltf"
const VULCAN_MAUL_SCENE := "res://assets/models/sculta/forge_golem_core.glb"
const SPIKE_SHIELD_SCENE := "res://assets/models/weapons/shield_spikes_color.gltf"
const VENOM_CLEAVER_SCENE := "res://assets/models/weapons/axe_1handed.gltf"
const MIRE_SHIELD_SCENE := "res://assets/models/weapons/shield_round_barbarian.gltf"
const ASTRAL_SPEAR_SCENE := "res://assets/models/sculta/astral_greatspear.glb"

const WALK_SPEED := 5.6
const SPRINT_SPEED := 8.2
const BLOCK_SPEED := 2.8
const JUMP_VELOCITY := 7.6
const GRAVITY := 21.0
const DODGE_SPEED := 11.4
const DODGE_DURATION := 0.38
const DODGE_IFRAMES := 0.32
const DODGE_STAMINA := 22.0
const PERFECT_GUARD_WINDOW := 0.25

const LOOPING_ANIMS: PackedStringArray = [
	"Idle", "2H_Melee_Idle", "2H_Ranged_Aiming", "Walking_A", "Running_A", "Jump_Idle", "Blocking"
]

enum State { LOCOMOTION, ATTACK_LIGHT, ATTACK_HEAVY, DODGE, SKILL, HURT, DEAD }

var state: State = State.LOCOMOTION
var status: StatusComponent
var model_pivot: Node3D
var knight_model: Node3D
var anim_player: AnimationPlayer
var camera_pivot: Node3D
var spring_arm: SpringArm3D
var camera: Camera3D
var interact_area: Area3D

var battleaxe_node: Node3D
var staff_node: Node3D
var dagger_r_node: Node3D
var dagger_l_node: Node3D
var crossbow_node: Node3D
var quiver_node: Node3D
var vulcan_maul_node: Node3D
var frost_shield_node: Node3D
var venom_cleaver_node: Node3D
var mire_shield_node: Node3D
var astral_spear_node: Node3D
var familiar: ArcaneFamiliar
var slash_vfx: MeshInstance3D
var lock_reticle: MeshInstance3D
var tempest_ring: MeshInstance3D
var aegis_dome: MeshInstance3D
var aegis_ring: MeshInstance3D
var _prev_shield_active: bool = false
var _aegis_pop_timer: float = 0.0
var _last_interact_prompt: String = ""
var _guide_bob_t: float = 0.0

var ice_surface_contacts: int = 0
var conveyor_velocity: Vector3 = Vector3.ZERO

var _cam_yaw: float = 0.0
var _cam_pitch: float = -0.44
var _trauma: float = 0.0
var _shake_time: float = 0.0
var _last_shake_usec: int = 0
var _cam_rest_pos: Vector3 = Vector3.ZERO

var _stamina_regen_delay: float = 0.0
var _coyote_timer: float = 0.0
var _jump_buffer: float = 0.0
var _was_on_floor: bool = true
var _footstep_timer: float = 0.0

var _is_blocking: bool = false
var _block_start_time: float = -10.0
var _riposte_timer: float = 0.0
var _phantom_crit_bonus: float = 0.0
var _invuln_timer: float = 0.0
var _dodge_timer: float = 0.0
var _dodge_dir: Vector3 = Vector3.FORWARD

var _attack_timer: float = 0.0
var _attack_duration: float = 0.42
var _attack_hit_start: float = 0.14
var _attack_hit_end: float = 0.30
var _attack_is_heavy: bool = false
var _ranged_fired: bool = false
var _heavy_slam_triggered: bool = false
var _combo_step: int = 0
var _combo_reset_timer: float = 0.0
var _queued_attack: String = ""
var _hit_targets: Dictionary = {}
var _current_anim: String = ""

var _skill_index: int = -1
var _skill_timer: float = 0.0
var _skill_duration: float = 0.5
var _skill_triggered: bool = false
var _skill_second_hit: bool = false
var _dash_dir: Vector3 = Vector3.FORWARD

# Blizzard Tempest Capstone state
var _tempest_remaining: float = 0.0
var _tempest_pulse_accum: float = 0.0

var _locked_target: Node3D = null
var _touch_move: Vector2 = Vector2.ZERO
var _touch_look_pending: Vector2 = Vector2.ZERO
var _touch_look_idle_timer: float = 2.0
var _nearby_interactables: Array[Node] = []
var _active_interactable: Node = null
var controls_enabled: bool = true


func _ready() -> void:
	add_to_group("player")
	collision_layer = 1 << 1 # layer 2: player
	collision_mask = (1 << 0) | (1 << 2) # world + enemy
	floor_max_angle = deg_to_rad(46.0)
	floor_snap_length = 0.25

	status = StatusComponent.new()
	status.name = "StatusComponent"
	add_child(status)
	status.setup_owner(true, false)

	_build_rig()
	_load_character_model()
	familiar = ArcaneFamiliar.new()
	familiar.owner_player = self
	add_child(familiar)
	_sync_weapon_visuals(GameManager.equipped_weapon_id)
	_sync_armor_visuals()

	GameManager.weapon_changed.connect(_sync_weapon_visuals)
	GameManager.armor_changed.connect(_sync_armor_visuals)
	GameManager.screen_shake_requested.connect(add_trauma)
	GameManager.stats_changed.emit()


func _build_rig() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.40
	cap.height = 1.75
	col.shape = cap
	col.position = Vector3(0.0, 0.875, 0.0)
	add_child(col)

	model_pivot = Node3D.new()
	model_pivot.name = "ModelPivot"
	model_pivot.rotation.y = PI # Face North (-Z) into the dungeon at spawn
	add_child(model_pivot)

	# Shader-powered additive weapon slash arc ribbon
	slash_vfx = MeshInstance3D.new()
	slash_vfx.name = "SlashArcVFX"
	var torus := TorusMesh.new()
	torus.inner_radius = 1.15
	torus.outer_radius = 1.72
	torus.rings = 22
	torus.ring_segments = 6
	if ResourceLoader.exists("res://assets/shaders/weapon_trail_ribbon.gdshader"):
		var sh_mat := ShaderMaterial.new()
		sh_mat.shader = load("res://assets/shaders/weapon_trail_ribbon.gdshader") as Shader
		sh_mat.set_shader_parameter("trail_color", Color(1.0, 0.85, 0.45, 0.88))
		torus.material = sh_mat
	else:
		var smat := StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.albedo_color = Color(1.0, 0.85, 0.45, 0.45)
		torus.material = smat
	slash_vfx.mesh = torus
	slash_vfx.position = Vector3(0.0, 1.05, 0.65)
	slash_vfx.scale = Vector3(1.0, 0.12, 0.85)
	slash_vfx.visible = false
	model_pivot.add_child(slash_vfx)

	# Frostblade Blizzard Tempest Capstone ring
	tempest_ring = MeshInstance3D.new()
	tempest_ring.name = "BlizzardTempestRing"
	var t_torus := TorusMesh.new()
	t_torus.inner_radius = 2.6
	t_torus.outer_radius = 3.2
	t_torus.rings = 28
	t_torus.ring_segments = 6
	var tmat := StandardMaterial3D.new()
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	tmat.albedo_color = Color(0.36, 0.92, 1.0, 0.55)
	t_torus.material = tmat
	tempest_ring.mesh = t_torus
	tempest_ring.position = Vector3(0.0, 0.35, 0.0)
	tempest_ring.scale = Vector3(1.0, 0.25, 1.0)
	tempest_ring.visible = false
	add_child(tempest_ring)

	# 3D Translucent Cyan Aegis Energy Dome (visible during Skill 3 cast & while absorb_shield > 0)
	aegis_dome = MeshInstance3D.new()
	aegis_dome.name = "AegisShieldDome"
	var d_sph := SphereMesh.new()
	d_sph.radius = 1.24
	d_sph.height = 2.36
	d_sph.radial_segments = 24
	d_sph.rings = 14
	if ResourceLoader.exists("res://assets/shaders/status_aura.gdshader"):
		var dmat := ShaderMaterial.new()
		dmat.shader = load("res://assets/shaders/status_aura.gdshader") as Shader
		dmat.set_shader_parameter("status_color", Color(0.24, 0.92, 1.0, 0.92))
		dmat.set_shader_parameter("pulse_rate", 4.4)
		d_sph.material = dmat
	else:
		var dmat_fb := StandardMaterial3D.new()
		dmat_fb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dmat_fb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dmat_fb.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		dmat_fb.albedo_color = Color(0.26, 0.90, 1.0, 0.36)
		d_sph.material = dmat_fb
	aegis_dome.mesh = d_sph
	aegis_dome.position = Vector3(0.0, 1.08, 0.0)
	aegis_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aegis_dome.visible = false
	add_child(aegis_dome)

	aegis_ring = MeshInstance3D.new()
	aegis_ring.name = "AegisShieldRing"
	var ar_torus := TorusMesh.new()
	ar_torus.inner_radius = 1.12
	ar_torus.outer_radius = 1.32
	ar_torus.rings = 24
	ar_torus.ring_segments = 6
	var armat := StandardMaterial3D.new()
	armat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	armat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	armat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	armat.albedo_color = Color(0.38, 0.96, 1.0, 0.72)
	ar_torus.material = armat
	aegis_ring.mesh = ar_torus
	aegis_ring.position = Vector3(0.0, 0.22, 0.0)
	aegis_ring.scale = Vector3(1.0, 0.25, 1.0)
	aegis_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aegis_ring.visible = false
	add_child(aegis_ring)

	# Floating golden 3D Lock-On Ring
	lock_reticle = MeshInstance3D.new()
	lock_reticle.name = "LockOnReticle"
	var rmesh := TorusMesh.new()
	rmesh.inner_radius = 0.56
	rmesh.outer_radius = 0.66
	rmesh.rings = 24
	rmesh.ring_segments = 6
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.albedo_color = Color(1.0, 0.84, 0.25)
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.78, 0.18)
	rmat.emission_energy_multiplier = 3.0
	rmat.no_depth_test = true
	rmesh.material = rmat
	lock_reticle.mesh = rmesh
	lock_reticle.top_level = true
	lock_reticle.visible = false
	add_child(lock_reticle)

	var hero_light := OmniLight3D.new()
	hero_light.name = "HeroFillLight"
	hero_light.position = Vector3(0.0, 1.85, 0.0)
	hero_light.light_color = Color(1.0, 0.88, 0.70)
	hero_light.light_energy = 0.62
	hero_light.omni_range = 7.0
	hero_light.shadow_enabled = false
	add_child(hero_light)

	camera_pivot = Node3D.new()
	camera_pivot.name = "CameraPivot"
	camera_pivot.position = Vector3(0.0, 2.05, 0.0)
	add_child(camera_pivot)

	spring_arm = SpringArm3D.new()
	spring_arm.name = "SpringArm3D"
	spring_arm.spring_length = 6.4
	spring_arm.collision_mask = 1 # world layer only
	spring_arm.margin = 0.20
	var arm_shape := SphereShape3D.new()
	arm_shape.radius = 0.16
	spring_arm.shape = arm_shape
	spring_arm.add_excluded_object(get_rid())
	camera_pivot.add_child(spring_arm)

	var cam_holder := Node3D.new()
	cam_holder.name = "CameraShakeHolder"
	cam_holder.position = Vector3(0.32, 0.12, 6.4)
	spring_arm.add_child(cam_holder)

	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.fov = 68.0
	camera.near = 0.15
	camera.far = 160.0
	camera.current = true
	cam_holder.add_child(camera)
	_cam_rest_pos = Vector3.ZERO
	_apply_camera_rotation()

	interact_area = Area3D.new()
	interact_area.name = "InteractSensor"
	interact_area.collision_layer = 0
	interact_area.collision_mask = 1 << 5 # layer 6: interactable
	interact_area.monitoring = true
	interact_area.monitorable = false
	var isphere := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 2.5
	isphere.shape = sph
	isphere.position = Vector3(0.0, 0.9, 0.0)
	interact_area.add_child(isphere)
	add_child(interact_area)
	interact_area.area_entered.connect(_on_interact_area_entered)
	interact_area.area_exited.connect(_on_interact_area_exited)


func _load_character_model() -> void:
	var ps := load(KNIGHT_SCENE) as PackedScene
	if ps == null:
		push_error("[Player] Failed to load Knight.glb")
		return
	knight_model = ps.instantiate()
	model_pivot.add_child(knight_model)

	anim_player = knight_model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim_player:
		for anim_name: String in LOOPING_ANIMS:
			if anim_player.has_animation(anim_name):
				anim_player.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
		_play_anim("Idle")

	var hand_r := knight_model.find_child("handslot_r", true, false) as Node3D
	var hand_l := knight_model.find_child("handslot_l", true, false) as Node3D
	var chest_slot := knight_model.find_child("chest", true, false) as Node3D

	if hand_r:
		battleaxe_node = _spawn_weapon_attachment(hand_r, BATTLEAXE_SCENE, "EquippedBattleaxe")
		staff_node = _spawn_weapon_attachment(hand_r, STAFF_SCENE, "EquippedEmberStaff")
		dagger_r_node = _spawn_weapon_attachment(hand_r, DAGGER_SCENE, "EquippedDaggerR")
		crossbow_node = _spawn_weapon_attachment(hand_r, CROSSBOW_SCENE, "EquippedArbalest")
		vulcan_maul_node = _spawn_weapon_attachment(hand_r, VULCAN_MAUL_SCENE, "EquippedVulcanMaul", Vector3.ONE * 0.64, Vector3(88.0, 0.0, 0.0))
		venom_cleaver_node = _spawn_weapon_attachment(hand_r, VENOM_CLEAVER_SCENE, "EquippedVenomCleaver", Vector3.ONE * 1.12)
		astral_spear_node = _spawn_weapon_attachment(hand_r, ASTRAL_SPEAR_SCENE, "EquippedAstralSpear", Vector3.ONE * 0.85, Vector3(86.0, 0.0, 0.0), Vector3(0.0, 0.0, -0.55))
	if hand_l:
		dagger_l_node = _spawn_weapon_attachment(hand_l, DAGGER_SCENE, "EquippedDaggerL")
		frost_shield_node = _spawn_weapon_attachment(hand_l, SPIKE_SHIELD_SCENE, "EquippedFrostShield")
		mire_shield_node = _spawn_weapon_attachment(hand_l, MIRE_SHIELD_SCENE, "EquippedMireShield")
	if chest_slot:
		quiver_node = _spawn_weapon_attachment(chest_slot, QUIVER_SCENE, "EquippedQuiver", Vector3.ONE * 0.95, Vector3.ZERO, Vector3(0.0, 0.1, -0.22))


func _spawn_weapon_attachment(
	parent_slot: Node3D,
	path: String,
	node_name: String,
	sc: Vector3 = Vector3.ONE,
	rot_deg: Vector3 = Vector3.ZERO,
	pos: Vector3 = Vector3.ZERO
) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var ps := load(path) as PackedScene
	if ps == null:
		return null
	var inst := ps.instantiate() as Node3D
	inst.name = node_name
	inst.scale = sc
	inst.rotation_degrees = rot_deg
	inst.position = pos
	inst.visible = false
	parent_slot.add_child(inst)
	return inst


func _sync_armor_visuals() -> void:
	if knight_model != null:
		GameManager.equipment.apply_armor_visuals_to_knight(knight_model)


func _sync_weapon_visuals(weapon_id: String) -> void:
	if knight_model == null:
		return
	for custom_n in [battleaxe_node, staff_node, dagger_r_node, dagger_l_node, crossbow_node, quiver_node, vulcan_maul_node, frost_shield_node, venom_cleaver_node, mire_shield_node, astral_spear_node]:
		if custom_n != null:
			(custom_n as Node3D).visible = false
	apply_sword_visuals_to_knight(knight_model, weapon_id)

	var w := GameManager.get_equipped_weapon()
	if slash_vfx and slash_vfx.mesh is TorusMesh:
		var mat := (slash_vfx.mesh as TorusMesh).material
		if mat is ShaderMaterial:
			(mat as ShaderMaterial).set_shader_parameter("trail_color", w.trail_color)
		elif mat is StandardMaterial3D:
			(mat as StandardMaterial3D).albedo_color = Color(w.trail_color.r, w.trail_color.g, w.trail_color.b, 0.45)


static func _tint_textured_weapon(mi: MeshInstance3D, tint: Color, met: float, rough: float, glint: Color = Color.BLACK, glint_e: float = 0.0) -> void:
	if mi == null or mi.mesh == null or mi.mesh.get_surface_count() == 0:
		return
	if not mi.has_meta("orig_wep_mat"):
		var base := mi.get_active_material(0)
		if base != null:
			mi.set_meta("orig_wep_mat", base.duplicate())
	var orig := mi.get_meta("orig_wep_mat", null) as StandardMaterial3D
	var mat := (orig.duplicate() as StandardMaterial3D) if orig != null else StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.metallic = met
	mat.roughness = rough
	if glint_e > 0.01:
		mat.emission_enabled = true
		mat.emission = glint
		mat.emission_energy_multiplier = glint_e
	else:
		mat.emission_enabled = false
	mi.set_surface_override_material(0, mat)


static func apply_sword_visuals_to_knight(knight_root: Node3D, weapon_id: String) -> void:
	if knight_root == null:
		return
	# Strictly manage Sword meshes only — Shields are owned by EquipmentSystem.apply_armor_visuals_to_knight()!
	for node_name: String in ["1H_Sword_Offhand", "2H_Sword", "1H_Sword"]:
		var n := knight_root.find_child(node_name, true, false) as Node3D
		if n:
			n.visible = false
			if n is MeshInstance3D:
				(n as MeshInstance3D).material_override = null
				(n as MeshInstance3D).set_surface_override_material(0, null)

	var sword_1h := knight_root.find_child("1H_Sword", true, false) as MeshInstance3D
	var sword_2h := knight_root.find_child("2H_Sword", true, false) as MeshInstance3D
	var wid := GameManager.normalize_weapon_id(weapon_id)
	match wid:
		"rare_sword":
			if sword_1h:
				sword_1h.visible = true
				_tint_textured_weapon(sword_1h, Color(0.72, 0.90, 1.0), 0.78, 0.22, Color(0.18, 0.56, 1.0), 0.14)
		"epic_sword":
			if sword_2h:
				sword_2h.visible = true
				_tint_textured_weapon(sword_2h, Color(0.80, 0.64, 1.0), 0.82, 0.20, Color(0.56, 0.22, 0.95), 0.18)
		"legendary_sword":
			if sword_2h:
				sword_2h.visible = true
				_tint_textured_weapon(sword_2h, Color(1.0, 0.90, 0.54), 0.88, 0.18, Color(1.0, 0.72, 0.16), 0.20)
		_:
			if sword_1h:
				sword_1h.visible = true


func set_touch_move_vector(vec: Vector2) -> void:
	_touch_move = vec


func add_touch_look_delta(delta_px: Vector2) -> void:
	if not controls_enabled or state == State.DEAD:
		return
	_touch_look_pending += delta_px
	_touch_look_idle_timer = 0.0


func trigger_touch_attack() -> void:
	if not controls_enabled or state == State.DEAD:
		return
	if state == State.ATTACK_LIGHT or state == State.ATTACK_HEAVY:
		if _attack_timer > _attack_duration * 0.40:
			_queued_attack = "light"
	elif state == State.LOCOMOTION:
		try_attack(false)


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled or state == State.DEAD:
		return
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		var sens := SaveManager.mouse_sensitivity * 0.012
		_cam_yaw -= mm.relative.x * sens
		_cam_pitch = clampf(_cam_pitch - mm.relative.y * sens, deg_to_rad(-54.0), deg_to_rad(14.0))
		_apply_camera_rotation()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not SaveManager.is_touch_enabled():
			if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED and not get_tree().paused:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _apply_camera_rotation() -> void:
	if camera_pivot:
		camera_pivot.rotation = Vector3(_cam_pitch, _cam_yaw, 0.0)


func add_trauma(amount: float) -> void:
	if _trauma <= 0.0:
		_last_shake_usec = Time.get_ticks_usec()
	_trauma = minf(1.0, _trauma + maxf(0.0, amount))


func _update_camera_shake() -> void:
	if camera == null:
		return
	if _trauma <= 0.0:
		camera.position = _cam_rest_pos
		return
	var now := Time.get_ticks_usec()
	var dt := clampf((now - _last_shake_usec) / 1_000_000.0, 0.0, 0.1)
	_last_shake_usec = now
	_trauma = maxf(0.0, _trauma - 1.7 * dt)
	var strength := _trauma * _trauma * SaveManager.screen_shake_strength
	_shake_time += dt * 36.0
	camera.position = _cam_rest_pos + Vector3(
		sin(_shake_time * 1.7) * 0.28 * strength,
		sin(_shake_time * 2.3) * 0.22 * strength,
		0.0
	)


func toggle_lock_on() -> void:
	if _locked_target != null and is_instance_valid(_locked_target):
		_clear_lock_on()
		return
	var best: Node3D = null
	var best_score := 22.0
	var cam_fwd := -Basis(Vector3.UP, _cam_yaw).z
	for n in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(n) or not (n is Node3D):
			continue
		if n.has_method("is_alive") and not n.is_alive():
			continue
		var enemy := n as Node3D
		var diff := enemy.global_position - global_position
		var dist := diff.length()
		if dist > 18.0 or dist < 0.2:
			continue
		if not _has_clear_attack_line(enemy.global_position + Vector3(0.0, 1.0, 0.0)):
			continue
		var dir := Vector3(diff.x, 0.0, diff.z).normalized()
		var angle_penalty := (1.0 - maxf(0.0, cam_fwd.dot(dir))) * 8.0
		var score := dist + angle_penalty
		if score < best_score:
			best_score = score
			best = enemy
	_locked_target = best
	if lock_reticle:
		lock_reticle.visible = (_locked_target != null)
	GameManager.lock_on_changed.emit(_locked_target)


func _clear_lock_on() -> void:
	_locked_target = null
	if lock_reticle:
		lock_reticle.visible = false
	GameManager.lock_on_changed.emit(null)


func _update_lock_on(delta: float) -> void:
	if _locked_target == null:
		return
	if not is_instance_valid(_locked_target) or (_locked_target.has_method("is_alive") and not _locked_target.is_alive()):
		_clear_lock_on()
		return
	var diff := _locked_target.global_position - global_position
	if diff.length() > 24.0:
		_clear_lock_on()
		return
	if lock_reticle:
		lock_reticle.visible = true
		lock_reticle.global_position = _locked_target.global_position + Vector3(0.0, 0.22, 0.0)
		lock_reticle.rotation.y += delta * 2.8
	var desired_yaw := atan2(-diff.x, -diff.z)
	_cam_yaw = lerp_angle(_cam_yaw, desired_yaw, minf(1.0, 3.2 * delta))
	_apply_camera_rotation()


func _process(delta: float) -> void:
	_update_camera_shake()
	_update_lock_on(delta)
	_update_dynamic_camera(delta)
	_update_aegis_dome(delta)
	if not controls_enabled or state == State.DEAD:
		_touch_look_pending = Vector2.ZERO
		return
	# Smooth damped 360-degree Android touch camera drag + gentle auto-follow behind the hero
	if _touch_look_pending.length_squared() > 0.0001:
		var step_frac := clampf(18.0 * delta, 0.22, 1.0)
		var consume := _touch_look_pending * step_frac
		_touch_look_pending -= consume
		var sens := 0.0068 + SaveManager.mouse_sensitivity * 0.015
		_cam_yaw -= consume.x * sens
		_cam_pitch = clampf(_cam_pitch - consume.y * sens * 0.82, deg_to_rad(-46.0), deg_to_rad(10.0))
		_apply_camera_rotation()
	else:
		_touch_look_idle_timer += delta
		if SaveManager.is_touch_enabled() and _locked_target == null and _touch_look_idle_timer > 0.85 and _touch_move.length() > 0.30 and absf(_touch_move.x) > 0.25:
			# Gentle camera auto-follow like Genshin/Zelda when turning with the left stick
			var turn_rate := clampf(_touch_move.x, -1.0, 1.0) * 1.05 * delta
			_cam_yaw -= turn_rate
			_apply_camera_rotation()
	var rx := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	var ry := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	if absf(rx) > 0.18 or absf(ry) > 0.18:
		_cam_yaw -= rx * 2.3 * delta
		_cam_pitch = clampf(_cam_pitch - ry * 1.8 * delta, deg_to_rad(-46.0), deg_to_rad(10.0))
		_apply_camera_rotation()


func _update_dynamic_camera(delta: float) -> void:
	if spring_arm == null or camera == null:
		return
	var boss_rooms: Array[String] = [
		"room_12_boss_arena", "room_13_ossuary_vault", "room_26_throne_of_permafrost",
		"room_36_core_crucible", "room_44_matriarch_bog", "room_52_astral_sanctum", "boss_rush_arena"
	]
	var in_boss := boss_rooms.has(GameManager.current_room_id)
	var target_len := 8.2 if in_boss else (7.2 if _locked_target != null else 6.4)
	spring_arm.spring_length = lerpf(spring_arm.spring_length, target_len, minf(1.0, 4.0 * delta))
	var target_fov := 72.0 if in_boss else 68.0
	camera.fov = lerpf(camera.fov, target_fov, minf(1.0, 4.0 * delta))
	# Prevent camera from jamming inside the Knight's chibi helmet in tight wall corners!
	var hit_len := spring_arm.get_hit_length()
	if controls_enabled and hit_len < 2.6:
		_cam_pitch = lerpf(_cam_pitch, deg_to_rad(-34.0), minf(1.0, 6.0 * delta))
		_apply_camera_rotation()
	if knight_model != null:
		if hit_len < 1.95:
			knight_model.visible = false
		elif hit_len > 2.15:
			knight_model.visible = true


func _update_aegis_dome(delta: float) -> void:
	if aegis_dome == null:
		return
	if _aegis_pop_timer > 0.0:
		_aegis_pop_timer = maxf(0.0, _aegis_pop_timer - delta)
	var shield_active := (state != State.DEAD) and (GameManager.absorb_shield > 0.05 or _aegis_pop_timer > 0.0)
	if _prev_shield_active and not shield_active and state != State.DEAD:
		# Crisp cyan shatter burst when Aegis Barrier breaks!
		VFXManager.spawn_burst(global_position + Vector3(0.0, 1.05, 0.0), Color(0.38, 0.95, 1.0), 14, 5.4, 0.12, 0.36)
		AudioManager.play_sfx("block_parry", 0.14, -1.0)
	_prev_shield_active = shield_active
	aegis_dome.visible = shield_active
	if aegis_ring != null:
		aegis_ring.visible = shield_active
	if not shield_active:
		return
	var t_now := Time.get_ticks_msec() * 0.001
	var sc := 1.0 + sin(t_now * 4.5) * 0.035
	if _aegis_pop_timer > 0.30:
		var prog := clampf((0.55 - _aegis_pop_timer) / 0.25, 0.0, 1.0)
		sc = lerpf(0.35, 1.14, prog)
	elif _aegis_pop_timer > 0.0:
		var settle := clampf((0.30 - _aegis_pop_timer) / 0.30, 0.0, 1.0)
		sc = lerpf(1.14, 1.0, settle)
	aegis_dome.scale = Vector3.ONE * sc
	aegis_dome.rotation.y += delta * 1.4
	if aegis_ring != null:
		aegis_ring.scale = Vector3(sc, 0.25, sc)
		aegis_ring.rotation.y -= delta * 2.8


func _physics_process(delta: float) -> void:
	_update_interactable_prompt()
	_tick_blizzard_tempest(delta)

	if state == State.DEAD:
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
		if not is_on_floor():
			velocity.y -= GRAVITY * delta
		move_and_slide()
		return

	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)
	if _riposte_timer > 0.0:
		_riposte_timer = maxf(0.0, _riposte_timer - delta)
	if _combo_reset_timer > 0.0:
		_combo_reset_timer = maxf(0.0, _combo_reset_timer - delta)
		if _combo_reset_timer <= 0.0:
			_combo_step = 0

	if GameManager.player_mana < GameManager.get_max_mana():
		GameManager.restore_mana(GameManager.get_mana_regen() * delta)

	if _stamina_regen_delay > 0.0:
		_stamina_regen_delay = maxf(0.0, _stamina_regen_delay - delta)
	elif state == State.LOCOMOTION and GameManager.player_stamina < GameManager.get_max_stamina():
		var regen_mult := 0.45 if _is_blocking else 1.0
		GameManager.player_stamina = minf(
			GameManager.get_max_stamina(),
			GameManager.player_stamina + GameManager.get_stamina_regen() * regen_mult * delta
		)
		GameManager.stats_changed.emit()

	if controls_enabled:
		if Input.is_action_just_pressed("interact"):
			trigger_interact()
		if Input.is_action_just_pressed("use_potion"):
			trigger_use_potion()
		if Input.is_action_just_pressed("lock_on"):
			toggle_lock_on()
		if InputMap.has_action("character_tome") and Input.is_action_just_pressed("character_tome"):
			GameManager.character_tome_requested.emit(0)
		if InputMap.has_action("toggle_map") and Input.is_action_just_pressed("toggle_map"):
			GameManager.full_map_requested.emit()
		if Input.is_action_just_pressed("swap_weapon") and state == State.LOCOMOTION:
			if GameManager.swap_weapon():
				AudioManager.play_sfx("weapon_swap", 0.06)
		if Input.is_action_just_pressed("jump"):
			_jump_buffer = 0.14
		if Input.is_action_just_pressed("skill_1"):
			try_cast_skill(0)
		elif Input.is_action_just_pressed("skill_2"):
			try_cast_skill(1)
		elif Input.is_action_just_pressed("skill_3"):
			try_cast_skill(2)
		elif Input.is_action_just_pressed("skill_4"):
			try_cast_skill(3)
		elif InputMap.has_action("overdrive") and Input.is_action_just_pressed("overdrive"):
			GameManager.try_trigger_overdrive()

	if _jump_buffer > 0.0:
		_jump_buffer = maxf(0.0, _jump_buffer - delta)

	if is_on_floor():
		if not _was_on_floor and velocity.y < -4.0:
			AudioManager.play_sfx("footstep", 0.12, -2.0)
			VFXManager.spawn_burst(global_position + Vector3(0, 0.1, 0), Color(0.65, 0.62, 0.58), 6, 2.2, 0.08, 0.25)
		_coyote_timer = 0.12
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
		velocity.y -= GRAVITY * delta
	_was_on_floor = is_on_floor()

	match state:
		State.LOCOMOTION:
			_tick_locomotion(delta)
		State.ATTACK_LIGHT, State.ATTACK_HEAVY:
			_tick_attack(delta)
		State.DODGE:
			_tick_dodge(delta)
		State.SKILL:
			_tick_skill(delta)
		State.HURT:
			_tick_hurt(delta)

	if conveyor_velocity.length_squared() > 0.001:
		velocity.x += conveyor_velocity.x * delta * 8.0
		velocity.z += conveyor_velocity.z * delta * 8.0
		conveyor_velocity = conveyor_velocity.move_toward(Vector3.ZERO, 14.0 * delta)

	move_and_slide()


func _tick_blizzard_tempest(delta: float) -> void:
	if _tempest_remaining <= 0.0:
		if tempest_ring and tempest_ring.visible:
			tempest_ring.visible = false
		return
	_tempest_remaining = maxf(0.0, _tempest_remaining - delta)
	if tempest_ring:
		tempest_ring.visible = true
		tempest_ring.rotation.y += delta * 6.5
	_tempest_pulse_accum += delta
	if _tempest_pulse_accum >= 0.75:
		_tempest_pulse_accum -= 0.75
		var pulse_dmg := 18.0 * GameManager.get_spell_power_multiplier()
		VFXManager.spawn_burst(global_position + Vector3(0.0, 0.8, 0.0), Color(0.42, 0.94, 1.0), 10, 5.0, 0.11, 0.35)
		for n in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(n) or not (n is Node3D):
				continue
			if n.has_method("is_alive") and not n.is_alive():
				continue
			var enemy := n as Node3D
			if enemy.global_position.distance_to(global_position) <= 3.6:
				if enemy.has_method("take_damage"):
					enemy.take_damage(pulse_dmg, Vector3.ZERO, 15.0, false)
				var esc := enemy.get_node_or_null("StatusComponent") as StatusComponent
				if esc != null:
					esc.apply_status("frostbite", 16.0, -1.0, 1, true)


func _get_move_input_world() -> Vector3:
	if not controls_enabled:
		return Vector3.ZERO
	var raw := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if _touch_move.length_squared() > raw.length_squared():
		raw = _touch_move
	if raw.length() < 0.08:
		return Vector3.ZERO
	if raw.length() > 1.0:
		raw = raw.normalized()
	var basis_yaw := Basis(Vector3.UP, _cam_yaw)
	var forward := -basis_yaw.z
	var right := basis_yaw.x
	var dir := (right * raw.x - forward * raw.y)
	dir.y = 0.0
	return dir.normalized() * minf(1.0, raw.length())


func _tick_locomotion(delta: float) -> void:
	var move_dir := _get_move_input_world()
	var wants_block := controls_enabled and Input.is_action_pressed("block") and is_on_floor()
	if wants_block and not _is_blocking:
		_block_start_time = Time.get_ticks_msec() / 1000.0
	_is_blocking = wants_block

	if controls_enabled:
		if Input.is_action_just_pressed("dodge") and is_on_floor():
			if try_dodge(move_dir):
				return
		# On Android, ignore emulated mouse-from-touch clicks so touching screen to rotate camera NEVER attacks!
		if not SaveManager.is_touch_enabled():
			if Input.is_action_just_pressed("attack_heavy"):
				if try_attack(true):
					return
			elif Input.is_action_just_pressed("attack_light"):
				if try_attack(false):
					return

	if _jump_buffer > 0.0 and _coyote_timer > 0.0 and not _is_blocking:
		velocity.y = JUMP_VELOCITY
		_jump_buffer = 0.0
		_coyote_timer = 0.0
		_play_anim("Jump_Start", true)
		AudioManager.play_sfx("dodge", 0.14, -4.0)

	var touch_auto_sprint := SaveManager.is_touch_enabled() and _touch_move.length() > 0.75 and not _is_blocking and GameManager.player_stamina > 4.0
	var is_sprinting := controls_enabled and (Input.is_action_pressed("sprint") or touch_auto_sprint) and move_dir.length() > 0.2 and not _is_blocking and GameManager.player_stamina > 4.0
	if is_sprinting:
		_spend_stamina((4.5 if touch_auto_sprint else 16.0) * delta)
	var status_spd := status.get_move_speed_multiplier() if status != null else 1.0
	var speed_mult := GameManager.get_move_speed_mult() * status_spd
	var sprint_spd := 7.6 if touch_auto_sprint else SPRINT_SPEED
	var target_speed := (BLOCK_SPEED if _is_blocking else (sprint_spd if is_sprinting else WALK_SPEED)) * speed_mult
	var horiz_vel := move_dir * target_speed

	var traction := GameManager.equipment.get_ice_traction_mult() if (ice_surface_contacts > 0 and is_on_floor()) else 1.0
	var accel := (18.0 if is_on_floor() else 7.5) * traction
	velocity.x = move_toward(velocity.x, horiz_vel.x, accel * delta * 2.5)
	velocity.z = move_toward(velocity.z, horiz_vel.z, accel * delta * 2.5)

	if move_dir.length() > 0.1:
		var target_yaw := atan2(move_dir.x, move_dir.z)
		model_pivot.rotation.y = lerp_angle(model_pivot.rotation.y, target_yaw, minf(1.0, 12.0 * delta))
	elif _is_blocking or _locked_target != null:
		var aim_dir := -Basis(Vector3.UP, _cam_yaw).z
		if _locked_target != null and is_instance_valid(_locked_target):
			aim_dir = (_locked_target.global_position - global_position).normalized()
		model_pivot.rotation.y = lerp_angle(model_pivot.rotation.y, atan2(aim_dir.x, aim_dir.z), minf(1.0, 12.0 * delta))

	if not is_on_floor():
		if velocity.y < -1.0:
			_play_anim("Jump_Idle")
	elif _is_blocking:
		_play_anim("Blocking")
	elif move_dir.length() > 0.15:
		_play_anim("Running_A" if (is_sprinting or move_dir.length() > 0.65) else "Walking_A")
		_footstep_timer -= delta
		if _footstep_timer <= 0.0:
			AudioManager.play_sfx("footstep", 0.12, -5.0)
			_footstep_timer = 0.30 if is_sprinting else 0.42
	else:
		var w_style := GameManager.get_equipped_weapon().style
		var idle_clip := "Idle"
		if w_style == "2h_heavy":
			idle_clip = "2H_Melee_Idle"
		elif w_style == "crossbow_ranged":
			idle_clip = "2H_Ranged_Aiming"
		_play_anim(idle_clip)


func try_dodge(dir: Vector3 = Vector3.ZERO) -> bool:
	if state == State.DEAD or state == State.DODGE:
		return false
	var cost := DODGE_STAMINA * GameManager.get_dodge_stamina_mult()
	if GameManager.player_stamina < cost * 0.6:
		return false
	_spend_stamina(cost)
	_is_blocking = false
	slash_vfx.visible = false
	state = State.DODGE
	_dodge_timer = DODGE_DURATION
	_invuln_timer = DODGE_IFRAMES
	_dodge_dir = dir.normalized() if dir.length() > 0.1 else Vector3(sin(model_pivot.rotation.y), 0.0, cos(model_pivot.rotation.y))
	model_pivot.rotation.y = atan2(_dodge_dir.x, _dodge_dir.z)
	_play_anim("Dodge_Forward", true)
	AudioManager.play_sfx("dodge", 0.10)
	VFXManager.spawn_burst(global_position + Vector3(0, 0.25, 0), Color(0.75, 0.72, 0.66), 6, 3.0, 0.09, 0.28)
	_grant_phantom_step_if_unlocked()
	return true


func _grant_phantom_step_if_unlocked() -> void:
	var p_rank := GameManager.skill_trees.get_phantom_step_rank()
	if p_rank > 0 and status != null:
		status.apply_status(StatusComponent.STATUS_PHANTOM_HASTE, 1.0, 3.2, 1, true)
		_phantom_crit_bonus = 0.20 * float(p_rank)


func _tick_dodge(delta: float) -> void:
	_dodge_timer -= delta
	var speed_curve := clampf(_dodge_timer / DODGE_DURATION, 0.25, 1.0)
	velocity.x = _dodge_dir.x * DODGE_SPEED * speed_curve
	velocity.z = _dodge_dir.z * DODGE_SPEED * speed_curve
	if _dodge_timer <= 0.0:
		state = State.LOCOMOTION


func try_cast_skill(idx: int) -> bool:
	if state == State.DEAD or state == State.HURT or state == State.SKILL:
		return false
	if idx < 0 or idx >= 4:
		return false
	if GameManager.skill_cooldowns[idx] > 0.01:
		return false
	var mana_cost: float = GameManager.SKILL_MANA_COSTS[idx]
	if not GameManager.spend_mana(mana_cost):
		GameManager.toast_requested.emit("Not enough Mana!", Color(0.45, 0.72, 1.0))
		return false

	GameManager.skill_cooldowns[idx] = GameManager.SKILL_MAX_COOLDOWNS[idx]
	GameManager.skills_updated.emit()
	_is_blocking = false
	slash_vfx.visible = false
	state = State.SKILL
	_skill_index = idx
	_skill_timer = 0.0
	_skill_triggered = false
	_skill_second_hit = false
	_hit_targets.clear()

	var fwd := Vector3(sin(model_pivot.rotation.y), 0.0, cos(model_pivot.rotation.y))
	var smart_target := _locked_target if (_locked_target != null and is_instance_valid(_locked_target)) else _find_nearest_visible_enemy(16.0 if idx == 1 else 10.5)
	if smart_target != null:
		var d := smart_target.global_position - global_position
		d.y = 0.0
		if d.length() > 0.1:
			fwd = d.normalized()
			model_pivot.rotation.y = atan2(fwd.x, fwd.z)
	_dash_dir = fwd

	GameManager.register_style_action("skill_%d" % idx, 16.0, 9.0, false)
	match idx:
		0: # Cyclone Spin (Full Movement Control + Double Hit Tornado!)
			_skill_duration = 0.56
			_play_anim("2H_Melee_Attack_Spin", true)
			AudioManager.play_sfx("swing_heavy", 0.06, 2.5)
		1: # Meteor Fireball (Auto-Aim + Massive 4.0m AoE Blast!)
			_skill_duration = 0.44
			_play_anim("Throw", true)
			VFXManager.spawn_burst(global_position + Vector3(0.0, 1.25, 0.0), Color(1.0, 0.46, 0.14), 8, 3.2, 0.10, 0.26)
			AudioManager.play_sfx("portal_activate", 0.12, -1.0)
		2: # Aegis Frost-Nova (Visible Shield Slam + Glowing 3D Aegis Dome + 5.5m Frost Stun!)
			_skill_duration = 0.54
			_aegis_pop_timer = 0.55
			_play_anim("Block_Attack", true)
			AudioManager.play_sfx("block_parry", 0.06, 1.8)
			AudioManager.play_sfx("shrine_upgrade", 0.06, 2.5)
		3: # Phantom Dash Strike (Auto-Target Critical Blink + 35% CD Refund on Kill!)
			_skill_duration = 0.34
			_invuln_timer = 0.48
			var w_st := GameManager.get_equipped_weapon().style
			_play_anim("2H_Melee_Attack_Stab" if w_st == "2h_heavy" else "1H_Melee_Attack_Stab", true)
			slash_vfx.visible = true
			AudioManager.play_sfx("swing_heavy", 0.14, 2.0)
			_grant_phantom_step_if_unlocked()
	return true


func _tick_skill(delta: float) -> void:
	_skill_timer += delta
	var sword_base := GameManager.get_equipped_weapon().light_damage
	var power_mult := GameManager.get_damage_multiplier() * (0.55 + 0.45 * GameManager.get_spell_power_multiplier())

	match _skill_index:
		0: # Cyclone Spin — Move freely while spinning & hit TWICE for huge AoE burst!
			var move_dir := _get_move_input_world()
			velocity.x = move_toward(velocity.x, move_dir.x * WALK_SPEED * 0.92, 22.0 * delta)
			velocity.z = move_toward(velocity.z, move_dir.z * WALK_SPEED * 0.92, 22.0 * delta)
			model_pivot.rotation.y += delta * 18.0
			slash_vfx.visible = true
			if not _skill_triggered and _skill_timer >= 0.14:
				_skill_triggered = true
				var dmg1 := sword_base * 1.25 * power_mult
				VFXManager.spawn_skill_burst(global_position, Color(1.0, 0.78, 0.22), 4.6)
				GameManager.request_shake(0.35)
				_aoe_damage_enemies(global_position, 4.6, dmg1, 65.0, 6.0, false)
			if not _skill_second_hit and _skill_timer >= 0.36:
				_skill_second_hit = true
				var dmg2 := sword_base * 1.35 * power_mult
				VFXManager.spawn_shockwave_ring(global_position, 4.8, Color(1.0, 0.56, 0.14), 0.38)
				AudioManager.play_sfx("swing_heavy", 0.10, 2.0)
				GameManager.request_shake(0.45)
				_aoe_damage_enemies(global_position, 4.8, dmg2, 105.0, 10.5, true, "burn")
		1: # Meteor Fireball — Auto-aiming blazing meteor with giant 4.0m AoE explosion!
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
			if not _skill_triggered and _skill_timer >= 0.14:
				_skill_triggered = true
				var target := _locked_target if (_locked_target != null and is_instance_valid(_locked_target)) else _find_nearest_visible_enemy(18.0)
				var base_dir := _get_aim_direction()
				if target != null:
					base_dir = ((target.global_position + Vector3(0.0, 1.0, 0.0)) - (global_position + Vector3(0.0, 1.25, 0.0))).normalized()
					model_pivot.rotation.y = atan2(base_dir.x, base_dir.z)
				var origin := global_position + Vector3(0.0, 1.25, 0.0) + base_dir * 0.85
				var orb_dmg := sword_base * 2.85 * power_mult
				var proj := CombatProjectile.spawn_projectile(
					get_parent(), origin, base_dir, true, 22.0, orb_dmg,
					Color(1.0, 0.40, 0.10), 4.0, target, false, true, self
				)
				proj.poise_damage = 85.0
				proj.knockback = 10.0
				proj.configure_elemental("burn", 1.0, 18.0, 0)
				GameManager.request_shake(0.32)
		2: # Aegis Frost-Nova — Scaling 35% Max HP Shield + Poison/Burn Cure + 5.5m Frost Shockwave!
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
			if not _skill_triggered and _skill_timer >= 0.16:
				_skill_triggered = true
				var shield_val := maxf(55.0, GameManager.get_max_hp() * 0.35) + GameManager.skill_trees.get_aegis_extra_shield()
				GameManager.absorb_shield = maxf(GameManager.absorb_shield, shield_val)
				if status != null:
					status.cleanse_negative()
				GameManager.stats_changed.emit()
				VFXManager.spawn_skill_burst(global_position, Color(0.32, 0.92, 1.0), 5.5)
				VFXManager.spawn_shockwave_ring(global_position, 5.5, Color(0.45, 0.96, 1.0), 0.42)
				VFXManager.spawn_damage_number(global_position + Vector3(0, 0.4, 0), "+%d SHIELD" % roundi(shield_val), Color(0.38, 0.92, 1.0), true)
				GameManager.request_shake(0.48)
				_aoe_damage_enemies(global_position, 5.5, sword_base * 2.10 * power_mult, 130.0, 10.0, true, "frostbite")
		3: # Phantom Dash Strike — Auto-Target Critical Blink + 35% Cooldown Refund on Kill!
			velocity.x = _dash_dir.x * 24.0
			velocity.z = _dash_dir.z * 24.0
			if not _skill_triggered and _skill_timer >= 0.06:
				_skill_triggered = true
				VFXManager.spawn_lightning_trail(global_position, global_position + _dash_dir * 6.5, Color(0.82, 0.34, 1.0))
			for n in get_tree().get_nodes_in_group("enemies"):
				if not is_instance_valid(n) or not (n is Node3D):
					continue
				if n.has_method("is_alive") and not n.is_alive():
					continue
				var tid := n.get_instance_id()
				if _hit_targets.has(tid):
					continue
				var enemy := n as Node3D
				if global_position.distance_to(enemy.global_position) <= 2.65:
					if not _has_clear_attack_line(enemy.global_position + Vector3(0.0, 1.0, 0.0)):
						continue
					_hit_targets[tid] = true
					var dealt := sword_base * 3.25 * power_mult
					if enemy.has_method("take_damage"):
						enemy.take_damage(dealt, _dash_dir * 10.5, 95.0, true)
						GameManager.apply_player_on_hit_effects(enemy, dealt, true, true, false, true)
						VFXManager.spawn_hit_sparks(enemy.global_position + Vector3(0, 1.0, 0), true)
						VFXManager.spawn_damage_number(enemy.global_position + Vector3(0, 0.75, 0), "CRIT!", Color(0.88, 0.50, 1.0), true)
						GameManager.hit_stop(0.06, 0.06)
						if enemy.has_method("is_alive") and not enemy.is_alive():
							GameManager.skill_cooldowns[3] = maxf(0.5, GameManager.skill_cooldowns[3] * 0.65)
							GameManager.skills_updated.emit()

	if _skill_timer >= _skill_duration:
		slash_vfx.visible = false
		state = State.LOCOMOTION


func _aoe_damage_enemies(
	center: Vector3,
	radius: float,
	dmg: float,
	poise_dmg: float,
	kb_force: float,
	apply_stun: bool,
	extra_status: String = ""
) -> void:
	for n in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(n) or not (n is Node3D):
			continue
		if n.has_method("is_alive") and not n.is_alive():
			continue
		var enemy := n as Node3D
		if enemy.global_position.distance_to(center) <= radius + float(enemy.get_meta("hit_radius", 0.65)):
			if not _has_clear_attack_line(enemy.global_position + Vector3(0.0, 1.0, 0.0)):
				continue
			var kb := (enemy.global_position - center).normalized() * kb_force
			if enemy.has_method("take_damage"):
				enemy.take_damage(dmg, kb, poise_dmg, true)
				GameManager.apply_player_on_hit_effects(enemy, dmg, true, false, false, true)
			if not extra_status.is_empty():
				var esc := enemy.get_node_or_null("StatusComponent") as StatusComponent
				if esc != null:
					esc.apply_status(extra_status, 16.0, -1.0, 1, true)
			if apply_stun and enemy.has_method("apply_stagger"):
				enemy.apply_stagger(1.5)
	for b in get_tree().get_nodes_in_group("breakables"):
		if is_instance_valid(b) and (b as Node3D).global_position.distance_to(center) <= radius:
			if not _has_clear_attack_line((b as Node3D).global_position + Vector3(0.0, 0.6, 0.0)):
				continue
			if b.has_method("take_damage"):
				b.take_damage(dmg, Vector3.ZERO, poise_dmg, true)


func _get_aim_direction() -> Vector3:
	if _locked_target != null and is_instance_valid(_locked_target):
		var origin := global_position + Vector3(0.0, 1.2, 0.0)
		return ((_locked_target.global_position + Vector3(0.0, 1.0, 0.0)) - origin).normalized()
	return Vector3(sin(model_pivot.rotation.y), 0.0, cos(model_pivot.rotation.y)).normalized()


func try_attack(is_heavy: bool) -> bool:
	if state == State.DEAD or state == State.DODGE or state == State.HURT or state == State.SKILL:
		return false
	var weapon := GameManager.get_equipped_weapon()
	var cost := weapon.stamina_cost_heavy if is_heavy else weapon.stamina_cost_light
	if GameManager.player_stamina < cost * 0.5:
		return false
	var mana_cost := weapon.mana_cost_heavy if is_heavy else weapon.mana_cost_light
	if mana_cost > 0.0 and not GameManager.spend_mana(mana_cost):
		GameManager.toast_requested.emit("Low Mana for Arcane Cast!", Color(0.45, 0.72, 1.0))
		return false

	_spend_stamina(cost)
	_is_blocking = false
	_attack_is_heavy = is_heavy
	_ranged_fired = false
	_heavy_slam_triggered = false
	state = State.ATTACK_HEAVY if is_heavy else State.ATTACK_LIGHT
	_attack_timer = 0.0
	_queued_attack = ""
	_hit_targets.clear()

	var atk_rate := (status.get_attack_speed_multiplier() if status != null else 1.0) * (1.22 if GameManager.combo_style.is_overdrive_active() else 1.0)
	var inv_rate := 1.0 / maxf(0.5, atk_rate)

	var move_dir := _get_move_input_world()
	if _locked_target != null and is_instance_valid(_locked_target):
		var ld := _locked_target.global_position - global_position
		ld.y = 0.0
		if ld.length() > 0.1:
			model_pivot.rotation.y = atan2(ld.x, ld.z)
	else:
		# Soft combat auto-face toward nearest enemy within reach+2.4m (huge feel boost on Android & PC!)
		var auto_dir := _find_soft_target_dir(weapon.reach + 2.4)
		if auto_dir.length() > 0.1:
			model_pivot.rotation.y = atan2(auto_dir.x, auto_dir.z)
		elif move_dir.length() > 0.15:
			model_pivot.rotation.y = atan2(move_dir.x, move_dir.z)

	_attack_duration = (weapon.heavy_duration if is_heavy else weapon.light_duration) * inv_rate
	_attack_hit_start = (weapon.heavy_hit_start if is_heavy else weapon.hit_window_start) * inv_rate
	_attack_hit_end = (weapon.heavy_hit_end if is_heavy else weapon.hit_window_end) * inv_rate

	match weapon.style:
		"staff_ranged":
			_play_anim("Spellcast_Raise" if is_heavy else "Spellcast_Shoot", true)
			AudioManager.play_sfx("portal_activate" if is_heavy else "swing_light", 0.15, -3.0)
		"crossbow_ranged":
			_play_anim("2H_Ranged_Shoot", true)
			AudioManager.play_sfx("swing_heavy" if is_heavy else "swing_light", 0.10, 2.0)
		"dual_daggers":
			if is_heavy:
				_play_anim("Dualwield_Melee_Attack_Stab", true)
				AudioManager.play_sfx("swing_heavy", 0.12, 3.0)
			else:
				_combo_step = (_combo_step % 3) + 1
				_combo_reset_timer = 1.15
				var d_clips: Array[String] = ["Dualwield_Melee_Attack_Slice", "Dualwield_Melee_Attack_Chop", "Dualwield_Melee_Attack_Stab"]
				_play_anim(d_clips[_combo_step - 1], true)
				AudioManager.play_sfx("swing_light", 0.14, 3.0)
		_:
			if is_heavy:
				var h_anim := "2H_Melee_Attack_Spin" if weapon.style == "2h_heavy" else "1H_Melee_Attack_Chop"
				_play_anim(h_anim, true)
				AudioManager.play_sfx("swing_heavy", 0.08)
			else:
				_combo_step = (_combo_step % 3) + 1
				_combo_reset_timer = 1.15
				var clip: String = ""
				if weapon.style == "2h_heavy":
					var h_clips: Array[String] = ["2H_Melee_Attack_Slice", "2H_Melee_Attack_Chop", "2H_Melee_Attack_Spin"]
					clip = h_clips[_combo_step - 1]
				else:
					var l_clips: Array[String] = ["1H_Melee_Attack_Slice_Diagonal", "1H_Melee_Attack_Slice_Horizontal", "1H_Melee_Attack_Chop"]
					clip = l_clips[_combo_step - 1]
				_play_anim(clip, true)
				AudioManager.play_sfx("swing_light", 0.12)
	return true


func _tick_attack(delta: float) -> void:
	_attack_timer += delta
	var weapon := GameManager.get_equipped_weapon()
	var forward := Vector3(sin(model_pivot.rotation.y), 0.0, cos(model_pivot.rotation.y))

	if weapon.style == "staff_ranged":
		velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 18.0 * delta)
		if not _ranged_fired and _attack_timer >= _attack_hit_start:
			_ranged_fired = true
			var mult := GameManager.get_spell_power_multiplier()
			if _attack_is_heavy:
				VFXManager.spawn_skill_burst(global_position, Color(0.84, 0.35, 1.0), 3.8)
				VFXManager.spawn_scorch_decal(global_position, 2.0, 10.0)
				_aoe_damage_enemies(global_position, 3.8, weapon.heavy_damage * mult, weapon.poise_damage_heavy, 9.0, false, weapon.status_id)
			else:
				var aim := _get_aim_direction()
				var origin := global_position + Vector3(0.0, 1.25, 0.0) + aim * 0.8
				var homing := _locked_target if _locked_target != null else _find_nearest_enemy_node(14.0)
				var proj := CombatProjectile.spawn_projectile(
					get_parent(), origin, aim, true, 19.5, weapon.light_damage * mult,
					Color(0.84, 0.38, 1.0), 0.0, homing, false, false, self
				)
				proj.configure_elemental(weapon.status_id, weapon.status_chance_light, weapon.status_power, 0)
	elif weapon.style == "crossbow_ranged":
		velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 18.0 * delta)
		if not _ranged_fired and _attack_timer >= _attack_hit_start:
			_ranged_fired = true
			var dmg_mult := GameManager.get_damage_multiplier()
			var aim := _get_aim_direction()
			var origin := global_position + Vector3(0.0, 1.20, 0.0) + aim * 0.85
			if _attack_is_heavy:
				# 3-Bolt Explosive Siege Spread Fan!
				var fan_angles: Array[float] = [-11.0, 0.0, 11.0]
				for ang: float in fan_angles:
					var d := aim.rotated(Vector3.UP, deg_to_rad(ang))
					var bproj := CombatProjectile.spawn_projectile(
						get_parent(), origin, d, true, 25.0, weapon.heavy_damage * dmg_mult,
						Color(1.0, 0.62, 0.18), 1.85, null, true, true, self
					)
					bproj.configure_elemental("burn", 0.55, 14.0, 0)
				add_trauma(0.30)
			else:
				# High-velocity armor-piercing bolt
				var bproj := CombatProjectile.spawn_projectile(
					get_parent(), origin, aim, true, 28.0, weapon.light_damage * dmg_mult,
					Color(0.95, 0.86, 0.45), 0.0, null, true, false, self
				)
				bproj.configure_elemental(weapon.status_id, weapon.status_chance_light, weapon.status_power, weapon.projectile_pierce)
				add_trauma(0.15)
	else:
		if _attack_timer < _attack_hit_start + 0.06:
			var lunge := 4.4 if _attack_is_heavy else 3.2
			velocity.x = forward.x * lunge
			velocity.z = forward.z * lunge
		else:
			velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)

		var in_hit_window := _attack_timer >= _attack_hit_start and _attack_timer <= _attack_hit_end
		slash_vfx.visible = in_hit_window
		if in_hit_window:
			slash_vfx.rotation.y = lerpf(-1.1, 1.1, (_attack_timer - _attack_hit_start) / maxf(0.01, _attack_hit_end - _attack_hit_start))
			_perform_melee_hit_check()

		# Vulcan's Maul / Earthshatter Heavy Slam AoE detonation
		if _attack_is_heavy and not _heavy_slam_triggered and _attack_timer >= (_attack_hit_start + _attack_hit_end) * 0.5:
			var has_earth := (weapon.style == "2h_heavy" and GameManager.skill_trees.has_capstone("van_earthshatter"))
			if weapon.heavy_explosive_aoe > 0.1 or has_earth:
				_heavy_slam_triggered = true
				var slam_pos := global_position + forward * 1.6
				var slam_rad := maxf(weapon.heavy_explosive_aoe, 3.2 if has_earth else 0.0)
				VFXManager.spawn_shockwave_ring(slam_pos, slam_rad, Color(1.0, 0.42, 0.10), 0.45)
				VFXManager.spawn_scorch_decal(slam_pos, slam_rad * 0.65, 10.0)
				AudioManager.play_sfx("boss_slam", 0.12, 1.0)
				add_trauma(0.45)
				_aoe_damage_enemies(slam_pos, slam_rad, weapon.heavy_damage * 0.55 * GameManager.get_damage_multiplier(), 55.0, 7.5, has_earth, "burn")

	if controls_enabled and _attack_timer > _attack_duration * 0.45:
		if not SaveManager.is_touch_enabled():
			if Input.is_action_just_pressed("attack_light"):
				_queued_attack = "light"
			elif Input.is_action_just_pressed("attack_heavy"):
				_queued_attack = "heavy"
		if Input.is_action_just_pressed("dodge") and _attack_timer > _attack_hit_end:
			if try_dodge(_get_move_input_world()):
				return

	if _attack_timer >= _attack_duration:
		slash_vfx.visible = false
		state = State.LOCOMOTION
		if _queued_attack == "light":
			try_attack(false)
		elif _queued_attack == "heavy":
			try_attack(true)


func _perform_melee_hit_check() -> void:
	var weapon := GameManager.get_equipped_weapon()
	var forward := Vector3(sin(model_pivot.rotation.y), 0.0, cos(model_pivot.rotation.y))
	var cos_half_arc := cos(deg_to_rad(weapon.arc_degrees * 0.5))
	var base_dmg := weapon.heavy_damage if _attack_is_heavy else weapon.light_damage
	var is_finisher := (not _attack_is_heavy and _combo_step == 3)
	var combo_bonus := 1.18 if is_finisher else 1.0
	var poise_dmg := (weapon.poise_damage_heavy if _attack_is_heavy else weapon.poise_damage_light) * GameManager.skill_trees.get_poise_damage_mult()
	if GameManager.equipment.has_set_bonus("vanguard_crusader", 2):
		poise_dmg *= 1.20

	var candidates: Array[Node] = []
	candidates.append_array(get_tree().get_nodes_in_group("enemies"))
	candidates.append_array(get_tree().get_nodes_in_group("breakables"))

	for node in candidates:
		if not is_instance_valid(node) or not (node is Node3D):
			continue
		var target := node as Node3D
		var tid := target.get_instance_id()
		if _hit_targets.has(tid):
			continue
		var to_target := target.global_position - global_position
		var horiz := Vector3(to_target.x, 0.0, to_target.z)
		var dist := horiz.length()
		var target_radius := float(target.get_meta("hit_radius", 0.55))
		if dist > weapon.reach + target_radius or absf(to_target.y) > 2.2:
			continue
		if dist > 0.35 and forward.dot(horiz.normalized()) < cos_half_arc:
			continue
		if not _has_clear_attack_line(target.global_position + Vector3(0.0, 1.0, 0.0)):
			continue
		_hit_targets[tid] = true
		if target.has_method("take_damage"):
			var is_riposte := _riposte_timer > 0.0
			var crit_chance := GameManager.get_crit_chance(target) + _phantom_crit_bonus
			_phantom_crit_bonus = 0.0
			var is_crit := is_riposte or (randf() < crit_chance)
			var dmg := base_dmg * combo_bonus * GameManager.get_damage_multiplier()
			if is_riposte:
				dmg *= 2.2
				_riposte_timer = 0.0
				VFXManager.spawn_damage_number(target.global_position + Vector3(0, 0.65, 0), "RIPOSTE!", Color(0.42, 0.96, 1.0), true)
			elif is_crit:
				dmg *= GameManager.get_crit_damage_mult()
			var kb_dir := horiz.normalized() if dist > 0.05 else forward
			target.take_damage(dmg, kb_dir * weapon.knockback, poise_dmg * (1.4 if is_crit else 1.0), _attack_is_heavy or is_crit)
			if target.is_in_group("enemies"):
				GameManager.apply_player_on_hit_effects(target, dmg, _attack_is_heavy, is_crit, is_finisher, false)
				var style_tag := "heavy" if _attack_is_heavy else ("finisher" if is_finisher else "light_%d" % _combo_step)
				GameManager.register_style_action(style_tag, 15.0 if _attack_is_heavy else (12.0 if is_finisher else 7.5), 8.0 if _attack_is_heavy else 4.5, true)
			VFXManager.spawn_hit_sparks(target.global_position + Vector3(0.0, 1.05, 0.0), _attack_is_heavy or is_crit)
			if _attack_is_heavy:
				VFXManager.spawn_scorch_decal(target.global_position, 1.1, 8.0)
			AudioManager.play_sfx("hit_heavy" if (_attack_is_heavy or is_crit) else "hit_flesh", 0.10)
			GameManager.hit_stop(0.075 if is_riposte else (0.065 if _attack_is_heavy else 0.04), 0.06)
			GameManager.restore_mana(9.0 + GameManager.skill_trees.get_melee_mana_siphon_bonus())
			add_trauma(0.52 if is_riposte else (0.45 if _attack_is_heavy else 0.22))


func _has_clear_attack_line(target_pos: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0.0, 1.0, 0.0), target_pos)
	q.collision_mask = 1
	q.exclude = [get_rid()]
	return space.intersect_ray(q).is_empty()


func _find_nearest_enemy_node(max_range: float) -> Node3D:
	return _find_nearest_visible_enemy(max_range)


func _find_nearest_visible_enemy(max_range: float) -> Node3D:
	var best: Node3D = null
	var best_d := max_range
	for n in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(n) or not (n is Node3D):
			continue
		if n.has_method("is_alive") and not n.is_alive():
			continue
		var enemy := n as Node3D
		var d := global_position.distance_to(enemy.global_position)
		if d < best_d and _has_clear_attack_line(enemy.global_position + Vector3(0.0, 1.0, 0.0)):
			best_d = d
			best = enemy
	return best


func _find_soft_target_dir(max_range: float) -> Vector3:
	var e := _find_nearest_enemy_node(max_range)
	if e == null:
		return Vector3.ZERO
	var diff := e.global_position - global_position
	diff.y = 0.0
	return diff.normalized() if diff.length() > 0.1 else Vector3.ZERO


func take_damage(raw_amount: float, source_pos: Vector3, knockback_force: float = 4.5, attacker: Node = null) -> void:
	if state == State.DEAD or _invuln_timer > 0.0:
		return
	AudioManager.notify_combat_engagement(8.0)

	var to_src := source_pos - global_position
	to_src.y = 0.0
	var forward := Vector3(sin(model_pivot.rotation.y), 0.0, cos(model_pivot.rotation.y))
	var frontal := to_src.length() < 0.2 or forward.dot(to_src.normalized()) > -0.15

	var status_vuln := status.get_damage_taken_multiplier() if status != null else 1.0
	var final_dmg := raw_amount * GameManager.get_damage_taken_multiplier() * status_vuln
	var parry_window := PERFECT_GUARD_WINDOW + GameManager.skill_trees.get_parry_window_bonus()

	if _is_blocking and frontal and GameManager.player_stamina > 5.0:
		var now_s := Time.get_ticks_msec() / 1000.0
		if (now_s - _block_start_time) <= parry_window:
			_riposte_timer = 1.75
			GameManager.notify_parry_success()
			AudioManager.play_sfx("block_parry", 0.06, 2.0)
			VFXManager.spawn_parry_flash(global_position + forward * 0.7 + Vector3(0.0, 1.1, 0.0))
			VFXManager.spawn_damage_number(global_position + Vector3(0, 0.3, 0), "PARRY! RIPOSTE", Color(0.45, 0.92, 1.0), true)
			GameManager.hit_stop(0.08, 0.05)
			add_trauma(0.35)
			_play_anim("Block_Hit", true)

			var riposte_shield := GameManager.skill_trees.get_riposte_shield_grant()
			if riposte_shield > 0.0:
				GameManager.absorb_shield = maxf(GameManager.absorb_shield, riposte_shield)
			if GameManager.equipment.has_set_bonus("vanguard_crusader", 3):
				GameManager.player_hp = minf(GameManager.get_max_hp(), GameManager.player_hp + 16.0)
				VFXManager.spawn_shockwave_ring(global_position, 3.2, Color(1.0, 0.86, 0.36), 0.38)
				_aoe_damage_enemies(global_position, 3.2, 22.0 * GameManager.get_damage_multiplier(), 45.0, 6.0, false)
			GameManager.stats_changed.emit()

			if attacker != null and is_instance_valid(attacker):
				if attacker.has_method("apply_stagger"):
					attacker.apply_stagger(1.35, true)
				if GameManager.equipped_weapon_id == "epic_sword":
					var asc := attacker.get_node_or_null("StatusComponent") as StatusComponent
					if asc != null:
						asc.apply_status("frostbite", 16.0, -1.0, 1, true)
			return

		var mitigation := GameManager.get_block_mitigation()
		var mitigated := final_dmg * mitigation
		final_dmg *= (1.0 - mitigation)
		var guard_lvl: int = int(GameManager.upgrades.get("guard", 0))
		_spend_stamina(maxf(8.0, 20.0 - float(guard_lvl) * 2.5))
		AudioManager.play_sfx("block_parry", 0.12, -2.0)
		VFXManager.spawn_hit_sparks(global_position + forward * 0.6 + Vector3(0.0, 1.0, 0.0), false)
		_play_anim("Block_Hit", true)
		add_trauma(0.25)
		if GameManager.skill_trees.has_block_thorns() and attacker != null and is_instance_valid(attacker) and attacker.has_method("take_damage"):
			attacker.take_damage(mitigated * 0.40, Vector3.ZERO, 15.0, false)
	else:
		# Glacial Runemail 3pc Rime Shield reaction
		if GameManager.equipment.has_set_bonus("glacial_runemail", 3) and GameManager.rime_shield_icd <= 0.0:
			GameManager.rime_shield_icd = 7.0
			GameManager.absorb_shield += 25.0
			VFXManager.spawn_shockwave_ring(global_position, 2.8, Color(0.42, 0.92, 1.0), 0.35)
			if attacker != null and is_instance_valid(attacker):
				var asc := attacker.get_node_or_null("StatusComponent") as StatusComponent
				if asc != null:
					asc.apply_status("frostbite", 15.0, -1.0, 1, true)

		# Pyromancer Molten Ward fire retaliation
		if GameManager.skill_trees.has_molten_retaliation() and attacker != null and is_instance_valid(attacker):
			var asc2 := attacker.get_node_or_null("StatusComponent") as StatusComponent
			if asc2 != null:
				asc2.apply_status("burn", 14.0, -1.0, 1, true)

		if GameManager.absorb_shield > 0.0:
			var absorbed := minf(GameManager.absorb_shield, final_dmg)
			GameManager.absorb_shield -= absorbed
			final_dmg -= absorbed
			VFXManager.spawn_parry_flash(global_position + Vector3(0.0, 1.0, 0.0))
		if final_dmg > 0.0:
			GameManager.combo_style.register_player_damaged(true)
			GameManager.style_updated.emit()
			GameManager.screen_fx_pulse.emit("damage", clampf(final_dmg / maxf(25.0, GameManager.get_max_hp() * 0.35), 0.35, 1.0))
			AudioManager.play_sfx("player_hurt", 0.10)
			add_trauma(0.55)
			HealthComponent.flash_meshes(knight_model, Color(1.0, 0.25, 0.20), 0.16)
			if to_src.length() > 0.05:
				var push := -to_src.normalized() * knockback_force
				velocity.x = push.x
				velocity.z = push.z
			if state == State.LOCOMOTION:
				state = State.HURT
				_attack_timer = 0.24
				_play_anim("Hit_A", true)

	if final_dmg > 0.0:
		GameManager.player_hp = maxf(0.0, GameManager.player_hp - final_dmg)
		VFXManager.spawn_damage_number(global_position, "-%d" % maxi(1, roundi(final_dmg)), Color(1.0, 0.30, 0.25))
	GameManager.stats_changed.emit()
	_invuln_timer = 0.38

	if GameManager.player_hp <= 0.0:
		_die()


func _tick_hurt(delta: float) -> void:
	_attack_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 18.0 * delta)
	if _attack_timer <= 0.0:
		state = State.LOCOMOTION


func _die() -> void:
	state = State.DEAD
	if status != null:
		status.clear_all()
	_tempest_remaining = 0.0
	_aegis_pop_timer = 0.0
	_prev_shield_active = false
	if tempest_ring:
		tempest_ring.visible = false
	if aegis_dome:
		aegis_dome.visible = false
	if aegis_ring:
		aegis_ring.visible = false
	_is_blocking = false
	_clear_lock_on()
	slash_vfx.visible = false
	_play_anim("Death_A", true)
	AudioManager.play_sfx("player_hurt", 0.05, 2.0)
	add_trauma(0.85)
	GameManager.player_died.emit()


func revive_at(pos: Vector3) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	state = State.LOCOMOTION
	if status != null:
		status.clear_all()
	_is_blocking = false
	_invuln_timer = 1.2
	GameManager.player_hp = GameManager.get_max_hp()
	GameManager.player_stamina = GameManager.get_max_stamina()
	GameManager.player_mana = GameManager.get_max_mana()
	GameManager.stats_changed.emit()
	_play_anim("Idle", true)


func trigger_use_potion() -> void:
	if state == State.DEAD:
		return
	if GameManager.use_consumable():
		AudioManager.play_sfx("potion", 0.06)
		VFXManager.spawn_heal_aura(global_position)


func get_active_interactable() -> Node:
	if _active_interactable != null and is_instance_valid(_active_interactable):
		return _active_interactable
	return null


func get_active_interactable_world_pos() -> Vector3:
	if _active_interactable != null and is_instance_valid(_active_interactable) and _active_interactable is Node3D:
		return (_active_interactable as Node3D).global_position
	return global_position


func trigger_interact() -> void:
	if state == State.DEAD:
		return
	if _active_interactable != null and is_instance_valid(_active_interactable):
		if _active_interactable.has_method("interact"):
			_active_interactable.interact(self)
			interacted_with.emit(_active_interactable)
			_update_interactable_prompt()


func _on_interact_area_entered(area: Area3D) -> void:
	var owner_node := area.get_parent()
	if owner_node and owner_node.has_method("interact") and not _nearby_interactables.has(owner_node):
		_nearby_interactables.append(owner_node)
		_update_interactable_prompt()


func _on_interact_area_exited(area: Area3D) -> void:
	var owner_node := area.get_parent()
	_nearby_interactables.erase(owner_node)
	_update_interactable_prompt()


func _update_interactable_prompt() -> void:
	var best: Node = null
	var best_dist := 999.0
	var cleaned: Array[Node] = []
	for item in _nearby_interactables:
		if not is_instance_valid(item) or not (item is Node3D):
			continue
		if item.has_method("can_interact") and not item.can_interact():
			cleaned.append(item)
			continue
		cleaned.append(item)
		var d := global_position.distance_to((item as Node3D).global_position)
		if d < best_dist:
			best_dist = d
			best = item
	_nearby_interactables = cleaned
	_active_interactable = best
	var prompt := ""
	if best != null and best.has_method("get_interact_prompt"):
		prompt = best.get_interact_prompt()
	if prompt != _last_interact_prompt:
		_last_interact_prompt = prompt
		GameManager.interact_prompt_changed.emit(prompt)


func _spend_stamina(amount: float) -> void:
	GameManager.player_stamina = maxf(0.0, GameManager.player_stamina - amount)
	_stamina_regen_delay = 0.72
	GameManager.stats_changed.emit()


func _play_anim(clip_name: String, force_restart: bool = false) -> void:
	if anim_player == null or not anim_player.has_animation(clip_name):
		return
	if _current_anim == clip_name and anim_player.is_playing() and not force_restart:
		return
	_current_anim = clip_name
	if force_restart:
		anim_player.stop()
	anim_player.play(clip_name, 0.12)
