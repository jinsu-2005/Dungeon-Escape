class_name ArcaneFamiliar
extends Node3D

# Orbiting Sculta Arcane Familiar Companion with 3 Switchable Combat Stances:
# - "ember": Fires homing Ember Bolts that inflict Burn
# - "rime": Fires chilling Rime Shards that inflict Frostbite
# - "aegis": Pulses defensive Healing + Absorb Shield wards during combat

const MODEL_PATH := "res://assets/models/sculta/spectral_familiar.glb"

const STANCE_META: Dictionary = {
	"ember": {
		"title": "Ember Wisp",
		"color": Color(1.0, 0.44, 0.14),
		"cooldown": 2.6,
		"summary": "Fires homing Ember Bolts every 2.6s (inflicts Burn).",
	},
	"rime": {
		"title": "Rime Sprite",
		"color": Color(0.38, 0.90, 1.0),
		"cooldown": 2.8,
		"summary": "Fires chilling Rime Shards every 2.8s (inflicts Frostbite).",
	},
	"aegis": {
		"title": "Aegis Sentinel",
		"color": Color(0.42, 0.96, 0.56),
		"cooldown": 4.4,
		"summary": "Pulses +6 HP & +10 Absorb Shield every 4.4s when wounded or in combat.",
	},
}

var owner_player: Node3D
var model_root: Node3D
var light_node: OmniLight3D
var _orbit_angle: float = 0.0
var _action_timer: float = 1.6
var _applied_stance: String = ""


func _ready() -> void:
	name = "ArcaneFamiliar"
	_build_visual()
	_sync_stance_visuals(GameManager.familiar_stance)
	if not GameManager.familiar_stance_changed.is_connected(_sync_stance_visuals):
		GameManager.familiar_stance_changed.connect(_sync_stance_visuals)


func _build_visual() -> void:
	model_root = Node3D.new()
	model_root.name = "FamiliarModel"
	add_child(model_root)

	if ResourceLoader.exists(MODEL_PATH):
		var ps := load(MODEL_PATH) as PackedScene
		if ps != null:
			var inst := ps.instantiate() as Node3D
			inst.scale = Vector3.ONE * 0.72
			model_root.add_child(inst)
	else:
		var mi := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.18
		sph.height = 0.36
		mi.mesh = sph
		model_root.add_child(mi)

	light_node = OmniLight3D.new()
	light_node.light_energy = 1.15
	light_node.omni_range = 4.2
	light_node.shadow_enabled = false
	add_child(light_node)


func _sync_stance_visuals(stance: String) -> void:
	_applied_stance = stance
	var meta: Dictionary = STANCE_META.get(stance, STANCE_META["ember"])
	var col: Color = meta.get("color", Color(0.45, 0.90, 1.0))
	if light_node != null:
		light_node.light_color = col
	if model_root != null:
		_tint_core_meshes(model_root, col)


func _tint_core_meshes(root: Node, col: Color) -> void:
	for child in root.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			if mi.name.to_lower().contains("core") or mi.name.to_lower().contains("spirit"):
				var mat := StandardMaterial3D.new()
				mat.albedo_color = col.lightened(0.22)
				mat.metallic = 0.12
				mat.roughness = 0.10
				mat.emission_enabled = true
				mat.emission = col
				mat.emission_energy_multiplier = 2.2
				mi.material_override = mat
		_tint_core_meshes(child, col)


func _physics_process(delta: float) -> void:
	if owner_player == null or not is_instance_valid(owner_player):
		owner_player = get_parent() as Node3D
		if owner_player == null:
			return
	if GameManager.player_hp <= 0.0:
		visible = false
		return
	visible = true

	var od_mult := 1.45 if GameManager.combo_style.is_overdrive_active() else 1.0
	_orbit_angle += delta * (1.85 * od_mult)

	var desired_local := Vector3(
		0.92 + cos(_orbit_angle) * 0.24,
		1.88 + sin(_orbit_angle * 1.7) * 0.16,
		-0.38 + sin(_orbit_angle) * 0.24
	)
	position = position.lerp(desired_local, minf(1.0, delta * 7.5))
	if model_root != null:
		model_root.rotation.y += delta * (2.6 * od_mult)
		model_root.rotation.z = sin(_orbit_angle * 1.3) * 0.22

	_action_timer -= delta * od_mult
	if _action_timer <= 0.0:
		var stance := GameManager.familiar_stance
		var meta: Dictionary = STANCE_META.get(stance, STANCE_META["ember"])
		if _execute_stance_action(stance):
			_action_timer = float(meta.get("cooldown", 2.8))
		else:
			_action_timer = 0.65


func _execute_stance_action(stance: String) -> bool:
	var target := _find_nearest_enemy(9.5)
	if stance == "aegis":
		var need_ward := GameManager.player_hp < GameManager.get_max_hp() * 0.96 or (target != null and GameManager.absorb_shield < 28.0)
		if not need_ward:
			return false
		var heal_amt := 6.0 * GameManager.get_spell_power_multiplier()
		GameManager.player_hp = minf(GameManager.get_max_hp(), GameManager.player_hp + heal_amt)
		GameManager.absorb_shield = maxf(GameManager.absorb_shield, 12.0 + GameManager.absorb_shield * 0.5)
		GameManager.stats_changed.emit()
		VFXManager.spawn_burst(global_position, Color(0.42, 0.96, 0.56), 8, 2.8, 0.09, 0.30)
		return true

	if target == null:
		return false

	var origin := global_position
	var aim := ((target.global_position + Vector3(0.0, 1.0, 0.0)) - origin).normalized()
	var dmg := (14.0 + float(GameManager.skill_trees.player_level) * 0.9) * GameManager.get_spell_power_multiplier()
	if stance == "rime":
		var proj := CombatProjectile.spawn_projectile(
			owner_player.get_parent(), origin, aim, true, 17.5, dmg,
			Color(0.38, 0.90, 1.0), 0.0, target, false, false, owner_player
		)
		proj.configure_elemental("frostbite", 0.72, 13.0, 0)
	else:
		var proj := CombatProjectile.spawn_projectile(
			owner_player.get_parent(), origin, aim, true, 18.0, dmg * 1.08,
			Color(1.0, 0.44, 0.14), 0.0, target, false, false, owner_player
		)
		proj.configure_elemental("burn", 0.72, 13.0, 0)
	VFXManager.spawn_burst(origin, (STANCE_META[stance] as Dictionary).get("color", Color.WHITE), 6, 2.2, 0.07, 0.22)
	return true


func _find_nearest_enemy(max_range: float) -> Node3D:
	var best: Node3D = null
	var best_d := max_range
	var space := get_world_3d().direct_space_state
	for n in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(n) or not (n is Node3D):
			continue
		if n.has_method("is_alive") and not n.is_alive():
			continue
		if n is EnemyBase and not (n as EnemyBase).ai_active:
			continue
		var enemy := n as Node3D
		var d := global_position.distance_to(enemy.global_position)
		if d < best_d:
			var q := PhysicsRayQueryParameters3D.create(global_position, enemy.global_position + Vector3(0.0, 1.0, 0.0))
			q.collision_mask = 1 # world walls/doors
			if space.intersect_ray(q).is_empty():
				best_d = d
				best = enemy
	return best
