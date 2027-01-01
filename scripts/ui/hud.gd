class_name GameHUD
extends CanvasLayer

signal touch_pause_pressed
signal touch_inventory_pressed
signal map_requested
signal quests_requested
signal prompt_clicked
signal guide_clicked

const SIMPLE_SKILL_NAMES: Array[String] = ["Spin", "Fireball", "Shield", "Dash"]
const SKILL_ICON_IDS: Array[String] = ["skill_spin", "skill_fireball", "skill_aegis", "skill_dash"]

var root_ctrl: Control
var touch_controls: TouchControls

var _vitals_panel: PanelContainer
var _hp_bar: ProgressBar
var _hp_label: Label
var _stam_bar: ProgressBar
var _mana_bar: ProgressBar
var _gold_label: Label
var _potion_label: Label
var _keys_row: HBoxContainer
var _keys_label: Label
var _lock_label: Label

var _desktop_top_bar: HBoxContainer
var _desktop_map_btn: Button
var _desktop_gear_btn: Button
var _desktop_quest_btn: Button
var _desktop_pause_btn: Button
var _desktop_quest_badge: PanelContainer
var _desktop_quest_badge_lbl: Label

var _skill_bar: HBoxContainer
var _skill_panels: Array[PanelContainer] = []
var _skill_cd_labels: Array[Label] = []

var _room_banner_panel: PanelContainer
var _room_banner_label: Label
var _room_banner_tween: Tween

var _boss_panel: PanelContainer
var _boss_name_label: Label
var _boss_bar: ProgressBar
var _active_boss_name: String = "THE OBSIDIAN WARDEN"

var _minimap_panel: PanelContainer
var _minimap: Control
var _minimap_caption: Label
var _goal_panel: PanelContainer
var _goal_label: Label

var _prompt_panel: PanelContainer
var _prompt_btn: Button
var _prompt_snapped: bool = false
var _notice_panel: PanelContainer
var _notice_label: Label
var _notice_tween: Tween
var _controls_hint: Label
var _map_poll_accum: float = 0.0


func _ready() -> void:
	layer = 5
	root_ctrl = Control.new()
	root_ctrl.name = "HUDRoot"
	root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.theme = UITheme.build_theme()
	add_child(root_ctrl)

	_build_vitals_panel()
	_build_room_and_boss_header()
	_build_minimap_and_goal()
	_build_skill_bar()
	_build_bottom_prompts()

	touch_controls = TouchControls.new()
	touch_controls.name = "TouchControls"
	touch_controls.pause_requested.connect(func() -> void: touch_pause_pressed.emit())
	touch_controls.inventory_requested.connect(func() -> void: touch_inventory_pressed.emit())
	touch_controls.map_requested.connect(func() -> void: map_requested.emit())
	touch_controls.quests_requested.connect(func() -> void: quests_requested.emit())
	root_ctrl.add_child(touch_controls)

	GameManager.stats_changed.connect(_refresh_hud)
	GameManager.inventory_changed.connect(_refresh_hud)
	GameManager.weapon_changed.connect(func(_w: String) -> void: _refresh_hud())
	GameManager.armor_changed.connect(_refresh_hud)
	GameManager.quests_updated.connect(_refresh_quest_badge)
	GameManager.sub_boss_seals_updated.connect(func(_c: int, _t: int) -> void: _refresh_goal())
	GameManager.skills_updated.connect(_refresh_skill_bar)
	GameManager.room_entered.connect(_on_room_entered)
	GameManager.interact_prompt_changed.connect(_on_prompt_changed)
	GameManager.toast_requested.connect(_show_toast)
	GameManager.boss_started.connect(_on_boss_started)
	GameManager.boss_health_changed.connect(_on_boss_hp_changed)
	GameManager.boss_defeated.connect(_on_boss_defeated)
	GameManager.lock_on_changed.connect(_on_lock_on_changed)
	SaveManager.settings_changed.connect(_refresh_platform_layout)
	SaveManager.input_glyphs_changed.connect(_refresh_platform_layout)

	_refresh_platform_layout()
	_refresh_hud()
	_refresh_skill_bar()
	_refresh_goal()


func _process(delta: float) -> void:
	if _prompt_panel != null and _prompt_panel.visible:
		_update_floating_prompt_pos(delta)
	_map_poll_accum += delta
	if _map_poll_accum >= 0.05:
		_map_poll_accum = 0.0
		if _minimap != null:
			_minimap.queue_redraw()
		if GameManager.game_mode == "boss_rush":
			_refresh_hud()


func _build_vitals_panel() -> void:
	_vitals_panel = PanelContainer.new()
	_vitals_panel.name = "VitalsPanel"
	_vitals_panel.anchor_left = 0.0
	_vitals_panel.anchor_top = 0.0
	_vitals_panel.offset_left = 16.0
	_vitals_panel.offset_top = 14.0
	_vitals_panel.offset_right = 292.0
	_vitals_panel.offset_bottom = 122.0
	_vitals_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vitals_panel.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_BG_DARK, UITheme.COL_BORDER, 2, 10, 10))
	root_ctrl.add_child(_vitals_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	_vitals_panel.add_child(vb)

	# 1. Clean HP Row with Heart SVG Icon
	var hp_row := HBoxContainer.new()
	hp_row.add_theme_constant_override("separation", 6)
	vb.add_child(hp_row)
	hp_row.add_child(IconRegistry.make_icon_rect("hud_heart", Vector2(22, 22)))
	_hp_bar = ProgressBar.new()
	_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hp_bar.custom_minimum_size = Vector2(130, 20)
	UITheme.style_progress_bar(_hp_bar, UITheme.COL_HP)
	hp_row.add_child(_hp_bar)
	_hp_label = Label.new()
	_hp_label.custom_minimum_size = Vector2(74, 0)
	_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hp_label.add_theme_font_size_override("font_size", UITheme.fs(13))
	hp_row.add_child(_hp_label)

	# 2. Compact side-by-side Stamina & Magic bars
	var energy_row := HBoxContainer.new()
	energy_row.add_theme_constant_override("separation", 8)
	vb.add_child(energy_row)
	_stam_bar = ProgressBar.new()
	_stam_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stam_bar.custom_minimum_size = Vector2(90, 10)
	UITheme.style_progress_bar(_stam_bar, UITheme.COL_STAMINA)
	energy_row.add_child(_stam_bar)
	_mana_bar = ProgressBar.new()
	_mana_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mana_bar.custom_minimum_size = Vector2(90, 10)
	UITheme.style_progress_bar(_mana_bar, Color(0.24, 0.58, 0.98))
	energy_row.add_child(_mana_bar)

	# 3. Gold & Potions Row with SVG Icons
	var info_row := HBoxContainer.new()
	info_row.add_theme_constant_override("separation", 6)
	vb.add_child(info_row)
	info_row.add_child(IconRegistry.make_icon_rect("hud_coin", Vector2(20, 20)))
	_gold_label = Label.new()
	_gold_label.add_theme_color_override("font_color", UITheme.COL_GOLD)
	_gold_label.add_theme_font_size_override("font_size", UITheme.fs(14))
	info_row.add_child(_gold_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_row.add_child(spacer)
	info_row.add_child(IconRegistry.make_icon_rect("potion_health", Vector2(20, 20)))
	_potion_label = Label.new()
	_potion_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_potion_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.76))
	_potion_label.add_theme_font_size_override("font_size", UITheme.fs(14))
	info_row.add_child(_potion_label)

	# 4. Keys Row with Key SVG Icon (ONLY shown when player actually holds a key!)
	_keys_row = HBoxContainer.new()
	_keys_row.add_theme_constant_override("separation", 6)
	_keys_row.visible = false
	vb.add_child(_keys_row)
	_keys_row.add_child(IconRegistry.make_icon_rect("hud_key", Vector2(18, 18)))
	_keys_label = Label.new()
	_keys_label.add_theme_font_size_override("font_size", UITheme.fs(12))
	_keys_label.add_theme_color_override("font_color", UITheme.COL_ARCANE)
	_keys_row.add_child(_keys_label)


func _build_room_and_boss_header() -> void:
	_room_banner_panel = PanelContainer.new()
	_room_banner_panel.name = "RoomBanner"
	_room_banner_panel.anchor_left = 0.5
	_room_banner_panel.anchor_right = 0.5
	_room_banner_panel.offset_left = -165.0
	_room_banner_panel.offset_top = 14.0
	_room_banner_panel.offset_right = 165.0
	_room_banner_panel.offset_bottom = 56.0
	_room_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_room_banner_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.06, 0.07, 0.12, 0.88), UITheme.COL_GOLD, 2, 8, 8))
	_room_banner_panel.modulate.a = 0.0
	root_ctrl.add_child(_room_banner_panel)

	_room_banner_label = Label.new()
	_room_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_room_banner_label.add_theme_font_size_override("font_size", UITheme.fs(16))
	_room_banner_label.add_theme_color_override("font_color", UITheme.COL_GOLD)
	_room_banner_panel.add_child(_room_banner_label)

	_boss_panel = PanelContainer.new()
	_boss_panel.name = "BossHealthPanel"
	_boss_panel.anchor_left = 0.5
	_boss_panel.anchor_right = 0.5
	_boss_panel.offset_left = -240.0
	_boss_panel.offset_top = 64.0
	_boss_panel.offset_right = 240.0
	_boss_panel.offset_bottom = 126.0
	_boss_panel.visible = false
	_boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.11, 0.04, 0.06, 0.94), Color(0.96, 0.30, 0.20, 0.92), 2, 10, 8))
	root_ctrl.add_child(_boss_panel)

	var bvb := VBoxContainer.new()
	bvb.add_theme_constant_override("separation", 4)
	_boss_panel.add_child(bvb)
	_boss_name_label = Label.new()
	_boss_name_label.text = "THE OBSIDIAN WARDEN"
	_boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name_label.add_theme_font_size_override("font_size", UITheme.fs(16))
	_boss_name_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.44))
	bvb.add_child(_boss_name_label)
	_boss_bar = ProgressBar.new()
	_boss_bar.custom_minimum_size = Vector2(420, 18)
	UITheme.style_progress_bar(_boss_bar, Color(0.92, 0.18, 0.12))
	bvb.add_child(_boss_bar)

	_lock_label = Label.new()
	_lock_label.anchor_left = 0.5
	_lock_label.anchor_right = 0.5
	_lock_label.offset_left = -150.0
	_lock_label.offset_top = 142.0
	_lock_label.offset_right = 150.0
	_lock_label.offset_bottom = 166.0
	_lock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lock_label.add_theme_font_size_override("font_size", UITheme.fs(14))
	_lock_label.add_theme_color_override("font_color", UITheme.COL_GOLD)
	_lock_label.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.06, 0.95))
	_lock_label.add_theme_constant_override("outline_size", 4)
	_lock_label.visible = false
	root_ctrl.add_child(_lock_label)


func _build_minimap_and_goal() -> void:
	_minimap_panel = PanelContainer.new()
	_minimap_panel.name = "MinimapPanel"
	_minimap_panel.anchor_left = 1.0
	_minimap_panel.anchor_right = 1.0
	_minimap_panel.offset_left = -204.0
	_minimap_panel.offset_top = 14.0
	_minimap_panel.offset_right = -16.0
	_minimap_panel.offset_bottom = 186.0
	_minimap_panel.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_BG_DARK, UITheme.COL_BORDER, 2, 10, 6))
	root_ctrl.add_child(_minimap_panel)

	var mvb := VBoxContainer.new()
	mvb.add_theme_constant_override("separation", 2)
	mvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_panel.add_child(mvb)

	var mm := DungeonMinimap.new()
	mm.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mm.custom_minimum_size = Vector2(168, 134)
	mm.clip_contents = true
	mm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mvb.add_child(mm)
	_minimap = mm

	_minimap_caption = Label.new()
	_minimap_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_minimap_caption.add_theme_font_size_override("font_size", 12)
	_minimap_caption.add_theme_color_override("font_color", UITheme.COL_GOLD)
	_minimap_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mvb.add_child(_minimap_caption)

	var map_click := Button.new()
	map_click.name = "MinimapClickBtn"
	map_click.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_click.flat = true
	map_click.focus_mode = Control.FOCUS_NONE
	map_click.pressed.connect(func() -> void: map_requested.emit())
	_minimap_panel.add_child(map_click)

	# Single clean 1-line Goal Pill directly below Minimap
	_goal_panel = PanelContainer.new()
	_goal_panel.name = "GoalCard"
	_goal_panel.anchor_left = 1.0
	_goal_panel.anchor_right = 1.0
	_goal_panel.offset_left = -244.0
	_goal_panel.offset_top = 192.0
	_goal_panel.offset_right = -16.0
	_goal_panel.offset_bottom = 230.0
	_goal_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.065, 0.08, 0.13, 0.92), UITheme.COL_GOLD, 2, 8, 7))
	root_ctrl.add_child(_goal_panel)

	_goal_label = Label.new()
	_goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_goal_label.add_theme_font_size_override("font_size", UITheme.fs(13))
	_goal_label.add_theme_color_override("font_color", UITheme.COL_GOLD)
	_goal_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goal_panel.add_child(_goal_label)

	var guide_btn := Button.new()
	guide_btn.name = "GuideClickBtn"
	guide_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	guide_btn.flat = true
	guide_btn.focus_mode = Control.FOCUS_NONE
	guide_btn.pressed.connect(func() -> void: guide_clicked.emit())
	_goal_panel.add_child(guide_btn)

	# Desktop Top Utility Bar matching Android (Map [M], Gear [I], Quests [J] w/ Badge, Pause [ESC])
	_desktop_top_bar = HBoxContainer.new()
	_desktop_top_bar.name = "DesktopUtilityBar"
	_desktop_top_bar.anchor_left = 1.0
	_desktop_top_bar.anchor_right = 1.0
	_desktop_top_bar.offset_left = -438.0
	_desktop_top_bar.offset_top = 14.0
	_desktop_top_bar.offset_right = -212.0
	_desktop_top_bar.offset_bottom = 66.0
	_desktop_top_bar.alignment = BoxContainer.ALIGNMENT_END
	_desktop_top_bar.add_theme_constant_override("separation", 6)
	root_ctrl.add_child(_desktop_top_bar)

	_desktop_map_btn = _make_desktop_top_btn("DesktopMapBtn", "hud_map", "M", "Map [M]", func() -> void: map_requested.emit())
	_desktop_gear_btn = _make_desktop_top_btn("DesktopGearBtn", "hud_gear", "I", "Gear [I]", func() -> void: touch_inventory_pressed.emit())
	_desktop_quest_btn = _make_desktop_top_btn("DesktopQuestBtn", "hud_quest", "J", "Quests [J]", func() -> void: quests_requested.emit())
	_desktop_pause_btn = _make_desktop_top_btn("DesktopPauseBtn", "hud_pause", "ESC", "Pause [ESC]", func() -> void: touch_pause_pressed.emit())

	_desktop_quest_badge = PanelContainer.new()
	_desktop_quest_badge.name = "DesktopQuestBadge"
	_desktop_quest_badge.anchor_left = 1.0
	_desktop_quest_badge.anchor_top = 0.0
	_desktop_quest_badge.anchor_right = 1.0
	_desktop_quest_badge.anchor_bottom = 0.0
	_desktop_quest_badge.offset_left = -18.0
	_desktop_quest_badge.offset_top = -6.0
	_desktop_quest_badge.offset_right = 6.0
	_desktop_quest_badge.offset_bottom = 18.0
	_desktop_quest_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_desktop_quest_badge.add_theme_stylebox_override("panel", UITheme.make_box(Color(1.0, 0.72, 0.12, 0.98), Color.WHITE, 2, 12, 1))
	_desktop_quest_badge.visible = false
	_desktop_quest_btn.add_child(_desktop_quest_badge)

	_desktop_quest_badge_lbl = Label.new()
	_desktop_quest_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_desktop_quest_badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_desktop_quest_badge_lbl.add_theme_font_size_override("font_size", 12)
	_desktop_quest_badge_lbl.add_theme_color_override("font_color", Color(0.10, 0.06, 0.02))
	_desktop_quest_badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_desktop_quest_badge.add_child(_desktop_quest_badge_lbl)


func _make_desktop_top_btn(btn_name: String, icon_id: String, key_txt: String, tip_txt: String, cb: Callable) -> Button:
	var btn := Button.new()
	btn.name = btn_name
	btn.custom_minimum_size = Vector2(52, 52)
	btn.focus_mode = Control.FOCUS_NONE
	btn.tooltip_text = tip_txt
	btn.add_theme_stylebox_override("normal", UITheme.make_box(Color(0.08, 0.10, 0.16, 0.84), Color(0.95, 0.80, 0.42, 0.88), 2, 14, 4))
	btn.add_theme_stylebox_override("hover", UITheme.make_box(Color(0.16, 0.18, 0.28, 0.96), Color.WHITE, 2, 14, 4))
	btn.add_theme_stylebox_override("pressed", UITheme.make_box(Color(0.28, 0.22, 0.10, 0.95), Color.WHITE, 2, 14, 4))
	btn.pressed.connect(cb)

	var ic := IconRegistry.make_icon_rect(icon_id, Vector2(24, 24))
	ic.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	ic.offset_left = -12.0
	ic.offset_top = -18.0
	ic.offset_right = 12.0
	ic.offset_bottom = 6.0
	btn.add_child(ic)

	var key_lbl := Label.new()
	key_lbl.name = "KeyBadge"
	key_lbl.text = key_txt
	key_lbl.anchor_left = 0.0
	key_lbl.anchor_right = 1.0
	key_lbl.anchor_top = 1.0
	key_lbl.anchor_bottom = 1.0
	key_lbl.offset_top = -18.0
	key_lbl.offset_bottom = -2.0
	key_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_lbl.add_theme_font_size_override("font_size", 11 if key_txt.length() <= 2 else 10)
	key_lbl.add_theme_color_override("font_color", UITheme.COL_GOLD)
	key_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.06, 0.96))
	key_lbl.add_theme_constant_override("outline_size", 3)
	key_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(key_lbl)

	_desktop_top_bar.add_child(btn)
	return btn


func _build_skill_bar() -> void:
	_skill_bar = HBoxContainer.new()
	_skill_bar.name = "SkillBar"
	_skill_bar.anchor_left = 0.5
	_skill_bar.anchor_top = 1.0
	_skill_bar.anchor_right = 0.5
	_skill_bar.anchor_bottom = 1.0
	_skill_bar.offset_left = -204.0
	_skill_bar.offset_top = -94.0
	_skill_bar.offset_right = 204.0
	_skill_bar.offset_bottom = -38.0
	_skill_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_skill_bar.add_theme_constant_override("separation", 10)
	_skill_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(_skill_bar)

	var colors: Array[Color] = [
		Color(0.95, 0.72, 0.22),
		Color(1.0, 0.38, 0.14),
		Color(0.28, 0.86, 1.0),
		Color(0.76, 0.32, 1.0),
	]
	for i in 4:
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(96, 56)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.08, 0.09, 0.14, 0.90), colors[i], 2, 10, 4))
		_skill_bar.add_child(slot)
		_skill_panels.append(slot)

		var hb := HBoxContainer.new()
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 6)
		slot.add_child(hb)
		hb.add_child(IconRegistry.make_icon_rect(SKILL_ICON_IDS[i], Vector2(28, 28)))

		var vb := VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 0)
		hb.add_child(vb)

		var lbl := Label.new()
		lbl.text = "[%d]" % (i + 1)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", colors[i].lightened(0.2))
		vb.add_child(lbl)

		var cd_lbl := Label.new()
		cd_lbl.text = "Ready"
		cd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cd_lbl.add_theme_font_size_override("font_size", 11)
		cd_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
		vb.add_child(cd_lbl)
		_skill_cd_labels.append(cd_lbl)


func _build_bottom_prompts() -> void:
	# Single sleek top-center micro-pill for important events only (zero left-side toast spam!)
	_notice_panel = PanelContainer.new()
	_notice_panel.name = "TopNoticePill"
	_notice_panel.anchor_left = 0.5
	_notice_panel.anchor_right = 0.5
	_notice_panel.offset_left = -210.0
	_notice_panel.offset_top = 62.0
	_notice_panel.offset_right = 210.0
	_notice_panel.offset_bottom = 98.0
	_notice_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notice_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.06, 0.07, 0.12, 0.90), UITheme.COL_GOLD, 2, 16, 6))
	_notice_panel.modulate.a = 0.0
	_notice_panel.visible = false
	root_ctrl.add_child(_notice_panel)

	_notice_label = Label.new()
	_notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_notice_label.add_theme_font_size_override("font_size", UITheme.fs(14))
	_notice_label.add_theme_color_override("font_color", UITheme.COL_GOLD)
	_notice_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notice_panel.add_child(_notice_label)

	# Compact near-object floating 1-word interaction pill (projected near active 3D object!)
	_prompt_panel = PanelContainer.new()
	_prompt_panel.name = "InteractPrompt"
	_prompt_panel.anchor_left = 0.0
	_prompt_panel.anchor_top = 0.0
	_prompt_panel.anchor_right = 0.0
	_prompt_panel.anchor_bottom = 0.0
	_prompt_panel.custom_minimum_size = Vector2(106.0, 46.0)
	_prompt_panel.visible = false
	_prompt_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.08, 0.10, 0.17, 0.95), UITheme.COL_GOLD, 2, 22, 6))
	root_ctrl.add_child(_prompt_panel)

	_prompt_btn = Button.new()
	_prompt_btn.name = "PromptActionBtn"
	_prompt_btn.flat = true
	_prompt_btn.focus_mode = Control.FOCUS_NONE
	_prompt_btn.custom_minimum_size = Vector2(92.0, 36.0)
	_prompt_btn.add_theme_font_size_override("font_size", UITheme.fs(17))
	_prompt_btn.add_theme_color_override("font_color", UITheme.COL_GOLD)
	_prompt_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	_prompt_btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	_prompt_btn.pressed.connect(func() -> void: prompt_clicked.emit())
	_prompt_panel.add_child(_prompt_btn)

	_controls_hint = Label.new()
	_controls_hint.name = "ControlsHint"
	_controls_hint.anchor_left = 0.5
	_controls_hint.anchor_top = 1.0
	_controls_hint.anchor_right = 0.5
	_controls_hint.anchor_bottom = 1.0
	_controls_hint.offset_left = -520.0
	_controls_hint.offset_top = -30.0
	_controls_hint.offset_right = 520.0
	_controls_hint.offset_bottom = -6.0
	_controls_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_controls_hint.add_theme_font_size_override("font_size", 13)
	_controls_hint.add_theme_color_override("font_color", UITheme.COL_TEXT)
	_controls_hint.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.06, 0.95))
	_controls_hint.add_theme_constant_override("outline_size", 4)
	root_ctrl.add_child(_controls_hint)


func _refresh_platform_layout() -> void:
	var is_and := SaveManager.is_android_platform()
	var is_campaign := (GameManager.game_mode == "campaign")
	if root_ctrl:
		root_ctrl.theme = UITheme.build_theme()
	if _hp_label:
		_hp_label.add_theme_font_size_override("font_size", UITheme.fs(13))
	if _gold_label:
		_gold_label.add_theme_font_size_override("font_size", UITheme.fs(14))
	if _potion_label:
		_potion_label.add_theme_font_size_override("font_size", UITheme.fs(14))
	if _keys_label:
		_keys_label.add_theme_font_size_override("font_size", UITheme.fs(12))
	if _room_banner_label:
		_room_banner_label.add_theme_font_size_override("font_size", UITheme.fs(16))
	if _notice_label:
		_notice_label.add_theme_font_size_override("font_size", UITheme.fs(14))
	if _boss_name_label:
		_boss_name_label.add_theme_font_size_override("font_size", UITheme.fs(16))
	if _skill_bar:
		_skill_bar.visible = not is_and
	if _desktop_top_bar:
		_desktop_top_bar.visible = not is_and
		_desktop_top_bar.offset_right = -212.0 if is_campaign else -16.0
		_desktop_top_bar.offset_left = -438.0 if is_campaign else -242.0
	if _desktop_map_btn:
		_desktop_map_btn.visible = is_campaign
	if _desktop_quest_btn:
		_desktop_quest_btn.visible = is_campaign
	if _controls_hint:
		_controls_hint.visible = not is_and
		if not is_and:
			_controls_hint.text = "WASD Move  •  Click Attack  •  [%s] Use  •  [%s] Block  •  [%s] Heal  •  [M] Map  •  [I] Gear  •  [J] Quests  •  [ESC] Pause" % [
				SaveManager.get_action_glyph("interact"),
				SaveManager.get_action_glyph("block"),
				SaveManager.get_action_glyph("use_potion"),
			]
	if _minimap_panel:
		_minimap_panel.visible = is_campaign
		if is_and:
			if _minimap:
				_minimap.custom_minimum_size = Vector2(152, 118)
			_minimap_panel.offset_left = -184.0
			_minimap_panel.offset_top = 12.0
			_minimap_panel.offset_right = -14.0
			_minimap_panel.offset_bottom = 166.0
		else:
			if _minimap:
				_minimap.custom_minimum_size = Vector2(168, 134)
			_minimap_panel.offset_left = -204.0
			_minimap_panel.offset_top = 14.0
			_minimap_panel.offset_right = -16.0
			_minimap_panel.offset_bottom = 186.0
	if _goal_panel:
		# v4.2: Completely remove annoying right-side floating text box in ALL modes!
		_goal_panel.visible = false
	if _prompt_panel:
		_prompt_panel.custom_minimum_size = Vector2(114.0, 50.0) if is_and else Vector2(104.0, 42.0)
	if _prompt_btn:
		_prompt_btn.add_theme_font_size_override("font_size", UITheme.fs(18 if is_and else 15))
	if _room_banner_panel:
		_room_banner_panel.offset_top = 66.0 if is_and else 14.0
		_room_banner_panel.offset_bottom = 108.0 if is_and else 56.0
	if _notice_panel:
		_notice_panel.offset_top = 114.0 if is_and else 64.0
		_notice_panel.offset_bottom = 152.0 if is_and else 100.0
	if _boss_panel:
		_boss_panel.offset_top = 72.0
		_boss_panel.offset_bottom = 134.0
	if touch_controls:
		touch_controls._refresh_visibility()
	_refresh_goal()
	_refresh_hud()


func _refresh_goal() -> void:
	if _goal_label == null:
		return
	var is_and := SaveManager.is_android_platform()
	if _minimap_caption != null:
		_minimap_caption.text = "Tap Map" if is_and else "[M] Full Map"

	match GameManager.game_mode:
		"endless_abyss":
			_goal_label.text = "Floor %d • %s" % [GameManager.abyss_current_floor, GameManager.get_difficulty_label()]
		"boss_rush":
			var ctrl := get_parent() as BossRushController
			var rnd := ctrl.current_round if ctrl else 1
			var secs := ctrl.rush_elapsed if ctrl else 0.0
			_goal_label.text = "Boss %d/%d • %.0fs" % [rnd, BossRushController.TOTAL_ROUNDS, secs]
		_:
			_goal_label.text = ""


func _refresh_skill_bar() -> void:
	for i in _skill_panels.size():
		var cd: float = GameManager.skill_cooldowns[i]
		var cost: float = GameManager.SKILL_MANA_COSTS[i]
		if cd > 0.05:
			_skill_cd_labels[i].text = "%.1fs" % cd
			_skill_panels[i].modulate = Color(0.55, 0.55, 0.62, 0.82)
		elif GameManager.player_mana < cost:
			_skill_cd_labels[i].text = "Low MP"
			_skill_panels[i].modulate = Color(0.75, 0.75, 0.82, 0.88)
		else:
			_skill_cd_labels[i].text = "Ready"
			_skill_panels[i].modulate = Color.WHITE


func _refresh_hud() -> void:
	if _hp_bar == null:
		return
	var is_and := SaveManager.is_android_platform()
	var max_hp := GameManager.get_max_hp()
	_hp_bar.max_value = max_hp
	_hp_bar.value = GameManager.player_hp
	_hp_label.text = "%d / %d" % [ceili(GameManager.player_hp), roundi(max_hp)]

	_stam_bar.max_value = GameManager.get_max_stamina()
	_stam_bar.value = GameManager.player_stamina
	_mana_bar.max_value = GameManager.get_max_mana()
	_mana_bar.value = GameManager.player_mana

	_gold_label.text = "%d" % GameManager.gold
	var hp_pots := int(GameManager.consumables.get("health_potion", 0))
	if is_and:
		_potion_label.text = "x%d" % hp_pots
	else:
		_potion_label.text = "x%d [%s]" % [hp_pots, SaveManager.get_action_glyph("use_potion")]

	var key_cnt := 0
	for k_id in GameManager.keys.keys():
		if bool(GameManager.keys.get(k_id, false)):
			key_cnt += 1
	var diff_txt := GameManager.get_difficulty_label().to_upper()
	if GameManager.game_mode == "endless_abyss":
		_keys_row.visible = true
		_keys_label.text = "Floor %d  •  %s" % [GameManager.abyss_current_floor, diff_txt]
		_vitals_panel.offset_bottom = 136.0 if not is_and else 142.0
	elif GameManager.game_mode == "boss_rush":
		var ctrl := get_parent() as BossRushController
		var rnd := ctrl.current_round if ctrl else 1
		var secs := ctrl.rush_elapsed if ctrl else 0.0
		_keys_row.visible = true
		_keys_label.text = "Boss %d/%d  •  %.0fs  •  %s" % [rnd, BossRushController.TOTAL_ROUNDS, secs, diff_txt]
		_vitals_panel.offset_bottom = 136.0 if not is_and else 142.0
	elif key_cnt <= 0:
		_keys_row.visible = false
		_vitals_panel.offset_bottom = 114.0 if not is_and else 120.0
	else:
		_keys_row.visible = true
		_keys_label.text = "x%d Keys  •  %s" % [key_cnt, diff_txt]
		_vitals_panel.offset_bottom = 136.0 if not is_and else 142.0

	_refresh_quest_badge()
	_refresh_skill_bar()
	_refresh_goal()
	if _minimap:
		_minimap.queue_redraw()


func _refresh_quest_badge() -> void:
	if _desktop_quest_badge != null and _desktop_quest_badge_lbl != null:
		var cnt := GameManager.quests.get_claimable_count()
		_desktop_quest_badge.visible = cnt > 0
		_desktop_quest_badge_lbl.text = str(cnt)
	_refresh_goal()


func _on_lock_on_changed(target: Node3D) -> void:
	if _lock_label == null:
		return
	if target != null and is_instance_valid(target):
		var tname: String = str(target.get("enemy_name")) if target.get("enemy_name") != null else "Target"
		_lock_label.text = "TARGET: %s" % tname.to_upper()
		_lock_label.visible = true
	else:
		_lock_label.visible = false


func _on_room_entered(rid: String, title: String) -> void:
	_room_banner_label.text = title.to_upper()
	var boss_rooms: Array[String] = [
		"room_12_boss_arena", "room_13_ossuary_vault",
		"room_26_throne_of_permafrost", "room_36_core_crucible",
		"room_44_matriarch_bog", "room_52_astral_sanctum"
	]
	if _boss_panel and GameManager.game_mode == "campaign" and not boss_rooms.has(rid):
		_boss_panel.visible = false
	# Never overlap Room/Round Banner with an active Boss Health Bar!
	if _boss_panel != null and _boss_panel.visible:
		_room_banner_panel.modulate.a = 0.0
	else:
		if _room_banner_tween and _room_banner_tween.is_valid():
			_room_banner_tween.kill()
		_room_banner_panel.modulate.a = 0.0
		_room_banner_tween = create_tween()
		_room_banner_tween.set_ignore_time_scale(true)
		_room_banner_tween.tween_property(_room_banner_panel, "modulate:a", 1.0, 0.25)
		_room_banner_tween.tween_interval(1.6)
		_room_banner_tween.tween_property(_room_banner_panel, "modulate:a", 0.0, 0.45)
	_refresh_goal()
	if _minimap:
		_minimap.queue_redraw()


func _on_prompt_changed(text: String) -> void:
	var show_now := not text.is_empty()
	_prompt_panel.visible = show_now
	_prompt_btn.text = text
	if show_now:
		_prompt_panel.reset_size()
		_prompt_snapped = false
		_update_floating_prompt_pos(1.0)


func _update_floating_prompt_pos(delta: float) -> void:
	if not is_inside_tree() or _prompt_panel == null or root_ctrl == null:
		return
	var vp := root_ctrl.size
	if vp.x < 10.0 or vp.y < 10.0:
		vp = Vector2(1280.0, 720.0)
	var psize := _prompt_panel.get_combined_minimum_size()
	var pw := maxf(psize.x + 26.0, 108.0)
	var ph := maxf(psize.y, 46.0)
	_prompt_panel.size = Vector2(pw, ph)

	# Default fallback: clean center-middle band well above bottom buttons
	var target := Vector2(vp.x * 0.5 - pw * 0.5, vp.y * 0.54 - ph * 0.5)
	var p := get_tree().get_first_node_in_group("player") as PlayerController
	if p != null and p.camera != null and p.get_active_interactable() != null:
		var world_anchor := p.get_active_interactable_world_pos() + Vector3(0.0, 1.85, 0.0)
		if not p.camera.is_position_behind(world_anchor):
			var sp := p.camera.unproject_position(world_anchor)
			target = Vector2(sp.x - pw * 0.5, sp.y - ph * 0.5)

	var min_x := vp.x * 0.22
	var max_x := maxf(min_x, vp.x * 0.78 - pw)
	var min_y := vp.y * 0.20
	var max_y := maxf(min_y, vp.y * 0.66 - ph)
	target.x = clampf(target.x, min_x, max_x)
	target.y = clampf(target.y, min_y, max_y)

	if not _prompt_snapped:
		_prompt_panel.position = target
		_prompt_snapped = true
	else:
		_prompt_panel.position = _prompt_panel.position.lerp(target, minf(1.0, 18.0 * delta))


func _show_toast(message: String, color: Color) -> void:
	if _notice_panel == null or _notice_label == null:
		return
	var trimmed := message.strip_edges()
	if trimmed.is_empty():
		return
	# Keep notices ultra-short and sleek inside a single auto-fading top-center micro-pill
	if trimmed.length() > 48:
		trimmed = trimmed.substr(0, 45) + "..."
	_notice_label.text = trimmed
	_notice_label.add_theme_color_override("font_color", color)
	_notice_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.06, 0.07, 0.12, 0.90), color, 2, 16, 6))
	_notice_panel.visible = true
	if _notice_tween != null and _notice_tween.is_valid():
		_notice_tween.kill()
	_notice_panel.modulate.a = 0.0
	_notice_tween = create_tween()
	_notice_tween.set_ignore_time_scale(true)
	_notice_tween.tween_property(_notice_panel, "modulate:a", 1.0, 0.14)
	_notice_tween.tween_interval(1.35)
	_notice_tween.tween_property(_notice_panel, "modulate:a", 0.0, 0.30)
	_notice_tween.tween_callback(func() -> void:
		if is_instance_valid(_notice_panel):
			_notice_panel.visible = false
	)


func _on_boss_started(boss_name: String, max_hp: float) -> void:
	_active_boss_name = boss_name.to_upper()
	if _room_banner_tween and _room_banner_tween.is_valid():
		_room_banner_tween.kill()
	if _room_banner_panel:
		_room_banner_panel.modulate.a = 0.0
	_boss_panel.visible = true
	_boss_name_label.text = "%s — PHASE I" % _active_boss_name
	_boss_bar.max_value = max_hp
	_boss_bar.value = max_hp


func _on_boss_hp_changed(cur_hp: float, max_hp: float, phase: int) -> void:
	_boss_panel.visible = cur_hp > 0.0
	_boss_bar.max_value = max_hp
	_boss_bar.value = cur_hp
	var roman: String = ["I", "II", "III"][clampi(phase - 1, 0, 2)]
	_boss_name_label.text = "%s — PHASE %s" % [_active_boss_name, roman]


func _on_boss_defeated() -> void:
	_boss_panel.visible = false


class DungeonMinimap extends Control:
	func _draw() -> void:
		if GameManager.game_mode != "campaign":
			var c := size * 0.5
			draw_circle(c, 42.0, Color(0.14, 0.16, 0.24, 0.85))
			draw_arc(c, 42.0, 0.0, TAU, 32, UITheme.COL_GOLD, 2.0)
			draw_circle(c, 5.5, UITheme.COL_GOLD)
			return

		var scale_px := 7.6
		var center := size * 0.5
		var p := get_tree().get_first_node_in_group("player") as PlayerController
		var cam_gx := 1.0
		var cam_gz := 1.0
		var facing := Vector2(0.0, -1.0)
		if p != null:
			cam_gx = p.global_position.x / DungeonData.TILE_SIZE
			cam_gz = p.global_position.z / DungeonData.TILE_SIZE
			var yaw: float = p._cam_yaw
			facing = Vector2(-sin(yaw), -cos(yaw)).normalized()
		else:
			var rc := DungeonData.room_center_world(GameManager.current_room_id)
			cam_gx = rc.x / DungeonData.TILE_SIZE
			cam_gz = rc.z / DungeonData.TILE_SIZE

		var goal_info := DungeonData.get_active_goal_info()
		var goal_room: String = str(goal_info.get("goal_room", ""))

		# 1. Draw ALL nearby corridors by default
		for rid: String in DungeonData.ROOMS.keys():
			var r: Dictionary = DungeonData.ROOMS[rid]
			var c1 := Vector2(center.x + (float(int(r["x0"]) + int(r["x1"])) * 0.5 - cam_gx) * scale_px, center.y + (float(int(r["z0"]) + int(r["z1"])) * 0.5 - cam_gz) * scale_px)
			for ex in r.get("exits", []):
				var to_id: String = str(ex["to"])
				if rid >= to_id or not DungeonData.ROOMS.has(to_id):
					continue
				var r2: Dictionary = DungeonData.ROOMS[to_id]
				var c2 := Vector2(center.x + (float(int(r2["x0"]) + int(r2["x1"])) * 0.5 - cam_gx) * scale_px, center.y + (float(int(r2["z0"]) + int(r2["z1"])) * 0.5 - cam_gz) * scale_px)
				var disc_any := bool(GameManager.discovered_rooms.get(rid, false)) or bool(GameManager.discovered_rooms.get(to_id, false))
				draw_line(c1, c2, Color(0.72, 0.78, 0.92, 0.65) if disc_any else Color(0.38, 0.42, 0.54, 0.42), 2.0)

		# 2. Draw ALL nearby rooms by default (dim unvisited, bright visited/cleared/shrine/boss)
		for rid: String in DungeonData.ROOMS.keys():
			var r: Dictionary = DungeonData.ROOMS[rid]
			var disc := bool(GameManager.discovered_rooms.get(rid, false))
			var rx := center.x + ((float(int(r["x0"])) - 0.5) - cam_gx) * scale_px
			var rz := center.y + ((float(int(r["z0"])) - 0.5) - cam_gz) * scale_px
			var rw := float(int(r["x1"]) - int(r["x0"]) + 1) * scale_px
			var rh := float(int(r["z1"]) - int(r["z0"]) + 1) * scale_px
			var rect := Rect2(rx + 1.0, rz + 1.0, rw - 2.0, rh - 2.0)
			if rect.position.x > size.x + 12.0 or rect.end.x < -12.0 or rect.position.y > size.y + 12.0 or rect.end.y < -12.0:
				continue
			var r_center := rect.position + rect.size * 0.5

			var sec: int = int(r.get("section", 1))
			var biome_col := Color(0.38, 0.44, 0.58)
			if sec == 4:
				biome_col = Color(0.28, 0.66, 0.90)
			elif sec == 5:
				biome_col = Color(0.84, 0.40, 0.18)
			elif sec == 6:
				biome_col = Color(0.24, 0.74, 0.34)
			elif sec == 7:
				biome_col = Color(0.60, 0.50, 0.96)

			var btype: String = str(r["beat_type"])
			var is_boss := (btype == "climax" or btype == "miniboss")
			var is_waystone := DungeonData.WAYSTONE_ROOMS.has(rid)
			var is_guide_hub := (btype == "rest" and not is_waystone)
			var col := Color(biome_col.r * 0.42, biome_col.g * 0.42, biome_col.b * 0.45, 0.70)
			var border_c := Color(0.58, 0.62, 0.74, 0.52)

			var boss_beaten := is_boss and DungeonData.is_boss_room_defeated(rid)
			if boss_beaten:
				col = Color(0.20, 0.72, 0.42, 0.94)
				border_c = Color(0.56, 1.0, 0.68, 0.95)
			elif is_boss:
				col = Color(0.92, 0.22, 0.20, 0.95) if disc else Color(0.56, 0.16, 0.18, 0.80)
				border_c = Color(1.0, 0.58, 0.48, 0.88)
			elif is_waystone:
				col = Color(0.28, 0.86, 1.0, 0.94) if disc else Color(0.16, 0.46, 0.58, 0.76)
				border_c = Color(0.65, 0.98, 1.0, 0.88)
			elif is_guide_hub:
				col = Color(0.32, 0.72, 0.58, 0.90) if disc else Color(0.20, 0.42, 0.36, 0.68)
				border_c = Color(0.70, 0.96, 0.84, 0.82)
			elif disc:
				if bool(GameManager.cleared_rooms.get(rid, false)):
					col = Color(0.26, 0.74, 0.44, 0.92)
				else:
					col = Color(biome_col.r, biome_col.g, biome_col.b, 0.92)
				border_c = Color(0.96, 0.92, 0.78, 0.82)

			if rid == GameManager.current_room_id:
				border_c = UITheme.COL_GOLD

			draw_rect(rect, col, true)
			draw_rect(rect, border_c, false, 1.5 if rid == GameManager.current_room_id else 1.0)

			if is_waystone:
				var pts := PackedVector2Array([
					r_center + Vector2(0, -4), r_center + Vector2(4, 0),
					r_center + Vector2(0, 4), r_center + Vector2(-4, 0)
				])
				draw_colored_polygon(pts, Color(0.85, 1.0, 1.0))
			elif is_guide_hub:
				draw_circle(r_center, 3.0, Color(0.82, 1.0, 0.86))

			if is_boss:
				draw_circle(r_center, 4.0, UITheme.COL_GOLD)

			if rid == goal_room:
				draw_arc(r_center, 7.0, 0.0, TAU, 18, UITheme.COL_GOLD, 2.2)

		# 3. Draw Gold Lock Badges on locked doors
		for dspec: Dictionary in DungeonData.DOORS:
			var did: String = str(dspec["id"])
			if bool(GameManager.unlocked_doors.get(did, false)):
				continue
			if str(dspec.get("key", "")).is_empty() and not bool(dspec.get("mech", false)):
				continue
			var dgx := float(int(dspec["gx"]))
			var dgz := float(int(dspec["gz"]))
			var dp := Vector2(center.x + (dgx - cam_gx) * scale_px, center.y + ((dgz - 0.5) - cam_gz) * scale_px) if str(dspec["orient"]) == "H" else Vector2(center.x + ((dgx + 0.5) - cam_gx) * scale_px, center.y + (dgz - cam_gz) * scale_px)
			if dp.x < -8.0 or dp.x > size.x + 8.0 or dp.y < -8.0 or dp.y > size.y + 8.0:
				continue
			draw_circle(dp, 4.0, Color(0.05, 0.05, 0.08, 0.95))
			draw_rect(Rect2(dp.x - 2.6, dp.y - 1.5, 5.2, 4.0), UITheme.COL_GOLD, true)

		# 4. Circular Radar Hero Marker + Rotating 360° Camera Vision Cone
		var base_ang := atan2(facing.y, facing.x)
		var cone_half := deg_to_rad(34.0)
		var cone_r := 18.0
		var cone_pts := PackedVector2Array([center])
		for s in range(9):
			var a := lerpf(base_ang - cone_half, base_ang + cone_half, float(s) / 8.0)
			cone_pts.append(center + Vector2(cos(a), sin(a)) * cone_r)
		draw_colored_polygon(cone_pts, Color(1.0, 0.92, 0.45, 0.34))
		draw_circle(center, 8.5, Color(1.0, 0.88, 0.30, 0.24))
		draw_circle(center, 5.8, Color(0.05, 0.06, 0.10, 0.96))
		draw_circle(center, 4.4, Color(1.0, 0.93, 0.38))
		draw_circle(center, 2.0, Color.WHITE)
