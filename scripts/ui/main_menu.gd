class_name MainMenu
extends Control

var _backdrop_root: Node3D
var _orbit_cam: Camera3D
var _orbit_angle: float = 0.0
var _settings_overlay: MenusOverlay
var _credits_panel: PanelContainer
var _story_overlay: StoryOverlay
var _menu_buttons_box: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UITheme.build_theme()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().paused = false

	_build_3d_diorama()
	_build_ui()
	AudioManager.set_reverb_preset("vault")
	AudioManager.play_ambience("dungeon")
	AudioManager.play_music("explore", 1.5)


func _build_3d_diorama() -> void:
	var svc := SubViewportContainer.new()
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)

	var sv := SubViewport.new()
	sv.handle_input_locally = false
	sv.own_world_3d = true
	sv.size = Vector2i(1280, 720)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(sv)

	_backdrop_root = Node3D.new()
	sv.add_child(_backdrop_root)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.048, 0.078)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.24, 0.28, 0.45)
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.fog_enabled = true
	env.fog_light_color = Color(0.06, 0.07, 0.12)
	env.fog_density = 0.032
	var we := WorldEnvironment.new()
	we.environment = env
	_backdrop_root.add_child(we)

	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-45.0, -35.0, 0.0)
	rim.light_color = Color(0.62, 0.72, 1.0)
	rim.light_energy = 0.70
	_backdrop_root.add_child(rim)

	for gx in range(-2, 3):
		for gz in range(-2, 3):
			_spawn_mesh("res://assets/models/dungeon/floor_tile_large.glb", Vector3(gx * 4.0, 0.0, gz * 4.0))
	for gx in range(-2, 3):
		_spawn_mesh("res://assets/models/dungeon/wall_arched.glb", Vector3(gx * 4.0, 0.0, -7.5))

	_spawn_mesh("res://assets/models/sculta/escape_portal.glb", Vector3(1.8, 0.0, -4.2), 0.0, 1.0)
	var pl := OmniLight3D.new()
	pl.position = Vector3(1.8, 2.3, -3.5)
	pl.light_color = Color(0.30, 0.88, 1.0)
	pl.light_energy = 3.8
	pl.omni_range = 10.0
	_backdrop_root.add_child(pl)

	for bx: float in [-1.2, 4.8]:
		var b := TorchLight.new()
		b.use_brazier = true
		b.base_energy = 3.4
		b.position = Vector3(bx, 0.0, -1.6)
		_backdrop_root.add_child(b)

	var knight := _spawn_mesh("res://assets/models/characters/Knight.glb", Vector3(1.8, 0.0, -0.6), -22.0, 1.15)
	if knight:
		for hide_name: String in ["1H_Sword_Offhand", "Rectangle_Shield", "Round_Shield", "Spike_Shield", "2H_Sword"]:
			var h := knight.find_child(hide_name, true, false) as Node3D
			if h:
				h.visible = false
		var ap := knight.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap and ap.has_animation("Idle"):
			ap.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
			ap.play("Idle")

	_orbit_cam = Camera3D.new()
	_orbit_cam.fov = 52.0
	_orbit_cam.current = true
	_backdrop_root.add_child(_orbit_cam)
	_update_cam_pose()


func _spawn_mesh(path: String, pos: Vector3, rot_y: float = 0.0, sc: float = 1.0) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var ps := load(path) as PackedScene
	if ps == null:
		return null
	var inst := ps.instantiate() as Node3D
	inst.position = pos
	inst.rotation_degrees.y = rot_y
	inst.scale = Vector3.ONE * sc
	_backdrop_root.add_child(inst)
	return inst


func _update_cam_pose() -> void:
	if _orbit_cam == null:
		return
	var cx := 0.2 + sin(_orbit_angle) * 1.1
	var cz := 4.4 + cos(_orbit_angle * 0.7) * 0.35
	_orbit_cam.look_at_from_position(Vector3(cx, 2.35, cz), Vector3(1.2, 1.45, -2.0), Vector3.UP)


func _process(delta: float) -> void:
	_orbit_angle += delta * 0.28
	_update_cam_pose()


func _build_ui() -> void:
	var is_and := SaveManager.is_android_platform()

	# Gradient left backdrop panel
	var shade := TextureRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	shade.offset_right = 510.0
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gt := GradientTexture2D.new()
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.03, 0.035, 0.07, 0.90), Color(0.03, 0.035, 0.07, 0.0)])
	gt.gradient = grad
	gt.fill_from = Vector2(0.0, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 256
	gt.height = 16
	shade.texture = gt
	add_child(shade)

	var margin := MarginContainer.new()
	margin.anchor_left = 0.0
	margin.anchor_top = 0.0
	margin.anchor_right = 0.0
	margin.anchor_bottom = 1.0
	margin.offset_left = 34.0
	margin.offset_top = 18.0
	margin.offset_right = 444.0
	margin.offset_bottom = -16.0
	add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 7)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(vb)

	var title := Label.new()
	title.text = "DUNGEON MODE"
	title.add_theme_font_size_override("font_size", 36 if not is_and else 34)
	title.add_theme_color_override("font_color", UITheme.COL_GOLD)
	title.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.06, 0.96))
	title.add_theme_constant_override("outline_size", 6)
	vb.add_child(title)

	var subtitle_title := Label.new()
	subtitle_title.text = "THE ESCAPE"
	subtitle_title.add_theme_font_size_override("font_size", 20 if not is_and else 19)
	subtitle_title.add_theme_color_override("font_color", UITheme.COL_ARCANE)
	subtitle_title.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.06, 0.96))
	subtitle_title.add_theme_constant_override("outline_size", 4)
	vb.add_child(subtitle_title)

	var subtitle := Label.new()
	var edition := "Android Edition" if is_and else "Desktop Edition"
	subtitle.text = "Vaults of the Obsidian Warden  •  %s" % edition
	subtitle.add_theme_font_size_override("font_size", UITheme.fs(13))
	subtitle.add_theme_color_override("font_color", UITheme.COL_TEXT_SUB)
	vb.add_child(subtitle)

	vb.add_child(HSeparator.new())

	# Clean Easy / Hard / Hell Difficulty Selector (Applies to Campaign, Boss Rush & Endless Abyss!)
	var diff_row := HBoxContainer.new()
	diff_row.name = "DifficultyRow"
	diff_row.add_theme_constant_override("separation", 8)
	vb.add_child(diff_row)
	var diff_btns: Dictionary = {}
	var refresh_diff := func() -> void:
		for mode_id: String in GameManager.DIFFICULTY_MODES:
			var db: Button = diff_btns[mode_id]
			var active := (GameManager.difficulty_mode == mode_id)
			var dcol := GameManager.get_difficulty_color(mode_id)
			db.add_theme_color_override("font_color", Color.WHITE if active else dcol)
			db.add_theme_stylebox_override("normal", UITheme.make_box(
				Color(dcol.r * 0.36, dcol.g * 0.36, dcol.b * 0.36, 0.96) if active else Color(0.08, 0.10, 0.16, 0.86),
				dcol if active else UITheme.COL_BORDER_DIM, 2 if active else 1, 10, 4
			))
	for mode_id: String in GameManager.DIFFICULTY_MODES:
		var db := Button.new()
		db.name = "DiffBtn_%s" % mode_id
		db.text = GameManager.get_difficulty_label(mode_id).to_upper()
		db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		db.custom_minimum_size = Vector2(0, 36 if is_and else 32)
		db.add_theme_font_size_override("font_size", UITheme.fs(13))
		var mid := mode_id
		db.pressed.connect(func() -> void:
			AudioManager.play_ui("ui_click")
			GameManager.set_difficulty_mode(mid)
			refresh_diff.call()
		)
		diff_row.add_child(db)
		diff_btns[mode_id] = db
	refresh_diff.call()

	_menu_buttons_box = VBoxContainer.new()
	_menu_buttons_box.add_theme_constant_override("separation", 5 if is_and else 6)
	vb.add_child(_menu_buttons_box)

	var save_preview := SaveManager.load_save_file(SaveManager.SAVE_PATH)
	var has_save := not save_preview.is_empty()
	var can_ng_plus := has_save and (bool(save_preview.get("boss_defeated_flag", false)) or int(save_preview.get("ng_plus_tier", 0)) > 0)

	var abyss_board := SaveManager.load_abyss_leaderboard()
	var abyss_best := (" (Fl.%d)" % int((abyss_board[0] as Dictionary).get("floor", 1))) if not abyss_board.is_empty() else ""

	var rush_best := SaveManager.load_boss_rush_best()
	var rush_tag := (" (%s)" % str(rush_best.get("best_medal", ""))) if not rush_best.is_empty() else ""

	var cont_btn := _make_menu_btn("Continue", not has_save)
	cont_btn.pressed.connect(_on_continue_pressed)

	var new_btn := _make_menu_btn("Play Campaign")
	new_btn.pressed.connect(_on_new_game_pressed)

	var story_btn := _make_menu_btn("Story")
	story_btn.name = "StoryBtn"
	story_btn.pressed.connect(_on_story_pressed)

	var abyss_btn := _make_menu_btn("Endless Abyss" + abyss_best)
	abyss_btn.pressed.connect(_on_endless_abyss_pressed)

	var rush_btn := _make_menu_btn("Boss Rush" + rush_tag)
	rush_btn.pressed.connect(_on_boss_rush_pressed)

	var ng_btn := _make_menu_btn("New Game+", not can_ng_plus)
	ng_btn.pressed.connect(_on_ng_plus_pressed)

	var sett_btn := _make_menu_btn("Settings")
	sett_btn.pressed.connect(_on_settings_pressed)

	var cred_btn := _make_menu_btn("Credits")
	cred_btn.pressed.connect(_on_credits_pressed)

	if not is_and:
		var exit_btn := _make_menu_btn("Exit Game")
		exit_btn.pressed.connect(func() -> void: get_tree().quit())

	var ver := Label.new()
	ver.text = "v1.0.0  •  7 Acts  •  52 Rooms  •  6 Bosses"
	ver.add_theme_font_size_override("font_size", 12)
	ver.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
	vb.add_child(ver)

	if has_save:
		cont_btn.grab_focus()
	else:
		new_btn.grab_focus()

	_settings_overlay = MenusOverlay.new()
	add_child(_settings_overlay)

	_story_overlay = StoryOverlay.new()
	_story_overlay.closed.connect(func() -> void:
		if has_save:
			cont_btn.grab_focus()
		else:
			new_btn.grab_focus()
	)
	_story_overlay.play_requested.connect(func() -> void:
		if has_save:
			_on_continue_pressed()
		else:
			_on_new_game_pressed()
	)
	add_child(_story_overlay)

	_credits_panel = PanelContainer.new()
	_credits_panel.anchor_left = 0.5
	_credits_panel.anchor_top = 0.5
	_credits_panel.anchor_right = 0.5
	_credits_panel.anchor_bottom = 0.5
	_credits_panel.offset_left = -260.0
	_credits_panel.offset_top = -135.0
	_credits_panel.offset_right = 260.0
	_credits_panel.offset_bottom = 135.0
	_credits_panel.visible = false
	_credits_panel.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_PANEL, UITheme.COL_GOLD, 2, 12, 20))
	add_child(_credits_panel)

	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override("separation", 12)
	_credits_panel.add_child(cvb)
	cvb.add_child(UITheme.make_gradient_header("CREDITS", Color(0.16, 0.18, 0.30, 0.96), Color(0.09, 0.11, 0.18, 0.96), UITheme.COL_GOLD))

	var cbody := Label.new()
	cbody.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cbody.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cbody.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cbody.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cbody.add_theme_font_size_override("font_size", UITheme.fs(18))
	cbody.add_theme_color_override("font_color", UITheme.COL_GOLD)
	cbody.text = "Dungeon Mode: The Escape\n\nDeveloper: Jinsu J"
	cvb.add_child(cbody)

	var cclose := Button.new()
	cclose.text = "Close"
	cclose.custom_minimum_size = Vector2(0, UITheme.btn_h(40))
	cclose.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		_credits_panel.visible = false
		new_btn.grab_focus()
	)
	cvb.add_child(cclose)


func _make_menu_btn(label_txt: String, is_disabled: bool = false) -> Button:
	var is_and := SaveManager.is_android_platform()
	var b := Button.new()
	b.text = label_txt
	b.custom_minimum_size = Vector2(360, 40 if is_and else 34)
	b.disabled = is_disabled
	b.add_theme_font_size_override("font_size", UITheme.fs(15))
	_menu_buttons_box.add_child(b)
	return b


func _transition_to_scene(scene_path: String, heading: String = "ENTERING THE DUNGEON") -> void:
	if DisplayServer.get_name() == "headless":
		get_tree().change_scene_to_file(scene_path)
		return
	var loader := LoadingOverlay.new()
	add_child(loader)
	loader.set_heading(heading)
	loader.set_progress(32.0, "Loading chambers & gear...")
	await get_tree().process_frame
	loader.set_progress(74.0, "Awakening shrines...")
	await get_tree().process_frame
	get_tree().change_scene_to_file(scene_path)


func _on_new_game_pressed() -> void:
	AudioManager.play_ui("ui_confirm")
	GameManager.reset_new_game(-1, "campaign")
	SaveManager.save_game()
	_transition_to_scene("res://scenes/game_world.tscn", "ENTERING THE DUNGEON")


func _on_continue_pressed() -> void:
	AudioManager.play_ui("ui_confirm")
	if SaveManager.load_game():
		GameManager.pending_load_from_save = true
		_transition_to_scene("res://scenes/game_world.tscn", "CONTINUING JOURNEY")
	else:
		_on_new_game_pressed()


func _on_endless_abyss_pressed() -> void:
	AudioManager.play_ui("ui_confirm")
	if SaveManager.has_save_game():
		SaveManager.load_game()
	else:
		GameManager.reset_new_game(-1, "endless_abyss")
	GameManager.game_mode = "endless_abyss"
	GameManager.abyss_current_floor = 1
	_transition_to_scene("res://scenes/endless_abyss.tscn", "DESCENDING INTO ABYSS")


func _on_boss_rush_pressed() -> void:
	AudioManager.play_ui("ui_confirm")
	if SaveManager.has_save_game():
		SaveManager.load_game()
	else:
		GameManager.reset_new_game(-1, "boss_rush")
	GameManager.game_mode = "boss_rush"
	_transition_to_scene("res://scenes/boss_rush.tscn", "ENTERING BOSS RUSH")


func _on_ng_plus_pressed() -> void:
	AudioManager.play_ui("ui_confirm")
	if SaveManager.load_game():
		GameManager.start_new_game_plus()
		SaveManager.save_game()
		_transition_to_scene("res://scenes/game_world.tscn", "STARTING NEW GAME+")


func _on_settings_pressed() -> void:
	_credits_panel.visible = false
	_story_overlay.visible = false
	_settings_overlay.open_settings(false)


func _on_story_pressed() -> void:
	AudioManager.play_ui("ui_click")
	_credits_panel.visible = false
	_story_overlay.open_story()


func _on_credits_pressed() -> void:
	AudioManager.play_ui("ui_click")
	_story_overlay.visible = false
	_credits_panel.visible = true
