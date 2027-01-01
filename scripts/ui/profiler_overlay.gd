class_name ProfilerOverlay
extends CanvasLayer

var _panel: PanelContainer
var _lbl: Label
var _accum: float = 0.0


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS

	var root := Control.new()
	root.name = "ProfilerRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_panel = PanelContainer.new()
	_panel.anchor_left = 0.0
	_panel.anchor_top = 0.0
	_panel.offset_left = 18.0
	_panel.offset_top = 278.0
	_panel.offset_right = 330.0
	_panel.offset_bottom = 442.0
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.03, 0.04, 0.07, 0.86), UITheme.COL_ARCANE, 1, 6, 8))
	root.add_child(_panel)

	_lbl = Label.new()
	_lbl.add_theme_font_size_override("font_size", 12)
	_lbl.add_theme_color_override("font_color", Color(0.76, 0.96, 1.0))
	_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_lbl)

	SaveManager.settings_changed.connect(_sync_visibility)
	_sync_visibility()
	_update_stats()


func _sync_visibility() -> void:
	if _panel:
		_panel.visible = SaveManager.show_profiler_overlay


func _unhandled_input(event: InputEvent) -> void:
	if InputMap.has_action("toggle_profiler") and event.is_action_pressed("toggle_profiler"):
		SaveManager.show_profiler_overlay = not SaveManager.show_profiler_overlay
		_sync_visibility()
		if _panel.visible:
			_update_stats()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _panel == null or not _panel.visible:
		return
	_accum += delta
	if _accum >= 0.25:
		_accum = 0.0
		_update_stats()


func _update_stats() -> void:
	if _lbl == null:
		return
	var fps := Engine.get_frames_per_second()
	var frame_ms := 1000.0 / maxf(1.0, float(fps))
	var draw_calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var vram_mb := float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)) / (1024.0 * 1024.0)
	var static_mb := float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)
	var q_names: Array[String] = ["Low", "Med", "High", "Ultra"]
	var q_label: String = q_names[clampi(SaveManager.graphics_quality, 0, 3)]
	var enemies_cnt := get_tree().get_nodes_in_group("enemies").size()
	var ng_txt := " | NG+%d" % GameManager.ng_plus_tier if GameManager.ng_plus_tier > 0 else ""

	_lbl.text = (
		"PERF TELEMETRY [F3]\n"
		+ "FPS: %d (%.1f ms) | Draws: %d\n"
		+ "Renderer: %s (%s)\n"
		+ "VRAM: %.1f MB | RAM: %.1f MB\n"
		+ "Mode: %s%s | Enemies: %d\n"
		+ "Room: %s"
	) % [
		fps, frame_ms, draw_calls,
		RenderingServer.get_current_rendering_method(), q_label,
		vram_mb, static_mb,
		GameManager.game_mode.to_upper(), ng_txt, enemies_cnt,
		GameManager.current_room_id,
	]
