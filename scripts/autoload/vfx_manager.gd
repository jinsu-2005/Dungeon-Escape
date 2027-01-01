extends Node

# Lightweight, dual-renderer (Forward+ Ultra & Mobile Vulkan) 3D VFX spawner

var _scorch_tex: ImageTexture = null


func _world_root() -> Node:
	var cs := get_tree().current_scene
	return cs if cs != null else get_tree().root


func _get_scorch_texture() -> ImageTexture:
	if _scorch_tex != null:
		return _scorch_tex
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var center := Vector2(sz * 0.5, sz * 0.5)
	for y in sz:
		for x in sz:
			var d := Vector2(x, y).distance_to(center) / (sz * 0.5)
			var a := clampf(1.0 - smoothstep(0.2, 0.96, d), 0.0, 1.0)
			var noise := 0.8 + 0.2 * sin(float(x) * 0.9 + float(y) * 0.5) * cos(float(y) * 0.8 - float(x) * 0.3)
			img.set_pixel(x, y, Color(0.05, 0.03, 0.02, a * noise * 0.78))
	_scorch_tex = ImageTexture.create_from_image(img)
	return _scorch_tex


func _exit_tree() -> void:
	_scorch_tex = null


func spawn_burst(pos: Vector3, color: Color, count: int = 12, speed: float = 4.5, size: float = 0.14, lifetime: float = 0.45) -> void:
	var host := _world_root()
	if host == null:
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = clampi(count, 4, 40)
	p.lifetime = lifetime
	p.explosiveness = 0.92
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.45
	p.initial_velocity_max = speed
	p.gravity = Vector3(0.0, -9.8, 0.0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.25

	var mesh := BoxMesh.new()
	mesh.size = Vector3(size, size, size)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.0
	mesh.material = mat
	p.mesh = mesh

	host.add_child(p)
	p.global_position = pos
	get_tree().create_timer(lifetime + 0.2, false, false, true).timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.queue_free()
	)


func spawn_scorch_decal(pos: Vector3, radius: float = 1.8, duration: float = 14.0) -> void:
	var host := _world_root()
	if host == null or DisplayServer.get_name() == "headless":
		return
	var dec := Decal.new()
	dec.texture_albedo = _get_scorch_texture()
	dec.size = Vector3(radius * 2.0, 1.4, radius * 2.0)
	dec.cull_mask = 1 # project onto dungeon floor/walls only
	dec.modulate = Color(1.0, 1.0, 1.0, 0.92)
	host.add_child(dec)
	dec.global_position = Vector3(pos.x, pos.y + 0.12, pos.z)
	var tw := dec.create_tween()
	tw.tween_interval(duration)
	tw.tween_property(dec, "modulate:a", 0.0, 2.0)
	tw.tween_callback(dec.queue_free)


func spawn_skill_burst(pos: Vector3, color: Color, radius: float = 3.5) -> void:
	spawn_shockwave_ring(pos, radius, color, 0.48)
	spawn_burst(pos + Vector3(0.0, 0.7, 0.0), color, 20, 6.4, 0.15, 0.50)


func spawn_lightning_trail(from_pos: Vector3, to_pos: Vector3, color: Color = Color(0.75, 0.35, 1.0)) -> void:
	var steps := 5
	for i in range(steps):
		var t := float(i) / float(maxi(1, steps - 1))
		var p := from_pos.lerp(to_pos, t) + Vector3(0.0, 0.9, 0.0)
		spawn_burst(p, color, 5, 2.6, 0.12, 0.35)


func spawn_hit_sparks(pos: Vector3, is_heavy: bool = false) -> void:
	var col := Color(1.0, 0.72, 0.25) if not is_heavy else Color(1.0, 0.42, 0.15)
	spawn_burst(pos, col, 16 if is_heavy else 10, 6.2 if is_heavy else 4.6, 0.11, 0.35)


func spawn_parry_flash(pos: Vector3) -> void:
	spawn_burst(pos, Color(0.55, 0.92, 1.0), 18, 6.8, 0.12, 0.38)


func spawn_slime_splash(pos: Vector3) -> void:
	spawn_burst(pos, Color(0.22, 0.92, 0.45), 14, 4.2, 0.15, 0.48)


func spawn_gold_burst(pos: Vector3) -> void:
	spawn_burst(pos, Color(1.0, 0.85, 0.20), 18, 5.0, 0.13, 0.55)


func spawn_heal_aura(pos: Vector3) -> void:
	spawn_burst(pos + Vector3(0.0, 0.8, 0.0), Color(0.30, 1.0, 0.55), 16, 2.8, 0.12, 0.65)


func spawn_death_burst(pos: Vector3, color: Color = Color(0.75, 0.70, 0.62)) -> void:
	spawn_burst(pos + Vector3(0.0, 0.8, 0.0), color, 22, 5.5, 0.16, 0.60)


func spawn_shockwave_ring(pos: Vector3, max_radius: float = 4.5, color: Color = Color(1.0, 0.32, 0.10), duration: float = 0.50) -> void:
	var host := _world_root()
	if host == null:
		return
	var mi := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.78
	torus.outer_radius = 1.0
	torus.rings = 24
	torus.ring_segments = 8
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, 0.92)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.4
	torus.material = mat
	mi.mesh = torus
	host.add_child(mi)
	mi.global_position = pos + Vector3(0.0, 0.12, 0.0)
	mi.scale = Vector3(0.35, 0.35, 0.35)

	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(max_radius, 0.25, max_radius), duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(mi.queue_free)


func spawn_telegraph_ring(pos: Vector3, radius: float = 3.2, duration: float = 0.85, color: Color = Color(1.0, 0.22, 0.12)) -> void:
	var host := _world_root()
	if host == null:
		return
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = 0.05
	cyl.radial_segments = 28
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, 0.18)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.6
	cyl.material = mat
	mi.mesh = cyl
	host.add_child(mi)
	mi.global_position = pos + Vector3(0.0, 0.07, 0.0)
	var tw := mi.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.52, duration * 0.85)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration * 0.15)
	tw.tween_callback(mi.queue_free)


func spawn_damage_number(pos: Vector3, text: String, color: Color = Color(1.0, 0.92, 0.35), is_crit: bool = false) -> void:
	var host := _world_root()
	if host == null:
		return
	var lbl := Label3D.new()
	lbl.text = text
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.font_size = 58 if is_crit else 42
	lbl.outline_size = 10
	lbl.modulate = color
	lbl.pixel_size = 0.0085
	host.add_child(lbl)
	lbl.global_position = pos + Vector3(randf_range(-0.3, 0.3), 1.4, randf_range(-0.3, 0.3))
	var tw := lbl.create_tween().set_parallel(true)
	tw.set_ignore_time_scale(true)
	tw.tween_property(lbl, "global_position:y", lbl.global_position.y + 1.15, 0.72).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.72).set_delay(0.20)
	tw.chain().tween_callback(lbl.queue_free)
