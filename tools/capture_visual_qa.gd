extends Node

# Visual QA screenshot capture harness (v3.1.0)
# Renders 10 live Vulkan Forward+ Ultra GPU frames into tools/renders/qa_v31_*.png
# Covers BOTH Desktop (Windows) & Android previews, new camera/guide/map, and the Cinematic Dawn Ending!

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

	# 1. Desktop Main Menu
	var menu_ps := load("res://scenes/main_menu.tscn") as PackedScene
	var menu := menu_ps.instantiate()
	add_child(menu)
	for _i in 12:
		await get_tree().process_frame
	await _snap("qa_v31_01_desktop_main_menu.png")
	menu.queue_free()
	await get_tree().process_frame

	# Launch Campaign with rich gear & discovered rooms
	GameManager.reset_new_game(7777, "campaign")
	GameManager.award_xp(420)
	GameManager.unlock_weapon("frostmourne_blade")
	GameManager.unlock_weapon("astral_greatspear")
	GameManager.grant_armor("vanguard_helm", true)
	GameManager.grant_armor("vanguard_cuirass", true)
	GameManager.grant_armor("vanguard_greaves", true)
	GameManager.equip_weapon("frostmourne_blade")
	GameManager.add_gold(480)
	for rid: String in [
		"room_01_entrance", "room_02_guard_hall", "room_03_treasure_alcove",
		"room_04_armory", "room_05_crossroads", "room_06_spike_gauntlet",
		"room_07_shrine", "room_12_boss_arena"
	]:
		GameManager.discovered_rooms[rid] = true
	GameManager.unlock_waystone("room_07_shrine", "Act II — Shrine of Iron")

	var gw_ps := load("res://scenes/game_world.tscn") as PackedScene
	var sess := gw_ps.instantiate() as GameSession
	add_child(sess)
	for _i in 18:
		await get_tree().physics_frame
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	# 2. Desktop Gameplay HUD: Improved wider anti-zoom camera + 3D Guide Chevron + Upgraded Minimap + Wayfinder Card
	for tag: String in ["light_1", "heavy", "skill_0", "parry", "finisher"]:
		GameManager.register_style_action(tag, 18.0, 12.0, true)
	sess.world.player.global_position = Vector3(2.4, 0.2, 4.2)
	sess.world.player._cam_yaw = deg_to_rad(25.0)
	sess.world.player._cam_pitch = -0.26
	sess.world.player._apply_camera_rotation()
	for _i in 12:
		await get_tree().physics_frame
	await _snap("qa_v31_02_desktop_gameplay_hud.png")

	# 3. Desktop Full Map Overlay [M]
	sess.full_map.open_map()
	for _i in 6:
		await get_tree().process_frame
	await _snap("qa_v31_03_desktop_full_map.png")
	sess.full_map.close_map()

	# 4. Desktop Hero Book (Simplified all-ages Skills tab + gradient header)
	sess.tome.open_tome(0)
	for _i in 6:
		await get_tree().process_frame
	await _snap("qa_v31_04_desktop_hero_book.png")
	sess.tome.close_tome()

	# 5. Desktop Settings (strictly Windows/Desktop options only)
	sess.menus.open_settings(false)
	for _i in 6:
		await get_tree().process_frame
	await _snap("qa_v31_05_desktop_settings.png")
	sess.menus.close_all()

	sess.queue_free()
	await get_tree().process_frame

	# ================= ANDROID EDITION PREVIEW =================
	SaveManager.platform_preview_override = "android"
	SaveManager.graphics_quality = 1
	SaveManager.show_profiler_overlay = false
	SaveManager.apply_settings()

	# 6. Android Main Menu
	var and_menu := menu_ps.instantiate()
	add_child(and_menu)
	for _i in 12:
		await get_tree().process_frame
	await _snap("qa_v31_06_android_main_menu.png")
	and_menu.queue_free()
	await get_tree().process_frame

	# 7. Android Gameplay HUD + Ergonomic Touch Controls + Clickable Prompt (Zero overlap!)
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
	await _snap("qa_v31_07_android_gameplay_touch.png")

	# 8. Android Settings (strictly Android options only — zero Desktop/Keyboard/Mouse/F3)
	and_sess.menus.open_settings(false)
	for _i in 6:
		await get_tree().process_frame
	await _snap("qa_v31_08_android_settings.png")
	and_sess.menus.close_all()

	and_sess.queue_free()
	await get_tree().process_frame

	# ================= CINEMATIC DAWN ENDING SEQUENCE =================
	SaveManager.platform_preview_override = "desktop"
	SaveManager.graphics_quality = 3
	SaveManager.apply_settings()

	GameManager.necrolord_defeated_flag = true
	GameManager.frost_lich_defeated_flag = true
	GameManager.forge_golem_defeated_flag = true
	GameManager.matriarch_defeated_flag = true
	GameManager.astral_seraph_defeated_flag = true
	GameManager.boss_defeated_flag = true

	var end_sess := gw_ps.instantiate() as GameSession
	add_child(end_sess)
	for _i in 16:
		await get_tree().physics_frame
	end_sess.world.player.global_position = Vector3(6.0, 0.2, -74.0)
	end_sess.world._activate_room("room_12_boss_arena")
	end_sess.hud.visible = false
	end_sess.ending_seq.start_ending(end_sess.world)
	for _i in 35:
		await get_tree().process_frame
	await _snap("qa_v31_09_ending_dawn_cutscene.png")

	# 10. Final S+ True Secret Ending Legend Card
	end_sess.ending_seq.show_epilogue_card_immediately(2)
	for _i in 6:
		await get_tree().process_frame
	await _snap("qa_v31_10_ending_true_legend.png")

	end_sess.queue_free()
	SaveManager.platform_preview_override = ""
	SaveManager.apply_settings()
