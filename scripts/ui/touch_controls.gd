class_name TouchControls
extends Control

signal move_changed(vec: Vector2)
signal look_delta(delta_px: Vector2)
signal pause_requested
signal inventory_requested
signal map_requested

const STICK_RADIUS := 72.0
const KNOB_RADIUS := 30.0

var _stick_touch_idx: int = -1
var _stick_center: Vector2 = Vector2.ZERO
var _stick_knob_offset: Vector2 = Vector2.ZERO
var _look_touch_idx: int = -1
var _look_last_pos: Vector2 = Vector2.ZERO

var _stick_zone: Control
var _interact_btn: Button
var _block_held: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_touch_layout()
	_refresh_visibility()
	SaveManager.settings_changed.connect(_refresh_visibility)
	GameManager.interact_prompt_changed.connect(_on_prompt_changed)


func _refresh_visibility() -> void:
	visible = SaveManager.is_android_platform()
	if not visible:
		_reset_stick()


func _build_touch_layout() -> void:
	# Left virtual movement stick (bottom-left with safe 24px margin)
	_stick_zone = Control.new()
	_stick_zone.name = "VirtualStickZone"
	_stick_zone.anchor_left = 0.0
	_stick_zone.anchor_top = 1.0
	_stick_zone.anchor_right = 0.0
	_stick_zone.anchor_bottom = 1.0
	_stick_zone.offset_left = 24.0
	_stick_zone.offset_top = -216.0
	_stick_zone.offset_right = 216.0
	_stick_zone.offset_bottom = -24.0
	_stick_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stick_zone)

	# Bottom-right ergonomic combat arc
	var cluster := Control.new()
	cluster.name = "ActionCluster"
	cluster.anchor_left = 1.0
	cluster.anchor_top = 1.0
	cluster.anchor_right = 1.0
	cluster.anchor_bottom = 1.0
	cluster.offset_left = -356.0
	cluster.offset_top = -248.0
	cluster.offset_right = -14.0
	cluster.offset_bottom = -14.0
	cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cluster)

	_make_action_btn(cluster, "ATK", Vector2(226, 128), Vector2(100, 100), Color(0.82, 0.24, 0.18, 0.90), "attack_light", false)
	_make_action_btn(cluster, "HVY", Vector2(142, 152), Vector2(74, 74), Color(0.88, 0.46, 0.12, 0.88), "attack_heavy", false)
	_make_action_btn(cluster, "ROLL", Vector2(144, 72), Vector2(70, 70), Color(0.18, 0.58, 0.82, 0.88), "dodge", false)
	_make_action_btn(cluster, "GUARD", Vector2(64, 146), Vector2(70, 70), Color(0.30, 0.40, 0.72, 0.88), "block", true)
	_make_action_btn(cluster, "JUMP", Vector2(244, 48), Vector2(70, 70), Color(0.22, 0.70, 0.46, 0.88), "jump", false)
	_interact_btn = _make_action_btn(cluster, "USE", Vector2(146, 6), Vector2(74, 56), Color(0.86, 0.68, 0.20, 0.92), "interact", false)
	_make_action_btn(cluster, "HEAL", Vector2(64, 70), Vector2(66, 66), Color(0.78, 0.18, 0.34, 0.88), "use_potion", false)
	_make_action_btn(cluster, "SWAP", Vector2(64, 8), Vector2(66, 52), Color(0.34, 0.32, 0.48, 0.88), "swap_weapon", false)

	# Clean mid-right Skill Row (4 skills + Lock-On — no ULT clutter)
	_make_action_btn(cluster, "S1", Vector2(276, -48), Vector2(52, 44), Color(0.92, 0.64, 0.18, 0.88), "skill_1", false)
	_make_action_btn(cluster, "S2", Vector2(218, -48), Vector2(52, 44), Color(0.96, 0.36, 0.14, 0.88), "skill_2", false)
	_make_action_btn(cluster, "S3", Vector2(160, -48), Vector2(52, 44), Color(0.22, 0.78, 0.96, 0.88), "skill_3", false)
	_make_action_btn(cluster, "S4", Vector2(102, -48), Vector2(52, 44), Color(0.74, 0.32, 0.96, 0.88), "skill_4", false)
	_make_action_btn(cluster, "LOCK", Vector2(40, -48), Vector2(56, 44), Color(0.28, 0.66, 0.92, 0.88), "lock_on", false)

	# Clean 3-button Top Utility Bar (MAP, GEAR, PAUSE) placed left of Minimap
	var top_bar := HBoxContainer.new()
	top_bar.name = "TopUtilityBar"
	top_bar.anchor_left = 1.0
	top_bar.anchor_right = 1.0
	top_bar.offset_left = -402.0
	top_bar.offset_top = 14.0
	top_bar.offset_right = -194.0
	top_bar.offset_bottom = 60.0
	top_bar.alignment = BoxContainer.ALIGNMENT_END
	top_bar.add_theme_constant_override("separation", 8)
	add_child(top_bar)

	_make_top_util_btn(top_bar, "MAP", func() -> void: map_requested.emit())
	_make_top_util_btn(top_bar, "GEAR", func() -> void: inventory_requested.emit())
	_make_top_util_btn(top_bar, "PAUSE", func() -> void: pause_requested.emit())


func _make_top_util_btn(parent: HBoxContainer, label_txt: String, cb: Callable) -> void:
	var btn := Button.new()
	btn.text = label_txt
	btn.custom_minimum_size = Vector2(64, 44)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_stylebox_override("normal", UITheme.make_box(Color(0.11, 0.13, 0.21, 0.92), UITheme.COL_GOLD, 2, 8, 6))
	btn.add_theme_stylebox_override("pressed", UITheme.make_box(Color(0.26, 0.22, 0.12, 0.96), Color.WHITE, 2, 8, 6))
	btn.pressed.connect(cb)
	parent.add_child(btn)


func _make_action_btn(parent: Control, label_text: String, pos: Vector2, sz: Vector2, col: Color, action_name: String, hold_mode: bool) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.position = pos
	btn.size = sz
	btn.focus_mode = Control.FOCUS_NONE
	var sb := UITheme.make_box(col, Color(0.98, 0.88, 0.64, 0.82), 2, int(minf(sz.x, sz.y) * 0.5), 4)
	var sb_p := UITheme.make_box(col.lightened(0.25), Color.WHITE, 2, int(minf(sz.x, sz.y) * 0.5), 4)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_font_size_override("font_size", 14)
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
	return btn


func _on_prompt_changed(text: String) -> void:
	if _interact_btn:
		_interact_btn.modulate = Color(1.18, 1.10, 0.86, 1.0) if not text.is_empty() else Color(0.72, 0.72, 0.72, 0.58)


func _input(event: InputEvent) -> void:
	if not visible or get_tree().paused:
		return
	var vp_size := get_viewport_rect().size
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			if st.position.x < vp_size.x * 0.42 and st.position.y > vp_size.y * 0.35 and _stick_touch_idx == -1:
				_stick_touch_idx = st.index
				_stick_center = st.position
				_stick_knob_offset = Vector2.ZERO
				queue_redraw()
			elif st.position.x >= vp_size.x * 0.42 and st.position.y < vp_size.y * 0.60 and _look_touch_idx == -1:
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
			look_delta.emit(d * 1.45)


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
	draw_circle(base_pos, STICK_RADIUS, Color(0.10, 0.12, 0.18, 0.54))
	draw_arc(base_pos, STICK_RADIUS, 0.0, TAU, 36, Color(0.92, 0.76, 0.36, 0.75), 2.8)
	draw_circle(base_pos + _stick_knob_offset, KNOB_RADIUS, Color(0.96, 0.82, 0.42, 0.86))
