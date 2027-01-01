class_name RunicLever
extends Node3D

signal lever_pulled(lever_id: String)

@export var lever_id: String = "secret_lever_1"
@export var prompt_text: String = "Pull Wall Lever"
@export var toast_text: String = "A hidden door opened nearby!"
@export var counts_as_secret: bool = true

var pulled: bool = false
var _arm_node: Node3D
var _light: OmniLight3D


func _ready() -> void:
	if ResourceLoader.exists("res://assets/models/sculta/runic_lever.glb"):
		var ps := load("res://assets/models/sculta/runic_lever.glb") as PackedScene
		if ps:
			var inst := ps.instantiate() as Node3D
			add_child(inst)
			_arm_node = inst.find_child("lever_arm", true, false) as Node3D
			if _arm_node:
				_arm_node.rotation_degrees.x = -32.0

	var area := Area3D.new()
	area.collision_layer = 1 << 5
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = true
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.65
	col.shape = sph
	col.position = Vector3(0.0, 0.7, 0.0)
	area.add_child(col)
	add_child(area)

	_light = OmniLight3D.new()
	_light.position = Vector3(0.0, 1.0, 0.0)
	_light.light_color = Color(1.0, 0.30, 0.25)
	_light.light_energy = 1.4
	_light.omni_range = 3.6
	_light.shadow_enabled = false
	add_child(_light)

	if GameManager.pulled_levers.get(lever_id, false):
		pulled = true
		if _arm_node:
			_arm_node.rotation_degrees.x = 34.0
		_light.light_color = Color(0.30, 1.0, 0.55)


func can_interact() -> bool:
	return not pulled


func get_interact_prompt() -> String:
	if pulled:
		return ""
	var clean := prompt_text.replace("[E] ", "").strip_edges()
	return SaveManager.format_prompt("interact", clean)


func interact(_player: Node) -> void:
	if pulled:
		return
	pulled = true
	GameManager.pulled_levers[lever_id] = true
	if counts_as_secret:
		GameManager.secrets_found += 1
	AudioManager.play_sfx("door_open", 0.05)
	GameManager.request_shake(0.35)
	GameManager.toast_requested.emit(toast_text, Color(0.45, 0.95, 1.0))
	if _arm_node:
		var tw := create_tween()
		tw.tween_property(_arm_node, "rotation_degrees:x", 34.0, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _light:
		_light.light_color = Color(0.30, 1.0, 0.55)
	lever_pulled.emit(lever_id)
