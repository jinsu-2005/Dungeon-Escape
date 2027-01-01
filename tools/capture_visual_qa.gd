extends Node

# Visual QA screenshot capture harness (v4.0.0 — Icon-Driven, Optimized & Complete Edition)
# Renders 6 live Vulkan GPU frames into tools/renders/qa_v40_*.png + logs draw calls & RAM metrics!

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
	# ================= DESKTOP (WINDOWS EDITION — DEFAULT HIGH) =================
	SaveManager.platform_preview_override = "desktop"
	SaveManager.graphics_quality = 2 # New balanced High default!
	SaveManager.show_profiler_overlay = false
	SaveManager.apply_settings()

	GameManager.reset_new_game(7777, "campaign")
	GameManager.unlock_weapon("rare_sword")
	GameManager.grant_armor("rare_armor", true)
	GameManager.equip_weapon("rare_sword")
	GameManager.add_gold(420)
	GameManager.add_key("bronze_key", "Bronze Key")
	GameManager.necrolord_defeated_flag = true
	GameManager.discovered_rooms["room_01_entrance"] = true
	GameManager.discovered_rooms["room_02_barracks"] = true
	GameManager.discovered_rooms["room_04_armory"] = true
	GameManager.discovered_rooms["room_13_ossuary_vault"] = true
	GameManager.cleared_rooms["room_02_barracks"] = true
	GameManager.unlock_waystone("room_07_shrine", "Act II — Shrine of Iron")
	# Make Vex's 1st quest ready to claim so the glowing Gold Badge renders!
	for _k in range(6):
		GameManager.on_enemy_killed_detailed("skeleton_warrior", Vector3.ZERO, false, false)

	var gw_ps := load("res://scenes/game_world.tscn") as PackedScene
	var sess := gw_ps.instantiate() as GameSession
	add_child(sess)
	for _i in 18:
		await get_tree().physics_frame
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	# 1. Desktop Icon-First HUD + Quest Badge (1 Ready!) + MultiMesh Culled Dungeon (NO Floor Arrow!)
	sess.world.player.global_position = Vector3(2.4, 0.2, 4.2)
	sess.world.player._cam_yaw = deg_to_rad(25.0)
	sess.world.player._cam_pitch = -0.26
	sess.world.player._apply_camera_rotation()
	for _i in 12:
		await get_tree().physics_frame
	var draw_calls := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var static_mem_mb := Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)
	var active_nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var live_enemies := get_tree().get_nodes_in_group("enemies").size()
	print("[VisualQA Metrics] DrawCalls=%d | StaticRAM=%.1fMB | Nodes=%d | LiveEnemies=%d" % [
		int(draw_calls), static_mem_mb, int(active_nodes), live_enemies
	])
	await _snap("qa_v40_01_win_hud.png")

	# 2. Desktop Gamified Gear & Shop with Live 3D Hero + 4 Swords & 4 Armors + 3 Potions (NO stat bars!)
	sess.menus.open_inventory()
	for _i in 8:
		await get_tree().process_frame
	await _snap("qa_v40_02_win_gear.png")
	sess.menus.close_all()

	# 3. Desktop Quest Claim Overlay with glowing CLAIM button
	sess.menus.open_quests()
	for _i in 6:
		await get_tree().process_frame
	await _snap("qa_v40_03_win_quests.png")
	sess.menus.close_all()

	# 4. Desktop Full Map showing Defeated Boss Green Checkmark + Sealed Final Gate
	sess.full_map.open_map()
	for _i in 6:
		await get_tree().process_frame
	await _snap("qa_v40_04_win_map.png")
	sess.full_map.close_map()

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

	# 5. Android Icon-Only HUD + 4-Icon Top Bar w/ Quest Badge + Genshin-Style Combat Arc
	await _snap("qa_v40_05_android_hud.png")

	# 6. Android Gamified 3D Gear & Shop Screen
	and_sess.menus.open_inventory()
	for _i in 8:
		await get_tree().process_frame
	await _snap("qa_v40_06_android_gear.png")
	and_sess.menus.close_all()

	and_sess.queue_free()
	SaveManager.platform_preview_override = ""
	SaveManager.apply_settings()
