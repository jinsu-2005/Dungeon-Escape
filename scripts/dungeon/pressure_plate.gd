class_name PressurePlate
extends Node3D

signal plate_activated(plate_id: String)

@export var plate_id: String = "plate_1"

var activated: bool = false
var _pad_node: Node3D
var _rune_node: MeshInstance3D
var _light: OmniLight3D


func _ready() -> void:
	if ResourceLoader.exists("res://assets/models/sculta/pressure_plate.glb"):
		var ps := load("res://assets/models/sculta/pressure_plate.glb") as PackedScene
		if ps:
			var inst := ps.instantiate() as Node3D
			add_child(inst)
			_pad_node = inst.find_child("plate_pad", true, false) as Node3D
			_rune_node = inst.find_child("rune_inlay", true, false) as MeshInstance3D

	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 1 << 1 # player only
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.35, 0.8, 1.35)
	col.shape = box
	col.position = Vector3(0.0, 0.4, 0.0)
	area.add_child(col)
	add_child(area)
	area.body_entered.connect(_on_body_entered)

	_light = OmniLight3D.new()
	_light.position = Vector3(0.0, 0.5, 0.0)
	_light.light_color = Color(0.25, 0.78, 1.0)
	_light.light_energy = 1.2
	_light.omni_range = 3.5
	_light.shadow_enabled = false
	add_child(_light)

	if GameManager.pulled_levers.get(plate_id, false):
		_set_activated_visual()


func _on_body_entered(body: Node3D) -> void:
	if activated or not (body is PlayerController):
		return
	activated = true
	GameManager.pulled_levers[plate_id] = true
	AudioManager.play_sfx("shrine_upgrade", 0.08, -2.0)
	VFXManager.spawn_burst(global_position + Vector3(0, 0.3, 0), Color(0.35, 1.0, 0.65), 14, 4.0, 0.12, 0.5)
	_set_activated_visual()
	plate_activated.emit(plate_id)


func _set_activated_visual() -> void:
	activated = true
	if _pad_node:
		_pad_node.position.y = -0.045
	if _rune_node:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.25, 1.0, 0.55)
		mat.emission_enabled = true
		mat.emission = Color(0.20, 1.0, 0.50)
		mat.emission_energy_multiplier = 3.0
		_rune_node.material_override = mat
	if _light:
		_light.light_color = Color(0.25, 1.0, 0.55)
		_light.light_energy = 2.5
