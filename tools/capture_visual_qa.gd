extends Node

# Visual QA screenshot capture harness (v4.1.0 — Pro Controls, Multi-Tone 3D & Shrine Teleport Update)
# Captures 8 live Vulkan GPU frames into tools/renders/qa_v41_*.png!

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
	# 1. Windows Main Menu with Easy / Hard / Hell Difficulty Bar!
	SaveManager.platform_preview_override = "desktop"
	SaveManager.graphics_quality = 2
	SaveManager.show_profiler_overlay = false
	SaveManager.apply_settings()
	GameManager.set_difficulty_mode("hard")

	var mm_ps := load("res://scenes/main_menu.tscn") as PackedScene
	var mm := mm_ps.instantiate()
	add_child(mm)
	for _i in 10:
		await get_tree().process_frame
	await _snap("qa_v41_01_main_menu.png")
	mm.queue_free()
	await get_tree().process_frame

	# 2. Windows Gameplay HUD (Clean — NO yellow Goal box, compact Keys x4, Multi-Tone Legendary Paladin!)
	GameManager.reset_new_game(7777, "campaign")
	GameManager.unlock_weapon("rare_sword")
	GameManager.unlock_weapon("epic_sword")
	GameManager.unlock_weapon("legendary_sword")
	GameManager.grant_armor("rare_armor", false)
	GameManager.grant_armor("epic_armor", false)
	GameManager.grant_armor("legendary_armor", true)
	GameManager.equip_weapon("legendary_sword")
	GameManager.add_gold(850)
	GameManager.add_key("bronze_key", "Bronze Key")
	GameManager.add_key("crypt_key", "Crypt Key")
	GameManager.add_key("rime_seal_key", "Rime Seal Key")
	GameManager.add_key("foundry_master_key", "Foundry Key")
	GameManager.necrolord_defeated_flag = true
	GameManager.discovered_rooms["room_01_entrance"] = true
	GameManager.discovered_rooms["room_02_barracks"] = true
	GameManager.discovered_rooms["room_13_ossuary_vault"] = true
	GameManager.cleared_rooms["room_02_barracks"] = true
	GameManager.unlock_waystone("room_07_shrine", "Act II — Shrine of Iron")
	GameManager.unlock_waystone("room_11_threshold", "Act III — Sanctum Shrine")
	for _k in range(6):
		GameManager.on_enemy_killed_detailed("skeleton_warrior", Vector3.ZERO, false, false)

	var gw_ps := load("res://scenes/game_world.tscn") as PackedScene
	var sess := gw_ps.instantiate() as GameSession
	add_child(sess)
	for _i in 18:
		await get_tree().physics_frame
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	sess.world.player.global_position = Vector3(2.4, 0.2, 4.2)
	sess.world.player._cam_yaw = deg_to_rad(25.0)
	sess.world.player._cam_pitch = -0.26
	sess.world.player._apply_camera_rotation()
	for _i in 10:
		await get_tree().physics_frame
	var draw_calls := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var static_mem_mb := Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)
	print("[VisualQA Metrics] DrawCalls=%d | StaticRAM=%.1fMB | LiveEnemies=%d" % [
		int(draw_calls), static_mem_mb, get_tree().get_nodes_in_group("enemies").size()
	])
	await _snap("qa_v41_02_win_hud.png")

	# 3. Eldrin's 10% Off Gear & Shop showing Multi-Tone Legendary Paladin Plate + Crimson Cape!
	sess.menus.open_merchant()
	for _i in 8:
		await get_tree().process_frame
	await _snap("qa_v41_03_win_gear_legendary.png")
	sess.menus.close_all()

	# 4. Shrine Teleport Map Mode (7 real Waystones pulsing + 4 distinct Guide dots!)
	sess.full_map.open_map(true)
	for _i in 6:
		await get_tree().process_frame
	await _snap("qa_v41_04_shrine_teleport_map.png")
	sess.full_map.close_map()

	# 5. Playful Campaign Ending Card crediting Game Developer: Jinsu J!
	GameManager.set_difficulty_mode("hell")
	sess.ending_seq.show_epilogue_card_immediately(1)
	for _i in 6:
		await get_tree().process_frame
	await _snap("qa_v41_08_ending_jinsu.png")
	get_tree().paused = false
	sess.queue_free()
	await get_tree().process_frame

	# ================= ANDROID 20:9 PHONE PREVIEW =================
	SaveManager.platform_preview_override = "android"
	SaveManager.graphics_quality = 1
	SaveManager.apply_settings()
	GameManager.set_difficulty_mode("hell")
	GameManager.equip_armor_piece("rare_armor")
	GameManager.equip_weapon("rare_sword")

	# 6. Android Boss Rush (7-button transparent ARPG controls, NO empty minimap, colorful Forge Golem!)
	var rush_ps := load("res://scenes/boss_rush.tscn") as PackedScene
	var rush := rush_ps.instantiate() as BossRushController
	add_child(rush)
	for _i in 12:
		await get_tree().physics_frame
	# Switch round 1 to Infernal Forge Golem for visual check of multi-tone boss palette!
	if rush.current_boss != null:
		rush.current_boss.queue_free()
	var fg := InfernalForgeGolem.new()
	fg.position = Vector3(0.0, 0.1, -4.5)
	rush.arena_root.add_child(fg)
	rush.current_boss = fg
	fg.activate_boss()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	for _i in 12:
		await get_tree().physics_frame
	await _snap("qa_v41_05_boss_rush_android.png")

	# 7. Android Gear & Shop Modal (Multi-Tone Rare Cobalt Armor + Frost Shield, zero bottom clipping!)
	rush.menus.open_inventory()
	for _i in 8:
		await get_tree().process_frame
	await _snap("qa_v41_06_android_gear.png")
	rush.menus.close_all()

	# 8. Dedicated Boss Rush Champion Victory Popup (with Jinsu J & HELL CONQUEROR!)
	SaveManager.record_boss_rush_result(69.0, "MYTHIC")
	rush.menus.open_victory()
	for _i in 6:
		await get_tree().process_frame
	await _snap("qa_v41_07_boss_rush_victory.png")

	rush.queue_free()
	SaveManager.platform_preview_override = ""
	GameManager.set_difficulty_mode("hard")
	SaveManager.apply_settings()
