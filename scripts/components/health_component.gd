class_name HealthComponent
extends Node

signal health_changed(current_hp: float, max_hp: float)
signal damaged(amount: float, source_pos: Vector3, poise_broken: bool)
signal healed(amount: float)
signal died

@export var max_hp: float = 100.0
@export var max_poise: float = 50.0
@export var poise_regen_rate: float = 14.0
@export var poise_regen_delay: float = 2.5

var current_hp: float = 100.0
var current_poise: float = 50.0
var invulnerable: bool = false
var is_dead: bool = false
var _poise_timer: float = 0.0


func _ready() -> void:
	current_hp = max_hp
	current_poise = max_poise


func _process(delta: float) -> void:
	if is_dead:
		return
	if _poise_timer > 0.0:
		_poise_timer -= delta
	elif current_poise < max_poise:
		current_poise = minf(max_poise, current_poise + poise_regen_rate * delta)


func setup(hp_max: float, poise_max_val: float = 50.0) -> void:
	max_hp = maxf(1.0, hp_max)
	current_hp = max_hp
	max_poise = maxf(1.0, poise_max_val)
	current_poise = max_poise
	is_dead = false
	health_changed.emit(current_hp, max_hp)


func apply_damage(amount: float, source_pos: Vector3 = Vector3.ZERO, poise_dmg: float = 15.0) -> float:
	if is_dead or invulnerable or amount <= 0.0:
		return 0.0
	var actual := minf(current_hp, amount)
	current_hp = maxf(0.0, current_hp - actual)
	current_poise -= poise_dmg
	_poise_timer = poise_regen_delay
	var poise_broken := false
	if current_poise <= 0.0 and current_hp > 0.0:
		poise_broken = true
		current_poise = max_poise
	health_changed.emit(current_hp, max_hp)
	damaged.emit(actual, source_pos, poise_broken)
	if current_hp <= 0.0:
		is_dead = true
		died.emit()
	return actual


func heal(amount: float) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	var before := current_hp
	current_hp = minf(max_hp, current_hp + amount)
	var delta_hp := current_hp - before
	if delta_hp > 0.0:
		health_changed.emit(current_hp, max_hp)
		healed.emit(delta_hp)
	return delta_hp


static func flash_meshes(root_node: Node, flash_color: Color = Color(1.0, 0.35, 0.25), duration: float = 0.14) -> void:
	if root_node == null or not root_node.is_inside_tree():
		return
	var alpha := 0.22 if SaveManager.reduce_flash else 0.44
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.no_depth_test = false
	mat.albedo_color = Color(flash_color.r, flash_color.g, flash_color.b, alpha)
	var token := int(root_node.get_meta("_flash_token", 0)) + 1
	root_node.set_meta("_flash_token", token)
	var meshes: Array[MeshInstance3D] = []
	for child in root_node.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi and mi.visible:
			meshes.append(mi)
			mi.material_overlay = mat
	root_node.get_tree().create_timer(duration, false, false, true).timeout.connect(func() -> void:
		if not is_instance_valid(root_node):
			return
		if int(root_node.get_meta("_flash_token", 0)) != token:
			return
		for mi: MeshInstance3D in meshes:
			if is_instance_valid(mi):
				mi.material_overlay = null
	)
