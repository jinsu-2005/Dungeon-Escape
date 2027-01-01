class_name PlagueCauldron
extends StaticBody3D

# Destructible Sculta Blighted Plague Cauldron Totem (plague_cauldron.glb).
# Used in Act VI Blighted Mire rooms & tethered to The Blighted Matriarch (heals her until smashed!).

@export var max_hp: float = 65.0
@export var boss_tether_heal_per_sec: float = 7.5
@export var is_boss_totem: bool = false

var current_hp: float = 65.0
var _destroyed: bool = false
var _visual_root: Node3D
var _light: OmniLight3D
var _pulse_t: float = 0.0


func _ready() -> void:
	add_to_group("breakables")
	add_to_group("plague_cauldrons")
	set_meta("hit_radius", 0.85)
	collision_layer = 1
	collision_mask = 0
	current_hp = max_hp
	_pulse_t = randf() * TAU

	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.72
	cyl.height = 1.35
	col.shape = cyl
	col.position = Vector3(0.0, 0.68, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)
	if ResourceLoader.exists("res://assets/models/sculta/plague_cauldron.glb"):
		var ps := load("res://assets/models/sculta/plague_cauldron.glb") as PackedScene
		if ps != null:
			_visual_root.add_child(ps.instantiate())

	_light = OmniLight3D.new()
	_light.position = Vector3(0.0, 1.35, 0.0)
	_light.light_color = Color(0.28, 0.96, 0.34)
	_light.light_energy = 2.0
	_light.omni_range = 6.5
	_light.shadow_enabled = false
	add_child(_light)


func _process(delta: float) -> void:
	if _destroyed or _light == null:
		return
	_pulse_t += delta * 3.0
	_light.light_energy = 1.75 + sin(_pulse_t) * 0.55


func take_damage(amount: float, _knockback: Vector3, _poise_dmg: float, is_heavy: bool = false) -> void:
	if _destroyed or amount <= 0.0:
		return
	current_hp = maxf(0.0, current_hp - amount)
	HealthComponent.flash_meshes(_visual_root, Color(0.45, 1.0, 0.45), 0.12)
	AudioManager.play_sfx("crate_break", 0.15, -2.0)
	VFXManager.spawn_damage_number(
		global_position + Vector3(0.0, 1.2, 0.0),
		str(maxi(1, roundi(amount))),
		Color(0.42, 0.98, 0.42),
		is_heavy
	)
	if current_hp <= 0.0:
		_shatter()


func _shatter() -> void:
	_destroyed = true
	AudioManager.play_sfx("crate_break", 0.08, 2.5)
	VFXManager.spawn_shockwave_ring(global_position, 3.8, Color(0.32, 0.96, 0.36), 0.48)
	VFXManager.spawn_burst(global_position + Vector3(0.0, 0.9, 0.0), Color(0.36, 0.98, 0.38), 22, 6.2, 0.14, 0.48)
	GameManager.request_shake(0.32)
	GameManager.crafting.add_material("mire_spore", 1)
	GameManager.crafting_updated.emit()

	for n in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(n) or not (n is Node3D):
			continue
		if n is BlightedMatriarch:
			continue
		if n.has_method("is_alive") and not n.is_alive():
			continue
		var enemy := n as Node3D
		if enemy.global_position.distance_to(global_position) <= 4.0:
			if enemy.has_method("take_damage"):
				enemy.take_damage(32.0, (enemy.global_position - global_position).normalized() * 5.5, 42.0, true)
			var esc := enemy.get_node_or_null("StatusComponent") as StatusComponent
			if esc != null:
				esc.apply_status("poison", 16.0, -1.0, 2, true)
	queue_free()
