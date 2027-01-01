class_name FlameJetTrap
extends Node3D

# Timed Dwarven Foundry Flame Jet Pillar (Sculta flame_jet_pillar.glb).
# Cycles through Safe -> Pilot Flare Telegraph -> Searing 4.0m Fire Stream inflicting Burn.

@export var cycle_offset: float = 0.0
@export var safe_duration: float = 2.1
@export var warn_duration: float = 0.75
@export var active_duration: float = 1.65
@export var jet_range: float = 4.0
@export var tick_damage: float = 14.0

var _nozzle_dir: Vector3 = Vector3.FORWARD
var _nozzle_pos: Vector3 = Vector3(0.0, 1.05, 0.48)
var _flame_particles: CPUParticles3D
var _jet_area: Area3D
var _pilot_light: OmniLight3D
var _timer: float = 0.0
var _phase: int = 0 # 0=safe, 1=warn, 2=active
var _hit_cooldown: Dictionary = {}


func _ready() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var bcol := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.52
	cyl.height = 1.95
	bcol.shape = cyl
	bcol.position = Vector3(0.0, 0.98, 0.0)
	body.add_child(bcol)
	add_child(body)

	if ResourceLoader.exists("res://assets/models/sculta/flame_jet_pillar.glb"):
		var ps := load("res://assets/models/sculta/flame_jet_pillar.glb") as PackedScene
		if ps:
			var inst := ps.instantiate() as Node3D
			add_child(inst)
			var ember := inst.find_child("vent_ember", true, false) as MeshInstance3D
			if ember and ember.mesh:
				var c := ember.get_aabb().get_center()
				var horiz := Vector3(c.x, 0.0, c.z)
				if horiz.length() > 0.05:
					_nozzle_dir = horiz.normalized()
					_nozzle_pos = Vector3(c.x, c.y, c.z) + _nozzle_dir * 0.12

	_pilot_light = OmniLight3D.new()
	_pilot_light.position = _nozzle_pos + _nozzle_dir * 0.4
	_pilot_light.light_color = Color(1.0, 0.42, 0.08)
	_pilot_light.light_energy = 0.35
	_pilot_light.omni_range = 4.8
	_pilot_light.shadow_enabled = false
	add_child(_pilot_light)

	_flame_particles = CPUParticles3D.new()
	_flame_particles.position = _nozzle_pos
	_flame_particles.emitting = false
	_flame_particles.amount = 22
	_flame_particles.lifetime = 0.42
	_flame_particles.direction = _nozzle_dir
	_flame_particles.spread = 11.0
	_flame_particles.initial_velocity_min = jet_range * 2.1
	_flame_particles.initial_velocity_max = jet_range * 2.6
	_flame_particles.gravity = Vector3(0.0, 1.4, 0.0)
	var fmesh := BoxMesh.new()
	fmesh.size = Vector3(0.18, 0.18, 0.18)
	var fmat := StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.albedo_color = Color(1.0, 0.48, 0.10)
	fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.36, 0.05)
	fmat.emission_energy_multiplier = 2.6
	fmesh.material = fmat
	_flame_particles.mesh = fmesh
	add_child(_flame_particles)

	_jet_area = Area3D.new()
	_jet_area.collision_layer = 1 << 6
	_jet_area.collision_mask = (1 << 1) | (1 << 2)
	var jcol := CollisionShape3D.new()
	var jbox := BoxShape3D.new()
	jbox.size = Vector3(0.95, 1.15, jet_range)
	jcol.shape = jbox
	# Align hazard box along _nozzle_dir
	var center := _nozzle_pos + _nozzle_dir * (jet_range * 0.5)
	_jet_area.position = center
	if absf(_nozzle_dir.dot(Vector3.UP)) < 0.95:
		_jet_area.basis = Basis.looking_at(-_nozzle_dir, Vector3.UP)
	_jet_area.add_child(jcol)
	add_child(_jet_area)

	var total := safe_duration + warn_duration + active_duration
	_timer = fmod(maxf(0.0, cycle_offset), total)


func _physics_process(delta: float) -> void:
	for k in _hit_cooldown.keys():
		_hit_cooldown[k] = float(_hit_cooldown[k]) - delta
		if float(_hit_cooldown[k]) <= 0.0:
			_hit_cooldown.erase(k)

	var total := safe_duration + warn_duration + active_duration
	_timer = fmod(_timer + delta, total)

	var next_phase := 0
	if _timer >= safe_duration + warn_duration:
		next_phase = 2
	elif _timer >= safe_duration:
		next_phase = 1

	if next_phase != _phase:
		_phase = next_phase
		_apply_phase_visuals(_phase)

	if _phase == 2 and _jet_area != null:
		for body in _jet_area.get_overlapping_bodies():
			var bid := body.get_instance_id()
			if _hit_cooldown.has(bid):
				continue
			if body is PlayerController:
				_hit_cooldown[bid] = 0.55
				var pc := body as PlayerController
				pc.take_damage(tick_damage, global_position, 3.8)
				if pc.status != null:
					pc.status.apply_status("burn", 15.0, -1.0, 1, false)
			elif body is EnemyBase and not (body as EnemyBase).is_boss_enemy:
				_hit_cooldown[bid] = 0.55
				var eb := body as EnemyBase
				eb.take_damage(tick_damage * 1.15, _nozzle_dir * 3.0, 20.0, false)
				if eb.status != null:
					eb.status.apply_status("burn", 15.0, -1.0, 1, true)


func _apply_phase_visuals(p: int) -> void:
	match p:
		0:
			_flame_particles.emitting = false
			_pilot_light.light_energy = 0.35
		1:
			_flame_particles.emitting = false
			_pilot_light.light_energy = 1.75
			VFXManager.spawn_burst(global_transform * _nozzle_pos, Color(1.0, 0.55, 0.14), 6, 2.5, 0.09, 0.25)
		2:
			_flame_particles.emitting = true
			_pilot_light.light_energy = 3.2
			var player := get_tree().get_first_node_in_group("player") as Node3D
			if player and player.global_position.distance_to(global_position) < 14.0:
				AudioManager.play_sfx("portal_activate", 0.16, -4.0)
