class_name BossRushController
extends Node

# 6-Boss Back-to-Back Colosseum Gauntlet with Inter-Round Shrine, Live Split Timer,
# and Bronze / Silver / Gold / Mythic Completion Medals.

const TOTAL_ROUNDS := 6

var arena_root: Node3D
var player: PlayerController
var screen_fx: ScreenFXOverlay
var hud: GameHUD
var menus: MenusOverlay
var tome: CharacterTomeUI
var profiler: ProfilerOverlay

var current_round: int = 0
var rush_elapsed: float = 0.0
var rush_active: bool = false
var split_times: Array[float] = []
var current_boss: EnemyBase = null
var _intermission_shrine: UpgradeShrine = null
var _intermission_timer: float = 0.0
var _world_env: WorldEnvironment
var _moon_light: DirectionalLight3D


static func get_medal_for_time(secs: float) -> String:
	if secs <= 240.0:
		return "MYTHIC"
	if secs <= 360.0:
		return "GOLD"
	if secs <= 520.0:
		return "SILVER"
	return "BRONZE"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not GameManager.run_active:
		GameManager.reset_new_game(-1, "boss_rush")
	GameManager.game_mode = "boss_rush"
	GameManager.current_room_id = "boss_rush_arena"
	# Give challengers starting supplies & weapons if launching fresh into Boss Rush
	if GameManager.unlocked_weapons.size() <= 1:
		for wid: String in ["battleaxe", "greatsword", "ember_staff"]:
			GameManager.unlock_weapon(wid)
		GameManager.add_gold(160)

	_setup_environment()
	arena_root = Node3D.new()
	arena_root.name = "BossRushArena"
	arena_root.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(arena_root)
	_build_colosseum()

	player = PlayerController.new()
	player.name = "Player"
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(player)
	player.global_position = Vector3(0.0, 0.25, 8.5)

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
	menus.respawn_requested.connect(_on_restart_rush)
	menus.return_to_menu_requested.connect(_on_return_menu)
	menus.play_again_requested.connect(_on_restart_rush)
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
	AudioManager.set_reverb_preset("vault")
	AudioManager.play_ambience("cavern")

	start_next_round()

	if not SaveManager.is_touch_enabled() and DisplayServer.get_name() != "headless":
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	if rush_active:
		rush_elapsed += delta
	if _intermission_timer > 0.0:
		_intermission_timer -= delta
		if _intermission_timer <= 0.0:
			start_next_round()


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
	env.background_color = Color(0.05, 0.035, 0.055)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.24, 0.36)
	env.ambient_light_energy = 0.88
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.fog_enabled = true
	env.fog_light_color = Color(0.10, 0.06, 0.10)
	env.fog_density = 0.015

	_world_env = WorldEnvironment.new()
	_world_env.environment = env
	add_child(_world_env)

	_moon_light = DirectionalLight3D.new()
	_moon_light.rotation_degrees = Vector3(-54.0, -30.0, 0.0)
	_moon_light.light_color = Color(1.0, 0.72, 0.55)
	_moon_light.light_energy = 0.75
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
	else:
		env.ssao_enabled = false
		env.ssil_enabled = false
		env.volumetric_fog_enabled = false


func _build_colosseum() -> void:
	var solid := StaticBody3D.new()
	solid.collision_layer = 1
	solid.collision_mask = 0
	arena_root.add_child(solid)

	var fcol := CollisionShape3D.new()
	var fbox := BoxShape3D.new()
	fbox.size = Vector3(24.0, 0.4, 24.0)
	fcol.shape = fbox
	fcol.position = Vector3(0.0, -0.2, 0.0)
	solid.add_child(fcol)

	var tile_ps := load("res://assets/models/dungeon/floor_tile_large.glb") as PackedScene
	var wall_ps := load("res://assets/models/dungeon/wall.glb") as PackedScene
	var pil_ps := load("res://assets/models/dungeon/pillar_decorated.glb") as PackedScene

	for gx in range(-3, 3):
		for gz in range(-3, 3):
			var wx := float(gx) * 4.0 + 2.0
			var wz := float(gz) * 4.0 + 2.0
			if tile_ps:
				var t := tile_ps.instantiate() as Node3D
				t.position = Vector3(wx, 0.0, wz)
				arena_root.add_child(t)
			if gz == -3:
				_place_wall(wall_ps, solid, Vector3(wx, 0.0, wz - 2.0), 0.0, Vector3(4.0, 4.4, 1.0))
			if gz == 2:
				_place_wall(wall_ps, solid, Vector3(wx, 0.0, wz + 2.0), 0.0, Vector3(4.0, 4.4, 1.0))
			if gx == -3:
				_place_wall(wall_ps, solid, Vector3(wx - 2.0, 0.0, wz), 90.0, Vector3(1.0, 4.4, 4.0))
			if gx == 2:
				_place_wall(wall_ps, solid, Vector3(wx + 2.0, 0.0, wz), 90.0, Vector3(1.0, 4.4, 4.0))

	for px: float in [-6.5, 6.5]:
		for pz: float in [-6.5, 6.5]:
			if pil_ps:
				var p := pil_ps.instantiate() as Node3D
				p.position = Vector3(px, 0.0, pz)
				arena_root.add_child(p)
			var pcol := CollisionShape3D.new()
			var pbox := BoxShape3D.new()
			pbox.size = Vector3(1.45, 4.0, 1.45)
			pcol.shape = pbox
			pcol.position = Vector3(px, 2.0, pz)
			solid.add_child(pcol)

			var b := TorchLight.new()
			b.use_brazier = true
			b.light_color = Color(1.0, 0.44, 0.16)
			b.base_energy = 4.2
			b.light_range = 18.0
			b.position = Vector3(px * 1.32, 0.0, pz * 1.32)
			arena_root.add_child(b)

	_intermission_shrine = UpgradeShrine.new()
	_intermission_shrine.room_id = "boss_rush_arena"
	_intermission_shrine.shrine_name = "Gauntlet Respite Shrine"
	_intermission_shrine.position = Vector3(0.0, 0.0, 10.2)
	_intermission_shrine.visible = false
	arena_root.add_child(_intermission_shrine)


func _place_wall(ps: PackedScene, solid: StaticBody3D, pos: Vector3, rot_y: float, csize: Vector3) -> void:
	if ps:
		var w := ps.instantiate() as Node3D
		w.position = pos
		w.rotation_degrees.y = rot_y
		arena_root.add_child(w)
	var col := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = csize
	col.shape = bx
	col.position = pos + Vector3(0.0, 2.2, 0.0)
	solid.add_child(col)


func start_next_round() -> void:
	current_round += 1
	if current_round > TOTAL_ROUNDS:
		_complete_boss_rush()
		return

	rush_active = true
	if _intermission_shrine:
		_intermission_shrine.visible = false

	match current_round:
		1:
			current_boss = CryptNecrolord.new()
		2:
			current_boss = FrostLichSovereign.new()
		3:
			current_boss = InfernalForgeGolem.new()
		4:
			current_boss = BlightedMatriarch.new()
		5:
			current_boss = AstralSeraph.new()
		_:
			current_boss = ObsidianWarden.new()

	current_boss.position = Vector3(0.0, 0.1, -6.5)
	arena_root.add_child(current_boss)
	current_boss.enemy_died.connect(_on_round_boss_died)
	if current_boss.has_method("activate_boss"):
		current_boss.call("activate_boss")
	elif current_boss.has_method("activate_miniboss"):
		current_boss.call("activate_miniboss")

	GameManager.room_entered.emit("boss_rush_arena", "BOSS RUSH — ROUND %d / %d: %s" % [current_round, TOTAL_ROUNDS, current_boss.enemy_name])
	GameManager.toast_requested.emit("Round %d/%d Begins: %s!" % [current_round, TOTAL_ROUNDS, current_boss.enemy_name], Color(1.0, 0.65, 0.22))


func _on_round_boss_died(_boss: EnemyBase) -> void:
	split_times.append(rush_elapsed)
	GameManager.add_gold(90 + current_round * 30)
	GameManager.add_consumable("health_potion", 1)
	if current_round >= TOTAL_ROUNDS:
		_complete_boss_rush()
		return

	if _intermission_shrine:
		_intermission_shrine.visible = true
	GameManager.player_hp = GameManager.get_max_hp()
	GameManager.player_mana = GameManager.get_max_mana()
	GameManager.player_stamina = GameManager.get_max_stamina()
	GameManager.stats_changed.emit()
	_intermission_timer = 7.0
	GameManager.toast_requested.emit("Round %d Cleared (%.1fs)! Respite Shrine Active — Next Boss in 7s!" % [current_round, rush_elapsed], Color(0.45, 0.96, 0.62))


func _complete_boss_rush() -> void:
	rush_active = false
	var medal := get_medal_for_time(rush_elapsed)
	SaveManager.record_boss_rush_result(rush_elapsed, medal)
	GameManager.grant_armor("abyssal_cuirass", true)
	GameManager.grant_rune("thunder", "mythic")
	GameManager.toast_requested.emit("BOSS RUSH CONQUERED! Time: %.1fs — %s MEDAL!" % [rush_elapsed, medal], Color(1.0, 0.85, 0.25))
	menus.open_victory()


func _on_player_died() -> void:
	rush_active = false
	get_tree().create_timer(1.25, true, false, true).timeout.connect(func() -> void:
		if is_instance_valid(menus):
			menus.open_death()
	)


func _on_resume() -> void:
	if not SaveManager.is_touch_enabled() and DisplayServer.get_name() != "headless":
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _on_restart_rush() -> void:
	get_tree().change_scene_to_file("res://scenes/boss_rush.tscn")


func _on_return_menu() -> void:
	GameManager.game_mode = "campaign"
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
