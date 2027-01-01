class_name MerchantNPC
extends StaticBody3D

@export var npc_name: String = "Eldrin the Relic Keeper"


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.50
	cap.height = 1.85
	col.shape = cap
	col.position = Vector3(0.0, 0.92, 0.0)
	add_child(col)

	if ResourceLoader.exists("res://assets/models/characters/Mage.glb"):
		var ps := load("res://assets/models/characters/Mage.glb") as PackedScene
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
	sph.radius = 2.4
	acol.shape = sph
	acol.position = Vector3(0.0, 1.0, 0.0)
	area.add_child(acol)
	add_child(area)

	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 2.0, 0.6)
	light.light_color = Color(1.0, 0.85, 0.42)
	light.light_energy = 1.8
	light.omni_range = 6.0
	light.shadow_enabled = false
	add_child(light)


func can_interact() -> bool:
	return true


func get_interact_prompt() -> String:
	return SaveManager.format_prompt("interact", "Trade with %s" % npc_name)


func interact(_player: Node) -> void:
	AudioManager.play_ui("ui_click")
	GameManager.merchant_opened.emit()
