extends Node

# Visual QA screenshot capture harness (v4.2.0 — Polish, Bugfixes, Aegis Dome, Zoomable Map & Mobile Ergonomics)
# Captures 8 live Vulkan GPU frames into tools/renders/qa_v42_*.png!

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
	# ================= DESKTOP 16:9 VISUAL CHECKS =================
	SaveManager.platform_preview_override = "desktop"
	SaveManager.graphics_quality = 2
	SaveManager.ui_text_scale = 1.0
	SaveManager.show_profiler_overlay = false
	SaveManager.apply_settings()
	GameManager.set_difficulty_mode("hard")

	# 1. Colorful Multi-Tone Regular Monsters + 3D Cyan Aegis Energy Dome + Zero Side Text!
	GameManager.reset_new_game(7777, "endless_abyss")
	GameManager.add_gold(900)
	GameManager.purchase_armor("epic_armor") # Epic Armor + Spike Shield, STILL holding Common Sword!
	var abyss_ps := load("res://scenes/endless_abyss.tscn") as PackedScene
	var abyss := abyss_ps.instantiate() as EndlessAbyssController
	add_child(abyss)
	for _i in 14:
		await get_tree().physics_frame
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	# Spawn showcase trio of newly multi-tone painted regular monsters right in front of Hero!
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await get_tree().process_frame
	var m1 := VoidWeaver.new()
	m1.position = Vector3(-2.6, 0.1, -3.4)
	abyss.floor_root.add_child(m1)
	var m2 := BlightedAlchemist.new()
	m2.position = Vector3(0.0, 0.1, -4.0)
	abyss.floor_root.add_child(m2)
	var m3 := FrostWraith.new()
	m3.position = Vector3(2.6, 0.1, -3.4)
	abyss.floor_root.add_child(m3)
	abyss.player.global_position = Vector3(0.0, 0.25, 1.8)
	abyss.player._cam_yaw = 0.0
	abyss.player._cam_pitch = -0.34
	abyss.player._apply_camera_rotation()
	# Trigger Shield Skill [3] to capture the Block_Attack slam & glowing 3D Cyan Aegis Dome!
	abyss.player.try_cast_skill(2)
	for _i in 10:
		await get_tree().physics_frame
	await _snap("qa_v42_01_colorful_monsters_aegis.png")
	abyss.queue_free()
	await get_tree().process_frame

	# 2. Campaign Gameplay: Emptied Gold Chest + Floating Near-Object [E] Open Pill + Circular Radar Minimap!
	GameManager.reset_new_game(7777, "campaign")
	GameManager.add_gold(500)
	GameManager.purchase_armor("epic_armor")
	GameManager.discovered_rooms["room_01_entrance"] = true
	GameManager.discovered_rooms["room_02_barracks"] = true
	GameManager.discovered_rooms["room_04_armory"] = true
	GameManager.discovered_rooms["room_07_shrine"] = true
	GameManager.cleared_rooms["room_02_barracks"] = true
	GameManager.unlock_waystone("room_07_shrine", "Act II — Shrine of Iron")

	var gw_ps := load("res://scenes/game_world.tscn") as PackedScene
	var sess := gw_ps.instantiate() as GameSession
	add_child(sess)
	for _i in 14:
		await get_tree().physics_frame
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	# Place a Gold Chest right next to player, open it & let it empty cleanly, plus a 2nd closed chest showing near-object [E] Open pill!
	var open_gold := TreasureChest.new()
	open_gold.chest_id = "qa_emptied_gold"
	open_gold.is_gold_chest = true
	open_gold.gold_reward = 75
	open_gold.position = Vector3(-1.8, 0.0, 1.5)
	sess.world.room_nodes["room_01_entrance"].add_child(open_gold)
	var closed_gold := TreasureChest.new()
	closed_gold.chest_id = "qa_closed_gold"
	closed_gold.is_gold_chest = true
	closed_gold.gold_reward = 90
	closed_gold.position = Vector3(1.6, 0.0, 1.5)
	sess.world.room_nodes["room_01_entrance"].add_child(closed_gold)

	sess.world.player.global_position = Vector3(0.4, 0.25, 2.2)
	sess.world.player._cam_yaw = deg_to_rad(-18.0)
	sess.world.player._cam_pitch = -0.38
	sess.world.player._apply_camera_rotation()
	open_gold.interact(sess.world.player)
	# Wait 0.9s for lid animation + empty-chest swap!
	await get_tree().create_timer(0.95).timeout
	for _i in 6:
		await get_tree().physics_frame
	await _snap("qa_v42_02_gold_chest_emptied.png")

	# 3. Bold Condensed Desktop GEAR & SHOP (Epic Armor owned -> Common Sword STILL equipped!)
	sess.menus.open_inventory()
	for _i in 8:
		await get_tree().process_frame
	await _snap("qa_v42_03_win_gear_condensed.png")
	sess.menus.close_all()

	# 4. Desktop Full Map with 360-deg Circular Radar Marker & Zoom Buttons!
	sess.full_map.open_map(false)
	for _i in 8:
		await get_tree().process_frame
	await _snap("qa_v42_04_win_map_radar.png")
	sess.full_map.close_map()

	# ================= ANDROID PHONE PREVIEW (1.22x CONTROLS + 1.12x TEXT + 1.75x ZOOM MAP) =================
	SaveManager.platform_preview_override = "android"
	SaveManager.graphics_quality = 1
	SaveManager.android_control_scale = 1.22
	SaveManager.ui_text_scale = 1.12
	SaveManager.apply_settings()
	sess.world.player.global_position = Vector3(-1.0, 0.25, 4.4) # Near Entrance Shrine / Waystone!
	sess.world.player._cam_yaw = deg_to_rad(32.0)
	sess.world.player._cam_pitch = -0.34
	sess.world.player._apply_camera_rotation()
	# Place a Shrine right ahead so near-object 1-word "Shrine" pill floats cleanly in the middle!
	var demo_shrine := UpgradeShrine.new()
	demo_shrine.position = Vector3(-2.1, 0.0, 3.3)
	sess.world.room_nodes["room_01_entrance"].add_child(demo_shrine)
	for _i in 12:
		await get_tree().physics_frame
	await _snap("qa_v42_05_android_hud_prompt.png")

	# 6. Android 1.75x Zoomed Full Map centered on Hero + Circular Radar Cone + Big Text + +/- Buttons!
	sess.full_map.open_map(false)
	for _i in 8:
		await get_tree().process_frame
	await _snap("qa_v42_06_android_map_zoomed.png")
	sess.full_map.close_map()

	# 7. Android Bold Condensed GEAR & SHOP (zero clipped potions, zero explanation walls!)
	sess.menus.open_inventory()
	for _i in 8:
		await get_tree().process_frame
	await _snap("qa_v42_07_android_gear_condensed.png")
	sess.menus.close_all()

	# 8. Android Settings Panel showing Text Size & Control Size Sliders (zero Desktop options!)
	sess.menus.open_settings(false)
	for _i in 8:
		await get_tree().process_frame
	await _snap("qa_v42_08_android_settings_sizes.png")
	sess.menus.close_all()

	sess.queue_free()
	SaveManager.platform_preview_override = ""
	SaveManager.ui_text_scale = 1.0
	SaveManager.android_control_scale = 1.22
	GameManager.set_difficulty_mode("hard")
	SaveManager.apply_settings()
