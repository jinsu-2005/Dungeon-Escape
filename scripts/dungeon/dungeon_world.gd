class_name DungeonWorld
extends Node3D

var player: PlayerController
var doors_by_id: Dictionary = {}
var door_rooms: Dictionary = {} # door_id -> Array[String]
var room_nodes: Dictionary = {} # room_id -> Node3D
var room_enemies: Dictionary = {} # room_id -> Array[EnemyBase]
var room_enemy_specs: Dictionary = {} # room_id -> Array[Dictionary]
var room_enemies_spawned: Dictionary = {} # room_id -> bool
var room_lights: Dictionary = {} # room_id -> Array[TorchLight]
var _wall_chunks: Array[Dictionary] = [] # { "node": MultiMeshInstance3D, "rooms": Array[String] }
var _mesh_cache: Dictionary = {} # glb_path -> Mesh
var _triggers_root: Node3D
var _puzzle_plates_active: Dictionary = {}
var _active_conveyors: Array[Dictionary] = [] # { "area": Area3D, "push": Vector3 }
var _scene_cache: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _world_env: WorldEnvironment
var _moon_light: DirectionalLight3D
var _dust_particles: CPUParticles3D
var _boss_ref: ObsidianWarden = null
var _necrolord_ref: CryptNecrolord = null
var _frost_lich_ref: FrostLichSovereign = null
var _forge_golem_ref: InfernalForgeGolem = null
var _matriarch_ref: BlightedMatriarch = null
var _seraph_ref: AstralSeraph = null
var _lava_hit_cooldown: float = 0.0
var _mire_hit_cooldown: float = 0.0


func _exit_tree() -> void:
	_scene_cache.clear()
	_mesh_cache.clear()
	_wall_chunks.clear()
	_active_conveyors.clear()


func _ready() -> void:
	_rng.seed = GameManager.run_seed
	_setup_environment()
	_build_dungeon_geometry()
	_build_room_contents()
	_spawn_player()
	_activate_room(GameManager.current_room_id)
	SaveManager.settings_changed.connect(_apply_graphics_settings)
	GameManager.fast_travel_requested.connect(fast_travel_to_room)
	_apply_graphics_settings()
	AudioManager.play_ambience("dungeon")
	AudioManager.play_music("explore", 1.2)


func _process(delta: float) -> void:
	if _lava_hit_cooldown > 0.0:
		_lava_hit_cooldown = maxf(0.0, _lava_hit_cooldown - delta)
	if _mire_hit_cooldown > 0.0:
		_mire_hit_cooldown = maxf(0.0, _mire_hit_cooldown - delta)


func _physics_process(_delta: float) -> void:
	for conv: Dictionary in _active_conveyors:
		var area := conv.get("area") as Area3D
		if area == null or not is_instance_valid(area):
			continue
		var push_vel: Vector3 = conv.get("push", Vector3.ZERO)
		for body in area.get_overlapping_bodies():
			if body is PlayerController:
				(body as PlayerController).conveyor_velocity = push_vel
			elif body is EnemyBase:
				(body as EnemyBase).conveyor_velocity = push_vel * 0.45


func _load_ps(path: String) -> PackedScene:
	if _scene_cache.has(path):
		return _scene_cache[path] as PackedScene
	if not ResourceLoader.exists(path):
		return null
	var ps := load(path) as PackedScene
	_scene_cache[path] = ps
	return ps


func _inst(path: String, parent: Node, pos: Vector3, rot_y_deg: float = 0.0, sc: float = 1.0) -> Node3D:
	var ps := _load_ps(path)
	if ps == null:
		return null
	var n := ps.instantiate() as Node3D
	n.position = pos
	n.rotation_degrees.y = rot_y_deg
	n.scale = Vector3.ONE * sc
	parent.add_child(n)
	return n


func _setup_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.045, 0.052, 0.082)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.24, 0.28, 0.42)
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.12
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.18
	env.glow_hdr_threshold = 1.05
	env.fog_enabled = true
	env.fog_light_color = Color(0.07, 0.08, 0.13)
	env.fog_density = 0.018
	env.fog_sky_affect = 0.5

	_world_env = WorldEnvironment.new()
	_world_env.name = "WorldEnvironment"
	_world_env.environment = env
	add_child(_world_env)

	_moon_light = DirectionalLight3D.new()
	_moon_light.name = "DungeonRimLight"
	_moon_light.rotation_degrees = Vector3(-56.0, -32.0, 0.0)
	_moon_light.light_color = Color(0.56, 0.68, 0.95)
	_moon_light.light_energy = 0.68
	_moon_light.shadow_enabled = SaveManager.graphics_quality >= 1
	_moon_light.directional_shadow_max_distance = 58.0
	add_child(_moon_light)


func _extract_glb_mesh(path: String) -> Mesh:
	if _mesh_cache.has(path):
		return _mesh_cache[path] as Mesh
	var ps := _load_ps(path)
	if ps == null:
		return null
	var tmp := ps.instantiate() as Node3D
	if tmp == null:
		return null
	var found: Mesh = null
	var mi := tmp.find_child("*", true, false)
	if tmp is MeshInstance3D and (tmp as MeshInstance3D).mesh != null:
		found = (tmp as MeshInstance3D).mesh
	else:
		for child in tmp.find_children("*", "MeshInstance3D", true, false):
			var cmi := child as MeshInstance3D
			if cmi != null and cmi.mesh != null:
				found = cmi.mesh
				break
	if mi != null:
		pass
	tmp.free()
	if found != null:
		_mesh_cache[path] = found
	return found


func _add_multimesh_batch(parent: Node3D, mesh_path: String, transforms: Array[Transform3D], mat_override: Material = null) -> MultiMeshInstance3D:
	if transforms.is_empty():
		return null
	var mesh := _extract_glb_mesh(mesh_path)
	if mesh == null:
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if mat_override != null:
		mmi.material_override = mat_override
	parent.add_child(mmi)
	return mmi


func _apply_graphics_settings() -> void:
	if _world_env == null or _world_env.environment == null:
		return
	var env := _world_env.environment
	var q: int = SaveManager.graphics_quality
	var is_fwd_plus: bool = RenderingServer.get_current_rendering_method() == "forward_plus"

	if _moon_light:
		_moon_light.shadow_enabled = q >= 1

	if is_fwd_plus:
		env.glow_enabled = q >= 1
		env.glow_intensity = 0.50 if q >= 3 else (0.40 if q >= 2 else 0.30)
		env.ssao_enabled = q >= 2
		env.ssao_radius = 1.4
		env.ssao_intensity = 1.35 if q >= 3 else 1.0
		env.ssil_enabled = false
		env.volumetric_fog_enabled = q >= 3
		env.volumetric_fog_density = 0.008
		env.volumetric_fog_albedo = Color(0.55, 0.58, 0.74)
		env.volumetric_fog_emission = Color(0.06, 0.05, 0.09)
		env.volumetric_fog_emission_energy = 0.38
		env.volumetric_fog_anisotropy = 0.50
		env.volumetric_fog_length = 38.0
		env.fog_enabled = true
		env.fog_density = 0.012 if q >= 3 else 0.016
	else:
		env.glow_enabled = false
		env.ssao_enabled = false
		env.ssil_enabled = false
		env.volumetric_fog_enabled = false
		env.fog_enabled = true
		env.fog_density = 0.018

	# Ensure OmniLight shadows stay off outside Ultra
	for r_id: String in room_lights.keys():
		for tl in room_lights[r_id]:
			if is_instance_valid(tl) and (tl as TorchLight)._light:
				(tl as TorchLight)._light.shadow_enabled = false
	if is_fwd_plus and q >= 3 and room_lights.has(GameManager.current_room_id):
		for tl in room_lights[GameManager.current_room_id]:
			if is_instance_valid(tl) and (tl as TorchLight).use_brazier and (tl as TorchLight)._light:
				(tl as TorchLight)._light.shadow_enabled = true
				break


func _apply_biome_atmosphere(section: int) -> void:
	if _world_env == null or _world_env.environment == null:
		return
	var env := _world_env.environment
	match section:
		4: # Act IV: Frozen Catacombs
			env.ambient_light_color = Color(0.22, 0.40, 0.58)
			env.fog_light_color = Color(0.08, 0.16, 0.25)
			if _moon_light:
				_moon_light.light_color = Color(0.54, 0.86, 1.0)
			if AudioManager.has_method("set_reverb_preset"):
				AudioManager.call("set_reverb_preset", "ice")
		5: # Act V: Abyssal Forge
			env.ambient_light_color = Color(0.38, 0.22, 0.18)
			env.fog_light_color = Color(0.18, 0.08, 0.06)
			if _moon_light:
				_moon_light.light_color = Color(1.0, 0.62, 0.36)
			if AudioManager.has_method("set_reverb_preset"):
				AudioManager.call("set_reverb_preset", "foundry")
		6: # Act VI: The Blighted Mire
			env.ambient_light_color = Color(0.16, 0.34, 0.20)
			env.fog_light_color = Color(0.05, 0.14, 0.07)
			if _moon_light:
				_moon_light.light_color = Color(0.50, 0.92, 0.56)
			if AudioManager.has_method("set_reverb_preset"):
				AudioManager.call("set_reverb_preset", "mire")
		7: # Act VII: The Astral Citadel
			env.ambient_light_color = Color(0.24, 0.22, 0.48)
			env.fog_light_color = Color(0.06, 0.05, 0.18)
			if _moon_light:
				_moon_light.light_color = Color(0.76, 0.84, 1.0)
			if AudioManager.has_method("set_reverb_preset"):
				AudioManager.call("set_reverb_preset", "astral")
		_:
			env.ambient_light_color = Color(0.24, 0.28, 0.42)
			env.fog_light_color = Color(0.07, 0.08, 0.13)
			if _moon_light:
				_moon_light.light_color = Color(0.56, 0.68, 0.95)
			if AudioManager.has_method("set_reverb_preset"):
				AudioManager.call("set_reverb_preset", "vault")


func _build_dungeon_geometry() -> void:
	var arch_root := Node3D.new()
	arch_root.name = "Architecture"
	add_child(arch_root)

	_triggers_root = Node3D.new()
	_triggers_root.name = "RoomTriggers"
	add_child(_triggers_root)

	var door_edge_map: Dictionary = {}
	for dspec: Dictionary in DungeonData.DOORS:
		var ekey := "%s:%d:%d" % [str(dspec["orient"]), int(dspec["gx"]), int(dspec["gz"])]
		door_edge_map[ekey] = dspec

	# Track every boundary edge and all rooms touching it so shared walls stay visible for either room
	var edge_records: Dictionary = {} # ekey -> { "orient", "gx", "gz", "sec", "rooms": Array[String] }
	var solid_walls_body := StaticBody3D.new()
	solid_walls_body.name = "DungeonSolidColliders"
	solid_walls_body.collision_layer = 1 # world
	solid_walls_body.collision_mask = 0
	arch_root.add_child(solid_walls_body)

	var pbr_boss_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/pbr/castle_slates_diff.jpg"):
		pbr_boss_mat.albedo_texture = load("res://assets/textures/pbr/castle_slates_diff.jpg") as Texture2D
		pbr_boss_mat.normal_enabled = true
		pbr_boss_mat.normal_texture = load("res://assets/textures/pbr/castle_slates_nor.jpg") as Texture2D
		pbr_boss_mat.roughness_texture = load("res://assets/textures/pbr/castle_slates_rough.jpg") as Texture2D
		pbr_boss_mat.uv1_triplanar = true
		pbr_boss_mat.uv1_world_triplanar = true
		pbr_boss_mat.uv1_scale = Vector3(0.32, 0.32, 0.32)
		pbr_boss_mat.albedo_color = Color(0.54, 0.48, 0.56)

	var pbr_ice_mat := StandardMaterial3D.new()
	pbr_ice_mat.albedo_color = Color(0.56, 0.80, 0.96)
	pbr_ice_mat.metallic = 0.20
	pbr_ice_mat.roughness = 0.16
	if ResourceLoader.exists("res://assets/textures/pbr/castle_slates_nor.jpg"):
		pbr_ice_mat.normal_enabled = true
		pbr_ice_mat.normal_texture = load("res://assets/textures/pbr/castle_slates_nor.jpg") as Texture2D
		pbr_ice_mat.uv1_triplanar = true
		pbr_ice_mat.uv1_world_triplanar = true
		pbr_ice_mat.uv1_scale = Vector3(0.35, 0.35, 0.35)

	var pbr_foundry_mat := StandardMaterial3D.new()
	pbr_foundry_mat.albedo_color = Color(0.28, 0.23, 0.24)
	pbr_foundry_mat.metallic = 0.65
	pbr_foundry_mat.roughness = 0.42
	if ResourceLoader.exists("res://assets/textures/pbr/castle_slates_diff.jpg"):
		pbr_foundry_mat.albedo_texture = load("res://assets/textures/pbr/castle_slates_diff.jpg") as Texture2D
		pbr_foundry_mat.uv1_triplanar = true
		pbr_foundry_mat.uv1_world_triplanar = true
		pbr_foundry_mat.uv1_scale = Vector3(0.34, 0.34, 0.34)

	var pbr_mire_mat := StandardMaterial3D.new()
	pbr_mire_mat.albedo_color = Color(0.20, 0.34, 0.22)
	pbr_mire_mat.metallic = 0.12
	pbr_mire_mat.roughness = 0.36
	if ResourceLoader.exists("res://assets/textures/pbr/castle_slates_nor.jpg"):
		pbr_mire_mat.normal_enabled = true
		pbr_mire_mat.normal_texture = load("res://assets/textures/pbr/castle_slates_nor.jpg") as Texture2D
		pbr_mire_mat.uv1_triplanar = true
		pbr_mire_mat.uv1_world_triplanar = true
		pbr_mire_mat.uv1_scale = Vector3(0.34, 0.34, 0.34)

	var pbr_astral_mat: Material = null
	if ResourceLoader.exists("res://assets/shaders/astral_starfield.gdshader"):
		var am := ShaderMaterial.new()
		am.shader = load("res://assets/shaders/astral_starfield.gdshader") as Shader
		pbr_astral_mat = am
	else:
		var asmat := StandardMaterial3D.new()
		asmat.albedo_color = Color(0.16, 0.16, 0.36)
		asmat.metallic = 0.45
		asmat.roughness = 0.18
		pbr_astral_mat = asmat

	for rid: String in DungeonData.ROOMS.keys():
		var r: Dictionary = DungeonData.ROOMS[rid]
		var x0: int = int(r["x0"])
		var x1: int = int(r["x1"])
		var z0: int = int(r["z0"])
		var z1: int = int(r["z1"])
		var style: String = str(r["floor_style"])
		var sec: int = int(r["section"])

		var rnode := Node3D.new()
		rnode.name = rid
		add_child(rnode)
		room_nodes[rid] = rnode
		room_enemies[rid] = []
		room_enemy_specs[rid] = []
		room_enemies_spawned[rid] = false
		room_lights[rid] = []

		var rw := float(x1 - x0 + 1) * DungeonData.TILE_SIZE
		var rd := float(z1 - z0 + 1) * DungeonData.TILE_SIZE
		var center := DungeonData.room_center_world(rid)
		var fcol := CollisionShape3D.new()
		var fbox := BoxShape3D.new()
		fbox.size = Vector3(rw, 0.4, rd)
		fcol.shape = fbox
		fcol.position = Vector3(center.x, -0.2, center.z)
		solid_walls_body.add_child(fcol)

		# Always-active RoomTrigger so walking into a culled room fires immediately
		var trig := Area3D.new()
		trig.name = "Trigger_" + rid
		trig.collision_layer = 0
		trig.collision_mask = 1 << 1 # player only
		var tcol := CollisionShape3D.new()
		var tbox := BoxShape3D.new()
		tbox.size = Vector3(rw - 1.2, 4.0, rd - 1.2)
		tcol.shape = tbox
		tcol.position = Vector3(center.x, 2.0, center.z)
		trig.add_child(tcol)
		_triggers_root.add_child(trig)
		trig.body_entered.connect(_on_room_entered.bind(rid))

		# Batch all floor tiles in this room into MultiMeshInstance3D (cuts ~780 nodes -> ~1-3 draw calls per room!)
		var floor_batches: Dictionary = {} # batch_key -> { "path": String, "mat": Material, "xforms": Array[Transform3D] }
		for gx in range(x0, x1 + 1):
			for gz in range(z0, z1 + 1):
				var wx := float(gx) * DungeonData.TILE_SIZE
				var wz := float(gz) * DungeonData.TILE_SIZE
				var floor_path := _pick_floor_tile(style, gx, gz)
				var rot_rad := deg_to_rad(float((absi(gx * 7 + gz * 13) % 4) * 90))
				var xf := Transform3D(Basis(Vector3.UP, rot_rad), Vector3(wx, 0.0, wz))
				var mat_ov: Material = null
				var mat_tag := "base"
				if ((gx + gz) % 2 == 0):
					if style == "boss":
						mat_ov = pbr_boss_mat
						mat_tag = "boss"
					elif style == "ice":
						mat_ov = pbr_ice_mat
						mat_tag = "ice"
					elif style == "foundry":
						mat_ov = pbr_foundry_mat
						mat_tag = "foundry"
					elif style == "mire":
						mat_ov = pbr_mire_mat
						mat_tag = "mire"
					elif style == "astral":
						mat_ov = pbr_astral_mat
						mat_tag = "astral"
				var bkey := floor_path + "|" + mat_tag
				if not floor_batches.has(bkey):
					var xf_arr: Array[Transform3D] = []
					floor_batches[bkey] = {"path": floor_path, "mat": mat_ov, "xforms": xf_arr}
				var bdict: Dictionary = floor_batches[bkey]
				(bdict["xforms"] as Array[Transform3D]).append(xf)

				if gz == z0:
					_record_edge(edge_records, "H", gx, gz, sec, rid)
				if gz == z1:
					_record_edge(edge_records, "H", gx, gz + 1, sec, rid)
				if gx == x0:
					_record_edge(edge_records, "V", gx - 1, gz, sec, rid)
				if gx == x1:
					_record_edge(edge_records, "V", gx, gz, sec, rid)

		for raw_bk in floor_batches.keys():
			var bdict: Dictionary = floor_batches[str(raw_bk)]
			_add_multimesh_batch(rnode, str(bdict["path"]), bdict["xforms"] as Array[Transform3D], bdict["mat"] as Material)

	# Build all recorded edges: doors go to arch_root (visibility culled by adjacent rooms),
	# solid walls are batched into MultiMesh chunks keyed by (owner_rooms_sig, wall_glb_path)!
	var wall_batches: Dictionary = {} # sig -> { "path": String, "rooms": Array[String], "xforms": Array[Transform3D] }
	for raw_ek in edge_records.keys():
		var ekey: String = str(raw_ek)
		var rec: Dictionary = edge_records[ekey]
		var orient: String = str(rec["orient"])
		var gx: int = int(rec["gx"])
		var gz: int = int(rec["gz"])
		var sec: int = int(rec["sec"])
		var owners: Array[String] = rec["rooms"] as Array[String]

		var pos := Vector3(float(gx) * DungeonData.TILE_SIZE, 0.0, float(gz) * DungeonData.TILE_SIZE - 2.0) if orient == "H" else Vector3(float(gx) * DungeonData.TILE_SIZE + 2.0, 0.0, float(gz) * DungeonData.TILE_SIZE)
		var wall_rot := 0.0 if orient == "H" else 90.0
		var col_size := Vector3(4.0, 4.2, 1.0) if orient == "H" else Vector3(1.0, 4.2, 4.0)

		if door_edge_map.has(ekey):
			var dspec: Dictionary = door_edge_map[ekey]
			var door := DoorGate.new()
			door.door_id = str(dspec["id"])
			door.required_key_id = str(dspec["key"])
			door.required_key_name = str(dspec["key_name"])
			door.locked_by_mechanism = bool(dspec["mech"])
			door.mechanism_hint = str(dspec["hint"])
			door.position = pos
			door.rotation_degrees.y = wall_rot
			arch_root.add_child(door)
			doors_by_id[door.door_id] = door
			door_rooms[door.door_id] = owners.duplicate()
		else:
			var h := absi(gx * 19 + gz * 37)
			var wall_path := "res://assets/models/dungeon/wall.glb"
			if h % 7 == 0:
				wall_path = "res://assets/models/dungeon/wall_cracked.glb"
			elif h % 9 == 0 and sec >= 2:
				wall_path = "res://assets/models/dungeon/wall_arched.glb"

			var sorted_owners := owners.duplicate()
			sorted_owners.sort()
			var wsig := ",".join(PackedStringArray(sorted_owners)) + "|" + wall_path
			if not wall_batches.has(wsig):
				var xf_arr: Array[Transform3D] = []
				wall_batches[wsig] = {"path": wall_path, "rooms": sorted_owners, "xforms": xf_arr}
			var wb: Dictionary = wall_batches[wsig]
			(wb["xforms"] as Array[Transform3D]).append(Transform3D(Basis(Vector3.UP, deg_to_rad(wall_rot)), pos))

			var wcol := CollisionShape3D.new()
			var wbox := BoxShape3D.new()
			wbox.size = col_size
			wcol.shape = wbox
			wcol.position = pos + Vector3(0.0, 2.1, 0.0)
			solid_walls_body.add_child(wcol)

	for raw_ws in wall_batches.keys():
		var wb: Dictionary = wall_batches[str(raw_ws)]
		var mmi := _add_multimesh_batch(arch_root, str(wb["path"]), wb["xforms"] as Array[Transform3D], null)
		if mmi != null:
			_wall_chunks.append({"node": mmi, "rooms": wb["rooms"] as Array[String]})


func _record_edge(records: Dictionary, orient: String, gx: int, gz: int, section: int, rid: String) -> void:
	var ekey := "%s:%d:%d" % [orient, gx, gz]
	if not records.has(ekey):
		var rlist: Array[String] = [rid]
		records[ekey] = {"orient": orient, "gx": gx, "gz": gz, "sec": section, "rooms": rlist}
	else:
		var rec: Dictionary = records[ekey]
		var rlist: Array[String] = rec["rooms"] as Array[String]
		if not rlist.has(rid):
			rlist.append(rid)


func _pick_floor_tile(style: String, gx: int, gz: int) -> String:
	var h := absi(gx * 31 + gz * 17)
	match style:
		"grate", "foundry":
			return "res://assets/models/dungeon/floor_tile_extralarge_grates.glb" if (h % 3 == 0) else "res://assets/models/dungeon/floor_tile_large.glb"
		"wood":
			return "res://assets/models/dungeon/floor_wood_large.glb"
		"dirt":
			return "res://assets/models/dungeon/floor_dirt_large.glb" if (h % 2 == 0) else "res://assets/models/dungeon/floor_tile_large_rocks.glb"
		"crypt", "ice":
			return "res://assets/models/dungeon/floor_tile_large_rocks.glb" if (h % 4 == 0) else "res://assets/models/dungeon/floor_tile_large.glb"
		_:
			return "res://assets/models/dungeon/floor_tile_large_rocks.glb" if (h % 5 == 0) else "res://assets/models/dungeon/floor_tile_large.glb"


func _place_edge(arch_root: Node3D, solid_body: StaticBody3D, placed: Dictionary, door_map: Dictionary, orient: String, gx: int, gz: int, rot_deg: float, section: int) -> void:
	var ekey := "%s:%d:%d" % [orient, gx, gz]
	if placed.has(ekey):
		return
	placed[ekey] = true

	var pos := Vector3.ZERO
	var wall_rot := rot_deg
	var col_size := Vector3(4.0, 4.2, 1.0)
	if orient == "H":
		pos = Vector3(float(gx) * DungeonData.TILE_SIZE, 0.0, float(gz) * DungeonData.TILE_SIZE - 2.0)
		wall_rot = 0.0
		col_size = Vector3(4.0, 4.2, 1.0)
	else:
		pos = Vector3(float(gx) * DungeonData.TILE_SIZE + 2.0, 0.0, float(gz) * DungeonData.TILE_SIZE)
		wall_rot = 90.0
		col_size = Vector3(1.0, 4.2, 4.0)

	if door_map.has(ekey):
		var dspec: Dictionary = door_map[ekey]
		var door := DoorGate.new()
		door.door_id = str(dspec["id"])
		door.required_key_id = str(dspec["key"])
		door.required_key_name = str(dspec["key_name"])
		door.locked_by_mechanism = bool(dspec["mech"])
		door.mechanism_hint = str(dspec["hint"])
		door.position = pos
		door.rotation_degrees.y = wall_rot
		arch_root.add_child(door)
		doors_by_id[door.door_id] = door
	else:
		var h := absi(gx * 19 + gz * 37)
		var wall_path := "res://assets/models/dungeon/wall.glb"
		if h % 7 == 0:
			wall_path = "res://assets/models/dungeon/wall_cracked.glb"
		elif h % 9 == 0 and section >= 2:
			wall_path = "res://assets/models/dungeon/wall_arched.glb"
		_inst(wall_path, arch_root, pos, wall_rot)
		var wcol := CollisionShape3D.new()
		var wbox := BoxShape3D.new()
		wbox.size = col_size
		wcol.shape = wbox
		wcol.position = pos + Vector3(0.0, 2.1, 0.0)
		solid_body.add_child(wcol)


func _add_torch(rid: String, pos: Vector3, rot_y: float = 0.0, brazier: bool = false, color: Color = Color(1.0, 0.65, 0.30), energy: float = 2.7, lrange: float = 11.0) -> void:
	var t := TorchLight.new()
	t.use_brazier = brazier
	t.light_color = color
	t.base_energy = energy
	t.light_range = lrange
	t.position = pos
	t.rotation_degrees.y = rot_y
	(room_nodes[rid] as Node3D).add_child(t)
	(room_lights[rid] as Array).append(t)


func _add_chest(rid: String, cid: String, pos: Vector3, rot_y: float, is_gold: bool, gold_amt: int, cons_id: String = "health_potion", cons_cnt: int = 1, key_id: String = "", key_name: String = "", weap_id: String = "", armor_id: String = "") -> void:
	var c := TreasureChest.new()
	c.chest_id = cid
	c.is_gold_chest = is_gold
	c.gold_reward = gold_amt
	c.consumable_reward = cons_id
	c.consumable_count = cons_cnt
	c.grant_key_id = key_id
	c.grant_key_name = key_name
	c.grant_weapon_id = weap_id
	c.grant_armor_id = armor_id
	c.position = pos
	c.rotation_degrees.y = rot_y
	(room_nodes[rid] as Node3D).add_child(c)


func _add_breakable(rid: String, pos: Vector3, variant: String = "barrel") -> void:
	var b := BreakableProp.new()
	b.prop_variant = variant
	b.position = pos
	(room_nodes[rid] as Node3D).add_child(b)


func _add_spike_trap(rid: String, pos: Vector3, offset: float = 0.0) -> void:
	var st := SpikeTrap.new()
	st.cycle_offset = offset
	st.position = pos
	(room_nodes[rid] as Node3D).add_child(st)


func _add_pendulum_trap(rid: String, pos: Vector3, rot_y: float = 0.0, offset: float = 0.0) -> void:
	var pt := PendulumTrap.new()
	pt.phase_offset = offset
	pt.position = pos
	pt.rotation_degrees.y = rot_y
	(room_nodes[rid] as Node3D).add_child(pt)


func _add_flame_jet_trap(rid: String, pos: Vector3, rot_y: float = 0.0, offset: float = 0.0) -> void:
	var ft := FlameJetTrap.new()
	ft.cycle_offset = offset
	ft.position = pos
	ft.rotation_degrees.y = rot_y
	(room_nodes[rid] as Node3D).add_child(ft)


func _add_piston_trap(rid: String, pos: Vector3, offset: float = 0.0) -> void:
	var ps := PistonTrap.new()
	ps.cycle_offset = offset
	ps.position = pos
	(room_nodes[rid] as Node3D).add_child(ps)


func _add_glacial_obelisk(rid: String, pos: Vector3) -> void:
	var ob := GlacialObelisk.new()
	ob.position = pos
	(room_nodes[rid] as Node3D).add_child(ob)


func _add_plague_cauldron(rid: String, pos: Vector3) -> void:
	var pc := PlagueCauldron.new()
	pc.position = pos
	(room_nodes[rid] as Node3D).add_child(pc)


func _add_void_laser(rid: String, pos: Vector3, beam_len: float = 5.4, rot_spd: float = 1.15, offset: float = 0.0) -> void:
	var vl := VoidLaserTrap.new()
	vl.beam_length = beam_len
	vl.rotation_speed = rot_spd
	vl.phase_offset = offset
	vl.position = pos
	(room_nodes[rid] as Node3D).add_child(vl)


func _add_waystone(rid: String, title: String, pos: Vector3, rot_y: float = 0.0) -> void:
	var ws := WaystonePedestal.new()
	ws.room_id = rid
	ws.waystone_title = title
	ws.position = pos
	ws.rotation_degrees.y = rot_y
	(room_nodes[rid] as Node3D).add_child(ws)


func _add_toxic_mire_pool(rid: String, center_pos: Vector3, sz: Vector2) -> void:
	var parent := room_nodes[rid] as Node3D
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = sz
	if ResourceLoader.exists("res://assets/shaders/toxic_mire.gdshader"):
		var mmat := ShaderMaterial.new()
		mmat.shader = load("res://assets/shaders/toxic_mire.gdshader") as Shader
		pm.material = mmat
	else:
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0.20, 0.72, 0.24)
		pm.material = smat
	mi.mesh = pm
	mi.position = center_pos
	parent.add_child(mi)

	var area := Area3D.new()
	area.collision_layer = 1 << 6
	area.collision_mask = 1 << 1
	var col := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(sz.x, 1.0, sz.y)
	col.shape = bx
	col.position = center_pos + Vector3(0.0, 0.4, 0.0)
	area.add_child(col)
	parent.add_child(area)
	area.body_entered.connect(func(body: Node3D) -> void:
		if body is PlayerController and _mire_hit_cooldown <= 0.0:
			_mire_hit_cooldown = 1.35
			var pc := body as PlayerController
			if not GameManager.equipment.is_poison_immune():
				pc.take_damage(7.0, center_pos, 2.5)
				if pc.status != null:
					pc.status.apply_status("poison", 8.0, -1.0, 1, false)
	)


func _add_lore_pedestal(rid: String, tome_id: String, pos: Vector3) -> void:
	var lp := LoreTomePedestal.new()
	lp.tome_id = tome_id
	lp.position = pos
	(room_nodes[rid] as Node3D).add_child(lp)


func _add_quest_npc(rid: String, npc_id: String, pos: Vector3, rot_y: float = 0.0) -> void:
	var qnpc := QuestNPC.new()
	qnpc.npc_id = npc_id
	qnpc.position = pos
	qnpc.rotation_degrees.y = rot_y
	(room_nodes[rid] as Node3D).add_child(qnpc)


func _add_gear_pickup(rid: String, p_type: String, extra_id: String, rarity: String, pos: Vector3) -> void:
	if p_type == "armor" and GameManager.equipment.owned_armor.has(extra_id):
		return
	if p_type == "weapon" and GameManager.unlocked_weapons.has(extra_id):
		return
	var item := PickupItem.create_gear_pickup(p_type, extra_id, rarity)
	item.position = pos
	(room_nodes[rid] as Node3D).add_child(item)


func _add_pillar(rid: String, pos: Vector3, decorated: bool = false) -> void:
	var parent := room_nodes[rid] as Node3D
	var path := "res://assets/models/dungeon/pillar_decorated.glb" if decorated else "res://assets/models/dungeon/pillar.glb"
	_inst(path, parent, pos)
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var col := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.45, 4.0, 1.45)
	col.shape = bx
	col.position = pos + Vector3(0.0, 2.0, 0.0)
	sb.add_child(col)
	parent.add_child(sb)


func _spawn_enemy(rid: String, kind: String, pos: Vector3) -> EnemyBase:
	# Lazy registration: defer heavy Skeleton3D/AnimationPlayer instantiation until player approaches this room!
	if not room_enemy_specs.has(rid):
		room_enemy_specs[rid] = []
	(room_enemy_specs[rid] as Array).append({"kind": kind, "pos": pos})
	return null


func _ensure_room_enemies_spawned(rid: String) -> void:
	if bool(room_enemies_spawned.get(rid, false)):
		return
	room_enemies_spawned[rid] = true
	var specs: Array = room_enemy_specs.get(rid, [])
	for raw_spec in specs:
		var spec: Dictionary = raw_spec as Dictionary
		_instantiate_enemy_now(rid, str(spec["kind"]), spec["pos"] as Vector3)


func _instantiate_enemy_now(rid: String, kind: String, pos: Vector3) -> EnemyBase:
	var boss_kinds := ["boss", "necrolord", "frost_lich", "forge_golem", "matriarch", "astral_seraph"]
	if GameManager.cleared_rooms.get(rid, false) and not boss_kinds.has(kind):
		return null
	if kind == "boss" and GameManager.boss_defeated_flag:
		return null
	if kind == "necrolord" and GameManager.necrolord_defeated_flag:
		return null
	if kind == "frost_lich" and GameManager.frost_lich_defeated_flag:
		return null
	if kind == "forge_golem" and GameManager.forge_golem_defeated_flag:
		return null
	if kind == "matriarch" and GameManager.matriarch_defeated_flag:
		return null
	if kind == "astral_seraph" and GameManager.astral_seraph_defeated_flag:
		return null

	var e: EnemyBase = null
	match kind:
		"warrior":
			e = SkeletonWarrior.new()
		"rogue":
			e = CryptRogue.new()
		"slime":
			e = DungeonSlime.new()
		"brute":
			e = IroncladBrute.new()
		"necromancer":
			e = SkeletonNecromancer.new()
		"crossbow":
			e = CryptCrossbowman.new()
		"frost_wraith":
			e = FrostWraith.new()
		"plague_stalker":
			e = PlagueStalker.new()
		"shadow_assassin":
			e = ShadowAssassin.new()
		"cinder_juggernaut":
			e = CinderJuggernaut.new()
		"blighted_alchemist":
			e = BlightedAlchemist.new()
		"swamp_behemoth":
			e = SwampBehemoth.new()
		"astral_sentinel":
			e = AstralSentinel.new()
		"void_weaver":
			e = VoidWeaver.new()
		"necrolord":
			e = CryptNecrolord.new()
			_necrolord_ref = e as CryptNecrolord
		"frost_lich":
			e = FrostLichSovereign.new()
			_frost_lich_ref = e as FrostLichSovereign
		"forge_golem":
			e = InfernalForgeGolem.new()
			_forge_golem_ref = e as InfernalForgeGolem
		"matriarch":
			e = BlightedMatriarch.new()
			_matriarch_ref = e as BlightedMatriarch
		"astral_seraph":
			e = AstralSeraph.new()
			_seraph_ref = e as AstralSeraph
		"boss":
			e = ObsidianWarden.new()
			_boss_ref = e as ObsidianWarden
	if e == null:
		return null

	# New Game+ Elite promotion chance on non-boss foes!
	if not boss_kinds.has(kind) and GameManager.ng_plus_tier > 0:
		var elite_chance := minf(0.65, 0.25 * float(GameManager.ng_plus_tier))
		if _rng.randf() < elite_chance:
			e.promote_to_elite("NG+ Elite")

	e.position = pos
	(room_nodes[rid] as Node3D).add_child(e)
	(room_enemies[rid] as Array).append(e)
	e.enemy_died.connect(_on_room_enemy_died.bind(rid))
	return e


func _add_lava_strip(rid: String, center_pos: Vector3, sz: Vector2) -> void:
	var parent := room_nodes[rid] as Node3D
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = sz
	if ResourceLoader.exists("res://assets/shaders/lava_molten.gdshader"):
		var lmat := ShaderMaterial.new()
		lmat.shader = load("res://assets/shaders/lava_molten.gdshader") as Shader
		pm.material = lmat
	else:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.35, 0.06)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.28, 0.04)
		pm.material = mat
	mi.mesh = pm
	mi.position = center_pos
	parent.add_child(mi)

	var area := Area3D.new()
	area.collision_layer = 1 << 6
	area.collision_mask = 1 << 1
	var col := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(sz.x, 1.0, sz.y)
	col.shape = bx
	col.position = center_pos + Vector3(0.0, 0.4, 0.0)
	area.add_child(col)
	parent.add_child(area)
	area.body_entered.connect(func(body: Node3D) -> void:
		if body is PlayerController and _lava_hit_cooldown <= 0.0:
			_lava_hit_cooldown = 0.85
			var pc := body as PlayerController
			pc.take_damage(16.0, center_pos, 5.0)
			if pc.status != null:
				pc.status.apply_status("burn", 14.0, -1.0, 1, false)
	)


func _add_ice_zone(rid: String, center_pos: Vector3, sz: Vector2) -> void:
	var parent := room_nodes[rid] as Node3D
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = sz
	if ResourceLoader.exists("res://assets/shaders/glacial_ice.gdshader"):
		var imat := ShaderMaterial.new()
		imat.shader = load("res://assets/shaders/glacial_ice.gdshader") as Shader
		pm.material = imat
	else:
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0.55, 0.90, 1.0)
		smat.roughness = 0.08
		pm.material = smat
	mi.mesh = pm
	mi.position = center_pos
	parent.add_child(mi)

	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 1 << 1
	var col := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(sz.x, 1.2, sz.y)
	col.shape = bx
	col.position = center_pos + Vector3(0.0, 0.5, 0.0)
	area.add_child(col)
	parent.add_child(area)
	area.body_entered.connect(func(body: Node3D) -> void:
		if body is PlayerController:
			(body as PlayerController).ice_surface_contacts += 1
	)
	area.body_exited.connect(func(body: Node3D) -> void:
		if body is PlayerController:
			var pc := body as PlayerController
			pc.ice_surface_contacts = maxi(0, pc.ice_surface_contacts - 1)
	)


func _add_slag_conveyor(rid: String, center_pos: Vector3, sz: Vector2, push_vel: Vector3) -> void:
	var parent := room_nodes[rid] as Node3D
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = sz
	if ResourceLoader.exists("res://assets/shaders/forge_slag_conveyor.gdshader"):
		var cmat := ShaderMaterial.new()
		cmat.shader = load("res://assets/shaders/forge_slag_conveyor.gdshader") as Shader
		pm.material = cmat
	else:
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0.22, 0.14, 0.10)
		pm.material = smat
	mi.mesh = pm
	mi.position = center_pos
	parent.add_child(mi)

	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = (1 << 1) | (1 << 2)
	var col := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(sz.x, 1.2, sz.y)
	col.shape = bx
	col.position = center_pos + Vector3(0.0, 0.5, 0.0)
	area.add_child(col)
	parent.add_child(area)
	_active_conveyors.append({"area": area, "push": push_vel})


func _build_room_contents() -> void:
	# ================= ACTS I - III (ROOMS 01 - 16) =================
	var r1 := room_nodes["room_01_entrance"] as Node3D
	_add_torch("room_01_entrance", Vector3(1.0, 0.0, 1.0), 0.0, true, Color(1.0, 0.70, 0.34), 3.2, 13.0)
	_add_torch("room_01_entrance", Vector3(7.0, 0.0, 1.0), 0.0, true, Color(1.0, 0.70, 0.34), 3.2, 13.0)
	_add_torch("room_01_entrance", Vector3(4.0, 2.2, 9.4), 180.0, false, Color(1.0, 0.66, 0.30), 2.5, 11.0)
	_inst("res://assets/models/dungeon/banner_patternA_blue.glb", r1, Vector3(0.4, 1.35, -1.45), 0.0)
	_inst("res://assets/models/dungeon/banner_patternA_blue.glb", r1, Vector3(7.6, 1.35, -1.45), 0.0)
	_inst("res://assets/models/props/table_long_decorated_A.glb", r1, Vector3(7.2, 0.0, 6.8), 90.0)
	_add_chest("room_01_entrance", "chest_r01_starter", Vector3(7.5, 0.0, 3.6), -90.0, false, 30, "health_potion", 1)
	_add_breakable("room_01_entrance", Vector3(0.6, 0.0, 7.6), "barrel")
	_add_breakable("room_01_entrance", Vector3(1.9, 0.0, 8.2), "crate")
	_add_quest_npc("room_01_entrance", "vex", Vector3(0.8, 0.0, 3.8), 90.0)
	_add_waystone("room_01_entrance", "Sunken Entry Waystone", Vector3(1.2, 0.0, 6.2), 45.0)
	_add_lore_pedestal("room_01_entrance", "tome_01_oath", Vector3(5.8, 0.0, 8.2))

	var r2 := room_nodes["room_02_barracks"] as Node3D
	_add_pillar("room_02_barracks", Vector3(1.5, 0.0, -7.5))
	_add_pillar("room_02_barracks", Vector3(6.5, 0.0, -7.5))
	_add_pillar("room_02_barracks", Vector3(1.5, 0.0, -13.0))
	_add_pillar("room_02_barracks", Vector3(6.5, 0.0, -13.0))
	_add_torch("room_02_barracks", Vector3(4.0, 0.0, -10.0), 0.0, true, Color(1.0, 0.62, 0.28), 3.4, 14.0)
	_add_torch("room_02_barracks", Vector3(8.0, 2.3, -15.4), 0.0, false, Color(1.0, 0.65, 0.30), 2.4, 11.0)
	_inst("res://assets/models/dungeon/banner_patternA_red.glb", r2, Vector3(0.2, 1.35, -17.45), 0.0)
	_inst("res://assets/models/dungeon/banner_patternA_red.glb", r2, Vector3(7.8, 1.35, -17.45), 0.0)
	_add_breakable("room_02_barracks", Vector3(8.4, 0.0, -5.0), "crate")
	_add_breakable("room_02_barracks", Vector3(8.2, 0.0, -14.5), "barrel")
	_spawn_enemy("room_02_barracks", "warrior", Vector3(2.8, 0.1, -9.5))
	_spawn_enemy("room_02_barracks", "warrior", Vector3(5.6, 0.1, -12.5))
	if _rng.randf() < 0.55:
		_spawn_enemy("room_02_barracks", "rogue", Vector3(4.0, 0.1, -14.8))

	var r3 := room_nodes["room_03_trap_hall"] as Node3D
	_add_torch("room_03_trap_hall", Vector3(-11.8, 0.0, 7.2), 0.0, true, Color(1.0, 0.56, 0.24), 3.0, 13.0)
	_add_torch("room_03_trap_hall", Vector3(-4.2, 0.0, 0.8), 0.0, true, Color(1.0, 0.56, 0.24), 2.8, 12.0)
	_inst("res://assets/models/dungeon/rubble_large.glb", r3, Vector3(-12.2, 0.0, 1.0), 30.0)
	_add_spike_trap("room_03_trap_hall", Vector3(-6.0, 0.02, 4.0), 0.0)
	_add_spike_trap("room_03_trap_hall", Vector3(-8.4, 0.02, 4.0), 1.2)
	_add_spike_trap("room_03_trap_hall", Vector3(-8.0, 0.02, 1.4), 2.1)
	_add_chest("room_03_trap_hall", "chest_r03_trap", Vector3(-12.2, 0.0, 4.2), 90.0, false, 45, "shield_potion", 1)
	_spawn_enemy("room_03_trap_hall", "slime", Vector3(-10.2, 0.1, 6.2))
	_spawn_enemy("room_03_trap_hall", "slime", Vector3(-6.5, 0.1, 7.0))

	var r4 := room_nodes["room_04_armory"] as Node3D
	_add_torch("room_04_armory", Vector3(-11.2, 0.0, -14.8), 0.0, true, Color(1.0, 0.72, 0.30), 3.4, 14.0)
	_add_torch("room_04_armory", Vector3(-5.0, 0.0, -6.0), 0.0, true, Color(1.0, 0.72, 0.30), 3.0, 13.0)
	_inst("res://assets/models/props/table_long.glb", r4, Vector3(-11.5, 0.0, -9.5), 90.0)
	_inst("res://assets/models/dungeon/banner_patternA_yellow.glb", r4, Vector3(-8.0, 1.35, -17.45), 0.0)
	_add_chest("room_04_armory", "chest_r04_armory", Vector3(-8.0, 0.0, -15.6), 0.0, true, 55, "health_potion", 2, "bronze_key", "Bronze Key", "rare_sword")
	_add_lore_pedestal("room_04_armory", "tome_03_armory", Vector3(-11.6, 0.0, -12.6))
	_add_breakable("room_04_armory", Vector3(-4.4, 0.0, -15.2), "crate")
	_add_breakable("room_04_armory", Vector3(-12.2, 0.0, -5.2), "barrel")
	_spawn_enemy("room_04_armory", "warrior", Vector3(-8.0, 0.1, -11.5))
	_spawn_enemy("room_04_armory", "slime", Vector3(-6.2, 0.1, -9.2))

	var r5 := room_nodes["room_05_crossroads"] as Node3D
	_add_pillar("room_05_crossroads", Vector3(2.5, 0.0, -23.0), true)
	_add_pillar("room_05_crossroads", Vector3(9.5, 0.0, -23.0), true)
	_add_pillar("room_05_crossroads", Vector3(2.5, 0.0, -29.0), true)
	_add_pillar("room_05_crossroads", Vector3(9.5, 0.0, -29.0), true)
	_add_torch("room_05_crossroads", Vector3(6.0, 0.0, -26.0), 0.0, true, Color(0.82, 0.62, 1.0), 3.6, 15.0)
	_add_torch("room_05_crossroads", Vector3(11.8, 0.0, -31.5), 0.0, true, Color(1.0, 0.64, 0.28), 2.8, 12.0)
	_inst("res://assets/models/props/skull.gltf", r5, Vector3(0.5, 0.0, -21.0), 40.0, 1.4)
	_add_lore_pedestal("room_05_crossroads", "tome_02_crossroads", Vector3(1.0, 0.0, -21.5))
	_add_breakable("room_05_crossroads", Vector3(0.4, 0.0, -31.4), "barrel")
	_add_breakable("room_05_crossroads", Vector3(11.6, 0.0, -20.6), "crate")
	_spawn_enemy("room_05_crossroads", "warrior", Vector3(4.5, 0.1, -26.0))
	_spawn_enemy("room_05_crossroads", "rogue", Vector3(8.5, 0.1, -25.0))
	_spawn_enemy("room_05_crossroads", "crossbow", Vector3(6.5, 0.1, -30.5))

	_add_torch("room_06_spike_gauntlet", Vector3(-6.0, 0.0, -21.5), 0.0, true, Color(1.0, 0.55, 0.22), 3.1, 13.0)
	_add_torch("room_06_spike_gauntlet", Vector3(-14.0, 0.0, -30.5), 0.0, true, Color(1.0, 0.55, 0.22), 3.1, 13.0)
	_add_spike_trap("room_06_spike_gauntlet", Vector3(-7.0, 0.02, -24.5), 0.0)
	_add_spike_trap("room_06_spike_gauntlet", Vector3(-10.0, 0.02, -24.5), 0.9)
	_add_spike_trap("room_06_spike_gauntlet", Vector3(-10.0, 0.02, -27.5), 1.8)
	_add_spike_trap("room_06_spike_gauntlet", Vector3(-13.0, 0.02, -27.5), 2.5)
	_add_chest("room_06_spike_gauntlet", "chest_r06_gauntlet", Vector3(-15.5, 0.0, -22.0), 90.0, false, 50, "power_potion", 1)
	_add_lore_pedestal("room_06_spike_gauntlet", "tome_04_crypts", Vector3(-15.2, 0.0, -29.8))
	_spawn_enemy("room_06_spike_gauntlet", "rogue", Vector3(-12.5, 0.1, -24.5))
	_spawn_enemy("room_06_spike_gauntlet", "rogue", Vector3(-8.5, 0.1, -29.5))

	var r7 := room_nodes["room_07_shrine"] as Node3D
	var shrine1 := UpgradeShrine.new()
	shrine1.room_id = "room_07_shrine"
	shrine1.shrine_name = "Shrine of Iron"
	shrine1.position = Vector3(20.0, 0.0, -26.0)
	r7.add_child(shrine1)
	_add_waystone("room_07_shrine", "Shrine of Iron Waystone", Vector3(23.5, 0.0, -26.0), -90.0)
	_add_torch("room_07_shrine", Vector3(17.0, 0.0, -22.0), 0.0, true, Color(0.35, 0.86, 1.0), 3.0, 13.0)
	_add_torch("room_07_shrine", Vector3(23.0, 0.0, -30.0), 0.0, true, Color(0.35, 0.86, 1.0), 3.0, 13.0)
	_inst("res://assets/models/dungeon/banner_patternA_blue.glb", r7, Vector3(20.0, 1.35, -18.55), 180.0)
	var merchant := MerchantNPC.new()
	merchant.name = "MerchantEldrin"
	merchant.position = Vector3(17.6, 0.0, -29.2)
	merchant.rotation_degrees.y = 35.0
	r7.add_child(merchant)

	var secret_lever := RunicLever.new()
	secret_lever.lever_id = "secret_lever_reliquary"
	secret_lever.prompt_text = "[E] Pull Hidden Shrine Lever"
	secret_lever.toast_text = "Secret Discovered! The Reliquary Door to the North opens!"
	secret_lever.position = Vector3(24.4, 0.0, -22.2)
	r7.add_child(secret_lever)
	secret_lever.lever_pulled.connect(_on_secret_lever_pulled)
	if GameManager.pulled_levers.get("secret_lever_reliquary", false) and doors_by_id.has("door_07_09"):
		(doors_by_id["door_07_09"] as DoorGate).unlock_from_mechanism()

	var r8 := room_nodes["room_08_stalkers_lair"] as Node3D
	_add_torch("room_08_stalkers_lair", Vector3(-6.0, 0.0, -38.0), 0.0, true, Color(0.42, 0.92, 0.50), 3.2, 14.0)
	_add_torch("room_08_stalkers_lair", Vector3(-14.0, 0.0, -46.0), 0.0, true, Color(0.95, 0.55, 0.25), 3.2, 14.0)
	_inst("res://assets/models/props/coffin.gltf", r8, Vector3(-15.0, 0.0, -38.5), 18.0)
	_inst("res://assets/models/props/skull.gltf", r8, Vector3(-5.0, 0.0, -46.5), -35.0, 1.5)
	_add_chest("room_08_stalkers_lair", "chest_r08_crypt_key", Vector3(-10.0, 0.0, -47.2), 0.0, true, 75, "health_potion", 2, "crypt_key", "Crypt Key")
	_add_breakable("room_08_stalkers_lair", Vector3(-4.5, 0.0, -41.0), "crate")
	_spawn_enemy("room_08_stalkers_lair", "brute", Vector3(-10.0, 0.1, -43.0))
	_spawn_enemy("room_08_stalkers_lair", "plague_stalker", Vector3(-13.2, 0.1, -41.0))
	_spawn_enemy("room_08_stalkers_lair", "rogue", Vector3(-6.8, 0.1, -41.5))

	var r9 := room_nodes["room_09_secret_reliquary"] as Node3D
	_add_torch("room_09_secret_reliquary", Vector3(17.5, 0.0, -45.5), 0.0, true, Color(1.0, 0.82, 0.28), 3.4, 14.0)
	_add_torch("room_09_secret_reliquary", Vector3(22.5, 0.0, -45.5), 0.0, true, Color(1.0, 0.82, 0.28), 3.4, 14.0)
	_inst("res://assets/models/dungeon/banner_patternA_yellow.glb", r9, Vector3(20.0, 1.35, -49.45), 0.0)
	_add_chest("room_09_secret_reliquary", "chest_r09_gold_a", Vector3(18.0, 0.0, -47.0), 0.0, true, 90, "power_potion", 1, "", "", "", "rare_armor")
	_add_chest("room_09_secret_reliquary", "chest_r09_gold_b", Vector3(22.0, 0.0, -47.0), 0.0, true, 85, "shield_potion", 2)
	_spawn_enemy("room_09_secret_reliquary", "slime", Vector3(20.0, 0.1, -42.0))
	_spawn_enemy("room_09_secret_reliquary", "warrior", Vector3(19.5, 0.1, -44.5))

	var r10 := room_nodes["room_10_puzzle"] as Node3D
	_add_pillar("room_10_puzzle", Vector3(6.0, 0.0, -42.0), true)
	_add_torch("room_10_puzzle", Vector3(1.5, 0.0, -38.0), 0.0, true, Color(0.38, 0.80, 1.0), 3.2, 14.0)
	_add_torch("room_10_puzzle", Vector3(10.5, 0.0, -46.0), 0.0, true, Color(0.38, 0.80, 1.0), 3.2, 14.0)
	for idx in 2:
		var plate := PressurePlate.new()
		plate.plate_id = "sanctum_plate_%d" % idx
		plate.position = Vector3(1.5, 0.02, -45.5) if idx == 0 else Vector3(10.5, 0.02, -39.0)
		r10.add_child(plate)
		plate.plate_activated.connect(_on_puzzle_plate_activated)
		if GameManager.pulled_levers.get(plate.plate_id, false):
			_puzzle_plates_active[plate.plate_id] = true
	if _puzzle_plates_active.size() >= 2 and doors_by_id.has("door_10_11"):
		(doors_by_id["door_10_11"] as DoorGate).unlock_from_mechanism()
	_spawn_enemy("room_10_puzzle", "brute", Vector3(3.0, 0.1, -44.5))
	_spawn_enemy("room_10_puzzle", "necromancer", Vector3(9.5, 0.1, -40.5))
	_spawn_enemy("room_10_puzzle", "rogue", Vector3(8.5, 0.1, -45.5))

	var r11 := room_nodes["room_11_threshold"] as Node3D
	var shrine2 := UpgradeShrine.new()
	shrine2.room_id = "room_11_threshold"
	shrine2.shrine_name = "Sanctum Shrine"
	shrine2.position = Vector3(9.5, 0.0, -56.0)
	r11.add_child(shrine2)
	_add_waystone("room_11_threshold", "Sanctum Waystone", Vector3(9.5, 0.0, -52.8), 180.0)
	_add_torch("room_11_threshold", Vector3(2.0, 0.0, -59.5), 0.0, true, Color(1.0, 0.42, 0.18), 3.6, 14.0)
	_add_torch("room_11_threshold", Vector3(6.2, 0.0, -59.5), 0.0, true, Color(1.0, 0.42, 0.18), 3.6, 14.0)
	_inst("res://assets/models/dungeon/banner_patternB_red.glb", r11, Vector3(0.5, 1.35, -61.45), 0.0)
	_inst("res://assets/models/dungeon/banner_patternB_red.glb", r11, Vector3(8.0, 1.35, -61.45), 0.0)
	_add_chest("room_11_threshold", "chest_r11_preboss", Vector3(1.2, 0.0, -54.0), 90.0, true, 65, "health_potion", 2)
	_add_lore_pedestal("room_11_threshold", "tome_08_reliquary", Vector3(9.5, 0.0, -59.2))

	var r12 := room_nodes["room_12_boss_arena"] as Node3D
	_add_pillar("room_12_boss_arena", Vector3(-1.2, 0.0, -68.0), true)
	_add_pillar("room_12_boss_arena", Vector3(13.2, 0.0, -68.0), true)
	_add_pillar("room_12_boss_arena", Vector3(-1.2, 0.0, -80.0), true)
	_add_pillar("room_12_boss_arena", Vector3(13.2, 0.0, -80.0), true)
	_add_torch("room_12_boss_arena", Vector3(-2.5, 0.0, -66.0), 0.0, true, Color(1.0, 0.36, 0.14), 4.2, 18.0)
	_add_torch("room_12_boss_arena", Vector3(14.5, 0.0, -66.0), 0.0, true, Color(1.0, 0.36, 0.14), 4.2, 18.0)
	_add_torch("room_12_boss_arena", Vector3(-2.5, 0.0, -82.0), 0.0, true, Color(1.0, 0.36, 0.14), 4.2, 18.0)
	_add_torch("room_12_boss_arena", Vector3(14.5, 0.0, -82.0), 0.0, true, Color(1.0, 0.36, 0.14), 4.2, 18.0)
	_inst("res://assets/models/dungeon/banner_patternB_red.glb", r12, Vector3(1.5, 1.45, -85.45), 0.0)
	_inst("res://assets/models/dungeon/banner_patternB_red.glb", r12, Vector3(10.5, 1.45, -85.45), 0.0)
	var portal := EscapePortal.new()
	portal.name = "EscapePortal"
	portal.position = Vector3(6.0, 0.0, -84.0)
	r12.add_child(portal)
	_spawn_enemy("room_12_boss_arena", "boss", Vector3(6.0, 0.1, -76.5))

	var r13 := room_nodes["room_13_ossuary_vault"] as Node3D
	_add_torch("room_13_ossuary_vault", Vector3(-30.5, 0.0, -38.0), 0.0, true, Color(0.76, 0.28, 1.0), 3.6, 15.0)
	_add_torch("room_13_ossuary_vault", Vector3(-21.5, 0.0, -46.0), 0.0, true, Color(0.76, 0.28, 1.0), 3.6, 15.0)
	_inst("res://assets/models/props/coffin_decorated.gltf", r13, Vector3(-30.8, 0.0, -45.8), 25.0)
	_inst("res://assets/models/props/bone_A.gltf", r13, Vector3(-23.0, 0.0, -39.0), 15.0, 1.4)
	_add_chest("room_13_ossuary_vault", "chest_r13_ossuary", Vector3(-32.2, 0.0, -42.0), 90.0, true, 90, "power_potion", 2)
	_add_lore_pedestal("room_13_ossuary_vault", "tome_05_ossuary", Vector3(-22.2, 0.0, -37.8))
	_spawn_enemy("room_13_ossuary_vault", "necrolord", Vector3(-27.2, 0.1, -42.0))

	_add_lava_strip("room_14_molten_bridge", Vector3(-10.0, 0.06, -59.0), Vector2(14.0, 3.2))
	_add_lava_strip("room_14_molten_bridge", Vector3(-10.0, 0.06, -53.0), Vector2(14.0, 3.2))
	_add_torch("room_14_molten_bridge", Vector3(-6.0, 0.0, -56.0), 0.0, true, Color(1.0, 0.42, 0.12), 3.8, 16.0)
	_add_torch("room_14_molten_bridge", Vector3(-14.0, 0.0, -56.0), 0.0, true, Color(1.0, 0.42, 0.12), 3.8, 16.0)
	_add_spike_trap("room_14_molten_bridge", Vector3(-10.0, 0.02, -56.0), 0.4)
	_spawn_enemy("room_14_molten_bridge", "crossbow", Vector3(-12.8, 0.1, -56.0))
	_spawn_enemy("room_14_molten_bridge", "crossbow", Vector3(-15.0, 0.1, -54.8))

	var r15 := room_nodes["room_15_alchemist_study"] as Node3D
	_add_torch("room_15_alchemist_study", Vector3(-22.0, 0.0, -54.0), 0.0, true, Color(0.84, 0.46, 1.0), 3.2, 14.0)
	_add_torch("room_15_alchemist_study", Vector3(-30.0, 0.0, -58.0), 0.0, true, Color(0.35, 0.88, 1.0), 3.2, 14.0)
	_inst("res://assets/models/props/shelf_large.glb", r15, Vector3(-26.0, 0.0, -61.2), 0.0)
	_inst("res://assets/models/props/shelf_small_candles.glb", r15, Vector3(-31.8, 0.0, -53.2), 90.0)
	_inst("res://assets/models/props/table_long_decorated_A.glb", r15, Vector3(-26.0, 0.0, -55.0), 0.0)
	_add_chest("room_15_alchemist_study", "chest_r15_study", Vector3(-28.0, 0.0, -59.5), 0.0, true, 85, "health_potion", 2, "", "", "epic_sword")
	_add_lore_pedestal("room_15_alchemist_study", "tome_06_alchemist", Vector3(-22.2, 0.0, -59.2))
	_spawn_enemy("room_15_alchemist_study", "necromancer", Vector3(-28.0, 0.1, -56.0))
	_spawn_enemy("room_15_alchemist_study", "warrior", Vector3(-24.0, 0.1, -58.0))

	var r16 := room_nodes["room_16_hall_of_champions"] as Node3D
	_add_torch("room_16_hall_of_champions", Vector3(17.5, 0.0, -53.5), 0.0, true, Color(1.0, 0.62, 0.22), 3.8, 15.0)
	_add_torch("room_16_hall_of_champions", Vector3(26.5, 0.0, -53.5), 0.0, true, Color(1.0, 0.62, 0.22), 3.8, 15.0)
	_add_torch("room_16_hall_of_champions", Vector3(17.5, 0.0, -58.5), 0.0, true, Color(1.0, 0.62, 0.22), 3.8, 15.0)
	_add_torch("room_16_hall_of_champions", Vector3(26.5, 0.0, -58.5), 0.0, true, Color(1.0, 0.62, 0.22), 3.8, 15.0)
	_inst("res://assets/models/dungeon/banner_patternA_yellow.glb", r16, Vector3(22.0, 1.35, -61.45), 0.0)
	_add_lore_pedestal("room_16_hall_of_champions", "tome_07_champions", Vector3(22.0, 0.0, -59.4))
	var arena := ArenaBrazier.new()
	arena.position = Vector3(22.0, 0.0, -56.0)
	r16.add_child(arena)

	# ================= ACT IV — THE FROZEN CATACOMBS (ROOMS 17 - 26) =================
	# Room 17: Glacial Vestibule (x:8..10, z:-15..-13 -> center (36, 0, -56)) — Archivist Lyra Hub!
	var r17 := room_nodes["room_17_glacial_vestibule"] as Node3D
	_add_torch("room_17_glacial_vestibule", Vector3(33.0, 0.0, -53.0), 0.0, true, Color(0.38, 0.90, 1.0), 3.3, 14.0)
	_add_torch("room_17_glacial_vestibule", Vector3(39.0, 0.0, -59.0), 0.0, true, Color(0.38, 0.90, 1.0), 3.3, 14.0)
	_inst("res://assets/models/props/shelf_small.glb", r17, Vector3(36.0, 0.0, -61.0), 0.0)
	_add_quest_npc("room_17_glacial_vestibule", "lyra", Vector3(35.0, 0.0, -58.8), 15.0)
	_add_lore_pedestal("room_17_glacial_vestibule", "tome_09_rime_gate", Vector3(38.5, 0.0, -58.8))

	# Room 18: Permafrost Cloister (x:11..14, z:-15..-13 -> center (50, 0, -56))
	_add_torch("room_18_permafrost_cloister", Vector3(45.5, 0.0, -53.5), 0.0, true, Color(0.38, 0.88, 1.0), 3.4, 15.0)
	_add_torch("room_18_permafrost_cloister", Vector3(54.5, 0.0, -58.5), 0.0, true, Color(0.38, 0.88, 1.0), 3.4, 15.0)
	_add_ice_zone("room_18_permafrost_cloister", Vector3(50.0, 0.04, -56.0), Vector2(9.0, 6.5))
	_add_glacial_obelisk("room_18_permafrost_cloister", Vector3(50.0, 0.0, -56.0))
	_spawn_enemy("room_18_permafrost_cloister", "frost_wraith", Vector3(47.5, 0.1, -54.5))
	_spawn_enemy("room_18_permafrost_cloister", "frost_wraith", Vector3(53.0, 0.1, -57.5))
	_spawn_enemy("room_18_permafrost_cloister", "warrior", Vector3(51.5, 0.1, -54.0))

	# Room 19: Mirror-Ice Gallery (x:11..14, z:-19..-16 -> center (50, 0, -70))
	_add_torch("room_19_mirror_ice_hall", Vector3(45.5, 0.0, -66.0), 0.0, true, Color(0.45, 0.94, 1.0), 3.4, 15.0)
	_add_torch("room_19_mirror_ice_hall", Vector3(54.5, 0.0, -74.0), 0.0, true, Color(0.45, 0.94, 1.0), 3.4, 15.0)
	_add_ice_zone("room_19_mirror_ice_hall", Vector3(50.0, 0.04, -70.0), Vector2(12.5, 12.0))
	_add_glacial_obelisk("room_19_mirror_ice_hall", Vector3(47.0, 0.0, -72.0))
	_add_glacial_obelisk("room_19_mirror_ice_hall", Vector3(53.0, 0.0, -68.0))
	_add_lore_pedestal("room_19_mirror_ice_hall", "tome_10_mirror_ice", Vector3(45.2, 0.0, -74.8))
	_spawn_enemy("room_19_mirror_ice_hall", "frost_wraith", Vector3(50.0, 0.1, -72.5))
	_spawn_enemy("room_19_mirror_ice_hall", "shadow_assassin", Vector3(52.5, 0.1, -69.5))

	# Room 20: Frostbite Ossuary (x:8..11, z:-12..-10 -> center (38, 0, -44))
	var r20 := room_nodes["room_20_frostbite_crypt"] as Node3D
	_add_torch("room_20_frostbite_crypt", Vector3(33.5, 0.0, -41.5), 0.0, true, Color(0.42, 0.85, 1.0), 3.2, 14.0)
	_add_torch("room_20_frostbite_crypt", Vector3(42.5, 0.0, -46.5), 0.0, true, Color(0.42, 0.85, 1.0), 3.2, 14.0)
	_inst("res://assets/models/props/crypt.gltf", r20, Vector3(33.5, 0.0, -46.5), 35.0)
	_add_chest("room_20_frostbite_crypt", "chest_r20_frostcrypt", Vector3(33.0, 0.0, -40.5), 90.0, false, 70, "health_potion", 1)
	_spawn_enemy("room_20_frostbite_crypt", "plague_stalker", Vector3(37.0, 0.1, -43.5))
	_spawn_enemy("room_20_frostbite_crypt", "shadow_assassin", Vector3(40.5, 0.1, -45.0))

	# Room 21: Clockwork Pendulum Causeway (x:15..18, z:-15..-13 -> center (66, 0, -56))
	_add_torch("room_21_pendulum_bridge", Vector3(61.5, 0.0, -53.2), 0.0, true, Color(0.42, 0.90, 1.0), 3.4, 15.0)
	_add_torch("room_21_pendulum_bridge", Vector3(70.5, 0.0, -58.8), 0.0, true, Color(0.42, 0.90, 1.0), 3.4, 15.0)
	_add_pendulum_trap("room_21_pendulum_bridge", Vector3(62.8, 0.0, -56.0), 90.0, 0.0)
	_add_pendulum_trap("room_21_pendulum_bridge", Vector3(66.0, 0.0, -56.0), 90.0, 1.55)
	_add_pendulum_trap("room_21_pendulum_bridge", Vector3(69.2, 0.0, -56.0), 90.0, 3.10)
	_add_lore_pedestal("room_21_pendulum_bridge", "tome_11_pendulum", Vector3(61.2, 0.0, -59.0))

	# Room 22: Sub-Zero Catacomb (x:12..18, z:-12..-10 -> center (60, 0, -44)) — Rime Seal Key!
	_add_torch("room_22_icicle_ambush", Vector3(51.0, 0.0, -41.5), 0.0, true, Color(0.36, 0.90, 1.0), 3.5, 16.0)
	_add_torch("room_22_icicle_ambush", Vector3(68.0, 0.0, -46.5), 0.0, true, Color(0.36, 0.90, 1.0), 3.5, 16.0)
	_add_ice_zone("room_22_icicle_ambush", Vector3(60.0, 0.04, -44.0), Vector2(18.0, 7.5))
	_add_glacial_obelisk("room_22_icicle_ambush", Vector3(58.0, 0.0, -44.0))
	_add_chest("room_22_icicle_ambush", "chest_r22_rime_key", Vector3(71.0, 0.0, -44.0), -90.0, true, 95, "health_potion", 2, "rime_seal_key", "Rime Seal Key")
	_spawn_enemy("room_22_icicle_ambush", "frost_wraith", Vector3(55.5, 0.1, -44.0))
	_spawn_enemy("room_22_icicle_ambush", "shadow_assassin", Vector3(61.5, 0.1, -42.5))
	_spawn_enemy("room_22_icicle_ambush", "plague_stalker", Vector3(65.0, 0.1, -45.5))

	# Room 23: The Frozen Scriptorium (x:15..18, z:-19..-16 -> center (66, 0, -70))
	var r23 := room_nodes["room_23_frozen_archive"] as Node3D
	_add_torch("room_23_frozen_archive", Vector3(61.5, 0.0, -66.5), 0.0, true, Color(0.46, 0.92, 1.0), 3.3, 14.0)
	_add_torch("room_23_frozen_archive", Vector3(70.5, 0.0, -73.5), 0.0, true, Color(0.46, 0.92, 1.0), 3.3, 14.0)
	_inst("res://assets/models/props/shelf_large.glb", r23, Vector3(66.0, 0.0, -77.0), 0.0)
	_inst("res://assets/models/props/bench_decorated.gltf", r23, Vector3(66.0, 0.0, -70.0), 0.0)
	_add_lore_pedestal("room_23_frozen_archive", "tome_12_frost_archive", Vector3(62.0, 0.0, -74.5))
	var rime_lever := RunicLever.new()
	rime_lever.lever_id = "rime_archive_lever"
	rime_lever.prompt_text = "[E] Pull Scriptorium Cryo-Lever"
	rime_lever.toast_text = "Cryo-Seal Released! The Hidden Cryo-Vault to the East opens!"
	rime_lever.position = Vector3(69.5, 0.0, -75.0)
	r23.add_child(rime_lever)
	rime_lever.lever_pulled.connect(func(_lid: String) -> void:
		if doors_by_id.has("door_23_25"):
			(doors_by_id["door_23_25"] as DoorGate).unlock_from_mechanism()
	)
	if GameManager.pulled_levers.get("rime_archive_lever", false) and doors_by_id.has("door_23_25"):
		(doors_by_id["door_23_25"] as DoorGate).unlock_from_mechanism()
	_spawn_enemy("room_23_frozen_archive", "frost_wraith", Vector3(66.0, 0.1, -72.0))
	_spawn_enemy("room_23_frozen_archive", "necromancer", Vector3(68.5, 0.1, -67.5))

	# Room 24: Shrine of Eternal Rime (x:19..21, z:-15..-13 -> center (80, 0, -56))
	var r24 := room_nodes["room_24_shrine_of_rime"] as Node3D
	var shrine_rime := UpgradeShrine.new()
	shrine_rime.room_id = "room_24_shrine_of_rime"
	shrine_rime.shrine_name = "Shrine of Eternal Rime"
	shrine_rime.position = Vector3(80.0, 0.0, -58.8)
	r24.add_child(shrine_rime)
	_add_waystone("room_24_shrine_of_rime", "Eternal Rime Waystone", Vector3(76.8, 0.0, -58.8), 45.0)
	_add_torch("room_24_shrine_of_rime", Vector3(77.0, 0.0, -53.2), 0.0, true, Color(0.38, 0.95, 1.0), 3.6, 15.0)
	_add_torch("room_24_shrine_of_rime", Vector3(83.0, 0.0, -53.2), 0.0, true, Color(0.38, 0.95, 1.0), 3.6, 15.0)
	_add_chest("room_24_shrine_of_rime", "chest_r24_prelich", Vector3(80.0, 0.0, -52.5), 180.0, true, 85, "health_potion", 2)

	# Room 25: Hidden Cryo-Vault (x:19..21, z:-19..-16 -> center (80, 0, -70))
	_add_torch("room_25_cryo_reliquary", Vector3(77.5, 0.0, -66.5), 0.0, true, Color(0.45, 0.96, 1.0), 3.6, 15.0)
	_add_torch("room_25_cryo_reliquary", Vector3(82.5, 0.0, -73.5), 0.0, true, Color(0.45, 0.96, 1.0), 3.6, 15.0)
	_add_chest("room_25_cryo_reliquary", "chest_r25_cryovault", Vector3(83.0, 0.0, -70.0), -90.0, true, 130, "power_potion", 2, "", "", "epic_sword")

	# Room 26: Throne of Permafrost — Act IV Boss Arena (x:22..27, z:-17..-12 -> center (98, 0, -58))
	_add_pillar("room_26_throne_of_permafrost", Vector3(92.0, 0.0, -52.0), true)
	_add_pillar("room_26_throne_of_permafrost", Vector3(104.0, 0.0, -52.0), true)
	_add_pillar("room_26_throne_of_permafrost", Vector3(92.0, 0.0, -64.0), true)
	_add_pillar("room_26_throne_of_permafrost", Vector3(104.0, 0.0, -64.0), true)
	_add_torch("room_26_throne_of_permafrost", Vector3(90.0, 0.0, -50.0), 0.0, true, Color(0.36, 0.94, 1.0), 4.4, 18.0)
	_add_torch("room_26_throne_of_permafrost", Vector3(106.0, 0.0, -50.0), 0.0, true, Color(0.36, 0.94, 1.0), 4.4, 18.0)
	_add_torch("room_26_throne_of_permafrost", Vector3(90.0, 0.0, -66.0), 0.0, true, Color(0.36, 0.94, 1.0), 4.4, 18.0)
	_add_torch("room_26_throne_of_permafrost", Vector3(106.0, 0.0, -66.0), 0.0, true, Color(0.36, 0.94, 1.0), 4.4, 18.0)
	_add_ice_zone("room_26_throne_of_permafrost", Vector3(98.0, 0.04, -58.0), Vector2(15.0, 15.0))
	_spawn_enemy("room_26_throne_of_permafrost", "frost_lich", Vector3(100.5, 0.1, -58.0))

	# ================= ACT V — THE ABYSSAL FORGE (ROOMS 27 - 36) =================
	# Room 27: Slag Intake Conduit (x:-11..-9, z:-15..-13 -> center (-40, 0, -56)) — Master Torin Hub!
	var r27 := room_nodes["room_27_slag_intake"] as Node3D
	_add_torch("room_27_slag_intake", Vector3(-37.0, 0.0, -53.2), 0.0, true, Color(1.0, 0.48, 0.14), 3.4, 14.0)
	_add_torch("room_27_slag_intake", Vector3(-43.0, 0.0, -58.8), 0.0, true, Color(1.0, 0.48, 0.14), 3.4, 14.0)
	_inst("res://assets/models/props/keg_decorated.glb", r27, Vector3(-43.2, 0.0, -52.8), 25.0)
	_add_quest_npc("room_27_slag_intake", "torin", Vector3(-39.0, 0.0, -59.0), 0.0)
	_add_lore_pedestal("room_27_slag_intake", "tome_13_slag_intake", Vector3(-42.5, 0.0, -59.0))

	# Room 28: Great Bellows Gallery (x:-15..-12, z:-15..-13 -> center (-54, 0, -56))
	_add_torch("room_28_bellows_gallery", Vector3(-49.5, 0.0, -53.2), 0.0, true, Color(1.0, 0.44, 0.12), 3.6, 15.0)
	_add_torch("room_28_bellows_gallery", Vector3(-58.5, 0.0, -58.8), 0.0, true, Color(1.0, 0.44, 0.12), 3.6, 15.0)
	_add_slag_conveyor("room_28_bellows_gallery", Vector3(-54.0, 0.04, -56.0), Vector2(11.0, 4.2), Vector3(3.4, 0.0, 0.0))
	_add_flame_jet_trap("room_28_bellows_gallery", Vector3(-54.0, 0.0, -59.4), 0.0, 0.5)
	_spawn_enemy("room_28_bellows_gallery", "cinder_juggernaut", Vector3(-53.0, 0.1, -55.0))
	_spawn_enemy("room_28_bellows_gallery", "crossbow", Vector3(-57.5, 0.1, -57.5))

	# Room 29: Stamper Piston Foundry (x:-15..-12, z:-19..-16 -> center (-54, 0, -70))
	_add_torch("room_29_piston_foundry", Vector3(-49.5, 0.0, -66.0), 0.0, true, Color(1.0, 0.46, 0.12), 3.5, 15.0)
	_add_torch("room_29_piston_foundry", Vector3(-58.5, 0.0, -74.0), 0.0, true, Color(1.0, 0.46, 0.12), 3.5, 15.0)
	_add_piston_trap("room_29_piston_foundry", Vector3(-52.0, 0.0, -67.5), 0.0)
	_add_piston_trap("room_29_piston_foundry", Vector3(-56.0, 0.0, -67.5), 1.1)
	_add_piston_trap("room_29_piston_foundry", Vector3(-52.0, 0.0, -72.0), 2.0)
	_add_piston_trap("room_29_piston_foundry", Vector3(-56.0, 0.0, -72.0), 0.6)
	_add_lore_pedestal("room_29_piston_foundry", "tome_14_piston_gauntlet", Vector3(-49.2, 0.0, -74.8))
	_spawn_enemy("room_29_piston_foundry", "plague_stalker", Vector3(-54.0, 0.1, -74.5))

	# Room 30: Foundry Guardhouse (x:-12..-9, z:-12..-10 -> center (-42, 0, -44))
	_add_torch("room_30_cinder_barracks", Vector3(-37.5, 0.0, -41.5), 0.0, true, Color(1.0, 0.44, 0.14), 3.3, 14.0)
	_add_torch("room_30_cinder_barracks", Vector3(-46.5, 0.0, -46.5), 0.0, true, Color(1.0, 0.44, 0.14), 3.3, 14.0)
	_add_chest("room_30_cinder_barracks", "chest_r30_guardhouse", Vector3(-37.0, 0.0, -46.5), -90.0, false, 80, "shield_potion", 1)
	_spawn_enemy("room_30_cinder_barracks", "cinder_juggernaut", Vector3(-42.0, 0.1, -44.0))
	_spawn_enemy("room_30_cinder_barracks", "shadow_assassin", Vector3(-45.5, 0.1, -42.5))

	# Room 31: Infernal Vent Causeway (x:-19..-16, z:-15..-13 -> center (-70, 0, -56))
	_add_torch("room_31_flame_vent_walk", Vector3(-65.5, 0.0, -53.2), 0.0, true, Color(1.0, 0.40, 0.10), 3.6, 15.0)
	_add_torch("room_31_flame_vent_walk", Vector3(-74.5, 0.0, -58.8), 0.0, true, Color(1.0, 0.40, 0.10), 3.6, 15.0)
	_add_flame_jet_trap("room_31_flame_vent_walk", Vector3(-67.0, 0.0, -59.3), 0.0, 0.0)
	_add_flame_jet_trap("room_31_flame_vent_walk", Vector3(-70.0, 0.0, -52.7), 180.0, 1.3)
	_add_flame_jet_trap("room_31_flame_vent_walk", Vector3(-73.0, 0.0, -59.3), 0.0, 2.4)
	_add_slag_conveyor("room_31_flame_vent_walk", Vector3(-70.0, 0.04, -56.0), Vector2(10.0, 3.6), Vector3(3.0, 0.0, 0.0))
	_spawn_enemy("room_31_flame_vent_walk", "cinder_juggernaut", Vector3(-71.0, 0.1, -56.0))

	# Room 32: Ancestral Smeltery (x:-19..-13, z:-12..-10 -> center (-64, 0, -44)) — Foundry Master Key & Heavy Arbalest!
	_add_torch("room_32_torin_smeltery", Vector3(-55.0, 0.0, -41.5), 0.0, true, Color(1.0, 0.50, 0.14), 3.8, 16.0)
	_add_torch("room_32_torin_smeltery", Vector3(-73.0, 0.0, -46.5), 0.0, true, Color(1.0, 0.50, 0.14), 3.8, 16.0)
	_add_lava_strip("room_32_torin_smeltery", Vector3(-64.0, 0.06, -40.5), Vector2(16.0, 2.2))
	_add_lore_pedestal("room_32_torin_smeltery", "tome_15_smeltery", Vector3(-55.0, 0.0, -46.8))
	_add_chest("room_32_torin_smeltery", "chest_r32_foundry_key", Vector3(-74.5, 0.0, -44.0), 90.0, true, 125, "power_potion", 2, "foundry_master_key", "Foundry Master Key")
	_spawn_enemy("room_32_torin_smeltery", "cinder_juggernaut", Vector3(-62.0, 0.1, -44.0))
	_spawn_enemy("room_32_torin_smeltery", "cinder_juggernaut", Vector3(-69.0, 0.1, -44.5))
	_spawn_enemy("room_32_torin_smeltery", "crossbow", Vector3(-72.0, 0.1, -42.5))

	# Room 33: Dwarven Blueprint Vault (x:-19..-16, z:-19..-16 -> center (-70, 0, -70))
	var r33 := room_nodes["room_33_blueprint_vault"] as Node3D
	_add_torch("room_33_blueprint_vault", Vector3(-65.5, 0.0, -66.5), 0.0, true, Color(1.0, 0.55, 0.18), 3.4, 14.0)
	_add_torch("room_33_blueprint_vault", Vector3(-74.5, 0.0, -73.5), 0.0, true, Color(1.0, 0.55, 0.18), 3.4, 14.0)
	_inst("res://assets/models/props/table_long_decorated_A.glb", r33, Vector3(-70.0, 0.0, -70.0), 0.0)
	var forge_lever := RunicLever.new()
	forge_lever.lever_id = "forge_armory_lever"
	forge_lever.prompt_text = "[E] Pull Hellforge Vault Lever"
	forge_lever.toast_text = "Hellforge Lock Released! The Secret Armory to the West opens!"
	forge_lever.position = Vector3(-73.5, 0.0, -75.0)
	r33.add_child(forge_lever)
	forge_lever.lever_pulled.connect(func(_lid: String) -> void:
		if doors_by_id.has("door_33_34"):
			(doors_by_id["door_33_34"] as DoorGate).unlock_from_mechanism()
	)
	if GameManager.pulled_levers.get("forge_armory_lever", false) and doors_by_id.has("door_33_34"):
		(doors_by_id["door_33_34"] as DoorGate).unlock_from_mechanism()
	_spawn_enemy("room_33_blueprint_vault", "shadow_assassin", Vector3(-68.5, 0.1, -72.0))
	_spawn_enemy("room_33_blueprint_vault", "necromancer", Vector3(-72.0, 0.1, -68.0))

	# Room 34: Secret Hellforge Armory (x:-22..-20, z:-19..-16 -> center (-84, 0, -70))
	_add_torch("room_34_obsidian_armory", Vector3(-81.5, 0.0, -66.5), 0.0, true, Color(1.0, 0.62, 0.18), 3.6, 15.0)
	_add_torch("room_34_obsidian_armory", Vector3(-86.5, 0.0, -73.5), 0.0, true, Color(1.0, 0.62, 0.18), 3.6, 15.0)
	_add_chest("room_34_obsidian_armory", "chest_r34_hellforge", Vector3(-87.0, 0.0, -70.0), 90.0, true, 145, "shield_potion", 2, "", "", "", "epic_armor")

	# Room 35: Shrine of Embers (x:-22..-20, z:-15..-13 -> center (-84, 0, -56))
	var r35 := room_nodes["room_35_crucible_approach"] as Node3D
	var shrine_embers := UpgradeShrine.new()
	shrine_embers.room_id = "room_35_crucible_approach"
	shrine_embers.shrine_name = "Shrine of Embers"
	shrine_embers.position = Vector3(-84.0, 0.0, -58.8)
	r35.add_child(shrine_embers)
	_add_waystone("room_35_crucible_approach", "Embers Waystone", Vector3(-87.2, 0.0, -58.8), 45.0)
	_add_torch("room_35_crucible_approach", Vector3(-81.0, 0.0, -53.2), 0.0, true, Color(1.0, 0.50, 0.16), 3.6, 15.0)
	_add_torch("room_35_crucible_approach", Vector3(-87.0, 0.0, -53.2), 0.0, true, Color(1.0, 0.50, 0.16), 3.6, 15.0)
	_add_lore_pedestal("room_35_crucible_approach", "tome_16_crucible", Vector3(-81.2, 0.0, -58.8))
	_add_chest("room_35_crucible_approach", "chest_r35_pregolem", Vector3(-84.0, 0.0, -52.5), 180.0, true, 90, "health_potion", 2)

	# Room 36: The Core Crucible — Act V Boss Arena (x:-28..-23, z:-17..-12 -> center (-102, 0, -58))
	_add_pillar("room_36_core_crucible", Vector3(-96.0, 0.0, -52.0), true)
	_add_pillar("room_36_core_crucible", Vector3(-108.0, 0.0, -52.0), true)
	_add_pillar("room_36_core_crucible", Vector3(-96.0, 0.0, -64.0), true)
	_add_pillar("room_36_core_crucible", Vector3(-108.0, 0.0, -64.0), true)
	_add_torch("room_36_core_crucible", Vector3(-94.0, 0.0, -50.0), 0.0, true, Color(1.0, 0.38, 0.08), 4.4, 18.0)
	_add_torch("room_36_core_crucible", Vector3(-110.0, 0.0, -50.0), 0.0, true, Color(1.0, 0.38, 0.08), 4.4, 18.0)
	_add_torch("room_36_core_crucible", Vector3(-94.0, 0.0, -66.0), 0.0, true, Color(1.0, 0.38, 0.08), 4.4, 18.0)
	_add_torch("room_36_core_crucible", Vector3(-110.0, 0.0, -66.0), 0.0, true, Color(1.0, 0.38, 0.08), 4.4, 18.0)
	_add_lava_strip("room_36_core_crucible", Vector3(-102.0, 0.05, -67.2), Vector2(18.0, 2.0))
	_add_lava_strip("room_36_core_crucible", Vector3(-102.0, 0.05, -48.8), Vector2(18.0, 2.0))
	_spawn_enemy("room_36_core_crucible", "forge_golem", Vector3(-104.5, 0.1, -58.0))

	# ================= ACT VI — THE BLIGHTED MIRE (ROOMS 37 - 44) =================
	# Room 37: Blighted Mire Descent (x:-3..-1, z:3..5 -> center (-8, 0, 16)) — Alchemist Morwen Hub!
	var r37 := room_nodes["room_37_mire_descent"] as Node3D
	_add_torch("room_37_mire_descent", Vector3(-11.2, 0.0, 13.0), 0.0, true, Color(0.34, 0.96, 0.40), 3.4, 15.0)
	_add_torch("room_37_mire_descent", Vector3(-4.8, 0.0, 19.0), 0.0, true, Color(0.34, 0.96, 0.40), 3.4, 15.0)
	_inst("res://assets/models/props/shrine_candles.gltf", r37, Vector3(-4.6, 0.0, 13.4), -45.0)
	_inst("res://assets/models/props/lantern_hanging.gltf", r37, Vector3(-11.0, 0.0, 19.0), 45.0)
	_add_quest_npc("room_37_mire_descent", "morwen", Vector3(-5.5, 0.0, 16.0), -90.0)
	_add_lore_pedestal("room_37_mire_descent", "tome_17_mire_descent", Vector3(-10.8, 0.0, 16.2))

	# Room 38: Sunken Mire Graveyard (x:-7..-4, z:3..5 -> center (-22, 0, 16))
	var r38 := room_nodes["room_38_sunken_graveyard"] as Node3D
	_add_torch("room_38_sunken_graveyard", Vector3(-17.5, 0.0, 13.0), 0.0, true, Color(0.30, 0.90, 0.36), 3.4, 15.0)
	_add_torch("room_38_sunken_graveyard", Vector3(-26.5, 0.0, 19.0), 0.0, true, Color(0.30, 0.90, 0.36), 3.4, 15.0)
	_inst("res://assets/models/props/gravestone.gltf", r38, Vector3(-19.5, 0.0, 13.2), 12.0)
	_inst("res://assets/models/props/gravestone.gltf", r38, Vector3(-24.5, 0.0, 13.5), -18.0)
	_inst("res://assets/models/props/tree_dead_medium.gltf", r38, Vector3(-26.2, 0.0, 13.2), 20.0)
	_add_toxic_mire_pool("room_38_sunken_graveyard", Vector3(-22.0, 0.04, 16.0), Vector2(6.0, 4.5))
	_spawn_enemy("room_38_sunken_graveyard", "blighted_alchemist", Vector3(-21.0, 0.1, 14.5))
	_spawn_enemy("room_38_sunken_graveyard", "plague_stalker", Vector3(-24.5, 0.1, 17.5))

	# Room 39: Cauldron Hollow (x:-7..-4, z:6..8 -> center (-22, 0, 28))
	var r39 := room_nodes["room_39_cauldron_hollow"] as Node3D
	_add_torch("room_39_cauldron_hollow", Vector3(-17.5, 0.0, 25.0), 0.0, true, Color(0.36, 0.96, 0.36), 3.5, 15.0)
	_add_torch("room_39_cauldron_hollow", Vector3(-26.5, 0.0, 31.0), 0.0, true, Color(0.36, 0.96, 0.36), 3.5, 15.0)
	_inst("res://assets/models/props/ribcage.gltf", r39, Vector3(-18.0, 0.0, 31.2), 35.0)
	_add_toxic_mire_pool("room_39_cauldron_hollow", Vector3(-22.0, 0.04, 28.0), Vector2(9.5, 5.0))
	_add_plague_cauldron("room_39_cauldron_hollow", Vector3(-22.0, 0.0, 28.0))
	_spawn_enemy("room_39_cauldron_hollow", "swamp_behemoth", Vector3(-23.5, 0.1, 29.0))
	_spawn_enemy("room_39_cauldron_hollow", "blighted_alchemist", Vector3(-19.5, 0.1, 26.5))

	# Room 40: Withered Bone Orchard (x:-3..-1, z:6..8 -> center (-8, 0, 28))
	var r40 := room_nodes["room_40_bone_orchard"] as Node3D
	_add_torch("room_40_bone_orchard", Vector3(-11.0, 0.0, 25.0), 0.0, true, Color(0.40, 0.92, 0.38), 3.3, 14.0)
	_add_torch("room_40_bone_orchard", Vector3(-5.0, 0.0, 31.0), 0.0, true, Color(0.40, 0.92, 0.38), 3.3, 14.0)
	_inst("res://assets/models/props/tree_dead_large_decorated.gltf", r40, Vector3(-8.0, 0.0, 28.0), 15.0)
	_inst("res://assets/models/props/post_skull.gltf", r40, Vector3(-4.8, 0.0, 25.2), -20.0)
	var mire_lever := RunicLever.new()
	mire_lever.lever_id = "mire_grotto_lever"
	mire_lever.prompt_text = "[E] Pull Bone Orchard Lever"
	mire_lever.toast_text = "Grotto Gate Unsealed! The Secret Apothecary Grotto to the East opens!"
	mire_lever.position = Vector3(-5.2, 0.0, 30.8)
	r40.add_child(mire_lever)
	mire_lever.lever_pulled.connect(func(_lid: String) -> void:
		if doors_by_id.has("door_40_41"):
			(doors_by_id["door_40_41"] as DoorGate).unlock_from_mechanism()
	)
	if GameManager.pulled_levers.get("mire_grotto_lever", false) and doors_by_id.has("door_40_41"):
		(doors_by_id["door_40_41"] as DoorGate).unlock_from_mechanism()
	_spawn_enemy("room_40_bone_orchard", "blighted_alchemist", Vector3(-9.5, 0.1, 29.5))
	_spawn_enemy("room_40_bone_orchard", "shadow_assassin", Vector3(-6.5, 0.1, 26.5))

	# Room 41: Secret Apothecary Grotto (x:0..3, z:6..8 -> center (6, 0, 28))
	var r41 := room_nodes["room_41_alchemists_grotto"] as Node3D
	_add_torch("room_41_alchemists_grotto", Vector3(2.0, 0.0, 25.0), 0.0, true, Color(0.42, 0.98, 0.54), 3.6, 15.0)
	_add_torch("room_41_alchemists_grotto", Vector3(10.0, 0.0, 31.0), 0.0, true, Color(0.42, 0.98, 0.54), 3.6, 15.0)
	_inst("res://assets/models/props/plaque_candles.gltf", r41, Vector3(6.0, 0.0, 24.4), 0.0)
	_add_chest("room_41_alchemists_grotto", "chest_r41_grotto", Vector3(11.0, 0.0, 28.0), -90.0, true, 145, "health_potion", 3, "", "", "", "epic_armor")

	# Room 42: Venom Aqueduct (x:-11..-8, z:6..8 -> center (-38, 0, 28)) — Mire Seal Key!
	var r42 := room_nodes["room_42_venom_aqueduct"] as Node3D
	_add_torch("room_42_venom_aqueduct", Vector3(-33.5, 0.0, 25.0), 0.0, true, Color(0.32, 0.94, 0.36), 3.5, 15.0)
	_add_torch("room_42_venom_aqueduct", Vector3(-42.5, 0.0, 31.0), 0.0, true, Color(0.32, 0.94, 0.36), 3.5, 15.0)
	_inst("res://assets/models/props/fence_gate.gltf", r42, Vector3(-43.0, 0.0, 25.0), 90.0)
	_add_toxic_mire_pool("room_42_venom_aqueduct", Vector3(-38.0, 0.04, 28.0), Vector2(10.0, 4.2))
	_add_plague_cauldron("room_42_venom_aqueduct", Vector3(-36.5, 0.0, 26.0))
	_add_chest("room_42_venom_aqueduct", "chest_r42_mire_key", Vector3(-42.8, 0.0, 28.0), 90.0, true, 120, "health_potion", 2, "mire_seal_key", "Mire Seal Key")
	_spawn_enemy("room_42_venom_aqueduct", "swamp_behemoth", Vector3(-39.0, 0.1, 28.5))
	_spawn_enemy("room_42_venom_aqueduct", "blighted_alchemist", Vector3(-41.5, 0.1, 30.2))

	# Room 43: Shrine of Blight (x:-11..-8, z:9..11 -> center (-38, 0, 40))
	var r43 := room_nodes["room_43_shrine_of_blight"] as Node3D
	var shrine_blight := UpgradeShrine.new()
	shrine_blight.room_id = "room_43_shrine_of_blight"
	shrine_blight.shrine_name = "Shrine of Blight"
	shrine_blight.position = Vector3(-38.0, 0.0, 42.8)
	r43.add_child(shrine_blight)
	_add_waystone("room_43_shrine_of_blight", "Blight Waystone", Vector3(-34.5, 0.0, 42.5), -45.0)
	_add_torch("room_43_shrine_of_blight", Vector3(-34.5, 0.0, 37.2), 0.0, true, Color(0.36, 0.98, 0.48), 3.6, 15.0)
	_add_torch("room_43_shrine_of_blight", Vector3(-41.5, 0.0, 37.2), 0.0, true, Color(0.36, 0.98, 0.48), 3.6, 15.0)
	_add_lore_pedestal("room_43_shrine_of_blight", "tome_18_cauldron_rite", Vector3(-41.5, 0.0, 42.5))
	_add_chest("room_43_shrine_of_blight", "chest_r43_prematriarch", Vector3(-38.0, 0.0, 36.8), 0.0, true, 95, "health_potion", 3)

	# Room 44: The Matriarch's Bog — Act VI Boss Arena (x:-16..-12, z:8..13 -> center (-56, 0, 42))
	var r44 := room_nodes["room_44_matriarch_bog"] as Node3D
	_add_pillar("room_44_matriarch_bog", Vector3(-50.5, 0.0, 36.0), true)
	_add_pillar("room_44_matriarch_bog", Vector3(-61.5, 0.0, 36.0), true)
	_add_pillar("room_44_matriarch_bog", Vector3(-50.5, 0.0, 48.0), true)
	_add_pillar("room_44_matriarch_bog", Vector3(-61.5, 0.0, 48.0), true)
	_inst("res://assets/models/props/tree_dead_large_decorated.gltf", r44, Vector3(-63.0, 0.0, 34.0), 40.0)
	_inst("res://assets/models/props/tree_dead_large_decorated.gltf", r44, Vector3(-63.0, 0.0, 50.0), -35.0)
	_add_torch("room_44_matriarch_bog", Vector3(-49.0, 0.0, 34.0), 0.0, true, Color(0.32, 0.98, 0.36), 4.4, 18.0)
	_add_torch("room_44_matriarch_bog", Vector3(-63.0, 0.0, 34.0), 0.0, true, Color(0.32, 0.98, 0.36), 4.4, 18.0)
	_add_torch("room_44_matriarch_bog", Vector3(-49.0, 0.0, 50.0), 0.0, true, Color(0.32, 0.98, 0.36), 4.4, 18.0)
	_add_torch("room_44_matriarch_bog", Vector3(-63.0, 0.0, 50.0), 0.0, true, Color(0.32, 0.98, 0.36), 4.4, 18.0)
	_add_toxic_mire_pool("room_44_matriarch_bog", Vector3(-56.0, 0.04, 33.5), Vector2(14.0, 2.2))
	_add_toxic_mire_pool("room_44_matriarch_bog", Vector3(-56.0, 0.04, 50.5), Vector2(14.0, 2.2))
	_spawn_enemy("room_44_matriarch_bog", "matriarch", Vector3(-58.5, 0.1, 42.0))

	# ================= ACT VII — THE ASTRAL CITADEL (ROOMS 45 - 52) =================
	# Room 45: Astral Gatehouse (x:11..14, z:-22..-20 -> center (50, 0, -84))
	var r45 := room_nodes["room_45_astral_gatehouse"] as Node3D
	_add_torch("room_45_astral_gatehouse", Vector3(45.5, 0.0, -81.0), 0.0, true, Color(0.64, 0.80, 1.0), 3.6, 15.0)
	_add_torch("room_45_astral_gatehouse", Vector3(54.5, 0.0, -87.0), 0.0, true, Color(0.64, 0.80, 1.0), 3.6, 15.0)
	_inst("res://assets/models/props/candle_triple.gltf", r45, Vector3(45.2, 0.0, -86.5), 0.0, 1.4)
	_add_lore_pedestal("room_45_astral_gatehouse", "tome_19_astral_gate", Vector3(54.2, 0.0, -81.2))
	_spawn_enemy("room_45_astral_gatehouse", "astral_sentinel", Vector3(50.0, 0.1, -85.0))

	# Room 46: Void Prism Corridor (x:15..18, z:-22..-20 -> center (66, 0, -84))
	_add_torch("room_46_prism_corridor", Vector3(61.5, 0.0, -81.0), 0.0, true, Color(0.56, 0.88, 1.0), 3.5, 15.0)
	_add_torch("room_46_prism_corridor", Vector3(70.5, 0.0, -87.0), 0.0, true, Color(0.56, 0.88, 1.0), 3.5, 15.0)
	_add_void_laser("room_46_prism_corridor", Vector3(64.0, 0.0, -84.0), 4.6, 1.15, 0.0)
	_add_void_laser("room_46_prism_corridor", Vector3(69.0, 0.0, -84.0), 4.6, -1.25, 2.2)
	_spawn_enemy("room_46_prism_corridor", "void_weaver", Vector3(71.0, 0.1, -84.5))

	# Room 47: Starlight Nave (x:11..14, z:-26..-23 -> center (50, 0, -98))
	_add_pillar("room_47_starlight_nave", Vector3(46.0, 0.0, -95.0), true)
	_add_pillar("room_47_starlight_nave", Vector3(54.0, 0.0, -101.0), true)
	_add_torch("room_47_starlight_nave", Vector3(45.5, 0.0, -93.5), 0.0, true, Color(0.72, 0.62, 1.0), 3.6, 16.0)
	_add_torch("room_47_starlight_nave", Vector3(54.5, 0.0, -102.5), 0.0, true, Color(0.72, 0.62, 1.0), 3.6, 16.0)
	_spawn_enemy("room_47_starlight_nave", "astral_sentinel", Vector3(48.5, 0.1, -98.0))
	_spawn_enemy("room_47_starlight_nave", "void_weaver", Vector3(52.5, 0.1, -97.5))

	# Room 48: Celestial Orrery (x:15..18, z:-26..-23 -> center (66, 0, -98))
	var r48 := room_nodes["room_48_celestial_orrery"] as Node3D
	_add_torch("room_48_celestial_orrery", Vector3(61.5, 0.0, -94.0), 0.0, true, Color(0.84, 0.72, 1.0), 3.6, 16.0)
	_add_torch("room_48_celestial_orrery", Vector3(70.5, 0.0, -102.0), 0.0, true, Color(0.84, 0.72, 1.0), 3.6, 16.0)
	_add_void_laser("room_48_celestial_orrery", Vector3(66.0, 0.0, -98.0), 5.2, 1.05, 0.8)
	var orrery_lever := RunicLever.new()
	orrery_lever.lever_id = "astral_orrery_lever"
	orrery_lever.prompt_text = "[E] Align Celestial Orrery Lever"
	orrery_lever.toast_text = "Starlight Vault Unsealed! The Reliquary to the East opens!"
	orrery_lever.position = Vector3(70.2, 0.0, -102.5)
	r48.add_child(orrery_lever)
	orrery_lever.lever_pulled.connect(func(_lid: String) -> void:
		if doors_by_id.has("door_48_49"):
			(doors_by_id["door_48_49"] as DoorGate).unlock_from_mechanism()
	)
	if GameManager.pulled_levers.get("astral_orrery_lever", false) and doors_by_id.has("door_48_49"):
		(doors_by_id["door_48_49"] as DoorGate).unlock_from_mechanism()
	_spawn_enemy("room_48_celestial_orrery", "astral_sentinel", Vector3(63.5, 0.1, -99.5))
	_spawn_enemy("room_48_celestial_orrery", "void_weaver", Vector3(68.5, 0.1, -95.5))

	# Room 49: Starlight Reliquary (x:19..21, z:-26..-23 -> center (80, 0, -98))
	_add_torch("room_49_star_reliquary", Vector3(77.5, 0.0, -94.5), 0.0, true, Color(1.0, 0.88, 0.44), 3.8, 16.0)
	_add_torch("room_49_star_reliquary", Vector3(82.5, 0.0, -101.5), 0.0, true, Color(1.0, 0.88, 0.44), 3.8, 16.0)
	_add_chest("room_49_star_reliquary", "chest_r49_reliquary", Vector3(83.2, 0.0, -98.0), -90.0, true, 180, "power_potion", 2, "", "", "legendary_sword")

	# Room 50: Gallery of the Void (x:11..14, z:-30..-27 -> center (50, 0, -114)) — Astral Cipher Key!
	_add_torch("room_50_void_gallery", Vector3(45.5, 0.0, -110.0), 0.0, true, Color(0.64, 0.54, 1.0), 3.6, 16.0)
	_add_torch("room_50_void_gallery", Vector3(54.5, 0.0, -118.0), 0.0, true, Color(0.64, 0.54, 1.0), 3.6, 16.0)
	_add_void_laser("room_50_void_gallery", Vector3(50.0, 0.0, -114.0), 4.8, 1.2, 1.2)
	_add_chest("room_50_void_gallery", "chest_r50_astral_key", Vector3(45.5, 0.0, -118.5), 45.0, true, 150, "shield_potion", 2, "astral_cipher_key", "Astral Cipher Key", "", "legendary_armor")
	_spawn_enemy("room_50_void_gallery", "astral_sentinel", Vector3(47.5, 0.1, -112.5))
	_spawn_enemy("room_50_void_gallery", "astral_sentinel", Vector3(52.5, 0.1, -116.0))
	_spawn_enemy("room_50_void_gallery", "void_weaver", Vector3(50.0, 0.1, -117.5))

	# Room 51: Shrine of Stars (x:15..17, z:-30..-27 -> center (64, 0, -114))
	var r51 := room_nodes["room_51_shrine_of_stars"] as Node3D
	var shrine_stars := UpgradeShrine.new()
	shrine_stars.room_id = "room_51_shrine_of_stars"
	shrine_stars.shrine_name = "Shrine of Stars"
	shrine_stars.position = Vector3(64.0, 0.0, -117.5)
	r51.add_child(shrine_stars)
	_add_waystone("room_51_shrine_of_stars", "Stars Waystone", Vector3(60.8, 0.0, -117.2), 45.0)
	_add_torch("room_51_shrine_of_stars", Vector3(61.0, 0.0, -110.5), 0.0, true, Color(0.72, 0.90, 1.0), 3.8, 16.0)
	_add_torch("room_51_shrine_of_stars", Vector3(67.0, 0.0, -110.5), 0.0, true, Color(0.72, 0.90, 1.0), 3.8, 16.0)
	_add_lore_pedestal("room_51_shrine_of_stars", "tome_20_seraph_oath", Vector3(67.2, 0.0, -117.2))
	_add_chest("room_51_shrine_of_stars", "chest_r51_preseraph", Vector3(64.0, 0.0, -110.0), 180.0, true, 120, "health_potion", 3)

	# Room 52: The Astral Sanctum — Act VII Boss Arena (x:18..23, z:-32..-27 -> center (82, 0, -118))
	_add_pillar("room_52_astral_sanctum", Vector3(76.0, 0.0, -112.0), true)
	_add_pillar("room_52_astral_sanctum", Vector3(88.0, 0.0, -112.0), true)
	_add_pillar("room_52_astral_sanctum", Vector3(76.0, 0.0, -124.0), true)
	_add_pillar("room_52_astral_sanctum", Vector3(88.0, 0.0, -124.0), true)
	_add_torch("room_52_astral_sanctum", Vector3(74.0, 0.0, -110.0), 0.0, true, Color(0.72, 0.88, 1.0), 4.6, 19.0)
	_add_torch("room_52_astral_sanctum", Vector3(90.0, 0.0, -110.0), 0.0, true, Color(0.72, 0.88, 1.0), 4.6, 19.0)
	_add_torch("room_52_astral_sanctum", Vector3(74.0, 0.0, -126.0), 0.0, true, Color(1.0, 0.86, 0.44), 4.6, 19.0)
	_add_torch("room_52_astral_sanctum", Vector3(90.0, 0.0, -126.0), 0.0, true, Color(1.0, 0.86, 0.44), 4.6, 19.0)
	_spawn_enemy("room_52_astral_sanctum", "astral_seraph", Vector3(84.5, 0.1, -118.0))


func _spawn_player() -> void:
	player = PlayerController.new()
	player.name = "Player"
	add_child(player)
	var spawn_room := GameManager.checkpoint_room_id if GameManager.pending_load_from_save else GameManager.current_room_id
	if not DungeonData.ROOMS.has(spawn_room):
		spawn_room = "room_01_entrance"
	var pos := _safe_spawn_offset_for_room(spawn_room)
	player.global_position = pos + Vector3(0.0, 0.2, 0.0)

	_dust_particles = CPUParticles3D.new()
	_dust_particles.name = "DungeonDustMotes"
	_dust_particles.amount = 28 if SaveManager.graphics_quality >= 1 else 12
	_dust_particles.lifetime = 4.5
	_dust_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust_particles.emission_box_extents = Vector3(9.0, 3.2, 9.0)
	_dust_particles.direction = Vector3(0.2, 0.5, 0.1)
	_dust_particles.initial_velocity_min = 0.08
	_dust_particles.initial_velocity_max = 0.25
	_dust_particles.gravity = Vector3(0.0, 0.04, 0.0)
	var dm := SphereMesh.new()
	dm.radius = 0.032
	dm.height = 0.064
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.albedo_color = Color(1.0, 0.88, 0.65, 0.45)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.material = dmat
	_dust_particles.mesh = dm
	player.add_child(_dust_particles)
	_dust_particles.position = Vector3(0.0, 2.0, 0.0)


func _safe_spawn_offset_for_room(room_id: String) -> Vector3:
	var pos := DungeonData.room_center_world(room_id)
	match room_id:
		"room_07_shrine":
			pos += Vector3(-2.4, 0.0, 2.4)
		"room_11_threshold":
			pos += Vector3(-2.5, 0.0, 1.5)
		"room_24_shrine_of_rime":
			pos += Vector3(0.0, 0.0, 1.8)
		"room_35_crucible_approach":
			pos += Vector3(0.0, 0.0, 1.8)
		"room_43_shrine_of_blight":
			pos += Vector3(0.0, 0.0, -1.8)
		"room_51_shrine_of_stars":
			pos += Vector3(0.0, 0.0, 2.0)
	return pos


func fast_travel_to_room(target_room_id: String) -> void:
	if not DungeonData.ROOMS.has(target_room_id) or player == null:
		return
	var dest := _safe_spawn_offset_for_room(target_room_id) + Vector3(0.0, 0.25, 0.0)
	player.global_position = dest
	player.velocity = Vector3.ZERO
	_activate_room(target_room_id)
	VFXManager.spawn_skill_burst(dest, Color(0.42, 0.92, 1.0), 3.6)
	AudioManager.play_sfx("portal_activate", 0.04, 2.0)
	var title: String = str((DungeonData.ROOMS[target_room_id] as Dictionary).get("title", target_room_id))
	GameManager.toast_requested.emit("Fast Traveled to %s" % title, Color(0.42, 0.92, 1.0))


func respawn_player_at_checkpoint() -> void:
	var target_room := GameManager.checkpoint_room_id
	if not DungeonData.ROOMS.has(target_room):
		target_room = "room_01_entrance"
	var pos := _safe_spawn_offset_for_room(target_room)
	if player:
		player.revive_at(pos + Vector3(0.0, 0.2, 0.0))
	_activate_room(target_room)
	AudioManager.play_music("explore", 1.2)


func _on_room_entered(body: Node3D, rid: String) -> void:
	if body == player:
		_activate_room(rid)


func _activate_room(rid: String) -> void:
	if not DungeonData.ROOMS.has(rid):
		return
	var changed := (GameManager.current_room_id != rid)
	GameManager.current_room_id = rid
	GameManager.discovered_rooms[rid] = true
	var info: Dictionary = DungeonData.ROOMS[rid]
	var title: String = str(info["title"])
	var sec: int = int(info["section"])
	if DungeonData.WAYSTONE_ROOMS.has(rid):
		GameManager.unlock_waystone(rid, str(DungeonData.WAYSTONE_ROOMS[rid]))
	GameManager.room_entered.emit(rid, title)
	GameManager.notify_room_entered_quests(rid)
	GameManager.check_achievements()
	_apply_biome_atmosphere(sec)

	# True Room Visibility & Processing Culling + Lazy Enemy Spawning (cuts GPU/CPU/RAM by ~80-90%!)
	var active_set: Dictionary = {rid: true}
	for ex in info.get("exits", []):
		active_set[str(ex["to"])] = true

	for r_id: String in room_nodes.keys():
		var is_near: bool = active_set.has(r_id)
		var rn := room_nodes[r_id] as Node3D
		if rn != null:
			rn.visible = is_near
			rn.process_mode = Node.PROCESS_MODE_INHERIT if is_near else Node.PROCESS_MODE_DISABLED
		for tl in room_lights.get(r_id, []):
			if is_instance_valid(tl):
				(tl as TorchLight).set_light_active(is_near)
		if is_near:
			_ensure_room_enemies_spawned(r_id)
		for en in room_enemies.get(r_id, []):
			if is_instance_valid(en):
				(en as EnemyBase).ai_active = is_near

	# Cull shared/boundary wall MultiMesh chunks so only walls touching active rooms render
	for chunk: Dictionary in _wall_chunks:
		var mmi := chunk["node"] as MultiMeshInstance3D
		if mmi == null or not is_instance_valid(mmi):
			continue
		var owners: Array[String] = chunk["rooms"] as Array[String]
		var show_chunk := false
		for own_rid: String in owners:
			if active_set.has(own_rid):
				show_chunk = true
				break
		mmi.visible = show_chunk

	# Cull far DoorGates
	for raw_did in doors_by_id.keys():
		var did: String = str(raw_did)
		var door := doors_by_id[did] as Node3D
		if door == null or not is_instance_valid(door):
			continue
		var drows: Array = door_rooms.get(did, [])
		var show_d := drows.is_empty()
		for dr in drows:
			if active_set.has(str(dr)):
				show_d = true
				break
		door.visible = show_d
		door.process_mode = Node.PROCESS_MODE_INHERIT if show_d else Node.PROCESS_MODE_DISABLED

	# Release undamaged regular mobs in distant rooms so RAM stays flat even after exploring all 52 rooms
	_release_far_undamaged_enemies(active_set)

	if changed and rid == "room_12_boss_arena" and _boss_ref != null and is_instance_valid(_boss_ref) and _boss_ref.is_alive():
		_boss_ref.activate_boss()
	elif changed and rid == "room_13_ossuary_vault" and _necrolord_ref != null and is_instance_valid(_necrolord_ref) and _necrolord_ref.is_alive():
		_necrolord_ref.activate_miniboss()
	elif changed and rid == "room_26_throne_of_permafrost" and _frost_lich_ref != null and is_instance_valid(_frost_lich_ref) and _frost_lich_ref.is_alive():
		_frost_lich_ref.activate_boss()
	elif changed and rid == "room_36_core_crucible" and _forge_golem_ref != null and is_instance_valid(_forge_golem_ref) and _forge_golem_ref.is_alive():
		_forge_golem_ref.activate_boss()
	elif changed and rid == "room_44_matriarch_bog" and _matriarch_ref != null and is_instance_valid(_matriarch_ref) and _matriarch_ref.is_alive():
		_matriarch_ref.activate_boss()
	elif changed and rid == "room_52_astral_sanctum" and _seraph_ref != null and is_instance_valid(_seraph_ref) and _seraph_ref.is_alive():
		_seraph_ref.activate_boss()
	elif changed and sec >= 2:
		AudioManager.play_ambience("cavern")

	# Strict shadow budget: 0 OmniLight shadows on Low/Medium/High/Mobile; max 1 brazier in current room on Desktop Ultra
	if RenderingServer.get_current_rendering_method() == "forward_plus" and SaveManager.graphics_quality >= 3:
		var used := 0
		for tl in room_lights.get(rid, []):
			if is_instance_valid(tl) and (tl as TorchLight)._light:
				var want_sh := used < 1 and (tl as TorchLight).use_brazier
				(tl as TorchLight)._light.shadow_enabled = want_sh
				if want_sh:
					used += 1

	if changed:
		GameManager.request_autosave()


func _release_far_undamaged_enemies(active_set: Dictionary) -> void:
	for r_id: String in room_enemies.keys():
		if active_set.has(r_id) or not bool(room_enemies_spawned.get(r_id, false)):
			continue
		var list: Array = room_enemies[r_id]
		if list.is_empty():
			continue
		var can_release := true
		for raw_en in list:
			if not is_instance_valid(raw_en):
				can_release = false
				break
			var en := raw_en as EnemyBase
			if en.is_boss_enemy or not en.is_alive():
				can_release = false
				break
			if en.health != null and en.health.current_hp < en.health.max_hp - 0.5:
				can_release = false
				break
		if can_release:
			for raw_en in list:
				if is_instance_valid(raw_en):
					(raw_en as Node).queue_free()
			list.clear()
			room_enemies_spawned[r_id] = false


func _on_room_enemy_died(_enemy: EnemyBase, rid: String) -> void:
	var alive := 0
	for en in room_enemies.get(rid, []):
		if is_instance_valid(en) and (en as EnemyBase).is_alive():
			alive += 1
	if alive == 0 and not GameManager.cleared_rooms.get(rid, false):
		GameManager.cleared_rooms[rid] = true
		if rid not in ["room_12_boss_arena", "room_26_throne_of_permafrost", "room_36_core_crucible", "room_44_matriarch_bog", "room_52_astral_sanctum"]:
			var info: Dictionary = DungeonData.ROOMS.get(rid, {})
			GameManager.toast_requested.emit("%s Cleared!" % str(info.get("title", "Room")), Color(0.50, 0.95, 0.62))
			SaveManager.save_game()


func _on_secret_lever_pulled(_lever_id: String) -> void:
	if doors_by_id.has("door_07_09"):
		(doors_by_id["door_07_09"] as DoorGate).unlock_from_mechanism()


func _on_puzzle_plate_activated(plate_id: String) -> void:
	_puzzle_plates_active[plate_id] = true
	var count := _puzzle_plates_active.size()
	if count >= 2:
		GameManager.toast_requested.emit("Both Runic Seals Lit! The Sanctum Gate Opens!", Color(0.35, 0.95, 1.0))
		GameManager.request_shake(0.45)
		if doors_by_id.has("door_10_11"):
			(doors_by_id["door_10_11"] as DoorGate).unlock_from_mechanism()
	else:
		GameManager.toast_requested.emit("Runic Plate Activated (%d / 2)" % count, Color(0.38, 0.88, 1.0))
