class_name EndlessAbyssController
extends Node

# Procedural Seeded Endless Abyss Mode
# Generates escalating multi-room dungeon floors with 5 randomized Floor Affixes,
# cycling biomes (Vault -> Ice -> Foundry), biome traps, scaled elites, Boss Floors every 3rd floor,
# and persistent local leaderboard recording.

const AFFIX_LABELS: Dictionary = {
	"molten_floor": "Molten Veins (Lava Hazards)",
	"swift_foes": "Bloodlust Haste (+28% Enemy Speed)",
	"arcane_surge": "Arcane Surge (+50% MP Regen, +25% Spell)",
	"juggernaut_horde": "Ironclad Poise (+45% Enemy Poise)",
	"treasure_surge": "Gilded Vaults (Bonus Chests & Runes)",
}

var floor_root: Node3D
var player: PlayerController
var screen_fx: ScreenFXOverlay
var hud: GameHUD
var menus: MenusOverlay
var tome: CharacterTomeUI
var profiler: ProfilerOverlay

var _world_env: WorldEnvironment
var _moon_light: DirectionalLight3D
var _floor_enemies: Array[EnemyBase] = []
var _descent_portal: AbyssDescentPortal = null
var _abyss_kills: int = 0
var _abyss_gold_start: int = 0
var _lava_cooldown: float = 0.0
var _scene_cache: Dictionary = {}


static func get_affix_label(affix_id: String) -> String:
	return str(AFFIX_LABELS.get(affix_id, affix_id))


func _exit_tree() -> void:
	_scene_cache.clear()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not GameManager.run_active:
		GameManager.reset_new_game(-1, "endless_abyss")
	GameManager.game_mode = "endless_abyss"
	_abyss_gold_start = GameManager.gold

	_setup_environment()

	floor_root = Node3D.new()
	floor_root.name = "FloorRoot"
	floor_root.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(floor_root)

	player = PlayerController.new()
	player.name = "Player"
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(player)

	screen_fx = ScreenFXOverlay.new()
	screen_fx.name = "ScreenFXOverlay"
	add_child(screen_fx)

	hud = GameHUD.new()
	hud.name = "GameHUD"
	hud.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(hud)

	menus = MenusOverlay.new()
	menus.name = "MenusOverlay"
	add_child(menus)

	tome = CharacterTomeUI.new()
	tome.name = "CharacterTomeUI"
	add_child(tome)

	profiler = ProfilerOverlay.new()
	profiler.name = "ProfilerOverlay"
	add_child(profiler)

	if hud.touch_controls:
		hud.touch_controls.move_changed.connect(player.set_touch_move_vector)
		hud.touch_controls.look_delta.connect(player.add_touch_look_delta)
	hud.touch_pause_pressed.connect(menus.open_pause)
	hud.touch_inventory_pressed.connect(menus.open_inventory)
	hud.touch_tome_pressed.connect(func() -> void: tome.open_tome(0))
	hud.overdrive_clicked.connect(func() -> void: GameManager.try_trigger_overdrive())
	hud.prompt_clicked.connect(func() -> void:
		if player:
			player.trigger_interact()
	)

	menus.resume_requested.connect(_on_resume)
	menus.respawn_requested.connect(_on_restart_abyss)
	menus.return_to_menu_requested.connect(_on_return_menu)
	menus.play_again_requested.connect(_on_restart_abyss)
	if menus.has_signal("tome_requested"):
		menus.connect("tome_requested", func(tab: int) -> void:
			menus.close_all()
			tome.open_tome(tab)
		)
	tome.closed.connect(_on_resume)

	GameManager.shrine_opened.connect(menus.open_shrine)
	GameManager.character_tome_requested.connect(func(tab: int) -> void:
		if not menus.is_any_open():
			tome.open_tome(tab)
	)
	GameManager.player_died.connect(_on_player_died)
	SaveManager.settings_changed.connect(_apply_graphics_settings)
	_apply_graphics_settings()

	build_floor(maxi(1, GameManager.abyss_current_floor))

	if not SaveManager.is_touch_enabled() and DisplayServer.get_name() != "headless":
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _process(delta: float) -> void:
	if _lava_cooldown > 0.0:
		_lava_cooldown = maxf(0.0, _lava_cooldown - delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if tome.is_open():
			tome.close_tome()
		elif menus.is_any_open():
			if menus.active_modal != menus.death_panel and menus.active_modal != menus.victory_panel:
				menus.close_all()
		else:
			menus.open_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("inventory"):
		if tome.is_open():
			tome.close_tome()
		elif not menus.is_any_open():
			menus.open_inventory()
		elif menus.active_modal == menus.inventory_panel:
			menus.close_all()
		get_viewport().set_input_as_handled()
	elif InputMap.has_action("character_tome") and event.is_action_pressed("character_tome"):
		if tome.is_open():
			tome.close_tome()
		elif not menus.is_any_open():
			tome.open_tome(0)
		get_viewport().set_input_as_handled()


func _setup_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.045, 0.078)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.24, 0.28, 0.44)
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.12
	env.glow_enabled = true
	env.glow_intensity = 0.50
	env.fog_enabled = true
	env.fog_light_color = Color(0.07, 0.08, 0.14)
	env.fog_density = 0.016

	_world_env = WorldEnvironment.new()
	_world_env.environment = env
	add_child(_world_env)

	_moon_light = DirectionalLight3D.new()
	_moon_light.rotation_degrees = Vector3(-56.0, -32.0, 0.0)
	_moon_light.light_color = Color(0.58, 0.70, 0.96)
	_moon_light.light_energy = 0.70
	_moon_light.shadow_enabled = SaveManager.graphics_quality >= 1
	add_child(_moon_light)


func _apply_graphics_settings() -> void:
	if _world_env == null or _world_env.environment == null:
		return
	var env := _world_env.environment
	var q: int = SaveManager.graphics_quality
	var is_fwd_plus: bool = RenderingServer.get_current_rendering_method() == "forward_plus"
	if _moon_light:
		_moon_light.shadow_enabled = q >= 1
	env.glow_enabled = q >= 1
	if is_fwd_plus:
		env.ssao_enabled = q >= 2
		env.ssil_enabled = q >= 3
		env.volumetric_fog_enabled = q >= 2
		env.volumetric_fog_density = 0.012 if q >= 3 else 0.007
	else:
		env.ssao_enabled = false
		env.ssil_enabled = false
		env.volumetric_fog_enabled = false


func _inst_mesh(path: String, parent: Node, pos: Vector3, rot_y: float = 0.0, sc: float = 1.0) -> Node3D:
	if not _scene_cache.has(path):
		if not ResourceLoader.exists(path):
			return null
		_scene_cache[path] = load(path) as PackedScene
	var ps := _scene_cache[path] as PackedScene
	if ps == null:
		return null
	var n := ps.instantiate() as Node3D
	n.position = pos
	n.rotation_degrees.y = rot_y
	n.scale = Vector3.ONE * sc
	parent.add_child(n)
	return n


func build_floor(floor_num: int) -> void:
	for c in floor_root.get_children():
		c.queue_free()
	_floor_enemies.clear()
	_descent_portal = null

	GameManager.abyss_current_floor = floor_num
	GameManager.current_room_id = "abyss_floor_%d" % floor_num
	GameManager.quests.notify_abyss_floor_reached(floor_num)

	var rng := RandomNumberGenerator.new()
	rng.seed = GameManager.run_seed + floor_num * 997

	# Roll 1 to 2 randomized Floor Affixes
	var pool: Array[String] = ["molten_floor", "swift_foes", "arcane_surge", "juggernaut_horde", "treasure_surge"]
	var affix_count := 2 if floor_num >= 3 else 1
	GameManager.abyss_active_affixes.clear()
	for _i in range(affix_count):
		var pick_idx := rng.randi_range(0, pool.size() - 1)
		GameManager.abyss_active_affixes.append(pool[pick_idx])
		pool.remove_at(pick_idx)

	var biome_idx := (floor_num - 1) % 5
	var biomes: Array[String] = ["vault", "ice", "foundry", "mire", "astral"]
	var biome: String = biomes[biome_idx]
	_apply_biome_theme(biome)

	var is_boss_floor := (floor_num % 3 == 0)
	var solid := StaticBody3D.new()
	solid.name = "AbyssSolids"
	solid.collision_layer = 1
	solid.collision_mask = 0
	floor_root.add_child(solid)

	var light_col := Color(0.84, 0.54, 1.0)
	match biome:
		"ice":
			light_col = Color(0.38, 0.90, 1.0)
		"foundry":
			light_col = Color(1.0, 0.44, 0.12)
		"mire":
			light_col = Color(0.34, 0.96, 0.36)
		"astral":
			light_col = Color(0.68, 0.84, 1.0)

	if is_boss_floor:
		# Grand 6x6 Boss Colosseum (x:-3..2, z:-6..-1) + 3x2 Entry Alcove (x:-1..1, z:0..1)
		_build_rect_chamber(solid, -1, 1, 0, 1, biome)
		_build_rect_chamber(solid, -3, 2, -6, -1, biome)
		_build_perimeter_walls(solid, [Rect2i(-1, 0, 3, 2), Rect2i(-3, -6, 6, 6)])

		var shrine := UpgradeShrine.new()
		shrine.room_id = GameManager.current_room_id
		shrine.shrine_name = "Abyssal Respite Shrine"
		shrine.position = Vector3(-2.6, 0.0, 2.0)
		floor_root.add_child(shrine)

		for bx: float in [-9.0, 5.0]:
			for bz: float in [-7.0, -21.0]:
				var tl := TorchLight.new()
				tl.use_brazier = true
				tl.light_color = light_col
				tl.base_energy = 4.0
				tl.light_range = 17.0
				tl.position = Vector3(bx, 0.0, bz)
				floor_root.add_child(tl)

		var boss_rot := ((floor_num / 3) - 1) % 6
		var boss: EnemyBase = null
		match boss_rot:
			0:
				boss = CryptNecrolord.new()
			1:
				boss = FrostLichSovereign.new()
			2:
				boss = InfernalForgeGolem.new()
			3:
				boss = BlightedMatriarch.new()
			4:
				boss = AstralSeraph.new()
			_:
				boss = ObsidianWarden.new()
		boss.position = Vector3(-2.0, 0.1, -17.0)
		floor_root.add_child(boss)
		_floor_enemies.append(boss)
		boss.enemy_died.connect(_on_abyss_enemy_died)
		if boss.has_method("activate_boss"):
			boss.call("activate_boss")
		elif boss.has_method("activate_miniboss"):
			boss.call("activate_miniboss")

		_descent_portal = AbyssDescentPortal.new()
		_descent_portal.position = Vector3(-2.0, 0.0, -24.0)
		_descent_portal.next_floor = floor_num + 1
		_descent_portal.portal_used.connect(_on_descend_next_floor)
		floor_root.add_child(_descent_portal)
	else:
		# 3 Connected Chambers along -Z: Entry -> Combat Gauntlet -> Reward Vault
		_build_rect_chamber(solid, -1, 1, 0, 1, biome)
		_build_rect_chamber(solid, -2, 2, -5, -1, biome)
		_build_rect_chamber(solid, -1, 1, -8, -6, biome)
		_build_perimeter_walls(solid, [Rect2i(-1, 0, 3, 2), Rect2i(-2, -5, 5, 5), Rect2i(-1, -8, 3, 3)])

		var shrine := UpgradeShrine.new()
		shrine.room_id = GameManager.current_room_id
		shrine.shrine_name = "Abyssal Wayshrine"
		shrine.position = Vector3(3.2, 0.0, 2.2)
		floor_root.add_child(shrine)

		for tp: Vector3 in [Vector3(-6.0, 0.0, -6.0), Vector3(6.0, 0.0, -6.0), Vector3(-6.0, 0.0, -18.0), Vector3(6.0, 0.0, -18.0), Vector3(0.0, 0.0, -28.0)]:
			var tl := TorchLight.new()
			tl.use_brazier = true
			tl.light_color = light_col
			tl.base_energy = 3.5
			tl.light_range = 15.0
			tl.position = tp
			floor_root.add_child(tl)

		# Biome-specific Traps
		if biome == "ice":
			var pt := PendulumTrap.new()
			pt.position = Vector3(0.0, 0.0, -12.0)
			floor_root.add_child(pt)
			var ob := GlacialObelisk.new()
			ob.position = Vector3(-4.0, 0.0, -14.0)
			floor_root.add_child(ob)
		elif biome == "foundry":
			var p1 := PistonTrap.new()
			p1.position = Vector3(-3.0, 0.0, -12.0)
			floor_root.add_child(p1)
			var f1 := FlameJetTrap.new()
			f1.position = Vector3(6.5, 0.0, -14.0)
			f1.rotation_degrees.y = -90.0
			floor_root.add_child(f1)
		elif biome == "mire":
			var caul := PlagueCauldron.new()
			caul.position = Vector3(0.0, 0.0, -13.0)
			floor_root.add_child(caul)
		elif biome == "astral":
			var vl := VoidLaserTrap.new()
			vl.position = Vector3(0.0, 0.0, -13.0)
			vl.beam_length = 4.6
			floor_root.add_child(vl)
		else:
			var st := SpikeTrap.new()
			st.position = Vector3(0.0, 0.02, -12.0)
			floor_root.add_child(st)

		if GameManager.abyss_active_affixes.has("molten_floor"):
			_spawn_lava_hazard(Vector3(0.0, 0.05, -16.0), Vector2(6.5, 2.2))

		# Escalating Wave of Enemies
		var count := mini(9, 3 + floor_num)
		var species_pool: Array[String] = ["warrior", "rogue", "crossbow", "necromancer", "plague_stalker", "shadow_assassin", "frost_wraith", "cinder_juggernaut", "blighted_alchemist", "swamp_behemoth", "astral_sentinel", "void_weaver"]
		for i in range(count):
			var pick: String = species_pool[rng.randi_range(0, species_pool.size() - 1)]
			var ex := rng.randf_range(-6.2, 6.2)
			var ez := rng.randf_range(-18.5, -7.5)
			var e := _create_enemy(pick)
			if GameManager.abyss_active_affixes.has("juggernaut_horde") or (floor_num >= 2 and i == 0):
				e.promote_to_elite("Abyssal")
			e.position = Vector3(ex, 0.1, ez)
			floor_root.add_child(e)
			_floor_enemies.append(e)
			e.enemy_died.connect(_on_abyss_enemy_died)

		# Vault Chest + Bonus Gilded Vaults Loot
		var chest := TreasureChest.new()
		chest.chest_id = "abyss_chest_%d_%d" % [GameManager.run_seed, floor_num]
		chest.is_gold_chest = true
		chest.gold_reward = 55 + floor_num * 20
		chest.consumable_reward = "health_potion"
		chest.consumable_count = 1
		chest.position = Vector3(-3.0, 0.0, -28.0)
		floor_root.add_child(chest)

		if GameManager.abyss_active_affixes.has("treasure_surge"):
			var rar := "epic" if floor_num >= 4 else "rare"
			var rdrop := PickupItem.create_gear_pickup("rune", ["ember", "frost", "thunder", "fortune"][rng.randi() % 4], rar)
			rdrop.position = Vector3(3.0, 0.45, -28.0)
			floor_root.add_child(rdrop)

		_descent_portal = AbyssDescentPortal.new()
		_descent_portal.position = Vector3(0.0, 0.0, -32.0)
		_descent_portal.next_floor = floor_num + 1
		_descent_portal.portal_used.connect(_on_descend_next_floor)
		floor_root.add_child(_descent_portal)

	player.global_position = Vector3(0.0, 0.25, 2.0)
	player.velocity = Vector3.ZERO
	GameManager.room_entered.emit(GameManager.current_room_id, "ENDLESS ABYSS — FLOOR %d%s" % [floor_num, " (BOSS)" if is_boss_floor else ""])
	var aff_names: PackedStringArray = []
	for a: String in GameManager.abyss_active_affixes:
		aff_names.append(get_affix_label(a))
	GameManager.toast_requested.emit("Floor %d Affixes: %s" % [floor_num, ", ".join(aff_names)], light_col)
	GameManager.stats_changed.emit()
	if not is_boss_floor:
		AudioManager.play_music("explore", 1.2)


func _create_enemy(kind: String) -> EnemyBase:
	match kind:
		"rogue":
			return CryptRogue.new()
		"crossbow":
			return CryptCrossbowman.new()
		"necromancer":
			return SkeletonNecromancer.new()
		"plague_stalker":
			return PlagueStalker.new()
		"shadow_assassin":
			return ShadowAssassin.new()
		"frost_wraith":
			return FrostWraith.new()
		"cinder_juggernaut":
			return CinderJuggernaut.new()
		"blighted_alchemist":
			return BlightedAlchemist.new()
		"swamp_behemoth":
			return SwampBehemoth.new()
		"astral_sentinel":
			return AstralSentinel.new()
		"void_weaver":
			return VoidWeaver.new()
		_:
			return SkeletonWarrior.new()


func _apply_biome_theme(biome: String) -> void:
	AudioManager.set_reverb_preset(biome)
	if _world_env == null or _world_env.environment == null:
		return
	var env := _world_env.environment
	match biome:
		"ice":
			env.ambient_light_color = Color(0.22, 0.42, 0.60)
			env.fog_light_color = Color(0.08, 0.16, 0.26)
			AudioManager.play_ambience("cavern")
		"foundry":
			env.ambient_light_color = Color(0.40, 0.22, 0.18)
			env.fog_light_color = Color(0.18, 0.08, 0.06)
			AudioManager.play_ambience("cavern")
		"mire":
			env.ambient_light_color = Color(0.16, 0.36, 0.20)
			env.fog_light_color = Color(0.05, 0.15, 0.07)
			AudioManager.play_ambience("cavern")
		"astral":
			env.ambient_light_color = Color(0.24, 0.22, 0.48)
			env.fog_light_color = Color(0.06, 0.05, 0.18)
			AudioManager.play_ambience("cavern")
		_:
			env.ambient_light_color = Color(0.26, 0.26, 0.44)
			env.fog_light_color = Color(0.07, 0.07, 0.14)
			AudioManager.play_ambience("dungeon")


func _build_rect_chamber(solid: StaticBody3D, x0: int, x1: int, z0: int, z1: int, biome: String) -> void:
	var tile_path := "res://assets/models/dungeon/floor_tile_extralarge_grates.glb" if biome == "foundry" else "res://assets/models/dungeon/floor_tile_large.glb"
	var rw := float(x1 - x0 + 1) * 4.0
	var rd := float(z1 - z0 + 1) * 4.0
	var cx := (float(x0 + x1) * 0.5) * 4.0
	var cz := (float(z0 + z1) * 0.5) * 4.0
	var fcol := CollisionShape3D.new()
	var fbox := BoxShape3D.new()
	fbox.size = Vector3(rw, 0.4, rd)
	fcol.shape = fbox
	fcol.position = Vector3(cx, -0.2, cz)
	solid.add_child(fcol)

	for gx in range(x0, x1 + 1):
		for gz in range(z0, z1 + 1):
			_inst_mesh(tile_path, floor_root, Vector3(float(gx) * 4.0, 0.0, float(gz) * 4.0))


func _build_perimeter_walls(solid: StaticBody3D, rects: Array[Rect2i]) -> void:
	var occupied: Dictionary = {}
	for r: Rect2i in rects:
		for gx in range(r.position.x, r.position.x + r.size.x):
			for gz in range(r.position.y, r.position.y + r.size.y):
				occupied["%d,%d" % [gx, gz]] = true

	var placed: Dictionary = {}
	for raw_cell in occupied.keys():
		var parts: PackedStringArray = str(raw_cell).split(",")
		var gx: int = int(parts[0])
		var gz: int = int(parts[1])
		var dirs: Array[Array] = [
			[0, -1, "H", gx, gz, 0.0, Vector3(4.0, 4.2, 1.0)],
			[0, 1, "H", gx, gz + 1, 0.0, Vector3(4.0, 4.2, 1.0)],
			[-1, 0, "V", gx - 1, gz, 90.0, Vector3(1.0, 4.2, 4.0)],
			[1, 0, "V", gx, gz, 90.0, Vector3(1.0, 4.2, 4.0)],
		]
		for d in dirs:
			var nx: int = gx + int(d[0])
			var nz: int = gz + int(d[1])
			if occupied.has("%d,%d" % [nx, nz]):
				continue
			var ekey := "%s:%d:%d" % [str(d[2]), int(d[3]), int(d[4])]
			if placed.has(ekey):
				continue
			placed[ekey] = true
			var wpos := Vector3(float(int(d[3])) * 4.0, 0.0, float(int(d[4])) * 4.0 - 2.0) if str(d[2]) == "H" else Vector3(float(int(d[3])) * 4.0 + 2.0, 0.0, float(int(d[4])) * 4.0)
			_inst_mesh("res://assets/models/dungeon/wall.glb", floor_root, wpos, float(d[5]))
			var wcol := CollisionShape3D.new()
			var wbox := BoxShape3D.new()
			wbox.size = d[6] as Vector3
			wcol.shape = wbox
			wcol.position = wpos + Vector3(0.0, 2.1, 0.0)
			solid.add_child(wcol)


func _spawn_lava_hazard(center_pos: Vector3, sz: Vector2) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = sz
	if ResourceLoader.exists("res://assets/shaders/lava_molten.gdshader"):
		var lm := ShaderMaterial.new()
		lm.shader = load("res://assets/shaders/lava_molten.gdshader") as Shader
		pm.material = lm
	mi.mesh = pm
	mi.position = center_pos
	floor_root.add_child(mi)

	var area := Area3D.new()
	area.collision_layer = 1 << 6
	area.collision_mask = 1 << 1
	var col := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(sz.x, 1.0, sz.y)
	col.shape = bx
	col.position = center_pos + Vector3(0.0, 0.4, 0.0)
	area.add_child(col)
	floor_root.add_child(area)
	area.body_entered.connect(func(body: Node3D) -> void:
		if body is PlayerController and _lava_cooldown <= 0.0:
			_lava_cooldown = 0.85
			(body as PlayerController).take_damage(15.0, center_pos, 4.5)
	)


func _on_abyss_enemy_died(_enemy: EnemyBase) -> void:
	_abyss_kills += 1
	var alive := 0
	for e in _floor_enemies:
		if is_instance_valid(e) and e.is_alive():
			alive += 1
	if alive == 0 and _descent_portal != null and not _descent_portal.portal_open:
		_descent_portal.open_portal()
		GameManager.add_gold(40 + GameManager.abyss_current_floor * 15)
		GameManager.award_xp(75 + GameManager.abyss_current_floor * 25)
		SaveManager.record_abyss_run(GameManager.abyss_current_floor, _abyss_kills, maxi(0, GameManager.gold - _abyss_gold_start), GameManager.run_seed)
		GameManager.toast_requested.emit("Floor %d Cleared! Step into the Abyssal Rift to descend!" % GameManager.abyss_current_floor, Color(0.42, 0.96, 1.0))


func _on_descend_next_floor(next_floor: int) -> void:
	build_floor(next_floor)


func _on_player_died() -> void:
	SaveManager.record_abyss_run(GameManager.abyss_current_floor, _abyss_kills, maxi(0, GameManager.gold - _abyss_gold_start), GameManager.run_seed)
	get_tree().create_timer(1.25, true, false, true).timeout.connect(func() -> void:
		if is_instance_valid(menus):
			menus.open_death()
	)


func _on_resume() -> void:
	if not SaveManager.is_touch_enabled() and DisplayServer.get_name() != "headless":
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _on_restart_abyss() -> void:
	GameManager.abyss_current_floor = 1
	player.revive_at(Vector3(0.0, 0.25, 2.0))
	build_floor(1)
	_on_resume()


func _on_return_menu() -> void:
	GameManager.game_mode = "campaign"
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


class AbyssDescentPortal extends Node3D:
	signal portal_used(next_floor: int)
	var next_floor: int = 2
	var portal_open: bool = false
	var _energy: MeshInstance3D = null
	var _light: OmniLight3D = null
	var _used: bool = false

	func _ready() -> void:
		if ResourceLoader.exists("res://assets/models/sculta/escape_portal.glb"):
			var ps := load("res://assets/models/sculta/escape_portal.glb") as PackedScene
			if ps:
				var inst := ps.instantiate() as Node3D
				add_child(inst)
				_energy = inst.find_child("portal_energy", true, false) as MeshInstance3D
				if _energy and ResourceLoader.exists("res://assets/shaders/portal_vortex.gdshader"):
					var sm := ShaderMaterial.new()
					sm.shader = load("res://assets/shaders/portal_vortex.gdshader") as Shader
					_energy.material_override = sm
					_energy.visible = false
		var area := Area3D.new()
		area.collision_layer = 1 << 5
		area.collision_mask = 0
		area.monitoring = false
		area.monitorable = true
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2.8, 3.2, 2.2)
		col.shape = box
		col.position = Vector3(0.0, 1.6, 0.0)
		area.add_child(col)
		add_child(area)
		_light = OmniLight3D.new()
		_light.position = Vector3(0.0, 2.2, 0.0)
		_light.light_color = Color(0.75, 0.25, 1.0)
		_light.light_energy = 0.5
		_light.omni_range = 9.0
		_light.shadow_enabled = false
		add_child(_light)

	func open_portal() -> void:
		portal_open = true
		if _energy:
			_energy.visible = true
		if _light:
			_light.light_energy = 4.2
			_light.light_color = Color(0.35, 0.94, 1.0)
		AudioManager.play_sfx("portal_activate", 0.06, 1.5)

	func can_interact() -> bool:
		return not _used

	func get_interact_prompt() -> String:
		if portal_open:
			return "[%s] Descend to Abyss Floor %d" % [SaveManager.get_action_glyph("interact"), next_floor]
		return "[Sealed] Defeat all Floor Guardians to unseal the Rift"

	func interact(_p: Node) -> void:
		if not portal_open:
			AudioManager.play_sfx("door_locked", 0.06)
			return
		_used = true
		AudioManager.play_sfx("portal_activate", 0.04, 2.0)
		portal_used.emit(next_floor)
