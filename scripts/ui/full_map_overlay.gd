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
	backdrop.color = Color(0.02, 0.025, 0.05, 0.84)
	backdrop.visible = false
	root.add_child(backdrop)

	main_panel = PanelContainer.new()
	main_panel.anchor_left = 0.04
	main_panel.anchor_top = 0.04
	main_panel.anchor_right = 0.96
	main_panel.anchor_bottom = 0.96
	main_panel.visible = false
	main_panel.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_PANEL, UITheme.COL_GOLD, 2, 12, 12))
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
	_close_btn.custom_minimum_size = Vector2(148, UITheme.btn_h(40))
	_close_btn.pressed.connect(close_map)
	hdr.add_child(_close_btn)

	var info_row := HBoxContainer.new()
	info_row.add_theme_constant_override("separation", 12)
	vb.add_child(info_row)

	_guide_label = Label.new()
	_guide_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_guide_label.add_theme_font_size_override("font_size", UITheme.fs(14))
	_guide_label.add_theme_color_override("font_color", UITheme.COL_GOLD)
	info_row.add_child(_guide_label)

	_hover_label = Label.new()
	_hover_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hover_label.add_theme_font_size_override("font_size", UITheme.fs(13))
	_hover_label.add_theme_color_override("font_color", UITheme.COL_ARCANE)
	info_row.add_child(_hover_label)

	var map_frame := PanelContainer.new()
	map_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.038, 0.045, 0.078, 0.98), UITheme.COL_BORDER_DIM, 2, 8, 4))
	vb.add_child(map_frame)

	_map_canvas = FullDungeonMapCanvas.new()
	_map_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_canvas.clip_contents = true
	_map_canvas.room_hovered.connect(_on_room_hovered)
	_map_canvas.shrine_clicked.connect(_on_shrine_clicked)
	map_frame.add_child(_map_canvas)

	_legend_label = Label.new()
	_legend_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_legend_label.add_theme_font_size_override("font_size", UITheme.fs(12))
	_legend_label.add_theme_color_override("font_color", UITheme.COL_TEXT_SUB)
	_legend_label.text = "Arrow: You  |  Cyan Diamond: Shrine  |  Mint Dot: Guide  |  Gold Lock: Locked  |  Red Crown: Boss  |  Green: Cleared"
	vb.add_child(_legend_label)


func is_open() -> bool:
	return main_panel != null and main_panel.visible


func open_map(p_teleport_mode: bool = false) -> void:
	if is_open() and teleport_mode == p_teleport_mode:
		return
	teleport_mode = p_teleport_mode
	_map_canvas.teleport_mode = teleport_mode
	AudioManager.play_ui("ui_click")
	_close_btn.text = "Close" if SaveManager.is_android_platform() else "Close [M / Esc]"
	if _title_lbl != null:
		_title_lbl.text = "SHRINE TELEPORT MAP" if teleport_mode else "DUNGEON MAP"
		_title_lbl.add_theme_color_override("font_color", UITheme.COL_ARCANE if teleport_mode else UITheme.COL_GOLD)
	var step := DungeonData.get_wayfinder_step(GameManager.current_room_id)
	var cur_info: Dictionary = DungeonData.ROOMS.get(GameManager.current_room_id, {})
	var cur_title: String = str(cur_info.get("title", "Dungeon"))
	if teleport_mode:
		_guide_label.text = "Select any glowing Cyan Shrine to teleport instantly!"
		_guide_label.add_theme_color_override("font_color", UITheme.COL_ARCANE)
		_hover_label.text = "Tap a pulsing Shrine" if SaveManager.is_android_platform() else "Click a pulsing Shrine"
	else:
		_guide_label.add_theme_color_override("font_color", UITheme.COL_GOLD)
		if not step.is_empty():
			if bool(step.get("at_goal", false)):
				_guide_label.text = "Here: %s  •  Goal: %s" % [cur_title, str(step["goal_title"])]
			else:
				_guide_label.text = "Here: %s  •  Goal: %s (%s)" % [cur_title, str(step["goal_title"]), str(step["direction"])]
		else:
			_guide_label.text = "Here: %s" % cur_title
		_hover_label.text = "Tap any room for info" if SaveManager.is_android_platform() else "Hover any room for info"
	backdrop.visible = true
	main_panel.visible = true
	_map_canvas.hovered_room_id = ""
	_map_canvas.queue_redraw()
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
				tag = "Shrine (Use any Shrine to Teleport)"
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
			_hover_label.text = "Go to any Blue Shrine and tap Teleport!" if SaveManager.is_android_platform() else "Visit any Blue Shrine and click Teleport!"
			AudioManager.play_ui("ui_click")
			return
		if bool(GameManager.unlocked_waystones.get(rid, false)):
			AudioManager.play_ui("ui_confirm")
			close_map()
			GameManager.request_fast_travel(rid)
		else:
			_hover_label.text = "Shrine locked — discover it first!"
			AudioManager.play_ui("ui_click")


class FullDungeonMapCanvas extends Control:
	signal room_hovered(rid: String)
	signal shrine_clicked(rid: String)

	var hovered_room_id: String = ""
	var teleport_mode: bool = false
	var _room_rects: Dictionary = {} # rid -> Rect2

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			var mm := event as InputEventMouseMotion
			var hit := _hit_room(mm.position)
			if hit != hovered_room_id:
				hovered_room_id = hit
				room_hovered.emit(hit)
				queue_redraw()
		elif event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				var hit := _hit_room(mb.position)
				hovered_room_id = hit
				room_hovered.emit(hit)
				queue_redraw()
				if not hit.is_empty():
					shrine_clicked.emit(hit)

	func _hit_room(pt: Vector2) -> String:
		for raw_rid in _room_rects.keys():
			var rid: String = str(raw_rid)
			var rect: Rect2 = _room_rects[rid]
			if rect.has_point(pt):
				return rid
		return ""

	func _get_live_player_grid() -> Dictionary:
		var p := get_tree().get_first_node_in_group("player") as Node3D
		if p != null:
			var fwd := -p.global_transform.basis.z
			var f2 := Vector2(fwd.x, fwd.z)
			return {
				"pos": Vector2(p.global_position.x / DungeonData.TILE_SIZE, p.global_position.z / DungeonData.TILE_SIZE),
				"dir": f2.normalized() if f2.length_squared() > 0.001 else Vector2(0.0, -1.0),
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

		# Fit full 52-room canonical coordinate span (x: -28.5..27.5, z: -32.5..13.5) with room for zone headers
		var min_x := -30.5
		var max_x := 29.5
		var min_z := -35.5
		var max_z := 16.5
		var span_x := max_x - min_x
		var span_z := max_z - min_z
		var pad := 16.0
		var sc := minf((size.x - pad * 2.0) / span_x, (size.y - pad * 2.0) / span_z)
		var ox := (size.x - span_x * sc) * 0.5 - min_x * sc
		var oz := (size.y - span_z * sc) * 0.5 - min_z * sc

		var goal_info := DungeonData.get_active_goal_info()
		var goal_room: String = str(goal_info.get("goal_room", ""))
		var font := ThemeDB.fallback_font

		# 1. Draw ALL corridor connections between rooms by default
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
				draw_line(c1, c2, line_col, 2.2)

		# 2. Draw ALL 52 rooms by default (dim gray-tinted if unvisited, bright colored if visited)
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
			var border_w := 1.1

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
				border_w = 2.4
			elif rid == hovered_room_id:
				border_col = Color.WHITE
				border_w = 2.2

			draw_rect(rect, fill_col, true)
			draw_rect(rect, border_col, false, border_w)

			# Real Waystone Shrine Cyan Diamond (+ glowing target ring in Teleport Mode!)
			if is_waystone:
				var d := minf(6.0, rect.size.x * 0.30)
				var pts := PackedVector2Array([
					center + Vector2(0, -d), center + Vector2(d, 0),
					center + Vector2(0, d), center + Vector2(-d, 0)
				])
				draw_colored_polygon(pts, Color(0.92, 1.0, 1.0) if ws_unlocked else Color(0.42, 0.76, 0.88))
				if teleport_mode and ws_unlocked and rid != GameManager.current_room_id:
					draw_arc(center, maxf(10.0, rect.size.x * 0.58), 0.0, TAU, 24, UITheme.COL_GOLD, 2.4)
					draw_arc(center, maxf(13.5, rect.size.x * 0.76), 0.0, TAU, 24, Color(0.36, 0.96, 1.0, 0.85), 1.6)
			elif is_guide_hub:
				draw_circle(center, minf(4.2, rect.size.x * 0.22), Color(0.84, 1.0, 0.86) if disc else Color(0.55, 0.82, 0.68))

			# Boss Crown Icon (or Green Checkmark once defeated!)
			if boss_beaten:
				var ck := PackedVector2Array([
					center + Vector2(-5.5, 0.5),
					center + Vector2(-1.5, 4.5),
					center + Vector2(6.0, -4.5),
				])
				draw_polyline(ck, Color(0.88, 1.0, 0.90), 2.8)
			elif is_boss:
				var cw := minf(8.5, rect.size.x * 0.32)
				var ch := minf(6.5, rect.size.y * 0.28)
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
			draw_circle(dp, 5.2, Color(0.06, 0.06, 0.10, 0.95))
			draw_arc(dp + Vector2(0, -2.0), 2.6, PI, TAU, 10, UITheme.COL_GOLD, 1.6)
			draw_rect(Rect2(dp.x - 3.4, dp.y - 1.6, 6.8, 5.0), UITheme.COL_GOLD, true)

		# 4. Draw Pulsing Goal Star & "GOAL" Label
		if goal_screen_pos != Vector2.ZERO:
			draw_arc(goal_screen_pos, 11.0, 0.0, TAU, 24, UITheme.COL_GOLD, 2.4)
			draw_circle(goal_screen_pos, 4.2, UITheme.COL_GOLD)
			if font != null:
				draw_string(font, goal_screen_pos + Vector2(12, 4), "GOAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UITheme.COL_GOLD)

		# 5. Draw 7 Clear Biome Zone Labels
		if font != null:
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
				var tw := font.get_string_size(ztext, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
				draw_string(font, zp + Vector2(-tw * 0.5 + 1.0, 1.0), ztext, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.02, 0.02, 0.05, 0.95))
				draw_string(font, zp + Vector2(-tw * 0.5, 0.0), ztext, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, zcol)

		# 6. Draw Live Exact Player Position & Facing Arrow + "YOU" label
		var pinfo := _get_live_player_grid()
		var pgrid: Vector2 = pinfo["pos"]
		var facing: Vector2 = pinfo["dir"]
		var ppos := Vector2(ox + pgrid.x * sc, oz + pgrid.y * sc)
		var side := Vector2(-facing.y, facing.x)
		var tri := PackedVector2Array([
			ppos + facing * 9.5,
			ppos - facing * 5.5 + side * 6.0,
			ppos - facing * 5.5 - side * 6.0,
		])
		draw_circle(ppos, 10.0, Color(1.0, 0.88, 0.30, 0.28))
		draw_colored_polygon(tri, Color(1.0, 0.94, 0.35))
		draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Color(0.05, 0.05, 0.08), 1.8)
		if font != null:
			draw_string(font, ppos + Vector2(11, 4), "YOU", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
