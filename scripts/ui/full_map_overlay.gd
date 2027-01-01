class_name FullMapOverlay
extends CanvasLayer

signal closed

var backdrop: ColorRect
var main_panel: PanelContainer
var _title_box: Control
var _title_lbl: Label
var _guide_label: Label
var _hover_label: Label
var _legend_label: Label
var _map_canvas: FullDungeonMapCanvas
var _close_btn: Button
var _zoom_in_btn: Button
var _zoom_out_btn: Button
var _recenter_btn: Button
var teleport_mode: bool = false


func _ready() -> void:
	layer = 24
	process_mode = Node.PROCESS_MODE_ALWAYS

	var root := Control.new()
	root.name = "FullMapRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UITheme.build_theme()
	add_child(root)

	backdrop = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.025, 0.05, 0.86)
	backdrop.visible = false
	root.add_child(backdrop)

	main_panel = PanelContainer.new()
	main_panel.anchor_left = 0.02 if SaveManager.is_android_platform() else 0.04
	main_panel.anchor_top = 0.02 if SaveManager.is_android_platform() else 0.04
	main_panel.anchor_right = 0.98 if SaveManager.is_android_platform() else 0.96
	main_panel.anchor_bottom = 0.98 if SaveManager.is_android_platform() else 0.96
	main_panel.visible = false
	main_panel.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_PANEL, UITheme.COL_GOLD, 2, 12, 10))
	root.add_child(main_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	main_panel.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	vb.add_child(hdr)

	_title_box = UITheme.make_gradient_header("DUNGEON MAP", Color(0.14, 0.17, 0.28, 0.96), Color(0.09, 0.11, 0.18, 0.96), UITheme.COL_GOLD)
	_title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(_title_box)
	var t_labels := _title_box.find_children("*", "Label", true, false)
	if not t_labels.is_empty():
		_title_lbl = t_labels[0] as Label

	_close_btn = Button.new()
	_close_btn.name = "CloseMapBtn"
	_close_btn.text = "Close" if SaveManager.is_android_platform() else "Close [M / Esc]"
	_close_btn.custom_minimum_size = Vector2(128 if SaveManager.is_android_platform() else 152, UITheme.btn_h(44))
	_close_btn.add_theme_font_size_override("font_size", UITheme.fs(15))
	_close_btn.pressed.connect(close_map)
	hdr.add_child(_close_btn)

	var info_row := HBoxContainer.new()
	info_row.add_theme_constant_override("separation", 12)
	vb.add_child(info_row)

	_guide_label = Label.new()
	_guide_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_guide_label.add_theme_font_size_override("font_size", UITheme.fs(15))
	_guide_label.add_theme_color_override("font_color", UITheme.COL_GOLD)
	info_row.add_child(_guide_label)

	_hover_label = Label.new()
	_hover_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hover_label.add_theme_font_size_override("font_size", UITheme.fs(14))
	_hover_label.add_theme_color_override("font_color", UITheme.COL_ARCANE)
	info_row.add_child(_hover_label)

	var map_frame := PanelContainer.new()
	map_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.038, 0.045, 0.078, 0.98), UITheme.COL_BORDER_DIM, 2, 8, 4))
	vb.add_child(map_frame)

	var frame_layer := Control.new()
	frame_layer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame_layer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame_layer.clip_contents = true
	map_frame.add_child(frame_layer)

	_map_canvas = FullDungeonMapCanvas.new()
	_map_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_canvas.clip_contents = true
	_map_canvas.room_hovered.connect(_on_room_hovered)
	_map_canvas.shrine_clicked.connect(_on_shrine_clicked)
	frame_layer.add_child(_map_canvas)

	# Floating Touch & Mouse Zoom Controls (+ / - / Center) in bottom-right of map frame
	var zbar := HBoxContainer.new()
	zbar.name = "MapZoomControls"
	zbar.anchor_left = 1.0
	zbar.anchor_top = 1.0
	zbar.anchor_right = 1.0
	zbar.anchor_bottom = 1.0
	var bsz := 52.0 if SaveManager.is_android_platform() else 42.0
	zbar.offset_left = -(bsz * 3.0 + 28.0)
	zbar.offset_top = -(bsz + 12.0)
	zbar.offset_right = -10.0
	zbar.offset_bottom = -10.0
	zbar.add_theme_constant_override("separation", 6)
	frame_layer.add_child(zbar)

	_zoom_out_btn = _make_zoom_btn("-", bsz)
	_zoom_out_btn.pressed.connect(func() -> void: _map_canvas.zoom_by(0.78))
	zbar.add_child(_zoom_out_btn)

	_recenter_btn = _make_zoom_btn("◎", bsz)
	_recenter_btn.tooltip_text = "Center on Hero"
	_recenter_btn.pressed.connect(func() -> void:
		_map_canvas.reset_view_to_player(1.75 if SaveManager.is_android_platform() else 1.12)
	)
	zbar.add_child(_recenter_btn)

	_zoom_in_btn = _make_zoom_btn("+", bsz)
	_zoom_in_btn.pressed.connect(func() -> void: _map_canvas.zoom_by(1.28))
	zbar.add_child(_zoom_in_btn)

	_legend_label = Label.new()
	_legend_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_legend_label.add_theme_font_size_override("font_size", UITheme.fs(13))
	_legend_label.add_theme_color_override("font_color", UITheme.COL_TEXT_SUB)
	_legend_label.text = "Circle: You  •  Cyan: Shrine  •  Mint: Guide  •  Gold Lock: Locked  •  Crown: Boss  •  Green: Cleared"
	vb.add_child(_legend_label)

	SaveManager.settings_changed.connect(_refresh_text_sizes)


func _make_zoom_btn(txt: String, bsz: float) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(bsz, bsz)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", UITheme.fs(20))
	b.add_theme_color_override("font_color", UITheme.COL_GOLD)
	b.add_theme_stylebox_override("normal", UITheme.make_box(Color(0.08, 0.10, 0.17, 0.94), UITheme.COL_GOLD, 2, 12, 2))
	b.add_theme_stylebox_override("hover", UITheme.make_box(Color(0.15, 0.18, 0.28, 0.98), Color.WHITE, 2, 12, 2))
	b.add_theme_stylebox_override("pressed", UITheme.make_box(Color(0.22, 0.24, 0.34, 1.0), UITheme.COL_GOLD, 2, 12, 2))
	return b


func _refresh_text_sizes() -> void:
	if _guide_label:
		_guide_label.add_theme_font_size_override("font_size", UITheme.fs(15))
	if _hover_label:
		_hover_label.add_theme_font_size_override("font_size", UITheme.fs(14))
	if _legend_label:
		_legend_label.add_theme_font_size_override("font_size", UITheme.fs(13))
	if _close_btn:
		_close_btn.add_theme_font_size_override("font_size", UITheme.fs(15))
	if _map_canvas:
		_map_canvas.queue_redraw()


func is_open() -> bool:
	return main_panel != null and main_panel.visible


func open_map(p_teleport_mode: bool = false) -> void:
	if is_open() and teleport_mode == p_teleport_mode:
		return
	var is_and := SaveManager.is_android_platform()
	teleport_mode = p_teleport_mode
	_map_canvas.teleport_mode = teleport_mode
	AudioManager.play_ui("ui_click")
	_refresh_text_sizes()
	_close_btn.text = "Close" if is_and else "Close [M / Esc]"
	if _title_lbl != null:
		_title_lbl.text = "SHRINE TELEPORT" if teleport_mode else "DUNGEON MAP"
		_title_lbl.add_theme_color_override("font_color", UITheme.COL_ARCANE if teleport_mode else UITheme.COL_GOLD)
	var step := DungeonData.get_wayfinder_step(GameManager.current_room_id)
	var cur_info: Dictionary = DungeonData.ROOMS.get(GameManager.current_room_id, {})
	var cur_title: String = str(cur_info.get("title", "Dungeon"))
	if teleport_mode:
		_guide_label.text = "Tap any glowing Blue Shrine to teleport!" if is_and else "Click any glowing Blue Shrine to teleport!"
		_guide_label.add_theme_color_override("font_color", UITheme.COL_ARCANE)
		_hover_label.text = "Pinch or + / - to zoom" if is_and else "Scroll to zoom • Drag to pan"
	else:
		_guide_label.add_theme_color_override("font_color", UITheme.COL_GOLD)
		if not step.is_empty():
			if bool(step.get("at_goal", false)):
				_guide_label.text = "Here: %s • Goal: %s" % [cur_title, str(step["goal_title"])]
			else:
				_guide_label.text = "Here: %s • Goal: %s (%s)" % [cur_title, str(step["goal_title"]), str(step["direction"])]
		else:
			_guide_label.text = "Here: %s" % cur_title
		_hover_label.text = "Drag to pan • Pinch or +/- to zoom" if is_and else "Drag to pan • Scroll to zoom"
	backdrop.visible = true
	main_panel.visible = true
	_map_canvas.hovered_room_id = ""
	# Zoom comfortably onto player on Android (or whole map slightly enlarged in Teleport Mode so shrines are easy to tap!)
	var init_zoom := (1.45 if teleport_mode else 1.75) if is_and else 1.08
	_map_canvas.call_deferred("reset_view_to_player", init_zoom)
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if _close_btn.is_inside_tree():
		_close_btn.grab_focus()


func close_map() -> void:
	if not is_open():
		return
	AudioManager.play_ui("ui_click")
	teleport_mode = false
	_map_canvas.teleport_mode = false
	backdrop.visible = false
	main_panel.visible = false
	get_tree().paused = false
	closed.emit()


func _on_room_hovered(rid: String) -> void:
	if rid.is_empty() or not DungeonData.ROOMS.has(rid):
		_hover_label.text = ("Tap a pulsing Shrine" if teleport_mode else "Tap any room") if SaveManager.is_android_platform() else ("Click a pulsing Shrine" if teleport_mode else "Hover any room")
		return
	var r: Dictionary = DungeonData.ROOMS[rid]
	var title: String = str(r.get("title", rid))
	var sec: int = int(r.get("section", 1))
	var zones: Array[String] = ["Entrance", "Crypts", "Sanctum", "Ice Vaults", "Lava Forge", "Swamp Mire", "Star Citadel"]
	var zname: String = zones[clampi(sec - 1, 0, zones.size() - 1)]
	var tag := "Unvisited"
	var is_waystone := DungeonData.WAYSTONE_ROOMS.has(rid)
	var is_guide_hub := (str(r.get("beat_type", "")) == "rest" and not is_waystone)
	if rid == GameManager.current_room_id:
		tag = "You Are Here"
	elif is_waystone:
		if bool(GameManager.unlocked_waystones.get(rid, false)):
			if teleport_mode:
				tag = "Shrine — Tap to Teleport!" if SaveManager.is_android_platform() else "Shrine — Click to Teleport!"
			else:
				tag = "Shrine"
		else:
			tag = "Shrine (Visit to Unlock)"
	elif is_guide_hub:
		tag = "Guide Camp"
	elif str(r.get("beat_type", "")) in ["climax", "miniboss"]:
		tag = "Boss Defeated ✓" if DungeonData.is_boss_room_defeated(rid) else "Boss Arena"
	elif bool(GameManager.cleared_rooms.get(rid, false)):
		tag = "Cleared"
	elif bool(GameManager.discovered_rooms.get(rid, false)):
		tag = "Visited"
	_hover_label.text = "%s (%s) — %s" % [title, zname, tag]


func _on_shrine_clicked(rid: String) -> void:
	if rid == GameManager.current_room_id:
		return
	if DungeonData.WAYSTONE_ROOMS.has(rid):
		if not teleport_mode:
			_hover_label.text = "Use a Blue Shrine to Teleport!"
			AudioManager.play_ui("ui_click")
			return
		if bool(GameManager.unlocked_waystones.get(rid, false)):
			AudioManager.play_ui("ui_confirm")
			close_map()
			GameManager.request_fast_travel(rid)
		else:
			_hover_label.text = "Shrine locked — visit it first!"
			AudioManager.play_ui("ui_click")


class FullDungeonMapCanvas extends Control:
	signal room_hovered(rid: String)
	signal shrine_clicked(rid: String)

	const MIN_ZOOM := 0.85
	const MAX_ZOOM := 2.85
	const SPAN_MIN_X := -30.5
	const SPAN_MAX_X := 29.5
	const SPAN_MIN_Z := -35.5
	const SPAN_MAX_Z := 16.5

	var hovered_room_id: String = ""
	var teleport_mode: bool = false
	var zoom_level: float = 1.0
	var pan_offset: Vector2 = Vector2.ZERO
	var _room_rects: Dictionary = {} # rid -> Rect2

	var _dragging: bool = false
	var _drag_moved: float = 0.0
	var _drag_start_pos: Vector2 = Vector2.ZERO
	var _touches: Dictionary = {} # touch_index -> Vector2
	var _prev_pinch_dist: float = 0.0

	func _base_scale() -> float:
		var span_x := SPAN_MAX_X - SPAN_MIN_X
		var span_z := SPAN_MAX_Z - SPAN_MIN_Z
		var pad := 16.0
		return maxf(2.0, minf((size.x - pad * 2.0) / span_x, (size.y - pad * 2.0) / span_z))

	func _clamp_pan() -> void:
		var max_px := maxf(40.0, size.x * 0.55 * zoom_level)
		var max_py := maxf(40.0, size.y * 0.55 * zoom_level)
		pan_offset.x = clampf(pan_offset.x, -max_px, max_px)
		pan_offset.y = clampf(pan_offset.y, -max_py, max_py)

	func reset_view_to_player(target_zoom: float = 1.0) -> void:
		zoom_level = clampf(target_zoom, MIN_ZOOM, MAX_ZOOM)
		if zoom_level <= 1.15:
			pan_offset = Vector2.ZERO
		else:
			var pinfo := _get_live_player_grid()
			var pgrid: Vector2 = pinfo["pos"]
			var mid_x := (SPAN_MIN_X + SPAN_MAX_X) * 0.5
			var mid_z := (SPAN_MIN_Z + SPAN_MAX_Z) * 0.5
			var sc := _base_scale() * zoom_level
			pan_offset = Vector2((mid_x - pgrid.x) * sc, (mid_z - pgrid.y) * sc)
			_clamp_pan()
		queue_redraw()

	func zoom_by(factor: float, focal_pt: Vector2 = Vector2(-1.0, -1.0)) -> void:
		var old_zoom := zoom_level
		var new_zoom := clampf(zoom_level * factor, MIN_ZOOM, MAX_ZOOM)
		if absf(new_zoom - old_zoom) < 0.001:
			return
		var center := size * 0.5
		var pivot := center if focal_pt.x < 0.0 else focal_pt
		var rel := pivot - (center + pan_offset)
		var ratio := new_zoom / old_zoom
		pan_offset = pivot - center - rel * ratio
		zoom_level = new_zoom
		_clamp_pan()
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		# Trackpad / OS pinch gesture
		if event is InputEventMagnifyGesture:
			var mg := event as InputEventMagnifyGesture
			zoom_by(mg.factor, mg.position)
			accept_event()
			return

		# Raw Android Multi-Touch Pinch-to-Zoom + 1-Finger Pan / Tap
		if event is InputEventScreenTouch:
			var st := event as InputEventScreenTouch
			if st.pressed:
				_touches[st.index] = st.position
				if _touches.size() == 1:
					_dragging = true
					_drag_moved = 0.0
					_drag_start_pos = st.position
				elif _touches.size() == 2:
					_dragging = false
					var pts: Array = _touches.values()
					_prev_pinch_dist = (pts[0] as Vector2).distance_to(pts[1] as Vector2)
			else:
				var was_single := (_touches.size() == 1 and _drag_moved < 14.0)
				_touches.erase(st.index)
				_prev_pinch_dist = 0.0
				if was_single:
					var hit := _hit_room(st.position)
					hovered_room_id = hit
					room_hovered.emit(hit)
					queue_redraw()
					if not hit.is_empty():
						shrine_clicked.emit(hit)
				_dragging = false
			accept_event()
			return

		if event is InputEventScreenDrag:
			var sd := event as InputEventScreenDrag
			_touches[sd.index] = sd.position
			if _touches.size() >= 2:
				var pts: Array = _touches.values()
				var d := (pts[0] as Vector2).distance_to(pts[1] as Vector2)
				if _prev_pinch_dist > 10.0 and d > 10.0:
					var mid := ((pts[0] as Vector2) + (pts[1] as Vector2)) * 0.5
					zoom_by(d / _prev_pinch_dist, mid)
				_prev_pinch_dist = d
			elif _touches.size() == 1:
				pan_offset += sd.relative
				_drag_moved += sd.relative.length()
				_clamp_pan()
				queue_redraw()
			accept_event()
			return

		# Desktop Mouse Wheel Zoom, Drag-Pan & Click
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				zoom_by(1.18, mb.position)
				accept_event()
			elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				zoom_by(0.84, mb.position)
				accept_event()
			elif mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					_dragging = true
					_drag_moved = 0.0
					_drag_start_pos = mb.position
				else:
					var was_click := _dragging and _drag_moved < 10.0
					_dragging = false
					if was_click:
						var hit := _hit_room(mb.position)
						hovered_room_id = hit
						room_hovered.emit(hit)
						queue_redraw()
						if not hit.is_empty():
							shrine_clicked.emit(hit)
		elif event is InputEventMouseMotion:
			var mm := event as InputEventMouseMotion
			if _dragging and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				pan_offset += mm.relative
				_drag_moved += mm.relative.length()
				_clamp_pan()
				queue_redraw()
			else:
				var hit := _hit_room(mm.position)
				if hit != hovered_room_id:
					hovered_room_id = hit
					room_hovered.emit(hit)
					queue_redraw()

	func _hit_room(pt: Vector2) -> String:
		# Generous tap padding on Android so tapping Shrines & small rooms feels effortless!
		var pad := 6.0 if SaveManager.is_android_platform() else 2.0
		for raw_rid in _room_rects.keys():
			var rid: String = str(raw_rid)
			var rect: Rect2 = (_room_rects[rid] as Rect2).grow(pad)
			if rect.has_point(pt):
				return rid
		return ""

	func _get_live_player_grid() -> Dictionary:
		var p := get_tree().get_first_node_in_group("player") as PlayerController
		if p != null:
			var yaw: float = p._cam_yaw
			return {
				"pos": Vector2(p.global_position.x / DungeonData.TILE_SIZE, p.global_position.z / DungeonData.TILE_SIZE),
				"dir": Vector2(-sin(yaw), -cos(yaw)).normalized(),
			}
		var c := DungeonData.room_center_world(GameManager.current_room_id)
		return {
			"pos": Vector2(c.x / DungeonData.TILE_SIZE, c.z / DungeonData.TILE_SIZE),
			"dir": Vector2(0.0, -1.0),
		}

	func _draw() -> void:
		if size.x < 24.0 or size.y < 24.0:
			return
		_room_rects.clear()

		var mid_x := (SPAN_MIN_X + SPAN_MAX_X) * 0.5
		var mid_z := (SPAN_MIN_Z + SPAN_MAX_Z) * 0.5
		var sc := _base_scale() * zoom_level
		var ox := size.x * 0.5 + pan_offset.x - mid_x * sc
		var oz := size.y * 0.5 + pan_offset.y - mid_z * sc

		var goal_info := DungeonData.get_active_goal_info()
		var goal_room: String = str(goal_info.get("goal_room", ""))
		var font := ThemeDB.fallback_font
		var zoom_sqrt := sqrt(zoom_level)

		# 1. Draw ALL corridor connections between rooms
		for rid: String in DungeonData.ROOMS.keys():
			var r: Dictionary = DungeonData.ROOMS[rid]
			var disc_a := bool(GameManager.discovered_rooms.get(rid, false))
			var c1 := Vector2(ox + (float(int(r["x0"]) + int(r["x1"])) * 0.5) * sc, oz + (float(int(r["z0"]) + int(r["z1"])) * 0.5) * sc)
			for ex in r.get("exits", []):
				var to_id: String = str(ex["to"])
				if rid >= to_id or not DungeonData.ROOMS.has(to_id):
					continue
				var r2: Dictionary = DungeonData.ROOMS[to_id]
				var disc_b := bool(GameManager.discovered_rooms.get(to_id, false))
				var c2 := Vector2(ox + (float(int(r2["x0"]) + int(r2["x1"])) * 0.5) * sc, oz + (float(int(r2["z0"]) + int(r2["z1"])) * 0.5) * sc)
				var line_col := Color(0.74, 0.80, 0.94, 0.72) if (disc_a or disc_b) else Color(0.36, 0.40, 0.52, 0.42)
				draw_line(c1, c2, line_col, maxf(2.0, 2.2 * zoom_sqrt))

		# 2. Draw ALL 52 rooms (dim unvisited, bright visited/cleared/shrine/boss)
		var goal_screen_pos := Vector2.ZERO
		for rid: String in DungeonData.ROOMS.keys():
			var r: Dictionary = DungeonData.ROOMS[rid]
			var disc := bool(GameManager.discovered_rooms.get(rid, false))
			var rx := ox + (float(int(r["x0"])) - 0.5) * sc
			var rz := oz + (float(int(r["z0"])) - 0.5) * sc
			var rw := float(int(r["x1"]) - int(r["x0"]) + 1) * sc
			var rh := float(int(r["z1"]) - int(r["z0"]) + 1) * sc
			var rect := Rect2(rx + 1.0, rz + 1.0, maxf(5.0, rw - 2.0), maxf(5.0, rh - 2.0))
			_room_rects[rid] = rect
			if rect.position.x > size.x + 28.0 or rect.end.x < -28.0 or rect.position.y > size.y + 28.0 or rect.end.y < -28.0:
				continue
			var center := rect.position + rect.size * 0.5

			var sec: int = int(r.get("section", 1))
			var biome_col := Color(0.38, 0.44, 0.58)
			match sec:
				4:
					biome_col = Color(0.28, 0.66, 0.90)
				5:
					biome_col = Color(0.84, 0.40, 0.18)
				6:
					biome_col = Color(0.24, 0.74, 0.34)
				7:
					biome_col = Color(0.60, 0.50, 0.96)

			var btype: String = str(r.get("beat_type", ""))
			var is_boss := (btype == "climax" or btype == "miniboss")
			var is_waystone := DungeonData.WAYSTONE_ROOMS.has(rid)
			var is_guide_hub := (btype == "rest" and not is_waystone)
			var ws_unlocked := is_waystone and bool(GameManager.unlocked_waystones.get(rid, false))
			var fill_col := Color(biome_col.r * 0.42, biome_col.g * 0.42, biome_col.b * 0.45, 0.68)
			var border_col := Color(0.55, 0.60, 0.72, 0.48)
			var border_w := 1.2

			var boss_beaten := is_boss and DungeonData.is_boss_room_defeated(rid)
			if boss_beaten:
				fill_col = Color(0.20, 0.72, 0.42, 0.94)
				border_col = Color(0.56, 1.0, 0.68, 0.95)
			elif is_boss:
				fill_col = Color(0.90, 0.22, 0.20, 0.95) if disc else Color(0.54, 0.16, 0.18, 0.78)
				border_col = Color(1.0, 0.58, 0.48, 0.90)
			elif is_waystone:
				fill_col = Color(0.24, 0.88, 1.0, 0.96) if ws_unlocked else Color(0.14, 0.42, 0.54, 0.72)
				border_col = Color(0.80, 1.0, 1.0, 0.95) if ws_unlocked else Color(0.45, 0.75, 0.85, 0.72)
			elif is_guide_hub:
				fill_col = Color(0.32, 0.72, 0.58, 0.90) if disc else Color(0.20, 0.42, 0.36, 0.68)
				border_col = Color(0.70, 0.96, 0.84, 0.82)
			elif disc:
				if bool(GameManager.cleared_rooms.get(rid, false)):
					fill_col = Color(0.26, 0.74, 0.44, 0.92)
				else:
					fill_col = Color(biome_col.r, biome_col.g, biome_col.b, 0.92)
				border_col = Color(0.96, 0.92, 0.78, 0.85)

			if rid == GameManager.current_room_id:
				border_col = UITheme.COL_GOLD
				border_w = 2.6
			elif rid == hovered_room_id:
				border_col = Color.WHITE
				border_w = 2.4

			draw_rect(rect, fill_col, true)
			draw_rect(rect, border_col, false, border_w)

			# Waystone Shrine Cyan Diamond (+ pulsing target ring in Teleport Mode)
			if is_waystone:
				var d := minf(8.5 * zoom_sqrt, rect.size.x * 0.32)
				var pts := PackedVector2Array([
					center + Vector2(0, -d), center + Vector2(d, 0),
					center + Vector2(0, d), center + Vector2(-d, 0)
				])
				draw_colored_polygon(pts, Color(0.92, 1.0, 1.0) if ws_unlocked else Color(0.42, 0.76, 0.88))
				if teleport_mode and ws_unlocked and rid != GameManager.current_room_id:
					draw_arc(center, maxf(12.0 * zoom_sqrt, rect.size.x * 0.58), 0.0, TAU, 24, UITheme.COL_GOLD, 2.6)
					draw_arc(center, maxf(16.0 * zoom_sqrt, rect.size.x * 0.76), 0.0, TAU, 24, Color(0.36, 0.96, 1.0, 0.85), 1.8)
			elif is_guide_hub:
				draw_circle(center, minf(5.5 * zoom_sqrt, rect.size.x * 0.24), Color(0.84, 1.0, 0.86) if disc else Color(0.55, 0.82, 0.68))

			# Boss Crown Icon (or Green Checkmark once defeated)
			if boss_beaten:
				var k := 1.0 * zoom_sqrt
				var ck := PackedVector2Array([
					center + Vector2(-5.5 * k, 0.5 * k),
					center + Vector2(-1.5 * k, 4.5 * k),
					center + Vector2(6.0 * k, -4.5 * k),
				])
				draw_polyline(ck, Color(0.88, 1.0, 0.90), 3.0)
			elif is_boss:
				var cw := minf(10.5 * zoom_sqrt, rect.size.x * 0.34)
				var ch := minf(8.0 * zoom_sqrt, rect.size.y * 0.30)
				var crown := PackedVector2Array([
					center + Vector2(-cw, ch * 0.65),
					center + Vector2(-cw, -ch * 0.45),
					center + Vector2(-cw * 0.42, ch * 0.05),
					center + Vector2(0.0, -ch * 0.85),
					center + Vector2(cw * 0.42, ch * 0.05),
					center + Vector2(cw, -ch * 0.45),
					center + Vector2(cw, ch * 0.65),
				])
				draw_colored_polygon(crown, UITheme.COL_GOLD)

			if rid == goal_room:
				goal_screen_pos = center

		# 3. Draw Gold Lock Icons on every currently locked door edge
		for dspec: Dictionary in DungeonData.DOORS:
			var did: String = str(dspec["id"])
			if bool(GameManager.unlocked_doors.get(did, false)):
				continue
			var needs_lock := (not str(dspec.get("key", "")).is_empty()) or bool(dspec.get("mech", false))
			if not needs_lock:
				continue
			var dgx := float(int(dspec["gx"]))
			var dgz := float(int(dspec["gz"]))
			var dp := Vector2(ox + dgx * sc, oz + (dgz - 0.5) * sc) if str(dspec["orient"]) == "H" else Vector2(ox + (dgx + 0.5) * sc, oz + dgz * sc)
			if dp.x < -16.0 or dp.x > size.x + 16.0 or dp.y < -16.0 or dp.y > size.y + 16.0:
				continue
			var lk := zoom_sqrt
			draw_circle(dp, 5.4 * lk, Color(0.06, 0.06, 0.10, 0.95))
			draw_arc(dp + Vector2(0, -2.0 * lk), 2.7 * lk, PI, TAU, 10, UITheme.COL_GOLD, 1.8)
			draw_rect(Rect2(dp.x - 3.5 * lk, dp.y - 1.6 * lk, 7.0 * lk, 5.2 * lk), UITheme.COL_GOLD, true)

		# 4. Draw Pulsing Goal Star & "GOAL" Label
		if goal_screen_pos != Vector2.ZERO:
			var g_fs := UITheme.fs(clampi(roundi(13.0 * zoom_sqrt), 13, 18))
			draw_arc(goal_screen_pos, 12.0 * zoom_sqrt, 0.0, TAU, 24, UITheme.COL_GOLD, 2.6)
			draw_circle(goal_screen_pos, 4.6 * zoom_sqrt, UITheme.COL_GOLD)
			if font != null:
				draw_string(font, goal_screen_pos + Vector2(14 * zoom_sqrt, 5), "GOAL", HORIZONTAL_ALIGNMENT_LEFT, -1, g_fs, UITheme.COL_GOLD)

		# 5. Draw 7 Clear Biome Zone Labels (bigger, crisp, high-contrast!)
		if font != null:
			var z_fs := UITheme.fs(clampi(roundi(14.0 * zoom_sqrt), 14, 21))
			var zone_tags: Array = [
				["STAR CITADEL", Vector2(17.0, -33.2), Color(0.76, 0.68, 1.0)],
				["WARDEN'S SANCTUM", Vector2(1.0, -21.8), Color(1.0, 0.56, 0.44)],
				["LAVA FORGE", Vector2(-18.5, -19.2), Color(1.0, 0.60, 0.30)],
				["ICE VAULTS", Vector2(17.5, -8.0), Color(0.46, 0.90, 1.0)],
				["CRYPTS", Vector2(-5.5, -13.0), Color(0.84, 0.78, 0.98)],
				["ENTRANCE", Vector2(9.2, 2.2), UITheme.COL_GOLD],
				["SWAMP MIRE", Vector2(-8.0, 14.8), Color(0.42, 0.96, 0.52)],
			]
			for zt in zone_tags:
				var ztext: String = str(zt[0])
				var zgrid: Vector2 = zt[1]
				var zcol: Color = zt[2]
				var zp := Vector2(ox + zgrid.x * sc, oz + zgrid.y * sc)
				var tw := font.get_string_size(ztext, HORIZONTAL_ALIGNMENT_LEFT, -1, z_fs).x
				draw_string(font, zp + Vector2(-tw * 0.5 + 1.5, 1.5), ztext, HORIZONTAL_ALIGNMENT_LEFT, -1, z_fs, Color(0.02, 0.02, 0.05, 0.96))
				draw_string(font, zp + Vector2(-tw * 0.5, 0.0), ztext, HORIZONTAL_ALIGNMENT_LEFT, -1, z_fs, zcol)

		# 6. Circular Radar Player Marker + 360° Translucent Camera Vision Cone + "YOU" Label
		var pinfo := _get_live_player_grid()
		var pgrid: Vector2 = pinfo["pos"]
		var facing: Vector2 = pinfo["dir"]
		var ppos := Vector2(ox + pgrid.x * sc, oz + pgrid.y * sc)
		var base_ang := atan2(facing.y, facing.x)
		var cone_half := deg_to_rad(34.0)
		var cone_r := 22.0 * zoom_sqrt
		var cone_pts := PackedVector2Array([ppos])
		for s in range(9):
			var a := lerpf(base_ang - cone_half, base_ang + cone_half, float(s) / 8.0)
			cone_pts.append(ppos + Vector2(cos(a), sin(a)) * cone_r)
		draw_colored_polygon(cone_pts, Color(1.0, 0.92, 0.45, 0.36))
		draw_circle(ppos, 11.5 * zoom_sqrt, Color(1.0, 0.88, 0.30, 0.26))
		draw_circle(ppos, 7.2 * zoom_sqrt, Color(0.05, 0.06, 0.10, 0.96))
		draw_circle(ppos, 5.5 * zoom_sqrt, Color(1.0, 0.93, 0.38))
		draw_circle(ppos, 2.4 * zoom_sqrt, Color.WHITE)
		if font != null:
			var y_fs := UITheme.fs(clampi(roundi(13.0 * zoom_sqrt), 13, 18))
			draw_string(font, ppos + Vector2(12.0 * zoom_sqrt + 1.0, 5.0), "YOU", HORIZONTAL_ALIGNMENT_LEFT, -1, y_fs, Color(0.02, 0.02, 0.05, 0.95))
			draw_string(font, ppos + Vector2(12.0 * zoom_sqrt, 4.0), "YOU", HORIZONTAL_ALIGNMENT_LEFT, -1, y_fs, Color.WHITE)
