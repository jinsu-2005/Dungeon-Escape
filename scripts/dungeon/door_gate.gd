class_name DoorGate
extends Node3D

signal door_opened(door_id: String)

@export var door_id: String = "door_01"
@export var required_key_id: String = ""
@export var required_key_name: String = ""
@export var locked_by_mechanism: bool = false
@export var mechanism_hint: String = "Locked by an ancient dungeon mechanism."
@export var start_open: bool = false

var is_open: bool = false
var _door_mesh: Node3D
var _blocker: StaticBody3D
var _blocker_col: CollisionShape3D
var _lock_crystal: MeshInstance3D
var _lock_light: OmniLight3D


func _ready() -> void:
	if ResourceLoader.exists("res://assets/models/dungeon/wall_doorway.glb"):
		var ps := load("res://assets/models/dungeon/wall_doorway.glb") as PackedScene
		if ps:
			var inst := ps.instantiate() as Node3D
			add_child(inst)
			_door_mesh = inst.find_child("wall_doorway_door", true, false) as Node3D

	# Left & Right doorframe jamb colliders (always solid so player walks through the middle opening)
	var jambs := StaticBody3D.new()
	jambs.collision_layer = 1
	jambs.collision_mask = 0
	for sx: float in [-1.52, 1.52]:
		var jc := CollisionShape3D.new()
		var jb := BoxShape3D.new()
		jb.size = Vector3(0.96, 4.0, 0.95)
		jc.shape = jb
		jc.position = Vector3(sx, 2.0, 0.0)
		jambs.add_child(jc)
	add_child(jambs)

	# Door leaf blocker (disabled when opened)
	_blocker = StaticBody3D.new()
	_blocker.collision_layer = 1
	_blocker.collision_mask = 0
	_blocker_col = CollisionShape3D.new()
	var bb := BoxShape3D.new()
	bb.size = Vector3(2.1, 3.6, 0.55)
	_blocker_col.shape = bb
	_blocker_col.position = Vector3(0.0, 1.8, 0.0)
	_blocker.add_child(_blocker_col)
	add_child(_blocker)

	# Interaction trigger (layer 6)
	var area := Area3D.new()
	area.collision_layer = 1 << 5
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = true
	var acol := CollisionShape3D.new()
	var ab := BoxShape3D.new()
	ab.size = Vector3(2.8, 2.6, 2.8)
	acol.shape = ab
	acol.position = Vector3(0.0, 1.3, 0.0)
	area.add_child(acol)
	add_child(area)

	# Visual lock indicator crystal mounted above doorway
	if not required_key_id.is_empty() or locked_by_mechanism:
		_build_lock_indicator()

	if door_id == "door_11_12":
		GameManager.sub_boss_seals_updated.connect(_on_sub_boss_seals_updated)
		if GameManager.are_all_sub_bosses_defeated():
			locked_by_mechanism = false
			_apply_open_instant()

	if start_open or GameManager.unlocked_doors.get(door_id, false):
		_apply_open_instant()


func _on_sub_boss_seals_updated(count: int, total: int) -> void:
	if door_id == "door_11_12" and count >= total and locked_by_mechanism:
		unlock_from_mechanism()


func _build_lock_indicator() -> void:
	var col := Color(0.25, 0.85, 1.0)
	if required_key_id == "bronze_key":
		col = Color(1.0, 0.68, 0.20)
	elif required_key_id == "crypt_key":
		col = Color(0.75, 0.32, 1.0)
	elif required_key_id == "warden_sigil":
		col = Color(1.0, 0.22, 0.16)

	_lock_crystal = MeshInstance3D.new()
	var prism := BoxMesh.new()
	prism.size = Vector3(0.32, 0.42, 0.32)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.4
	prism.material = mat
	_lock_crystal.mesh = prism
	_lock_crystal.position = Vector3(0.0, 3.35, 0.0)
	_lock_crystal.rotation_degrees = Vector3(0.0, 45.0, 45.0)
	add_child(_lock_crystal)

	_lock_light = OmniLight3D.new()
	_lock_light.position = Vector3(0.0, 3.1, 0.0)
	_lock_light.light_color = col
	_lock_light.light_energy = 1.6
	_lock_light.omni_range = 4.5
	_lock_light.shadow_enabled = false
	add_child(_lock_light)


func can_interact() -> bool:
	return not is_open


func get_interact_prompt() -> String:
	if is_open:
		return ""
	if locked_by_mechanism:
		if door_id == "door_11_12":
			return "Sealed — Beat Sub-Bosses (%d / %d)" % [GameManager.get_sub_bosses_defeated_count(), GameManager.SUB_BOSS_TOTAL]
		return "Locked — %s" % mechanism_hint
	if not required_key_id.is_empty():
		if GameManager.has_key(required_key_id):
			return SaveManager.format_prompt("interact", "Unlock (%s)" % required_key_name)
		return "Locked — Need %s" % required_key_name
	return SaveManager.format_prompt("interact", "Open Door")


func interact(_player: Node) -> void:
	if is_open:
		return
	if locked_by_mechanism:
		AudioManager.play_sfx("door_locked", 0.08)
		if door_id == "door_11_12":
			GameManager.toast_requested.emit("Beat all 5 Sub-Bosses first (%d / 5 done)!" % GameManager.get_sub_bosses_defeated_count(), Color(1.0, 0.65, 0.28))
		else:
			GameManager.toast_requested.emit(mechanism_hint, Color(0.95, 0.65, 0.30))
		return
	if not required_key_id.is_empty() and not GameManager.has_key(required_key_id):
		AudioManager.play_sfx("door_locked", 0.08)
		GameManager.toast_requested.emit("Locked — Find the %s!" % required_key_name, Color(1.0, 0.55, 0.25))
		return
	open_door(true)


func unlock_from_mechanism() -> void:
	locked_by_mechanism = false
	open_door(true)


func open_door(play_fx: bool = true) -> void:
	if is_open:
		return
	is_open = true
	GameManager.unlocked_doors[door_id] = true
	_blocker_col.set_deferred("disabled", true)
	if play_fx:
		AudioManager.play_sfx("door_open", 0.06)
		if not required_key_id.is_empty():
			GameManager.toast_requested.emit("Unlocked with %s!" % required_key_name, Color(0.50, 0.95, 0.60))
			VFXManager.spawn_gold_burst(global_position + Vector3(0.0, 1.8, 0.0))
	if _door_mesh:
		var tw := create_tween()
		tw.tween_property(_door_mesh, "rotation_degrees:y", 102.0, 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if _lock_crystal:
		_lock_crystal.visible = false
	if _lock_light:
		_lock_light.visible = false
	door_opened.emit(door_id)
	GameManager.request_autosave()


func _apply_open_instant() -> void:
	is_open = true
	_blocker_col.disabled = true
	if _door_mesh:
		_door_mesh.rotation_degrees.y = 102.0
	if _lock_crystal:
		_lock_crystal.visible = false
	if _lock_light:
		_lock_light.visible = false
