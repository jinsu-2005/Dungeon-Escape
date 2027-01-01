extends Node

# Milestone 1 Visual QA capture — 8 live Desktop Vulkan Forward+ Ultra screenshots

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
		print("[VisualQA-M1] Saved ", OUT_DIR + filename)


func _capture_sequence() -> void:
	SaveManager.graphics_quality = 3 # Ultra Forward+
	SaveManager.touch_controls_mode = "off"
	SaveManager.apply_settings()

	# 1. Main Menu (Forward+ Ultra)
	var menu_ps := load("res://scenes/main_menu.tscn") as PackedScene
	var menu := menu_ps.instantiate()
	add_child(menu)
	for _i in 10:
		await get_tree().process_frame
	await _snap("qa_m1_01_main_menu.png")
	menu.queue_free()
	await get_tree().process_frame

	# 2. Entrance Chamber with new Mana Bar + 4-Slot Skill Bar
	GameManager.reset_new_game(7777)
	GameManager.unlock_weapon("greatsword")
	GameManager.unlock_weapon("ember_staff")
	GameManager.unlock_relic("titans_sigil")
	var gw_ps := load("res://scenes/game_world.tscn") as PackedScene
	var sess := gw_ps.instantiate() as GameSession
	add_child(sess)
	for _i in 20:
		await get_tree().physics_frame
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	await _snap("qa_m1_02_entrance_hud.png")

	# 3. Molten Causeway (Animated Lava Shader + Crossbowmen)
	sess.world.player.global_position = Vector3(-5.8, 0.2, -56.0)
	sess.world.player._cam_yaw = deg_to_rad(90.0)
	sess.world.player._cam_pitch = -0.32
	sess.world.player._apply_camera_rotation()
	sess.world._activate_room("room_14_molten_bridge")
	for _i in 22:
		await get_tree().physics_frame
	await _snap("qa_m1_03_molten_causeway.png")

	# 4. Ossuary Vault — The Crypt Necrolord Mid-Boss!
	sess.world.player.global_position = Vector3(-21.5, 0.2, -42.0)
	sess.world.player._cam_yaw = deg_to_rad(90.0)
	sess.world.player._cam_pitch = -0.26
	sess.world.player._apply_camera_rotation()
	sess.world._activate_room("room_13_ossuary_vault")
	for _i in 22:
		await get_tree().physics_frame
	await _snap("qa_m1_04_ossuary_necrolord.png")

	# 5. Shrine of Iron + Merchant Eldrin + Arcane Crystal Shader
	sess.world.player.global_position = Vector3(17.8, 0.2, -23.0)
	sess.world.player._cam_yaw = deg_to_rad(-28.0)
	sess.world.player._cam_pitch = -0.28
	sess.world.player._apply_camera_rotation()
	sess.world._activate_room("room_07_shrine")
	for _i in 18:
		await get_tree().physics_frame
	await _snap("qa_m1_05_shrine_merchant.png")

	# 6. Hall of Champions (3-Wave Arena Brazier)
	sess.world.player.global_position = Vector3(18.0, 0.2, -56.0)
	sess.world.player._cam_yaw = deg_to_rad(-90.0)
	sess.world.player._cam_pitch = -0.28
	sess.world.player._apply_camera_rotation()
	sess.world._activate_room("room_16_hall_of_champions")
	for _i in 18:
		await get_tree().physics_frame
	await _snap("qa_m1_06_champions_arena.png")

	# 7. Boss Arena — Obsidian Warden + Portal Vortex Shader + Forward+ Volumetric Fog/SSAO
	sess.world.player.global_position = Vector3(6.0, 0.2, -69.5)
	sess.world.player._cam_yaw = 0.0
	sess.world.player._cam_pitch = -0.26
	sess.world.player._apply_camera_rotation()
	sess.world._activate_room("room_12_boss_arena")
	for _i in 22:
		await get_tree().physics_frame
	await _snap("qa_m1_07_boss_ultra.png")

	# 8. Active Fireball / Whirlwind Skill & Merchant Shop UI check
	sess.world.player.global_position = Vector3(6.0, 0.2, -71.0)
	sess.world.player.try_cast_skill(2) # Aegis Shockwave + Shield!
	for _i in 14:
		await get_tree().physics_frame
	await _snap("qa_m1_08_skill_combat.png")

	SaveManager.touch_controls_mode = "auto"
	sess.queue_free()
