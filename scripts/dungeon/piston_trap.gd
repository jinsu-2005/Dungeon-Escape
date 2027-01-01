class_name PistonTrap
extends Node3D

# Industrial 4-Post Foundry Crushing Piston Smasher (Sculta crushing_piston_trap.glb).
# Cycles: Raised Open -> Trembling Warning Sparks -> High-Impact Slam + Shockwave -> Hold & Retract.

@export var cycle_offset: float = 0.0
@export var open_duration: float = 1.85
@export var warn_duration: float = 0.65
@export var slam_hold_duration: float = 0.95
@export var damage: float = 28.0

var _head_node: Node3D
var _crush_area: Area3D
var _warn_light: OmniLight3D
var _timer: float = 0.0
var _phase: int = 0 # 0=raised, 1=warning tremble, 2=slammed
var _slammed_this_cycle: bool = false


func _ready() -> void:
	if ResourceLoader.exists("res://assets/models/sculta/crushing_piston_trap.glb"):
		var ps := load("res://assets/models/sculta/crushing_piston_trap.glb") as PackedScene
		if ps:
			var inst := ps.instantiate() as Node3D
			add_child(inst)
			_head_node = inst.find_child("piston_head", true, false) as Node3D
			if _head_node:
				_head_node.position.y = 1.85

	# Corner gantry post collisions so characters cannot clip into the 4 iron columns
	var frame_body := StaticBody3D.new()
	frame_body.collision_layer = 1
	frame_body.collision_mask = 0
	for sx: float in [-0.82, 0.82]:
		for sz: float in [-0.82, 0.82]:
			var pcol := CollisionShape3D.new()
			var pbox := BoxShape3D.new()
			pbox.size = Vector3(0.24, 3.6, 0.24)
			pcol.shape = pbox
			pcol.position = Vector3(sx, 1.8, sz)
			frame_body.add_child(pcol)
	add_child(frame_body)

	_crush_area = Area3D.new()
	_crush_area.collision_layer = 1 << 6
	_crush_area.collision_mask = (1 << 1) | (1 << 2)
	var ccol := CollisionShape3D.new()
	var cbox := BoxShape3D.new()
	cbox.size = Vector3(1.52, 1.65, 1.52)
	ccol.shape = cbox
	ccol.position = Vector3(0.0, 0.85, 0.0)
	_crush_area.add_child(ccol)
	add_child(_crush_area)

	_warn_light = OmniLight3D.new()
	_warn_light.position = Vector3(0.0, 0.45, 0.0)
	_warn_light.light_color = Color(1.0, 0.36, 0.08)
	_warn_light.light_energy = 0.0
	_warn_light.omni_range = 3.6
	_warn_light.shadow_enabled = false
	add_child(_warn_light)

	var total := open_duration + warn_duration + slam_hold_duration
	_timer = fmod(maxf(0.0, cycle_offset), total)


func _physics_process(delta: float) -> void:
	var total := open_duration + warn_duration + slam_hold_duration
	_timer = fmod(_timer + delta, total)

	var next_phase := 0
	if _timer >= open_duration + warn_duration:
		next_phase = 2
	elif _timer >= open_duration:
		next_phase = 1

	if next_phase != _phase:
		_phase = next_phase
		_on_phase_changed(_phase)

	if _phase == 1 and _head_node != null:
		_head_node.position.x = randf_range(-0.04, 0.04)
		_head_node.position.z = randf_range(-0.04, 0.04)


func _on_phase_changed(p: int) -> void:
	if _head_node == null:
		return
	_head_node.position.x = 0.0
	_head_node.position.z = 0.0
	var tw := create_tween().set_parallel(true)
	match p:
		0:
			_slammed_this_cycle = false
			tw.tween_property(_head_node, "position:y", 1.85, 0.38).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(_warn_light, "light_energy", 0.0, 0.25)
		1:
			tw.tween_property(_head_node, "position:y", 1.72, 0.12)
			tw.tween_property(_warn_light, "light_energy", 2.1, 0.15)
			VFXManager.spawn_telegraph_ring(global_position, 1.15, warn_duration, Color(1.0, 0.38, 0.08))
		2:
			tw.tween_property(_head_node, "position:y", 0.0, 0.08).set_ease(Tween.EASE_IN)
			tw.tween_property(_warn_light, "light_energy", 3.0, 0.08)
			if not _slammed_this_cycle:
				_slammed_this_cycle = true
				get_tree().create_timer(0.07, false, false, false).timeout.connect(_execute_slam_impact)


func _execute_slam_impact() -> void:
	if not is_inside_tree() or _crush_area == null:
		return
	VFXManager.spawn_shockwave_ring(global_position, 2.2, Color(1.0, 0.44, 0.12), 0.36)
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player and player.global_position.distance_to(global_position) < 15.0:
		AudioManager.play_sfx("boss_slam", 0.10, -3.5)
		if player.global_position.distance_to(global_position) < 7.0:
			GameManager.request_shake(0.26)

	for body in _crush_area.get_overlapping_bodies():
		if body is PlayerController:
			var pc := body as PlayerController
			pc.take_damage(damage, global_position, 9.5)
		elif body is EnemyBase and not (body as EnemyBase).is_boss_enemy:
			(body as EnemyBase).take_damage(damage * 1.6, Vector3.UP * 2.0, 85.0, true)
