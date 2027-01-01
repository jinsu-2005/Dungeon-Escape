class_name WaystonePedestal
extends Node3D

# Interactive Sculta Fast-Travel Waystone Obelisk (waystone_teleporter.glb) placed in Shrine Hubs.
# Interacting awakens the Waystone for instant teleportation and opens the Shrine / Waystone modal.

@export var room_id: String = "room_01_entrance"
@export var waystone_title: String = "Entrance Waystone"

var _light: OmniLight3D
var _crystal_t: float = 0.0


func _ready() -> void:
	add_to_group("waystones")

	var solid := StaticBody3D.new()
	solid.collision_layer = 1
	solid.collision_mask = 0
	var scol := CollisionShape3D.new()
	var scyl := CylinderShape3D.new()
	scyl.radius = 0.75
	scyl.height = 2.2
	scol.shape = scyl
	scol.position = Vector3(0.0, 1.1, 0.0)
	solid.add_child(scol)
	add_child(solid)

	if ResourceLoader.exists("res://assets/models/sculta/waystone_teleporter.glb"):
		var ps := load("res://assets/models/sculta/waystone_teleporter.glb") as PackedScene
		if ps != null:
			add_child(ps.instantiate())

	var area := Area3D.new()
	area.collision_layer = 1 << 5 # layer 6: interactable
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = true
	var icol := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.9
	icol.shape = sph
	icol.position = Vector3(0.0, 1.1, 0.0)
	area.add_child(icol)
	add_child(area)

	_light = OmniLight3D.new()
	_light.position = Vector3(0.0, 1.55, 0.0)
	_light.light_color = Color(0.40, 0.90, 1.0)
	_light.light_energy = 2.2
	_light.omni_range = 7.5
	_light.shadow_enabled = false
	add_child(_light)


func _process(delta: float) -> void:
	if _light == null:
		return
	_crystal_t += delta * 2.4
	var awakened := bool(GameManager.unlocked_waystones.get(room_id, false))
	_light.light_energy = (2.4 if awakened else 0.9) + sin(_crystal_t) * 0.4


func can_interact() -> bool:
	return visible


func get_interact_prompt() -> String:
	if bool(GameManager.unlocked_waystones.get(room_id, false)):
		return SaveManager.format_prompt("interact", "Fast Travel (%s)" % waystone_title)
	return SaveManager.format_prompt("interact", "Awaken Waystone (%s)" % waystone_title)


func interact(_player: Node) -> void:
	GameManager.unlock_waystone(room_id, waystone_title)
	GameManager.rest_at_shrine(room_id)
	AudioManager.play_sfx("portal_activate", 0.06, 1.5)
	VFXManager.spawn_skill_burst(global_position, Color(0.40, 0.92, 1.0), 3.0)
	SaveManager.save_game()
	GameManager.shrine_opened.emit()
