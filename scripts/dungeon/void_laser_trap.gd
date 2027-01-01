class_name VoidLaserTrap
extends Node3D

# Act VII Astral Citadel sweeping Void Prism Laser Emitter (void_prism_laser.glb).
# Rotates a continuous starlight beam cyclically around its pedestal; damages & shocks intruders!

@export var beam_length: float = 5.6
@export var rotation_speed: float = 1.15
@export var phase_offset: float = 0.0
@export var beam_damage: float = 18.0

var _beam_pivot: Node3D
var _beam_mesh: MeshInstance3D
var _beam_area: Area3D
var _light: OmniLight3D
var _hit_cooldown: float = 0.0
var _time: float = 0.0
var _active: bool = true


func _ready() -> void:
	_time = phase_offset

	var solid := StaticBody3D.new()
	solid.collision_layer = 1
	solid.collision_mask = 0
	var scol := CollisionShape3D.new()
	var scyl := CylinderShape3D.new()
	scyl.radius = 0.56
	scyl.height = 1.85
	scol.shape = scyl
	scol.position = Vector3(0.0, 0.92, 0.0)
	solid.add_child(scol)
	add_child(solid)

	if ResourceLoader.exists("res://assets/models/sculta/void_prism_laser.glb"):
		var ps := load("res://assets/models/sculta/void_prism_laser.glb") as PackedScene
		if ps != null:
			add_child(ps.instantiate())

	_beam_pivot = Node3D.new()
	_beam_pivot.position = Vector3(0.0, 1.48, 0.0)
	add_child(_beam_pivot)

	_beam_mesh = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.09
	cyl.bottom_radius = 0.09
	cyl.height = beam_length
	cyl.radial_segments = 10
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bmat.albedo_color = Color(0.56, 0.88, 1.0, 0.86)
	cyl.material = bmat
	_beam_mesh.mesh = cyl
	_beam_mesh.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_beam_mesh.position = Vector3(0.0, 0.0, beam_length * 0.5)
	_beam_pivot.add_child(_beam_mesh)

	_beam_area = Area3D.new()
	_beam_area.collision_layer = 1 << 6
	_beam_area.collision_mask = 1 << 1
	var acol := CollisionShape3D.new()
	var abox := BoxShape3D.new()
	abox.size = Vector3(0.42, 0.85, beam_length)
	acol.shape = abox
	acol.position = Vector3(0.0, -0.35, beam_length * 0.5)
	_beam_area.add_child(acol)
	_beam_pivot.add_child(_beam_area)

	_light = OmniLight3D.new()
	_light.position = Vector3(0.0, 1.75, 0.0)
	_light.light_color = Color(0.56, 0.88, 1.0)
	_light.light_energy = 2.1
	_light.omni_range = 7.0
	_light.shadow_enabled = false
	add_child(_light)


func _physics_process(delta: float) -> void:
	_time += delta
	if _hit_cooldown > 0.0:
		_hit_cooldown = maxf(0.0, _hit_cooldown - delta)

	# 4.2s active sweep, 1.4s cooldown pause so players can read & dash safely
	var cycle := fmod(_time, 5.6)
	_active = cycle < 4.2
	_beam_mesh.visible = _active
	if _light != null:
		_light.light_energy = 2.4 if _active else 0.7

	if _active:
		_beam_pivot.rotation.y += rotation_speed * delta
		if _hit_cooldown <= 0.0:
			for body in _beam_area.get_overlapping_bodies():
				if body is PlayerController:
					_hit_cooldown = 0.75
					var pc := body as PlayerController
					pc.take_damage(beam_damage, global_position, 5.5)
					if pc.status != null:
						pc.status.apply_status("electrocuted", 15.0, 3.8, 1, false)
					VFXManager.spawn_hit_sparks(pc.global_position + Vector3(0.0, 1.0, 0.0), true)
					break
