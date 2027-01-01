class_name EndingSequence
extends CanvasLayer

# Cinematic Dawn Portal Ascension Cutscene & Interactive Illustrated Epilogue
# Supports BOTH:
#   - Normal Escape Ending ("Dawn of Freedom") after defeating The Obsidian Warden
#   - True Secret Ending ("Sovereign of the Seven Vaults") when all 6 Dungeon Bosses are defeated!

signal keep_exploring_requested
signal ng_plus_requested
signal return_to_menu_requested

var _world_ref: DungeonWorld = null
var _cutscene_active: bool = false
var _cutscene_t: float = 0.0
var _orig_bg: Color = Color(0.045, 0.052, 0.082)
var _orig_amb: Color = Color(0.24, 0.28, 0.42)
var _orig_fog: Color = Color(0.07, 0.08, 0.13)

var _dawn_flash: ColorRect
var _skip_cutscene_btn: Button
var _card_backdrop: ColorRect
var _card_panel: PanelContainer
var _card_title: Label
var _card_badge: Label
var _card_body: Label
var _card_stats: Label
var _card_btn_row: HBoxContainer
var _slide_index: int = 0
var _is_true_ending: bool = false
var _surprise_claimed: bool = false


static func calculate_ending_grade(bosses_slain: int, rooms_found: int, feats_unlocked: int, elapsed_sec: float) -> Dictionary:
	var is_true := bosses_slain >= 6
	if is_true:
		return {
			"grade": "S+",
			"title": "Sovereign of the Seven Vaults",
			"color": Color(1.0, 0.88, 0.30),
			"is_true": true,
		}
	if bosses_slain >= 4 or (rooms_found >= 30 and feats_unlocked >= 10):
		return {
			"grade": "S",
			"title": "Champion of Dawn",
			"color": Color(0.45, 0.94, 1.0),
			"is_true": false,
		}
	if bosses_slain >= 2 or elapsed_sec <= 1800.0:
		return {
			"grade": "A",
			"title": "Vault Conqueror",
			"color": Color(0.42, 0.96, 0.56),
			"is_true": false,
		}
	return {
		"grade": "B",
		"title": "Brave Escape Artist",
		"color": Color(0.95, 0.78, 0.42),
		"is_true": false,
	}


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS

	var root := Control.new()
	root.name = "EndingRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UITheme.build_theme()
	add_child(root)

	_dawn_flash = ColorRect.new()
	_dawn_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dawn_flash.color = Color(1.0, 0.88, 0.56, 0.0)
	_dawn_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dawn_flash.visible = false
	root.add_child(_dawn_flash)

	_skip_cutscene_btn = Button.new()
	_skip_cutscene_btn.name = "SkipCutsceneBtn"
	_skip_cutscene_btn.text = "Skip >>"
	_skip_cutscene_btn.anchor_left = 1.0
	_skip_cutscene_btn.anchor_top = 1.0
	_skip_cutscene_btn.anchor_right = 1.0
	_skip_cutscene_btn.anchor_bottom = 1.0
	_skip_cutscene_btn.offset_left = -156.0
	_skip_cutscene_btn.offset_top = -66.0
	_skip_cutscene_btn.offset_right = -24.0
	_skip_cutscene_btn.offset_bottom = -20.0
	_skip_cutscene_btn.visible = false
	_skip_cutscene_btn.pressed.connect(_finish_cutscene_to_cards)
	root.add_child(_skip_cutscene_btn)

	_card_backdrop = ColorRect.new()
	_card_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card_backdrop.color = Color(0.03, 0.025, 0.06, 0.84)
	_card_backdrop.visible = false
	root.add_child(_card_backdrop)

	_card_panel = PanelContainer.new()
	_card_panel.anchor_left = 0.5
	_card_panel.anchor_top = 0.5
	_card_panel.anchor_right = 0.5
	_card_panel.anchor_bottom = 0.5
	_card_panel.offset_left = -380.0
	_card_panel.offset_top = -245.0
	_card_panel.offset_right = 380.0
	_card_panel.offset_bottom = 245.0
	_card_panel.visible = false
	_card_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.09, 0.085, 0.14, 0.97), UITheme.COL_GOLD, 3, 14, 22))
	root.add_child(_card_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	_card_panel.add_child(vb)

	_card_badge = Label.new()
	_card_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_badge.add_theme_font_size_override("font_size", UITheme.fs(15))
	_card_badge.add_theme_color_override("font_color", UITheme.COL_ARCANE)
	vb.add_child(_card_badge)

	_card_title = Label.new()
	_card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_title.add_theme_font_size_override("font_size", UITheme.fs(26))
	_card_title.add_theme_color_override("font_color", UITheme.COL_GOLD)
	_card_title.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05, 0.95))
	_card_title.add_theme_constant_override("outline_size", 5)
	vb.add_child(_card_title)

	vb.add_child(HSeparator.new())

	_card_body = Label.new()
	_card_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_card_body.add_theme_font_size_override("font_size", UITheme.fs(17))
	_card_body.add_theme_color_override("font_color", UITheme.COL_TEXT)
	vb.add_child(_card_body)

	_card_stats = Label.new()
	_card_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_stats.add_theme_font_size_override("font_size", UITheme.fs(15))
	_card_stats.add_theme_color_override("font_color", UITheme.COL_TEXT_SUB)
	_card_stats.visible = false
	vb.add_child(_card_stats)

	_card_btn_row = HBoxContainer.new()
	_card_btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_card_btn_row.add_theme_constant_override("separation", 12)
	vb.add_child(_card_btn_row)


func is_active() -> bool:
	return _cutscene_active or (_card_panel != null and _card_panel.visible)


func start_ending(world: DungeonWorld) -> void:
	_world_ref = world
	_is_true_ending = _count_bosses_slain() >= 6
	_surprise_claimed = false
	_slide_index = 0
	_cutscene_t = 0.0
	_cutscene_active = true

	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	AudioManager.play_music("explore", 1.2)
	AudioManager.play_sfx("shrine_upgrade", 0.02, 3.0)

	if _world_ref != null and _world_ref.player != null:
		_world_ref.player.controls_enabled = false
		VFXManager.spawn_skill_burst(_world_ref.player.global_position, Color(1.0, 0.86, 0.36), 6.0)
	if _world_ref != null and _world_ref._world_env != null and _world_ref._world_env.environment != null:
		var env := _world_ref._world_env.environment
		_orig_bg = env.background_color
		_orig_amb = env.ambient_light_color
		_orig_fog = env.fog_light_color

	_dawn_flash.visible = true
	_dawn_flash.color.a = 0.0
	_skip_cutscene_btn.visible = true
	_card_backdrop.visible = false
	_card_panel.visible = false


func show_epilogue_card_immediately(slide_idx: int = 0) -> void:
	_cutscene_active = false
	_is_true_ending = _count_bosses_slain() >= 6
	_skip_cutscene_btn.visible = false
	_dawn_flash.visible = false
	_card_backdrop.visible = true
	_card_panel.visible = true
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_show_slide(slide_idx)


func _process(delta: float) -> void:
	if not _cutscene_active:
		return
	_cutscene_t += delta
	var progress := clampf(_cutscene_t / 3.4, 0.0, 1.0)

	# Sweep player camera gently around Alden into a radiant golden dawn sky!
	if _world_ref != null and _world_ref.player != null:
		_world_ref.player._cam_yaw += delta * 0.65
		_world_ref.player._cam_pitch = lerpf(_world_ref.player._cam_pitch, deg_to_rad(-18.0), minf(1.0, delta * 1.4))
		_world_ref.player._apply_camera_rotation()
	if _world_ref != null and _world_ref._world_env != null and _world_ref._world_env.environment != null:
		var env := _world_ref._world_env.environment
		env.background_color = _orig_bg.lerp(Color(0.95, 0.72, 0.36), progress)
		env.ambient_light_color = _orig_amb.lerp(Color(1.0, 0.86, 0.56), progress)
		env.fog_light_color = _orig_fog.lerp(Color(0.96, 0.78, 0.44), progress)

	if progress > 0.55:
		_dawn_flash.color.a = clampf((progress - 0.55) / 0.45 * 0.75, 0.0, 0.75)

	if _cutscene_t >= 3.4:
		_finish_cutscene_to_cards()


func _finish_cutscene_to_cards() -> void:
	_cutscene_active = false
	_skip_cutscene_btn.visible = false
	_dawn_flash.visible = false
	_card_backdrop.visible = true
	_card_panel.visible = true
	get_tree().paused = true
	_show_slide(0)


func _count_bosses_slain() -> int:
	return (
		int(GameManager.necrolord_defeated_flag)
		+ int(GameManager.frost_lich_defeated_flag)
		+ int(GameManager.forge_golem_defeated_flag)
		+ int(GameManager.matriarch_defeated_flag)
		+ int(GameManager.astral_seraph_defeated_flag)
		+ int(GameManager.boss_defeated_flag)
	)


func _show_slide(idx: int) -> void:
	_slide_index = idx
	for c in _card_btn_row.get_children():
		c.queue_free()
	_card_stats.visible = false
	_card_body.size_flags_vertical = Control.SIZE_EXPAND_FILL

	match idx:
		0:
			var diff_lbl := GameManager.get_difficulty_label().to_upper()
			if _is_true_ending:
				_card_badge.text = "★ TRUE HERO VICTORY • %s MODE ★" % diff_lbl
				_card_title.text = "YOU CONQUERED THE DUNGEON!"
				_card_body.text = (
					"BOOM! Every single boss is toast!\n\n"
					+ "Warm morning sunlight floods the vaults as Alden struts out victorious. "
					+ "Vex, Eldrin, Lyra, Torin, and Morwen throw a massive celebration in your honor!"
				)
			else:
				_card_badge.text = "★ VICTORY • %s MODE ★" % diff_lbl
				_card_title.text = "FREEDOM AT LAST!"
				_card_body.text = (
					"The Obsidian Warden is down and the portal is wide open!\n\n"
					+ "Alden steps out into bright morning sunshine — you beat the dungeon and escaped like a true champion!"
				)
			_add_slide_btn("Celebrate! >>", func() -> void: _show_slide(1), true)
		1:
			var bosses := _count_bosses_slain()
			var info := calculate_ending_grade(
				bosses, GameManager.discovered_rooms.size(),
				GameManager.achievements.get_unlocked_count(), GameManager.elapsed_time
			)
			var grade: String = str(info["grade"])
			var hero_title: String = str(info["title"])
			var col: Color = info.get("color", UITheme.COL_GOLD)
			var mins := int(GameManager.elapsed_time) / 60
			var secs := int(GameManager.elapsed_time) % 60
			var diff_lbl := GameManager.get_difficulty_label().to_upper()
			var hell_tag := "  •  HELL CONQUEROR!" if GameManager.difficulty_mode == "hell" else ""

			_card_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.09, 0.085, 0.14, 0.97), UITheme.COL_GOLD, 3, 14, 22))
			_card_badge.text = "★ GRADE %s • %s MODE%s ★" % [grade, diff_lbl, hell_tag]
			_card_badge.add_theme_color_override("font_color", col)
			_card_title.text = hero_title.to_upper()
			_card_body.text = (
				"Woohoo! What an adventure — thanks for playing Dungeon Mode: The Escape!\n"
				+ "Developer: Jinsu J"
			)
			_card_body.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_card_stats.visible = true
			_card_stats.size_flags_vertical = Control.SIZE_EXPAND_FILL
			_card_stats.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_card_stats.text = (
				"Time: %02d:%02d   •   Difficulty: %s\n"
				+ "Bosses Beaten: %d / 6   •   Rooms Explored: %d / %d\n"
				+ "Swords: %d / 4   •   Armors: %d / 4"
			) % [
				mins, secs, GameManager.get_difficulty_label(),
				bosses, GameManager.discovered_rooms.size(), DungeonData.ROOMS.size(),
				GameManager.unlocked_weapons.size(), GameManager.equipment.owned_armor.size(),
			]

			_add_slide_btn("Open Surprise! ★", func() -> void: _show_slide(2), true)
			_add_slide_btn("Keep Exploring", _on_keep_exploring, false)
			_add_slide_btn("Main Menu", _on_main_menu, false)
		_:
			# FINALE SURPRISE: Secret Developer Gift + Crisp Cliffhanger Tease!
			if not _surprise_claimed:
				_surprise_claimed = true
				GameManager.add_gold(500)
				GameManager.consumables["health_potion"] = int(GameManager.consumables.get("health_potion", 0)) + 3
				GameManager.player_hp = GameManager.get_max_hp()
				GameManager.stats_changed.emit()
				GameManager.inventory_changed.emit()
				SaveManager.save_game()
				AudioManager.play_sfx("shrine_upgrade", 0.04, 3.5)

			_card_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.06, 0.075, 0.145, 0.98), UITheme.COL_ARCANE, 3, 14, 22))
			_card_badge.text = "✦ FINALE SURPRISE UNLOCKED ✦"
			_card_badge.add_theme_color_override("font_color", UITheme.COL_ARCANE)
			_card_title.text = "SECRET GIFT & A NEW HORIZON"
			_card_body.text = (
				"SURPRISE GIFT FROM DEVELOPER JINSU J!\n"
				+ "+500 Gold  •  +3 Health Potions  •  Full Vitality Restored\n\n"
				+ "...Wait. As the golden portal seals behind Alden, a deep horn echoes across the sunlit cliffs. "
				+ "A colossal shadow rises on the horizon—the dungeon was only the beginning."
			)
			_card_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
			_card_stats.visible = true
			_card_stats.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_card_stats.text = "Your Escape Master reward is saved for New Game+, Boss Rush & Endless Abyss!"

			_add_slide_btn("Keep Exploring", _on_keep_exploring, true)
			_add_slide_btn("New Game+", _on_ng_plus, false)
			_add_slide_btn("Main Menu", _on_main_menu, false)


func _add_slide_btn(text: String, cb: Callable, focus_it: bool) -> void:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(180, UITheme.btn_h(44))
	btn.add_theme_font_size_override("font_size", UITheme.fs(15))
	btn.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_confirm")
		cb.call()
	)
	_card_btn_row.add_child(btn)
	if focus_it and btn.is_inside_tree():
		btn.grab_focus()


func _restore_world_after_ending() -> void:
	_cutscene_active = false
	_dawn_flash.visible = false
	_skip_cutscene_btn.visible = false
	_card_backdrop.visible = false
	_card_panel.visible = false
	get_tree().paused = false
	if _world_ref != null:
		if _world_ref.player != null:
			_world_ref.player.controls_enabled = true
			_world_ref.player.global_position = Vector3(6.0, 0.25, -72.0)
		_world_ref._apply_biome_atmosphere(3)
		var portal := _world_ref.find_child("EscapePortal", true, false) as EscapePortal
		if portal != null:
			portal.reset_portal_trigger()


func _on_keep_exploring() -> void:
	_restore_world_after_ending()
	keep_exploring_requested.emit()


func _on_ng_plus() -> void:
	_card_backdrop.visible = false
	_card_panel.visible = false
	get_tree().paused = false
	ng_plus_requested.emit()


func _on_main_menu() -> void:
	_card_backdrop.visible = false
	_card_panel.visible = false
	get_tree().paused = false
	return_to_menu_requested.emit()
