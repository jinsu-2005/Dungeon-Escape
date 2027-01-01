class_name BreakableProp
extends StaticBody3D

@export var prop_variant: String = "barrel" # "barrel", "crate", "box"
@export var gold_chance: float = 0.65
@export var potion_chance: float = 0.16

var _broken: bool = false


func _ready() -> void:
	add_to_group("breakables")
	set_meta("hit_radius", 0.60)
	collision_layer = 1
	collision_mask = 0

	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.55
	shape.height = 1.15
	col.shape = shape
	col.position = Vector3(0.0, 0.58, 0.0)
	add_child(col)

	var path := "res://assets/models/props/barrel_large.glb"
	if prop_variant == "crate":
		path = "res://assets/models/props/crates_stacked.glb"
	elif prop_variant == "box":
		path = "res://assets/models/props/box_large.glb"
	if ResourceLoader.exists(path):
		var ps := load(path) as PackedScene
		if ps:
			add_child(ps.instantiate())


func take_damage(_amount: float, _knockback: Vector3, _poise_dmg: float, _is_heavy: bool = false) -> void:
	if _broken:
		return
	_broken = true
	AudioManager.play_sfx("crate_break", 0.14)
	VFXManager.spawn_burst(global_position + Vector3(0.0, 0.6, 0.0), Color(0.56, 0.38, 0.20), 12, 4.8, 0.14, 0.45)

	if randf() < gold_chance:
		var coin := PickupItem.create_pickup("gold", randi_range(5, 14))
		get_parent().add_child(coin)
		coin.global_position = global_position + Vector3(0.0, 0.3, 0.0)
	elif randf() < potion_chance:
		var pot := PickupItem.create_pickup("health_potion", 1)
		get_parent().add_child(pot)
		pot.global_position = global_position + Vector3(0.0, 0.3, 0.0)

	queue_free()
