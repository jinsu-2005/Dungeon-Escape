class_name TorchLight
extends Node3D

@export var use_brazier: bool = false
@export var light_color: Color = Color(1.0, 0.64, 0.28)
@export var base_energy: float = 2.6
@export var light_range: float = 10.5
@export var cast_shadows: bool = false

var _light: OmniLight3D
var _phase: float = 0.0
var _speed: float = 7.5


func _ready() -> void:
	_phase = randf() * TAU
	_speed = randf_range(6.2, 9.5)

	var path := "res://assets/models/sculta/fire_brazier.glb" if use_brazier else "res://assets/models/props/torch_mounted.glb"
	if ResourceLoader.exists(path):
		var ps := load(path) as PackedScene
		if ps:
			add_child(ps.instantiate())

	_light = OmniLight3D.new()
	_light.position = Vector3(0.0, 1.55, 0.0) if use_brazier else Vector3(0.0, 0.55, 0.38)
	_light.light_color = light_color
	_light.light_energy = base_energy
	_light.omni_range = light_range
	_light.omni_attenuation = 1.45
	_light.shadow_enabled = cast_shadows
	add_child(_light)

	# Layered stylized medieval flame (bright core + tapered amber outer flame + rising embers)
	var flame_pos := Vector3(0.0, 1.38, 0.0) if use_brazier else Vector3(0.0, 0.52, 0.28)
	var outer := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.02
	cone.bottom_radius = 0.24 if use_brazier else 0.11
	cone.height = 0.52 if use_brazier else 0.28
	cone.radial_segments = 10
	var fmat := StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.albedo_color = Color(light_color.r, light_color.g, light_color.b, 0.88)
	fmat.emission_enabled = true
	fmat.emission = light_color
	fmat.emission_energy_multiplier = 3.2
	cone.material = fmat
	outer.mesh = cone
	outer.position = flame_pos
	add_child(outer)

	var embers := CPUParticles3D.new()
	embers.amount = 8 if use_brazier else 4
	embers.lifetime = 0.9
	embers.direction = Vector3.UP
	embers.spread = 22.0
	embers.initial_velocity_min = 0.8
	embers.initial_velocity_max = 1.6
	embers.gravity = Vector3(0.0, 0.4, 0.0)
	var em := BoxMesh.new()
	em.size = Vector3(0.06, 0.06, 0.06)
	var emat := StandardMaterial3D.new()
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emat.albedo_color = light_color.lightened(0.4)
	emat.emission_enabled = true
	emat.emission = light_color
	emat.emission_energy_multiplier = 3.5
	em.material = emat
	embers.mesh = em
	embers.position = flame_pos
	add_child(embers)


func set_light_active(enabled: bool) -> void:
	if _light:
		_light.visible = enabled


func _process(delta: float) -> void:
	if _light and _light.visible:
		_phase += delta * _speed
		_light.light_energy = base_energy * (0.90 + 0.12 * sin(_phase) + 0.06 * sin(_phase * 2.3))
