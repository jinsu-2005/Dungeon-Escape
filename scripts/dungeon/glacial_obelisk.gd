class_name GlacialObelisk
extends StaticBody3D

# Destructible Sculta Crystalline Spire (glacial_obelisk.glb).
# Used in Act IV Frozen Catacombs rooms (shattering releases a frost shockwave that damages nearby monsters)
# and tethered to The Frost Lich Sovereign's Permafrost Ward during Boss Phases II & III.

@export var max_hp: float = 55.0
@export var damage_enemies_on_shatter: bool = true

var current_hp: float = 55.0
var _destroyed: bool = false
var _visual_root: Node3D
var _crystal_light: OmniLight3D
var _pulse_t: float = 0.0


func _ready() -> void:
	add_to_group("breakables")
	add_to_group("glacial_obelisks")
	set_meta("hit_radius", 0.78)
	collision_layer = 1
	collision_mask = 0
	current_hp = max_hp
	_pulse_t = randf() * TAU

	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.62
	cyl.height = 2.65
	col.shape = cyl
	col.position = Vector3(0.0, 1.32, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)
	if ResourceLoader.exists("res://assets/models/sculta/glacial_obelisk.glb"):
		var ps := load("res://assets/models/sculta/glacial_obelisk.glb") as PackedScene
		if ps:
			_visual_root.add_child(ps.instantiate())

	_crystal_light = OmniLight3D.new()
	_crystal_light.position = Vector3(0.0, 1.75, 0.0)
	_crystal_light.light_color = Color(0.36, 0.90, 1.0)
	_crystal_light.light_energy = 1.85
	_crystal_light.omni_range = 6.2
	_crystal_light.shadow_enabled = false
	add_child(_crystal_light)


func _process(delta: float) -> void:
	if _destroyed or _crystal_light == null:
		return
	_pulse_t += delta * 2.6
	_crystal_light.light_energy = 1.65 + sin(_pulse_t) * 0.45


func take_damage(amount: float, _knockback: Vector3, _poise_dmg: float, is_heavy: bool = false) -> void:
	if _destroyed or amount <= 0.0:
		return
	current_hp = maxf(0.0, current_hp - amount)
	HealthComponent.flash_meshes(_visual_root, Color(0.65, 0.98, 1.0), 0.12)
	AudioManager.play_sfx("block_parry", 0.14, 2.5)
	VFXManager.spawn_damage_number(
		global_position + Vector3(0.0, 1.4, 0.0),
		str(maxi(1, roundi(amount))),
		Color(0.48, 0.95, 1.0),
		is_heavy
	)
	if current_hp <= 0.0:
		_shatter()


func _shatter() -> void:
	_destroyed = true
	AudioManager.play_sfx("crate_break", 0.08, 2.0)
	VFXManager.spawn_shockwave_ring(global_position, 3.6, Color(0.40, 0.94, 1.0), 0.48)
	VFXManager.spawn_burst(global_position + Vector3(0.0, 1.3, 0.0), Color(0.56, 0.96, 1.0), 24, 6.8, 0.15, 0.52)
	GameManager.request_shake(0.32)

	if damage_enemies_on_shatter:
		for n in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(n) or not (n is Node3D):
				continue
			if n is FrostLichSovereign:
				continue
			if n.has_method("is_alive") and not n.is_alive():
				continue
			var enemy := n as Node3D
			if enemy.global_position.distance_to(global_position) <= 3.8:
				if enemy.has_method("take_damage"):
					enemy.take_damage(34.0, (enemy.global_position - global_position).normalized() * 6.0, 45.0, true)
				var esc := enemy.get_node_or_null("StatusComponent") as StatusComponent
				if esc != null:
					esc.apply_status("frostbite", 16.0, -1.0, 2, true)

	queue_free()
