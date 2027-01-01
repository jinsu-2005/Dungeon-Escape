class_name EscapePortal
extends Node3D

var portal_active: bool = false
var _energy_mesh: MeshInstance3D
var _portal_light: OmniLight3D
var _phase: float = 0.0
var _triggered: bool = false


func _ready() -> void:
	if ResourceLoader.exists("res://assets/models/sculta/escape_portal.glb"):
		var ps := load("res://assets/models/sculta/escape_portal.glb") as PackedScene
		if ps:
			var inst := ps.instantiate() as Node3D
			add_child(inst)
			_energy_mesh = inst.find_child("portal_energy", true, false) as MeshInstance3D
			if _energy_mesh and ResourceLoader.exists("res://assets/shaders/portal_vortex.gdshader"):
				var smat := ShaderMaterial.new()
				smat.shader = load("res://assets/shaders/portal_vortex.gdshader") as Shader
				_energy_mesh.material_override = smat

	var area := Area3D.new()
	area.collision_layer = 1 << 5
	area.collision_mask = 1 << 1
	area.monitoring = true
	area.monitorable = true
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.8, 3.4, 2.0)
	col.shape = box
	col.position = Vector3(0.0, 1.7, 0.0)
	area.add_child(col)
	add_child(area)
	area.body_entered.connect(_on_body_entered)

	_portal_light = OmniLight3D.new()
	_portal_light.position = Vector3(0.0, 2.4, 0.0)
	_portal_light.light_color = Color(0.25, 0.92, 1.0)
	_portal_light.light_energy = 0.2
	_portal_light.omni_range = 10.0
	_portal_light.shadow_enabled = false
	add_child(_portal_light)

	GameManager.boss_defeated.connect(_on_boss_defeated)
	if GameManager.boss_defeated_flag:
		activate_portal()
	else:
		_set_portal_state(false)


func _on_boss_defeated() -> void:
	if GameManager.boss_defeated_flag and not portal_active:
		activate_portal()


func activate_portal() -> void:
	_set_portal_state(true)
	VFXManager.spawn_shockwave_ring(global_position + Vector3(0.0, 1.2, 0.0), 5.0, Color(0.30, 0.95, 1.0), 0.7)


func _set_portal_state(active: bool) -> void:
	portal_active = active
	if _energy_mesh:
		_energy_mesh.visible = active
	if _portal_light:
		_portal_light.light_energy = 4.2 if active else 0.35
		_portal_light.light_color = Color(0.30, 0.94, 1.0) if active else Color(0.55, 0.20, 0.20)


func _process(delta: float) -> void:
	if portal_active:
		_phase += delta * 3.5
		if _portal_light:
			_portal_light.light_energy = 4.0 + sin(_phase) * 0.6


func _on_body_entered(body: Node3D) -> void:
	if portal_active and not _triggered and body is PlayerController:
		_trigger_escape()


func reset_portal_trigger() -> void:
	_triggered = false


func can_interact() -> bool:
	return not _triggered


func get_interact_prompt() -> String:
	if portal_active:
		return SaveManager.format_prompt("interact", "Enter Escape Portal")
	return "Sealed — Beat The Obsidian Warden first"


func interact(_player: Node) -> void:
	if not portal_active:
		AudioManager.play_sfx("door_locked", 0.06)
		GameManager.toast_requested.emit("Beat The Obsidian Warden to open this portal!", Color(1.0, 0.38, 0.25))
		return
	_trigger_escape()


func _trigger_escape() -> void:
	if _triggered:
		return
	_triggered = true
	AudioManager.play_sfx("portal_activate", 0.04, 3.0)
	SaveManager.save_game()
	GameManager.victory_achieved.emit()
