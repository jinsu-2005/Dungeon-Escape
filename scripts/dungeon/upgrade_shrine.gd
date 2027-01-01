class_name UpgradeShrine
extends StaticBody3D

@export var room_id: String = "room_07_shrine"
@export var shrine_name: String = "Shrine of Iron"

var _crystal: Node3D
var _crystal_base_y: float = 0.0
var _phase: float = 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.25
	cyl.height = 1.4
	col.shape = cyl
	col.position = Vector3(0.0, 0.7, 0.0)
	add_child(col)

	if ResourceLoader.exists("res://assets/models/sculta/upgrade_shrine.glb"):
		var ps := load("res://assets/models/sculta/upgrade_shrine.glb") as PackedScene
		if ps:
			var inst := ps.instantiate() as Node3D
			add_child(inst)
			_crystal = inst.find_child("shrine_crystal", true, false) as Node3D
			if _crystal:
				_crystal_base_y = _crystal.position.y
				if _crystal is MeshInstance3D and ResourceLoader.exists("res://assets/shaders/arcane_rune_glow.gdshader"):
					var rmat := ShaderMaterial.new()
					rmat.shader = load("res://assets/shaders/arcane_rune_glow.gdshader") as Shader
					rmat.set_shader_parameter("base_color", Color(0.22, 0.88, 1.0, 1.0))
					(_crystal as MeshInstance3D).material_override = rmat

	var area := Area3D.new()
	area.collision_layer = 1 << 5
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = true
	var acol := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 2.4
	acol.shape = sph
	acol.position = Vector3(0.0, 1.0, 0.0)
	area.add_child(acol)
	add_child(area)

	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 2.1, 0.0)
	light.light_color = Color(0.32, 0.88, 1.0)
	light.light_energy = 2.8
	light.omni_range = 9.0
	light.shadow_enabled = false
	add_child(light)


func _process(delta: float) -> void:
	_phase += delta * 2.2
	if _crystal:
		_crystal.rotation.y += delta * 1.15
		_crystal.position.y = _crystal_base_y + sin(_phase) * 0.14


func can_interact() -> bool:
	return visible


func get_interact_prompt() -> String:
	return SaveManager.format_prompt("interact", "%s — Heal & Upgrade" % shrine_name)


func interact(_player: Node) -> void:
	GameManager.rest_at_shrine(room_id)
	SaveManager.save_game()
	AudioManager.play_sfx("shrine_upgrade", 0.05)
	VFXManager.spawn_heal_aura(global_position + Vector3(0.0, 0.6, 0.0))
	GameManager.shrine_opened.emit()
