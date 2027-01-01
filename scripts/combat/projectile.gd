class_name CombatProjectile
extends Node3D

var is_player_owned: bool = true
var direction: Vector3 = Vector3.FORWARD
var speed: float = 16.0
var damage: float = 24.0
var poise_damage: float = 22.0
var knockback: float = 5.0
var aoe_radius: float = 0.0
var hit_radius: float = 0.65
var homing_target: Node3D = null
var homing_strength: float = 3.2
var color: Color = Color(1.0, 0.45, 0.14)
var lifetime: float = 3.5
var spawn_scorch: bool = false
var is_bolt: bool = false
var shooter: Node = null

# Elemental status & piercing extensions
var pierce_remaining: int = 0
var status_id: String = ""
var status_chance: float = 0.0
var status_power: float = 14.0

var _age: float = 0.0
var _exploded: bool = false
var _pierced_ids: Dictionary = {}


static func spawn_projectile(
	parent: Node,
	origin: Vector3,
	dir: Vector3,
	p_player_owned: bool,
	p_speed: float,
	p_damage: float,
	p_color: Color,
	p_aoe_radius: float = 0.0,
	p_homing: Node3D = null,
	p_is_bolt: bool = false,
	p_scorch: bool = false,
	p_shooter: Node = null
) -> CombatProjectile:
	var proj := CombatProjectile.new()
	proj.is_player_owned = p_player_owned
	proj.direction = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	proj.speed = p_speed
	proj.damage = p_damage
	proj.color = p_color
	proj.aoe_radius = p_aoe_radius
	proj.homing_target = p_homing
	proj.is_bolt = p_is_bolt
	proj.spawn_scorch = p_scorch
	proj.shooter = p_shooter
	parent.add_child(proj)
	proj.global_position = origin
	return proj


func configure_elemental(p_status_id: String, p_chance: float = 1.0, p_power: float = 14.0, p_pierce: int = 0) -> CombatProjectile:
	status_id = p_status_id
	status_chance = p_chance
	status_power = p_power
	pierce_remaining = maxi(0, p_pierce)
	return self


func _ready() -> void:
	var mi := MeshInstance3D.new()
	if is_bolt:
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.04
		cyl.bottom_radius = 0.04
		cyl.height = 0.85
		cyl.radial_segments = 6
		mi.mesh = cyl
		mi.rotation_degrees.x = 90.0
	else:
		var sph := SphereMesh.new()
		sph.radius = 0.24 if aoe_radius > 1.5 else 0.18
		sph.height = sph.radius * 2.0
		sph.radial_segments = 12
		sph.rings = 8
		mi.mesh = sph

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color.lightened(0.35)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 3.2
	mi.material_override = mat
	add_child(mi)

	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 1.6 if aoe_radius > 1.5 else 1.1
	light.omni_range = 4.2 if aoe_radius > 1.5 else 2.8
	light.shadow_enabled = false
	add_child(light)

	if not is_bolt:
		var trail := CPUParticles3D.new()
		trail.amount = 8
		trail.lifetime = 0.28
		trail.direction = -direction
		trail.spread = 20.0
		trail.initial_velocity_min = 0.5
		trail.initial_velocity_max = 1.8
		trail.gravity = Vector3.ZERO
		var tm := BoxMesh.new()
		tm.size = Vector3(0.08, 0.08, 0.08)
		tm.material = mat
		trail.mesh = tm
		add_child(trail)

	if direction.length() > 0.05:
		look_at_from_position(global_position, global_position + direction, Vector3.UP)


func _physics_process(delta: float) -> void:
	if _exploded:
		return
	_age += delta
	if _age >= lifetime:
		_detonate(global_position)
		return

	if homing_target != null and is_instance_valid(homing_target):
		if homing_target.has_method("is_alive") and not homing_target.is_alive():
			homing_target = null
		else:
			var target_pt := homing_target.global_position + Vector3(0.0, 1.0, 0.0)
			var desired := (target_pt - global_position).normalized()
			direction = direction.lerp(desired, minf(1.0, homing_strength * delta)).normalized()

	var step := direction * speed * delta
	var next_pos := global_position + step

	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(global_position, next_pos)
	q.collision_mask = 1
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		var wall_pos: Vector3 = hit["position"]
		_detonate(wall_pos)
		return

	global_position = next_pos
	if is_bolt and direction.length() > 0.05:
		look_at(global_position + direction, Vector3.UP)

	if is_player_owned:
		for n in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(n) or not (n is Node3D):
				continue
			if _pierced_ids.has(n.get_instance_id()):
				continue
			if n.has_method("is_alive") and not n.is_alive():
				continue
			var enemy := n as Node3D
			var target_pt := enemy.global_position + Vector3(0.0, 1.0, 0.0)
			var tr := float(enemy.get_meta("hit_radius", 0.65))
			if global_position.distance_to(target_pt) <= hit_radius + tr:
				_pierced_ids[enemy.get_instance_id()] = true
				if aoe_radius <= 0.1 and enemy.has_method("take_damage"):
					var is_crit := randf() < GameManager.get_crit_chance(enemy)
					var dealt := damage * (GameManager.get_crit_damage_mult() if is_crit else 1.0)
					enemy.take_damage(dealt, direction * knockback, poise_damage, is_crit or dealt >= 36.0)
					_apply_status_to_target(enemy)
					GameManager.apply_player_on_hit_effects(enemy, dealt, aoe_radius > 1.0, is_crit, false, not is_bolt)
				if pierce_remaining > 0 and aoe_radius <= 0.1:
					pierce_remaining -= 1
					VFXManager.spawn_hit_sparks(global_position, false)
					continue
				_detonate(global_position)
				return
		for b in get_tree().get_nodes_in_group("breakables"):
			if not is_instance_valid(b) or not (b is Node3D):
				continue
			if _pierced_ids.has(b.get_instance_id()):
				continue
			var br := b as Node3D
			if global_position.distance_to(br.global_position + Vector3(0.0, 0.6, 0.0)) <= hit_radius + 0.55:
				_pierced_ids[br.get_instance_id()] = true
				if br.has_method("take_damage"):
					br.take_damage(damage, direction * knockback, poise_damage, false)
				if pierce_remaining > 0 and aoe_radius <= 0.1:
					pierce_remaining -= 1
					continue
				_detonate(global_position)
				return
	else:
		var player := get_tree().get_first_node_in_group("player") as PlayerController
		if player and player.state != PlayerController.State.DEAD:
			var ppt := player.global_position + Vector3(0.0, 1.0, 0.0)
			if global_position.distance_to(ppt) <= hit_radius + 0.45:
				if aoe_radius <= 0.1:
					player.take_damage(damage, global_position, knockback, shooter)
					_apply_status_to_target(player)
				_detonate(global_position)
				return


func _apply_status_to_target(target: Node3D) -> void:
	if status_id.is_empty() or status_chance <= 0.0 or target == null:
		return
	if randf() > status_chance:
		return
	var sc := target.get_node_or_null("StatusComponent") as StatusComponent
	if sc != null:
		sc.apply_status(status_id, status_power, -1.0, 1, is_player_owned)


func _detonate(pos: Vector3) -> void:
	if _exploded:
		return
	_exploded = true
	VFXManager.spawn_burst(pos, color, 14 if aoe_radius > 0.5 else 8, 5.5 if aoe_radius > 0.5 else 3.8, 0.13, 0.40)

	if aoe_radius > 0.1:
		VFXManager.spawn_shockwave_ring(pos, aoe_radius, color, 0.46)
		if spawn_scorch:
			VFXManager.spawn_scorch_decal(Vector3(pos.x, maxf(0.0, pos.y - 0.8), pos.z), aoe_radius * 0.72, 14.0)
		AudioManager.play_sfx("boss_slam", 0.16, -5.0)
		GameManager.request_shake(0.32 if is_player_owned else 0.25)

		var space := get_world_3d().direct_space_state
		var blast_origin := pos - direction * 0.35
		blast_origin.y = maxf(0.85, blast_origin.y)

		if is_player_owned:
			for n in get_tree().get_nodes_in_group("enemies"):
				if not is_instance_valid(n) or not (n is Node3D):
					continue
				if n.has_method("is_alive") and not n.is_alive():
					continue
				var enemy := n as Node3D
				if enemy.global_position.distance_to(pos) <= aoe_radius + float(enemy.get_meta("hit_radius", 0.65)):
					# Never blast enemies or bosses through locked doors or dungeon walls!
					var rq := PhysicsRayQueryParameters3D.create(blast_origin, enemy.global_position + Vector3(0.0, 1.0, 0.0))
					rq.collision_mask = 1
					if not space.intersect_ray(rq).is_empty():
						continue
					var kb := (enemy.global_position - pos).normalized() * knockback
					if enemy.has_method("take_damage"):
						var is_crit := randf() < GameManager.get_crit_chance(enemy)
						var dealt := damage * (GameManager.get_crit_damage_mult() if is_crit else 1.0)
						enemy.take_damage(dealt, kb, poise_damage, true)
						_apply_status_to_target(enemy)
						GameManager.apply_player_on_hit_effects(enemy, dealt, true, is_crit, false, true)
			for b in get_tree().get_nodes_in_group("breakables"):
				if is_instance_valid(b) and (b as Node3D).global_position.distance_to(pos) <= aoe_radius:
					var bq := PhysicsRayQueryParameters3D.create(blast_origin, (b as Node3D).global_position + Vector3(0.0, 0.6, 0.0))
					bq.collision_mask = 1
					if not space.intersect_ray(bq).is_empty():
						continue
					if b.has_method("take_damage"):
						b.take_damage(damage, Vector3.ZERO, poise_damage, true)
		else:
			var player := get_tree().get_first_node_in_group("player") as PlayerController
			if player and player.state != PlayerController.State.DEAD and player.global_position.distance_to(pos) <= aoe_radius:
				var pq := PhysicsRayQueryParameters3D.create(blast_origin, player.global_position + Vector3(0.0, 1.0, 0.0))
				pq.collision_mask = 1
				if space.intersect_ray(pq).is_empty():
					player.take_damage(damage, pos, knockback, shooter)
					_apply_status_to_target(player)

	queue_free()
