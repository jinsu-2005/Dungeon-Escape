class_name TouchControls
extends Control

signal move_changed(vec: Vector2)
signal look_delta(delta_px: Vector2)
signal pause_requested
signal inventory_requested
signal map_requested
signal quests_requested

const STICK_RADIUS := 74.0
const KNOB_RADIUS := 30.0

var _stick_touch_idx: int = -1
var _stick_center: Vector2 = Vector2.ZERO
var _stick_knob_offset: Vector2 = Vector2.ZERO
var _look_touch_idx: int = -1
var _look_last_pos: Vector2 = Vector2.ZERO

var _stick_zone: Control
var _interact_btn: Button
var _heal_count_lbl: Label
var _quest_badge_panel: PanelContainer
var _quest_badge_lbl: Label
var _skill_buttons: Array[Button] = []
var _skill_cd_labels: Array[Label] = []
var _interactive_controls: Array[Control] = []
var _block_held: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_touch_layout()
	_refresh_visibility()
	_refresh_badges()
	SaveManager.settings_changed.connect(_refresh_visibility)
	GameManager.interact_prompt_changed.connect(_on_prompt_changed)
	GameManager.inventory_changed.connect(_refresh_badges)
	GameManager.quests_updated.connect(_refresh_badges)
	GameManager.skills_updated.connect(_refresh_skill_buttons)
	GameManager.stats_changed.connect(_refresh_skill_buttons)


func _refresh_visibility() -> void:
	visible = SaveManager.is_android_platform()
	if not visible:
		_reset_stick()


func _build_touch_layout() -> void:
	# Left virtual movement stick (auto-sprints past 75% tilt!)
	_stick_zone = Control.new()
	_stick_zone.name = "VirtualStickZone"
	_stick_zone.anchor_left = 0.0
	_stick_zone.anchor_top = 1.0
	_stick_zone.anchor_right = 0.0
	_stick_zone.anchor_bottom = 1.0
	_stick_zone.offset_left = 26.0
	_stick_zone.offset_top = -222.0
	_stick_zone.offset_right = 222.0
	_stick_zone.offset_bottom = -26.0
	_stick_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stick_zone)

	# Bottom-right Genshin-style icon-only ergonomic combat arc
	var cluster := Control.new()
	cluster.name = "ActionCluster"
	cluster.anchor_left = 1.0
	cluster.anchor_top = 1.0
	cluster.anchor_right = 1.0
	cluster.anchor_bottom = 1.0
	cluster.offset_left = -362.0
	cluster.offset_top = -256.0
	cluster.offset_right = -14.0
	cluster.offset_bottom = -14.0
	cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cluster)

	# Primary Attack (large anchor button)
	_make_icon_action_btn(cluster, "act_attack", Vector2(236, 134), Vector2(98, 98), Color(0.80, 0.22, 0.18, 0.92), "attack_light", false, 52)
	# Curved arc around Attack: Heavy, Dodge, Guard, Jump
	_make_icon_action_btn(cluster, "act_heavy", Vector2(150, 158), Vector2(72, 72), Color(0.86, 0.44, 0.12, 0.90), "attack_heavy", false, 38)
	_make_icon_action_btn(cluster, "act_dodge", Vector2(152, 78), Vector2(68, 68), Color(0.16, 0.56, 0.82, 0.90), "dodge", false, 36)
	_make_icon_action_btn(cluster, "act_block", Vector2(72, 154), Vector2(68, 68), Color(0.28, 0.42, 0.78, 0.90), "block", true, 36)
	_make_icon_action_btn(cluster, "act_jump", Vector2(252, 52), Vector2(68, 68), Color(0.18, 0.68, 0.44, 0.90), "jump", false, 36)

	# Interact / Use (glows gold when near a chest, door, shrine, or NPC!)
	_interact_btn = _make_icon_action_btn(cluster, "act_use", Vector2(154, 6), Vector2(66, 60), Color(0.88, 0.68, 0.18, 0.94), "interact", false, 34)
	_interact_btn.modulate = Color(0.70, 0.70, 0.74, 0.52)

	# Heal Potion button with small numeric count badge (x3)
	var heal_btn := _make_icon_action_btn(cluster, "potion_health", Vector2(72, 78), Vector2(66, 66), Color(0.74, 0.16, 0.30, 0.92), "use_potion", false, 36)
	_heal_count_lbl = Label.new()
	_heal_count_lbl.text = "3"
	_heal_count_lbl.anchor_left = 1.0
	_heal_count_lbl.anchor_top = 1.0
	_heal_count_lbl.anchor_right = 1.0
	_heal_count_lbl.anchor_bottom = 1.0
	_heal_count_lbl.offset_left = -24.0
	_heal_count_lbl.offset_top = -22.0
	_heal_count_lbl.offset_right = -4.0
	_heal_count_lbl.offset_bottom = -2.0
	_heal_count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_heal_count_lbl.add_theme_font_size_override("font_size", 14)
	_heal_count_lbl.add_theme_color_override("font_color", Color.WHITE)
	_heal_count_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.08, 0.98))
	_heal_count_lbl.add_theme_constant_override("outline_size", 4)
	_heal_count_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heal_btn.add_child(_heal_count_lbl)

	# Weapon quick-swap icon
	_make_icon_action_btn(cluster, "act_swap", Vector2(76, 10), Vector2(58, 54), Color(0.30, 0.32, 0.46, 0.90), "swap_weapon", false, 30)

	# 4 Skill Icon Row + Lock-On Icon above combat cluster
	var skill_specs: Array = [
		["skill_spin", Vector2(280, -52), Color(0.90, 0.62, 0.16, 0.90), "skill_1"],
		["skill_fireball", Vector2(222, -52), Color(0.92, 0.32, 0.12, 0.90), "skill_2"],
		["skill_aegis", Vector2(164, -52), Color(0.18, 0.72, 0.92, 0.90), "skill_3"],
		["skill_dash", Vector2(106, -52), Color(0.70, 0.28, 0.94, 0.90), "skill_4"],
	]
	for sp in skill_specs:
		var sbtn := _make_icon_action_btn(cluster, str(sp[0]), sp[1] as Vector2, Vector2(52, 52), sp[2] as Color, str(sp[3]), false, 30)
		var cdl := Label.new()
		cdl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cdl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cdl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cdl.add_theme_font_size_override("font_size", 14)
		cdl.add_theme_color_override("font_color", Color.WHITE)
		cdl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.05, 0.98))
		cdl.add_theme_constant_override("outline_size", 5)
		cdl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sbtn.add_child(cdl)
		_skill_buttons.append(sbtn)
		_skill_cd_labels.append(cdl)

	_make_icon_action_btn(cluster, "act_lock", Vector2(46, -52), Vector2(52, 52), Color(0.24, 0.54, 0.84, 0.90), "lock_on", false, 28)

	# Clean 4-icon Top Utility Bar (MAP, GEAR, QUESTS w/ Badge, PAUSE) left of Minimap
	var top_bar := HBoxContainer.new()
	top_bar.name = "TopUtilityBar"
	top_bar.anchor_left = 1.0
	top_bar.anchor_right = 1.0
	top_bar.offset_left = -434.0
	top_bar.offset_top = 12.0
	top_bar.offset_right = -194.0
	top_bar.offset_bottom = 62.0
	top_bar.alignment = BoxContainer.ALIGNMENT_END
	top_bar.add_theme_constant_override("separation", 8)
	add_child(top_bar)

	_make_top_icon_btn(top_bar, "hud_map", "MapBtn", func() -> void: map_requested.emit())
	_make_top_icon_btn(top_bar, "hud_gear", "GearBtn", func() -> void: inventory_requested.emit())
	var qbtn := _make_top_icon_btn(top_bar, "hud_quest", "QuestBtn", func() -> void: quests_requested.emit())
	_make_top_icon_btn(top_bar, "hud_pause", "PauseBtn", func() -> void: pause_requested.emit())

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
	btn.custom_minimum_size = Vector2(52, 48)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_stylebox_override("normal", UITheme.make_box(Color(0.10, 0.12, 0.20, 0.92), UITheme.COL_GOLD, 2, 12, 4))
	btn.add_theme_stylebox_override("hover", UITheme.make_box(Color(0.16, 0.18, 0.28, 0.94), UITheme.COL_GOLD, 2, 12, 4))
	btn.add_theme_stylebox_override("pressed", UITheme.make_box(Color(0.28, 0.22, 0.10, 0.96), Color.WHITE, 2, 12, 4))
	btn.pressed.connect(cb)
	var ic := IconRegistry.make_icon_rect(icon_id, Vector2(28, 28))
	ic.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	ic.offset_left = -14.0
	ic.offset_top = -14.0
	ic.offset_right = 14.0
	ic.offset_bottom = 14.0
	btn.add_child(ic)
	parent.add_child(btn)
	_interactive_controls.append(btn)
	return btn


func _make_icon_action_btn(parent: Control, icon_id: String, pos: Vector2, sz: Vector2, col: Color, action_name: String, hold_mode: bool, icon_px: int = 34) -> Button:
	var btn := Button.new()
	btn.position = pos
	btn.size = sz
	btn.focus_mode = Control.FOCUS_NONE
	var rad := int(minf(sz.x, sz.y) * 0.5)
	var sb := UITheme.make_box(col, Color(0.98, 0.88, 0.64, 0.85), 2, rad, 4)
	var sb_p := UITheme.make_box(col.lightened(0.28), Color.WHITE, 2, rad, 4)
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
	if hold_mode:
		btn.button_down.connect(func() -> void:
			_block_held = true
			Input.action_press(action_name)
		)
		btn.button_up.connect(func() -> void:
			_block_held = false
			Input.action_release(action_name)
		)
	else:
		btn.button_down.connect(func() -> void:
			Input.action_press(action_name)
		)
		btn.button_up.connect(func() -> void:
			Input.action_release(action_name)
		)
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
			_skill_buttons[i].modulate = Color(0.52, 0.52, 0.60, 0.78)
		elif GameManager.player_mana < cost:
			_skill_cd_labels[i].text = ""
			_skill_buttons[i].modulate = Color(0.70, 0.70, 0.78, 0.80)
		else:
			_skill_cd_labels[i].text = ""
			_skill_buttons[i].modulate = Color.WHITE


func _on_prompt_changed(text: String) -> void:
	if _interact_btn:
		_interact_btn.modulate = Color(1.22, 1.14, 0.82, 1.0) if not text.is_empty() else Color(0.70, 0.70, 0.74, 0.52)


func _is_point_on_button(pt: Vector2) -> bool:
	for ctrl: Control in _interactive_controls:
		if is_instance_valid(ctrl) and ctrl.is_visible_in_tree():
			if ctrl.get_global_rect().grow(6.0).has_point(pt):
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
			# Left lower quadrant activates floating joystick
			if st.position.x < vp_size.x * 0.40 and st.position.y > vp_size.y * 0.32 and _stick_touch_idx == -1:
				_stick_touch_idx = st.index
				_stick_center = st.position
				_stick_knob_offset = Vector2.ZERO
				queue_redraw()
			# Full-screen camera drag anywhere else not covered by a button!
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
			var diff := sd.position - _stick_center
			if diff.length() > STICK_RADIUS:
				diff = diff.normalized() * STICK_RADIUS
			_stick_knob_offset = diff
			move_changed.emit(diff / STICK_RADIUS)
			queue_redraw()
		elif sd.index == _look_touch_idx:
			var d := sd.position - _look_last_pos
			_look_last_pos = sd.position
			look_delta.emit(d * 1.60)


func _reset_stick() -> void:
	_stick_touch_idx = -1
	_stick_knob_offset = Vector2.ZERO
	move_changed.emit(Vector2.ZERO)
	if _block_held:
		_block_held = false
		Input.action_release("block")
	queue_redraw()


func _draw() -> void:
	if not visible:
		return
	var base_pos := _stick_center if _stick_touch_idx != -1 else (_stick_zone.global_position + _stick_zone.size * 0.5)
	var sprinting := _stick_knob_offset.length() > STICK_RADIUS * 0.75
	draw_circle(base_pos, STICK_RADIUS, Color(0.08, 0.10, 0.16, 0.48))
	draw_arc(base_pos, STICK_RADIUS, 0.0, TAU, 36, Color(1.0, 0.86, 0.36, 0.92) if sprinting else Color(0.88, 0.76, 0.44, 0.72), 3.0 if sprinting else 2.4)
	draw_circle(base_pos + _stick_knob_offset, KNOB_RADIUS, Color(1.0, 0.88, 0.44, 0.92) if sprinting else Color(0.92, 0.82, 0.52, 0.82))
