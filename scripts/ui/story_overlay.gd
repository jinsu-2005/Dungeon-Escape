class_name StoryOverlay
extends Control

# Minimal Pre-Play Flashback Story Overlay for Dungeon Mode: The Escape.
# Lets players experience quick dramatic flashback beats before stepping into the dungeon.

signal closed
signal play_requested

const FLASHBACK_SLIDES: Array[Dictionary] = [
	{
		"badge": "FLASHBACK  •  1 / 4",
		"title": "TRAPPED IN THE DARK",
		"body": "One moment, open skies.\nThe next—heavy iron gates slammed shut behind Alden.\n\nNo warning. No way back up. Only cold stone and echoing footsteps.",
		"accent": Color(0.95, 0.62, 0.28),
	},
	{
		"badge": "FLASHBACK  •  2 / 4",
		"title": "THE SEALED VAULTS",
		"body": "Deep beneath the fortress lies a single glowing escape portal.\n\nSix ruthless guardians keep it locked—across frozen catacombs, molten forges, blighted mires, and astral halls.",
		"accent": Color(0.32, 0.86, 1.0),
	},
	{
		"badge": "FLASHBACK  •  3 / 4",
		"title": "HELP HIM ESCAPE",
		"body": "A rusted blade. A flickering torch. A fighting chance.\n\nSharpen your steel, break the seals, outsmart the traps, and get Alden out of here alive.",
		"accent": Color(1.0, 0.82, 0.32),
	},
	{
		"badge": "FLASHBACK  •  4 / 4",
		"title": "BEYOND THE LIGHT...",
		"body": "Every legend says the portal leads home.\n\nBeat the dungeon and step through the golden gate—a surprise awaits those who make it to the very end.",
		"accent": Color(0.76, 0.56, 1.0),
	},
]

var _panel: PanelContainer
var _badge_lbl: Label
var _title_lbl: Label
var _body_lbl: Label
var _dots_lbl: Label
var _back_btn: Button
var _next_btn: Button
var _play_btn: Button
var _slide_idx: int = 0
var _fade_tween: Tween


func _ready() -> void:
	name = "StoryOverlay"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	theme = UITheme.build_theme()

	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.025, 0.055, 0.88)
	add_child(backdrop)

	_panel = PanelContainer.new()
	_panel.name = "StoryCard"
	_panel.anchor_left = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -360.0
	_panel.offset_top = -220.0
	_panel.offset_right = 360.0
	_panel.offset_bottom = 220.0
	_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.075, 0.085, 0.145, 0.97), UITheme.COL_GOLD, 2, 14, 24))
	add_child(_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_panel.add_child(vb)

	var top_row := HBoxContainer.new()
	vb.add_child(top_row)

	_badge_lbl = Label.new()
	_badge_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_badge_lbl.add_theme_font_size_override("font_size", UITheme.fs(13))
	_badge_lbl.add_theme_color_override("font_color", UITheme.COL_ARCANE)
	top_row.add_child(_badge_lbl)

	var close_btn := Button.new()
	close_btn.name = "StoryCloseBtn"
	close_btn.text = "Skip ✕"
	close_btn.custom_minimum_size = Vector2(92, UITheme.btn_h(34))
	close_btn.add_theme_font_size_override("font_size", UITheme.fs(13))
	close_btn.pressed.connect(close_story)
	top_row.add_child(close_btn)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", UITheme.fs(26))
	_title_lbl.add_theme_color_override("font_color", UITheme.COL_GOLD)
	_title_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.05, 0.96))
	_title_lbl.add_theme_constant_override("outline_size", 5)
	vb.add_child(_title_lbl)

	vb.add_child(HSeparator.new())

	_body_lbl = Label.new()
	_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_lbl.add_theme_font_size_override("font_size", UITheme.fs(17))
	_body_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT)
	vb.add_child(_body_lbl)

	_dots_lbl = Label.new()
	_dots_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dots_lbl.add_theme_font_size_override("font_size", 16)
	_dots_lbl.add_theme_color_override("font_color", UITheme.COL_GOLD)
	vb.add_child(_dots_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	vb.add_child(btn_row)

	_back_btn = Button.new()
	_back_btn.name = "StoryBackBtn"
	_back_btn.text = "← Back"
	_back_btn.custom_minimum_size = Vector2(130, UITheme.btn_h(42))
	_back_btn.add_theme_font_size_override("font_size", UITheme.fs(15))
	_back_btn.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		if _slide_idx > 0:
			_show_slide(_slide_idx - 1)
	)
	btn_row.add_child(_back_btn)

	_next_btn = Button.new()
	_next_btn.name = "StoryNextBtn"
	_next_btn.text = "Next →"
	_next_btn.custom_minimum_size = Vector2(160, UITheme.btn_h(42))
	_next_btn.add_theme_font_size_override("font_size", UITheme.fs(15))
	_next_btn.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		if _slide_idx < FLASHBACK_SLIDES.size() - 1:
			_show_slide(_slide_idx + 1)
	)
	btn_row.add_child(_next_btn)

	_play_btn = Button.new()
	_play_btn.name = "StoryPlayBtn"
	_play_btn.text = "Start Escape!"
	_play_btn.custom_minimum_size = Vector2(180, UITheme.btn_h(42))
	_play_btn.add_theme_font_size_override("font_size", UITheme.fs(15))
	_play_btn.add_theme_stylebox_override("normal", UITheme.make_box(Color(0.28, 0.20, 0.06, 0.96), UITheme.COL_GOLD, 2, 10, 8))
	_play_btn.add_theme_color_override("font_color", Color.WHITE)
	_play_btn.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_confirm")
		visible = false
		play_requested.emit()
	)
	btn_row.add_child(_play_btn)


func open_story() -> void:
	visible = true
	_show_slide(0)


func close_story() -> void:
	AudioManager.play_ui("ui_click")
	visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		close_story()
		get_viewport().set_input_as_handled()


func _show_slide(idx: int) -> void:
	_slide_idx = clampi(idx, 0, FLASHBACK_SLIDES.size() - 1)
	var data: Dictionary = FLASHBACK_SLIDES[_slide_idx]
	var accent: Color = data.get("accent", UITheme.COL_GOLD)

	_badge_lbl.text = str(data.get("badge", ""))
	_badge_lbl.add_theme_color_override("font_color", accent)
	_title_lbl.text = str(data.get("title", ""))
	_title_lbl.add_theme_color_override("font_color", accent.lerp(UITheme.COL_GOLD, 0.35))
	_body_lbl.text = str(data.get("body", ""))
	_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.075, 0.085, 0.145, 0.97), accent, 2, 14, 24))

	var dots := ""
	for i in FLASHBACK_SLIDES.size():
		dots += ("●  " if i == _slide_idx else "○  ")
	_dots_lbl.text = dots.strip_edges()

	var is_last := (_slide_idx == FLASHBACK_SLIDES.size() - 1)
	_back_btn.visible = _slide_idx > 0
	_next_btn.visible = not is_last
	_play_btn.visible = is_last

	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_body_lbl.modulate.a = 0.0
	_title_lbl.modulate.a = 0.0
	_fade_tween = create_tween()
	_fade_tween.set_parallel(true)
	_fade_tween.tween_property(_title_lbl, "modulate:a", 1.0, 0.22)
	_fade_tween.tween_property(_body_lbl, "modulate:a", 1.0, 0.28)

	if is_last and _play_btn.is_inside_tree():
		_play_btn.grab_focus()
	elif _next_btn.is_inside_tree():
		_next_btn.grab_focus()
