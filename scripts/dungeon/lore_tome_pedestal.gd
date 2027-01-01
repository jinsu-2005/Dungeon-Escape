class_name LoreTomePedestal
extends StaticBody3D

# Illuminated Codex Lectern placed across all 5 Acts.
# Unlocks the assigned Lore Tome in QuestSystem, awards XP & Gold, and opens the entry toast.

@export var tome_id: String = "tome_01_oath"

var _book_pivot: Node3D
var _light: OmniLight3D
var _bob_t: float = 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_bob_t = randf() * TAU

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.85, 1.25, 0.85)
	col.shape = box
	col.position = Vector3(0.0, 0.62, 0.0)
	add_child(col)

	# Stone lectern pedestal base
	var ped_mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.36
	cyl.bottom_radius = 0.46
	cyl.height = 1.05
	cyl.radial_segments = 8
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.24, 0.23, 0.28)
	pmat.roughness = 0.78
	cyl.material = pmat
	ped_mesh.mesh = cyl
	ped_mesh.position = Vector3(0.0, 0.525, 0.0)
	add_child(ped_mesh)

	# Floating glowing codex tome
	_book_pivot = Node3D.new()
	_book_pivot.position = Vector3(0.0, 1.32, 0.0)
	add_child(_book_pivot)

	var book_mesh := MeshInstance3D.new()
	var b_box := BoxMesh.new()
	b_box.size = Vector3(0.46, 0.09, 0.34)
	var bmat := StandardMaterial3D.new()
	var already_read := GameManager.quests.discovered_lore.has(tome_id)
	bmat.albedo_color = Color(0.32, 0.52, 0.72) if already_read else Color(0.35, 0.88, 1.0)
	bmat.metallic = 0.35
	bmat.roughness = 0.25
	bmat.emission_enabled = true
	bmat.emission = Color(0.22, 0.78, 1.0)
	bmat.emission_energy_multiplier = 0.45 if already_read else 1.85
	b_box.material = bmat
	book_mesh.mesh = b_box
	book_mesh.rotation_degrees = Vector3(22.0, 0.0, 0.0)
	_book_pivot.add_child(book_mesh)

	var area := Area3D.new()
	area.collision_layer = 1 << 5
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = true
	var acol := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 2.2
	acol.shape = sph
	acol.position = Vector3(0.0, 1.0, 0.0)
	area.add_child(acol)
	add_child(area)

	_light = OmniLight3D.new()
	_light.position = Vector3(0.0, 1.65, 0.0)
	_light.light_color = Color(0.38, 0.90, 1.0)
	_light.light_energy = 0.55 if already_read else 1.65
	_light.omni_range = 4.6
	_light.shadow_enabled = false
	add_child(_light)


func _process(delta: float) -> void:
	if _book_pivot != null:
		_bob_t += delta * 2.2
		_book_pivot.position.y = 1.32 + sin(_bob_t) * 0.07
		_book_pivot.rotation.y += delta * 0.85


func can_interact() -> bool:
	return true


func get_interact_prompt() -> String:
	var title := _find_tome_title()
	if GameManager.quests.discovered_lore.has(tome_id):
		return SaveManager.format_prompt("interact", "Read %s" % title)
	return SaveManager.format_prompt("interact", "Read Lore: %s" % title)


func _find_tome_title() -> String:
	for t: Dictionary in QuestSystem.LORE_TOMES_DB:
		if str(t.get("id", "")) == tome_id:
			return str(t.get("title", "Ancient Tome"))
	return "Ancient Tome"


func interact(_player: Node) -> void:
	AudioManager.play_ui("ui_click")
	var unlocked := GameManager.discover_lore_tome(tome_id)
	if not unlocked.is_empty():
		VFXManager.spawn_burst(global_position + Vector3(0.0, 1.35, 0.0), Color(0.42, 0.94, 1.0), 16, 4.5, 0.12, 0.48)
		if _light:
			_light.light_energy = 0.65
		SaveManager.save_game()
	else:
		for t: Dictionary in QuestSystem.LORE_TOMES_DB:
			if str(t.get("id", "")) == tome_id:
				GameManager.toast_requested.emit("%s: %s" % [str(t.get("title", "")), str(t.get("text", ""))], Color(0.68, 0.92, 1.0))
				break
