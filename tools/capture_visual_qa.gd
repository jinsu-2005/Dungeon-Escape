extends Node

# Visual QA screenshot capture harness (v3.2.0 — Clean & Simple Edition)
# Renders 8 live Vulkan Forward+ Ultra GPU frames into tools/renders/qa_v32_*.png

const OUT_DIR := "d:/dungeon game/tools/renders/"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	await _capture_sequence()
	get_tree().quit(0)


func _snap(filename: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(OUT_DIR + filename)
		print("[VisualQA] Saved ", OUT_DIR + filename)


func _capture_sequence() -> void:
	# ================= DESKTOP (WINDOWS EDITION) =================
	SaveManager.platform_preview_override = "desktop"
	SaveManager.graphics_quality = 3
	SaveManager.show_profiler_overlay = false
	SaveManager.apply_settings()

	GameManager.reset_new_game(7777, "campaign")
	GameManager.unlock_weapon("battleaxe")
	GameManager.unlock_weapon("frostmourne_blade")
	GameManager.grant_armor("vanguard_helm", true)
	GameManager.grant_armor("vanguard_cuirass", true)
	GameManager.grant_armor("vanguard_greaves", true)
	GameManager.equip_weapon("frostmourne_blade")
	GameManager.add_gold(340)
	GameManager.add_key("bronze_key", "Bronze Key")
	GameManager.discovered_rooms["room_01_entrance"] = true
	GameManager.discovered_rooms["room_02_barracks"] = true
	GameManager.discovered_rooms["room_04_armory"] = true
	GameManager.cleared_rooms["room_02_barracks"] = true
	GameManager.unlock_waystone("room_07_shrine", "Act II — Shrine of Iron")

	var gw_ps := load("res://scenes/game_world.tscn") as PackedScene
	var sess := gw_ps.instantiate() as GameSession
	add_child(sess)
	for _i in 18:
		await get_tree().physics_frame
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	# 1. Desktop Clean HUD + Full-Blueprint Live Minimap + 1-Line Goal
	sess.world.player.global_position = Vector3(2.4, 0.2, 4.2)
	sess.world.player._cam_yaw = deg_to_rad(25.0)
	sess.world.player._cam_pitch = -0.26
	sess.world.player._apply_camera_rotation()
	for _i in 12:
		await get_tree().physics_frame
	await _snap("qa_v32_01_desktop_clean_hud.png")

	# 2. Desktop Always-Visible Full Map (All 52 Rooms, 7 Zones, Locks, Shrines, Bosses & Live Player Arrow)
	sess.full_map.open_map()
	for _i in 6:
		await get_tree().process_frame
	await _snap("qa_v32_02_desktop_full_map.png")
	sess.full_map.close_map()

	# 3. Desktop ONE Simple Gear & Potions Screen
	sess.menus.open_inventory()
	for _i in 6:
		await get_tree().process_frame
	await _snap("qa_v32_03_desktop_gear_screen.png")
	sess.menus.close_all()

	# 4. Desktop Simple 4-Button Gold Shrine
	sess.menus.open_shrine()
	for _i in 6:
		await get_tree().process_frame
	await _snap("qa_v32_04_desktop_shrine.png")
	sess.menus.close_all()

	# 5. Desktop Clean Pause Menu
	sess.menus.open_pause()
	for _i in 6:
		await get_tree().process_frame
	await _snap("qa_v32_05_desktop_pause.png")
	sess.menus.close_all()

	sess.queue_free()
	await get_tree().process_frame

	# ================= ANDROID EDITION PREVIEW =================
	SaveManager.platform_preview_override = "android"
	SaveManager.graphics_quality = 1
	SaveManager.show_profiler_overlay = false
	SaveManager.apply_settings()

	var and_sess := gw_ps.instantiate() as GameSession
	add_child(and_sess)
	for _i in 18:
		await get_tree().physics_frame
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	and_sess.world.player.global_position = Vector3(2.4, 0.2, 4.2)
	and_sess.world.player._cam_yaw = deg_to_rad(25.0)
	and_sess.world.player._cam_pitch = -0.26
	and_sess.world.player._apply_camera_rotation()
	GameManager.interact_prompt_changed.emit(SaveManager.format_prompt("interact", "Open Chest"))
	for _i in 12:
		await get_tree().physics_frame

	# 6. Android Clean HUD + MAP/GEAR/PAUSE + Ergonomic Touch Buttons (Zero HERO/ULT/Style clutter!)
	await _snap("qa_v32_06_android_clean_hud.png")

	# 7. Android Always-Visible Full Map
	and_sess.full_map.open_map()
	for _i in 6:
		await get_tree().process_frame
	await _snap("qa_v32_07_android_full_map.png")
	and_sess.full_map.close_map()

	# 8. Android Simple Gear & Potions Screen
	and_sess.menus.open_inventory()
	for _i in 6:
		await get_tree().process_frame
	await _snap("qa_v32_08_android_gear_screen.png")
	and_sess.menus.close_all()

	and_sess.queue_free()
	SaveManager.platform_preview_override = ""
	SaveManager.apply_settings()
