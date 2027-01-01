class_name QuestNPC
extends StaticBody3D

# Interactive 3D Hub Quest Giver NPC:
#   "torin" -> Master Blacksmith Torin (Barbarian.glb)
#   "lyra"  -> Archivist Lyra (Mage.glb)
#   "vex"   -> Relic Hunter Vex (Rogue_Hooded.glb)

@export var npc_id: String = "vex"

var _marker_label: Label3D
var _bob_t: float = 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_bob_t = randf() * TAU

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.50
	cap.height = 1.85
	col.shape = cap
	col.position = Vector3(0.0, 0.92, 0.0)
	add_child(col)

	var ndef: Dictionary = QuestSystem.NPC_DB.get(npc_id, QuestSystem.NPC_DB["vex"])
	var model_path: String = str(ndef.get("model", "res://assets/models/characters/Rogue_Hooded.glb"))
	var accent: Color = ndef.get("accent", Color(1.0, 0.85, 0.35))

	if ResourceLoader.exists(model_path):
		var ps := load(model_path) as PackedScene
		if ps:
			var m := ps.instantiate() as Node3D
			add_child(m)
			var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if ap and ap.has_animation("Idle"):
				ap.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
				ap.play("Idle")

	var area := Area3D.new()
	area.collision_layer = 1 << 5
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = true
	var acol := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 2.5
	acol.shape = sph
	acol.position = Vector3(0.0, 1.0, 0.0)
	area.add_child(acol)
	add_child(area)

	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 2.1, 0.5)
	light.light_color = accent
	light.light_energy = 1.75
	light.omni_range = 6.2
	light.shadow_enabled = false
	add_child(light)

	_marker_label = Label3D.new()
	_marker_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_marker_label.font_size = 64
	_marker_label.outline_size = 12
	_marker_label.pixel_size = 0.0085
	_marker_label.position = Vector3(0.0, 2.45, 0.0)
	add_child(_marker_label)

	GameManager.quests_updated.connect(_refresh_quest_marker)
	_refresh_quest_marker()


func _process(delta: float) -> void:
	if _marker_label != null and _marker_label.visible:
		_bob_t += delta * 3.0
		_marker_label.position.y = 2.45 + sin(_bob_t) * 0.10


func _refresh_quest_marker() -> void:
	if _marker_label == null:
		return
	var payload := GameManager.quests.get_npc_dialogue_payload(npc_id)
	var claimable: Array = payload.get("claimable", [])
	var available: Array = payload.get("available", [])
	var active_l: Array = payload.get("active", [])
	if not claimable.is_empty():
		_marker_label.visible = true
		_marker_label.text = "? CLAIM"
		_marker_label.modulate = Color(0.42, 1.0, 0.56)
	elif not available.is_empty():
		_marker_label.visible = true
		_marker_label.text = "! QUEST"
		_marker_label.modulate = Color(1.0, 0.86, 0.28)
	elif not active_l.is_empty():
		_marker_label.visible = true
		_marker_label.text = "..."
		_marker_label.modulate = Color(0.75, 0.86, 1.0)
	else:
		_marker_label.visible = false


func can_interact() -> bool:
	return true


func get_interact_prompt() -> String:
	var ndef: Dictionary = QuestSystem.NPC_DB.get(npc_id, QuestSystem.NPC_DB["vex"])
	return SaveManager.format_prompt("interact", "Talk to %s" % str(ndef.get("name", "Guide")))


func interact(_player: Node) -> void:
	AudioManager.play_ui("ui_click")
	var unlocked := GameManager.quests.unlock_all_for_npc(npc_id)
	if unlocked > 0:
		GameManager.quests_updated.emit()
	GameManager.quest_dialogue_requested.emit(npc_id)
