class_name PendulumTrap
extends Node3D

# Swinging Overhead Scythe Mechanical Trap (Sculta pendulum_scythe_trap.glb).
# Rhythmic sinusoidal pendulum swing across corridors; inflicts heavy slash damage + Bleed.

@export var swing_speed: float = 2.35
@export var max_angle_deg: float = 52.0
@export var phase_offset: float = 0.0
@export var damage: float = 22.0

var _arm_node: Node3D = null
var _blade_area: Area3D = null
var _time: float = 0.0
var _prev_sign: float = 1.0
var _hit_cooldown: Dictionary = {}


func _ready() -> void:
	_time = phase_offset

	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	for sx: float in [-1.75, 1.75]:
		var post_col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.62, 3.6, 0.68)
		post_col.shape = box
		post_col.position = Vector3(sx, 1.8, 0.0)
		body.add_child(post_col)
	add_child(body)

	if ResourceLoader.exists("res://assets/models/sculta/pendulum_scythe_trap.glb"):
		var ps := load("res://assets/models/sculta/pendulum_scythe_trap.glb") as PackedScene
		if ps:
			var inst := ps.instantiate() as Node3D
			add_child(inst)
			_arm_node = inst.find_child("pendulum_arm", true, false) as Node3D

	if _arm_node == null:
		_arm_node = Node3D.new()
		_arm_node.position = Vector3(0.0, 3.45, 0.0)
		add_child(_arm_node)

	_blade_area = Area3D.new()
	_blade_area.collision_layer = 1 << 6 # layer 7: hazard
	_blade_area.collision_mask = (1 << 1) | (1 << 2) # player + enemy
	var bcol := CollisionShape3D.new()
	var bbox := BoxShape3D.new()
	bbox.size = Vector3(1.85, 0.56, 0.38)
	bcol.shape = bbox
	# If pivot is at overhead axle (~3.45m), blade is -2.58m below axle; otherwise +0.86m above floor
	var blade_y := -2.58 if _arm_node.position.y > 2.0 else 0.86
	bcol.position = Vector3(0.0, blade_y, 0.0)
	_blade_area.add_child(bcol)
	_arm_node.add_child(_blade_area)


func _physics_process(delta: float) -> void:
	for k in _hit_cooldown.keys():
		_hit_cooldown[k] = float(_hit_cooldown[k]) - delta
		if float(_hit_cooldown[k]) <= 0.0:
			_hit_cooldown.erase(k)

	_time += delta * swing_speed
	var s := sin(_time)
	var vel_factor := absf(cos(_time)) # Fastest at bottom of arc, slow at apex!
	if _arm_node != null:
		_arm_node.rotation.z = deg_to_rad(max_angle_deg) * s

	var cur_sign := 1.0 if cos(_time) >= 0.0 else -1.0
	if cur_sign != _prev_sign:
		_prev_sign = cur_sign
		var p := get_tree().get_first_node_in_group("player") as Node3D
		if p and p.global_position.distance_to(global_position) < 13.0:
			AudioManager.play_sfx("swing_heavy", 0.12, -5.0)

	# Only lethal while moving swiftly through the arc (not nearly paused at high apex)
	if vel_factor > 0.32 and _blade_area != null:
		for body in _blade_area.get_overlapping_bodies():
			var bid := body.get_instance_id()
			if _hit_cooldown.has(bid):
				continue
			if body is PlayerController:
				_hit_cooldown[bid] = 0.80
				var pc := body as PlayerController
				pc.take_damage(damage, _blade_area.global_position, 7.5)
				if pc.status != null:
					pc.status.apply_status("bleed", 14.0, -1.0, 1, false)
			elif body is EnemyBase and not (body as EnemyBase).is_boss_enemy:
				_hit_cooldown[bid] = 0.80
				var eb := body as EnemyBase
				eb.take_damage(damage * 1.25, Vector3(cur_sign * 6.0, 0.5, 0.0), 40.0, true)
				if eb.status != null:
					eb.status.apply_status("bleed", 14.0, -1.0, 1, true)
