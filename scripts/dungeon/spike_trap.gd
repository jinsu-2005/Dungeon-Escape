class_name SpikeTrap
extends Node3D

@export var cycle_offset: float = 0.0
@export var safe_duration: float = 1.9
@export var warn_duration: float = 0.65
@export var active_duration: float = 1.15
@export var damage: float = 18.0

var _spikes_node: Node3D
var _hazard_area: Area3D
var _warn_light: OmniLight3D
var _timer: float = 0.0
var _phase: int = 0 # 0=safe, 1=warn, 2=active
var _hit_cooldown: Dictionary = {}


func _ready() -> void:
	if ResourceLoader.exists("res://assets/models/sculta/spike_trap.glb"):
		var ps := load("res://assets/models/sculta/spike_trap.glb") as PackedScene
		if ps:
			var inst := ps.instantiate() as Node3D
			add_child(inst)
			_spikes_node = inst.find_child("spikes_plate", true, false) as Node3D
			if _spikes_node:
				_spikes_node.position.y = -0.78

	_hazard_area = Area3D.new()
	_hazard_area.collision_layer = 1 << 6 # layer 7: hazard
	_hazard_area.collision_mask = (1 << 1) | (1 << 2) # player + enemy
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.65, 1.1, 1.65)
	col.shape = box
	col.position = Vector3(0.0, 0.55, 0.0)
	_hazard_area.add_child(col)
	add_child(_hazard_area)

	_warn_light = OmniLight3D.new()
	_warn_light.position = Vector3(0.0, 0.35, 0.0)
	_warn_light.light_color = Color(1.0, 0.22, 0.12)
	_warn_light.light_energy = 0.0
	_warn_light.omni_range = 3.2
	_warn_light.shadow_enabled = false
	add_child(_warn_light)

	var total := safe_duration + warn_duration + active_duration
	_timer = fmod(maxf(0.0, cycle_offset), total)


func _physics_process(delta: float) -> void:
	for k in _hit_cooldown.keys():
		_hit_cooldown[k] = float(_hit_cooldown[k]) - delta
		if float(_hit_cooldown[k]) <= 0.0:
			_hit_cooldown.erase(k)

	var total := safe_duration + warn_duration + active_duration
	_timer = fmod(_timer + delta, total)

	var new_phase := 0
	if _timer >= safe_duration + warn_duration:
		new_phase = 2
	elif _timer >= safe_duration:
		new_phase = 1

	if new_phase != _phase:
		_phase = new_phase
		_on_phase_changed(_phase)

	if _phase == 2:
		for body in _hazard_area.get_overlapping_bodies():
			var bid := body.get_instance_id()
			if _hit_cooldown.has(bid):
				continue
			if body is PlayerController:
				_hit_cooldown[bid] = 0.85
				(body as PlayerController).take_damage(damage, global_position, 5.5)
			elif body is EnemyBase and not (body is ObsidianWarden):
				_hit_cooldown[bid] = 0.85
				(body as EnemyBase).take_damage(damage * 1.2, Vector3.UP * 2.0, 30.0, false)


func _on_phase_changed(p: int) -> void:
	if _spikes_node == null:
		return
	var tw := create_tween().set_parallel(true)
	match p:
		0: # Retracted safe
			tw.tween_property(_spikes_node, "position:y", -0.78, 0.22).set_ease(Tween.EASE_IN)
			tw.tween_property(_warn_light, "light_energy", 0.0, 0.20)
		1: # Warning peek + glow
			tw.tween_property(_spikes_node, "position:y", -0.62, 0.14)
			tw.tween_property(_warn_light, "light_energy", 1.8, 0.18)
		2: # Full spike thrust!
			tw.tween_property(_spikes_node, "position:y", 0.04, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(_warn_light, "light_energy", 2.4, 0.08)
			var player := get_tree().get_first_node_in_group("player") as Node3D
			if player and player.global_position.distance_to(global_position) < 14.0:
				AudioManager.play_sfx("trap", 0.12, -5.0)
