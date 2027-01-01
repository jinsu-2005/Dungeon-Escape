class_name TouchControls
extends Control

signal move_changed(vec: Vector2)
signal look_delta(delta_px: Vector2)
signal attack_pressed
signal pause_requested
signal inventory_requested
signal map_requested
signal quests_requested

const STICK_RADIUS := 74.0
const KNOB_RADIUS := 28.0

var _stick_touch_idx: int = -1
var _stick_center: Vector2 = Vector2.ZERO
var _stick_knob_offset: Vector2 = Vector2.ZERO
var _look_touch_idx: int = -1
var _look_last_pos: Vector2 = Vector2.ZERO

var _stick_zone: Control
var _action_cluster: Control
var _top_bar: HBoxContainer
var _map_top_btn: Button
var _heal_count_lbl: Label
var _quest_badge_panel: PanelContainer
var _quest_badge_lbl: Label
var _skill_buttons: Array[Button] = []
var _skill_cd_labels: Array[Label] = []
var _interactive_controls: Array[Control] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_touch_layout()
	_refresh_visibility()
	_refresh_badges()
	SaveManager.settings_changed.connect(_refresh_visibility)
	GameManager.inventory_changed.connect(_refresh_badges)
	GameManager.quests_updated.connect(_refresh_badges)
	GameManager.skills_updated.connect(_refresh_skill_buttons)
	GameManager.stats_changed.connect(_refresh_skill_buttons)


func _get_control_scale() -> float:
	if is_instance_valid(SaveManager):
		return clampf(SaveManager.android_control_scale, 0.85, 1.50)
	return 1.22


func _get_stick_radius() -> float:
	return STICK_RADIUS * clampf(_get_control_scale(), 0.85, 1.38)


func _get_knob_radius() -> float:
	return KNOB_RADIUS * clampf(_get_control_scale(), 0.85, 1.38)


func _refresh_visibility() -> void:
	visible = SaveManager.is_android_platform()
	var is_campaign := (GameManager.game_mode == "campaign")
	var sc := _get_control_scale()
	if _action_cluster != null:
		_action_cluster.pivot_offset = Vector2(346.0, 250.0)
		_action_cluster.scale = Vector2.ONE * sc
	if _stick_zone != null:
		var zsz := 192.0 * clampf(sc, 0.85, 1.35)
		_stick_zone.offset_left = 26.0
		_stick_zone.offset_bottom = -24.0
		_stick_zone.offset_right = 26.0 + zsz
		_stick_zone.offset_top = -(24.0 + zsz)
	if _map_top_btn != null:
		_map_top_btn.visible = is_campaign
	if _top_bar != null:
		var top_sc := clampf(0.90 + sc * 0.12, 0.96, 1.14)
		_top_bar.scale = Vector2.ONE * top_sc
		# Shift top utility bar cleanly right when Minimap is hidden in Boss Rush / Endless Abyss
		_top_bar.offset_right = -194.0 if is_campaign else -18.0
		_top_bar.offset_left = -434.0 if is_campaign else -258.0
		_top_bar.pivot_offset = Vector2(240.0, 0.0)
	queue_redraw()
	if not visible:
		_reset_stick()


func _build_touch_layout() -> void:
	# Left virtual movement stick (translucent glass ring, auto-sprints past 75% tilt!)
	_stick_zone = Control.new()
	_stick_zone.name = "VirtualStickZone"
	_stick_zone.anchor_left = 0.0
	_stick_zone.anchor_top = 1.0
	_stick_zone.anchor_right = 0.0
	_stick_zone.anchor_bottom = 1.0
	_stick_zone.offset_left = 30.0
	_stick_zone.offset_top = -222.0
	_stick_zone.offset_right = 222.0
	_stick_zone.offset_bottom = -30.0
	_stick_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stick_zone)

	# Bottom-right PRO 7-BUTTON semi-transparent ergonomic ARPG combat arc
	# (Large Attack + Medium Jump + 4 Arc Abilities + Quick Heal — scales cleanly via android_control_scale!)
	_action_cluster = Control.new()
	_action_cluster.name = "ActionCluster"
	_action_cluster.anchor_left = 1.0
	_action_cluster.anchor_top = 1.0
	_action_cluster.anchor_right = 1.0
	_action_cluster.anchor_bottom = 1.0
	_action_cluster.offset_left = -362.0
	_action_cluster.offset_top = -266.0
	_action_cluster.offset_right = -16.0
	_action_cluster.offset_bottom = -16.0
	_action_cluster.custom_minimum_size = Vector2(346.0, 250.0)
	_action_cluster.pivot_offset = Vector2(346.0, 250.0)
	_action_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_action_cluster)
	var cluster := _action_cluster

	# 1. Large Primary Attack Button (106x106, dedicated signal — NEVER triggered by screen drag!)
	var atk_btn := _make_glass_btn(
		cluster, "AttackBtn", "act_attack", Vector2(232, 134), Vector2(106, 106),
		Color(0.28, 0.07, 0.09, 0.58), Color(1.0, 0.56, 0.36, 0.90), 54
	)
	atk_btn.button_down.connect(func() -> void:
		attack_pressed.emit()
	)

	# 2. Medium Jump Button (74x74, cleanly positioned above-right of Attack)
	var jmp_btn := _make_glass_btn(
		cluster, "JumpBtn", "act_jump", Vector2(258, 42), Vector2(74, 74),
		Color(0.06, 0.22, 0.16, 0.54), Color(0.42, 0.96, 0.68, 0.86), 38
	)
	jmp_btn.button_down.connect(func() -> void: Input.action_press("jump"))
	jmp_btn.button_up.connect(func() -> void: Input.action_release("jump"))

	# 3-6. 4 Sleek Transparent Ability Buttons in a smooth ergonomic thumb arc (64x64 each)
	var skill_specs: Array = [
		["Skill1Btn", "skill_spin", Vector2(162, 178), Color(0.20, 0.14, 0.05, 0.54), Color(1.0, 0.80, 0.28, 0.88), "skill_1"],
		["Skill2Btn", "skill_fireball", Vector2(142, 108), Color(0.24, 0.09, 0.05, 0.54), Color(1.0, 0.44, 0.18, 0.88), "skill_2"],
		["Skill3Btn", "skill_aegis", Vector2(174, 42), Color(0.05, 0.18, 0.24, 0.54), Color(0.36, 0.92, 1.0, 0.88), "skill_3"],
		["Skill4Btn", "skill_dash", Vector2(96, 46), Color(0.18, 0.07, 0.24, 0.54), Color(0.82, 0.44, 1.0, 0.88), "skill_4"],
	]
	for sp in skill_specs:
		var sbtn := _make_glass_btn(
			cluster, str(sp[0]), str(sp[1]), sp[2] as Vector2, Vector2(64, 64),
			sp[3] as Color, sp[4] as Color, 34
		)
		var act_name: String = str(sp[5])
		sbtn.button_down.connect(func() -> void: Input.action_press(act_name))
		sbtn.button_up.connect(func() -> void: Input.action_release(act_name))
		var cdl := Label.new()
		cdl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cdl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cdl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cdl.add_theme_font_size_override("font_size", 18)
		cdl.add_theme_color_override("font_color", Color.WHITE)
		cdl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.05, 0.98))
		cdl.add_theme_constant_override("outline_size", 5)
		cdl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sbtn.add_child(cdl)
		_skill_buttons.append(sbtn)
		_skill_cd_labels.append(cdl)

	# 7. Quick Health Potion Button (60x60, tucked lower-left of arc with crisp count badge)
	var heal_btn := _make_glass_btn(
		cluster, "HealBtn", "potion_health", Vector2(76, 178), Vector2(60, 60),
		Color(0.24, 0.06, 0.12, 0.54), Color(1.0, 0.40, 0.56, 0.86), 32
	)
	heal_btn.button_down.connect(func() -> void: Input.action_press("use_potion"))
	heal_btn.button_up.connect(func() -> void: Input.action_release("use_potion"))
	_heal_count_lbl = Label.new()
	_heal_count_lbl.text = "3"
	_heal_count_lbl.anchor_left = 1.0
	_heal_count_lbl.anchor_top = 1.0
	_heal_count_lbl.anchor_right = 1.0
	_heal_count_lbl.anchor_bottom = 1.0
	_heal_count_lbl.offset_left = -24.0
	_heal_count_lbl.offset_top = -22.0
	_heal_count_lbl.offset_right = -3.0
	_heal_count_lbl.offset_bottom = -1.0
	_heal_count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_heal_count_lbl.add_theme_font_size_override("font_size", 14)
	_heal_count_lbl.add_theme_color_override("font_color", Color.WHITE)
	_heal_count_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.08, 0.98))
	_heal_count_lbl.add_theme_constant_override("outline_size", 4)
	_heal_count_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heal_btn.add_child(_heal_count_lbl)

	# Sleek Semi-Transparent Top Utility Bar (MAP, GEAR, QUESTS w/ Badge, PAUSE)
	_top_bar = HBoxContainer.new()
	_top_bar.name = "TopUtilityBar"
	_top_bar.anchor_left = 1.0
	_top_bar.anchor_right = 1.0
	_top_bar.offset_left = -434.0
	_top_bar.offset_top = 12.0
	_top_bar.offset_right = -194.0
	_top_bar.offset_bottom = 62.0
	_top_bar.alignment = BoxContainer.ALIGNMENT_END
	_top_bar.add_theme_constant_override("separation", 8)
	add_child(_top_bar)

	_map_top_btn = _make_top_icon_btn(_top_bar, "hud_map", "MapBtn", func() -> void: map_requested.emit())
	_make_top_icon_btn(_top_bar, "hud_gear", "GearBtn", func() -> void: inventory_requested.emit())
	var qbtn := _make_top_icon_btn(_top_bar, "hud_quest", "QuestBtn", func() -> void: quests_requested.emit())
	_make_top_icon_btn(_top_bar, "hud_pause", "PauseBtn", func() -> void: pause_requested.emit())

	# Pulsing Gold Completion Badge on Quest Button
	_quest_badge_panel = PanelContainer.new()
	_quest_badge_panel.name = "QuestBadge"
	_quest_badge_panel.anchor_left = 1.0
	_quest_badge_panel.anchor_top = 0.0
	_quest_badge_panel.anchor_right = 1.0
	_quest_badge_panel.anchor_bottom = 0.0
	_quest_badge_panel.offset_left = -18.0
	_quest_badge_panel.offset_top = -5.0
	_quest_badge_panel.offset_right = 4.0
	_quest_badge_panel.offset_bottom = 17.0
	_quest_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest_badge_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(1.0, 0.72, 0.12, 0.98), Color.WHITE, 2, 11, 1))
	_quest_badge_panel.visible = false
	qbtn.add_child(_quest_badge_panel)

	_quest_badge_lbl = Label.new()
	_quest_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quest_badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_quest_badge_lbl.add_theme_font_size_override("font_size", 12)
	_quest_badge_lbl.add_theme_color_override("font_color", Color(0.10, 0.06, 0.02))
	_quest_badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest_badge_panel.add_child(_quest_badge_lbl)


func _make_top_icon_btn(parent: HBoxContainer, icon_id: String, btn_name: String, cb: Callable) -> Button:
	var btn := Button.new()
	btn.name = btn_name
	btn.custom_minimum_size = Vector2(50, 50)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_stylebox_override("normal", UITheme.make_box(Color(0.08, 0.10, 0.16, 0.62), Color(0.95, 0.80, 0.42, 0.80), 2, 14, 4))
	btn.add_theme_stylebox_override("hover", UITheme.make_box(Color(0.14, 0.16, 0.24, 0.74), UITheme.COL_GOLD, 2, 14, 4))
	btn.add_theme_stylebox_override("pressed", UITheme.make_box(Color(0.28, 0.22, 0.10, 0.85), Color.WHITE, 2, 14, 4))
	btn.pressed.connect(cb)
	var ic := IconRegistry.make_icon_rect(icon_id, Vector2(26, 26))
	ic.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	ic.offset_left = -13.0
	ic.offset_top = -13.0
	ic.offset_right = 13.0
	ic.offset_bottom = 13.0
	btn.add_child(ic)
	parent.add_child(btn)
	_interactive_controls.append(btn)
	return btn


func _make_glass_btn(parent: Control, btn_name: String, icon_id: String, pos: Vector2, sz: Vector2, bg_col: Color, rim_col: Color, icon_px: int) -> Button:
	var btn := Button.new()
	btn.name = btn_name
	btn.position = pos
	btn.size = sz
	btn.focus_mode = Control.FOCUS_NONE
	var rad := int(minf(sz.x, sz.y) * 0.5)
	var sb := UITheme.make_box(bg_col, rim_col, 2, rad, 4)
	var sb_p := UITheme.make_box(Color(bg_col.r + 0.18, bg_col.g + 0.18, bg_col.b + 0.18, minf(0.88, bg_col.a + 0.26)), Color.WHITE, 3, rad, 4)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb_p)
	var ic := IconRegistry.make_icon_rect(icon_id, Vector2(icon_px, icon_px))
	ic.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	var half := float(icon_px) * 0.5
	ic.offset_left = -half
	ic.offset_top = -half
	ic.offset_right = half
	ic.offset_bottom = half
	btn.add_child(ic)
	parent.add_child(btn)
	_interactive_controls.append(btn)
	return btn


func _refresh_badges() -> void:
	if _heal_count_lbl != null:
		_heal_count_lbl.text = str(int(GameManager.consumables.get("health_potion", 0)))
	if _quest_badge_panel != null and _quest_badge_lbl != null:
		var claimable := GameManager.quests.get_claimable_count()
		_quest_badge_panel.visible = claimable > 0
		_quest_badge_lbl.text = str(claimable)


func _refresh_skill_buttons() -> void:
	for i in _skill_buttons.size():
		var cd: float = GameManager.skill_cooldowns[i]
		var cost: float = GameManager.SKILL_MANA_COSTS[i]
		if cd > 0.05:
			_skill_cd_labels[i].text = "%.0f" % ceilf(cd)
			_skill_buttons[i].modulate = Color(0.45, 0.45, 0.55, 0.72)
		elif GameManager.player_mana < cost:
			_skill_cd_labels[i].text = ""
			_skill_buttons[i].modulate = Color(0.66, 0.66, 0.74, 0.75)
		else:
			_skill_cd_labels[i].text = ""
			_skill_buttons[i].modulate = Color.WHITE


func _is_point_on_button(pt: Vector2) -> bool:
	for ctrl: Control in _interactive_controls:
		if is_instance_valid(ctrl) and ctrl.is_visible_in_tree():
			if ctrl.get_global_rect().grow(8.0).has_point(pt):
				return true
	return false


func _input(event: InputEvent) -> void:
	if not visible or get_tree().paused:
		return
	var vp_size := get_viewport_rect().size
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			if _is_point_on_button(st.position):
				return
			# Left lower zone activates smooth floating thumbstick
			if st.position.x < vp_size.x * 0.38 and st.position.y > vp_size.y * 0.34 and _stick_touch_idx == -1:
				_stick_touch_idx = st.index
				_stick_center = st.position
				_stick_knob_offset = Vector2.ZERO
				queue_redraw()
			# Smooth 360-degree camera drag anywhere else on open screen (NEVER triggers attack!)
			elif _look_touch_idx == -1:
				_look_touch_idx = st.index
				_look_last_pos = st.position
		else:
			if st.index == _stick_touch_idx:
				_reset_stick()
			elif st.index == _look_touch_idx:
				_look_touch_idx = -1
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _stick_touch_idx:
			var s_rad := _get_stick_radius()
			var diff := sd.position - _stick_center
			if diff.length() > s_rad:
				diff = diff.normalized() * s_rad
			_stick_knob_offset = diff
			move_changed.emit(diff / s_rad)
			queue_redraw()
		elif sd.index == _look_touch_idx:
			var d := sd.position - _look_last_pos
			_look_last_pos = sd.position
			if d.length() >= 0.75:
				look_delta.emit(d * 1.85)


func _reset_stick() -> void:
	_stick_touch_idx = -1
	_stick_knob_offset = Vector2.ZERO
	move_changed.emit(Vector2.ZERO)
	queue_redraw()


func _draw() -> void:
	if not visible:
		return
	var s_rad := _get_stick_radius()
	var k_rad := _get_knob_radius()
	var base_pos := _stick_center if _stick_touch_idx != -1 else (_stick_zone.global_position + _stick_zone.size * 0.5)
	var active := (_stick_touch_idx != -1)
	var sprinting := _stick_knob_offset.length() > s_rad * 0.75
	draw_circle(base_pos, s_rad, Color(0.06, 0.08, 0.14, 0.42 if active else 0.28))
	draw_arc(base_pos, s_rad, 0.0, TAU, 36, Color(1.0, 0.86, 0.36, 0.86) if sprinting else Color(0.92, 0.86, 0.72, 0.56 if active else 0.40), 2.8 if sprinting else 2.0)
	draw_circle(base_pos + _stick_knob_offset, k_rad, Color(1.0, 0.88, 0.44, 0.85) if sprinting else Color(0.95, 0.90, 0.78, 0.68 if active else 0.50))
