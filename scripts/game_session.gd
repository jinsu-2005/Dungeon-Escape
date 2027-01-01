class_name GameSession
extends Node

var world: DungeonWorld
var screen_fx: ScreenFXOverlay
var hud: GameHUD
var menus: MenusOverlay
var full_map: FullMapOverlay
var ending_seq: EndingSequence
var profiler: ProfilerOverlay


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not GameManager.run_active:
		GameManager.reset_new_game()
	GameManager.game_mode = "campaign"

	world = DungeonWorld.new()
	world.name = "DungeonWorld"
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)

	screen_fx = ScreenFXOverlay.new()
	screen_fx.name = "ScreenFXOverlay"
	add_child(screen_fx)

	hud = GameHUD.new()
	hud.name = "GameHUD"
	hud.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(hud)

	menus = MenusOverlay.new()
	menus.name = "MenusOverlay"
	add_child(menus)

	full_map = FullMapOverlay.new()
	full_map.name = "FullMapOverlay"
	add_child(full_map)

	ending_seq = EndingSequence.new()
	ending_seq.name = "EndingSequence"
	add_child(ending_seq)

	profiler = ProfilerOverlay.new()
	profiler.name = "ProfilerOverlay"
	add_child(profiler)

	# Wire Android TouchControls & HUD clickable shortcuts directly to PlayerController
	if world.player and hud.touch_controls:
		hud.touch_controls.move_changed.connect(world.player.set_touch_move_vector)
		hud.touch_controls.look_delta.connect(world.player.add_touch_look_delta)
		hud.touch_controls.attack_pressed.connect(world.player.trigger_touch_attack)
	hud.touch_pause_pressed.connect(menus.open_pause)
	hud.touch_inventory_pressed.connect(menus.open_inventory)
	hud.map_requested.connect(_toggle_full_map)
	hud.quests_requested.connect(func() -> void:
		if full_map.is_open():
			full_map.close_map()
		if menus.active_modal == menus.quests_panel:
			menus.close_all()
		elif not menus.is_any_open():
			menus.open_quests()
	)
	hud.guide_clicked.connect(_toggle_full_map)
	hud.prompt_clicked.connect(func() -> void:
		if world and world.player:
			world.player.trigger_interact()
	)

	menus.resume_requested.connect(_on_resume)
	menus.respawn_requested.connect(_on_respawn)
	menus.return_to_menu_requested.connect(_on_return_menu)
	menus.play_again_requested.connect(_on_play_again)
	menus.ng_plus_requested.connect(_on_start_ng_plus)
	menus.map_requested.connect(_toggle_full_map)
	menus.shrine_teleport_requested.connect(func() -> void:
		if full_map != null and not ending_seq.is_active():
			full_map.open_map(true)
	)
	full_map.closed.connect(_on_resume)

	ending_seq.keep_exploring_requested.connect(func() -> void:
		if hud:
			hud.visible = true
		_on_resume()
	)
	ending_seq.ng_plus_requested.connect(_on_start_ng_plus)
	ending_seq.return_to_menu_requested.connect(_on_return_menu)

	GameManager.shrine_opened.connect(menus.open_shrine)
	GameManager.merchant_opened.connect(menus.open_merchant)
	GameManager.quest_dialogue_requested.connect(menus.open_npc_dialogue)
	GameManager.character_tome_requested.connect(func(_tab: int) -> void:
		if not menus.is_any_open() and not full_map.is_open() and not ending_seq.is_active():
			menus.open_inventory()
	)
	GameManager.full_map_requested.connect(_toggle_full_map)
	GameManager.player_died.connect(_on_player_died)
	GameManager.victory_achieved.connect(_on_victory)

	if not SaveManager.is_touch_enabled() and DisplayServer.get_name() != "headless":
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		GameManager.request_autosave(true)


func _toggle_full_map() -> void:
	if ending_seq.is_active():
		return
	if full_map.is_open():
		full_map.close_map()
	elif not menus.is_any_open():
		full_map.open_map()


func _unhandled_input(event: InputEvent) -> void:
	if ending_seq.is_active():
		return
	if event.is_action_pressed("pause"):
		if full_map.is_open():
			full_map.close_map()
		elif menus.is_any_open():
			if menus.active_modal != menus.death_panel and menus.active_modal != menus.victory_panel:
				menus.close_all()
		else:
			menus.open_pause()
		get_viewport().set_input_as_handled()
	elif InputMap.has_action("toggle_map") and event.is_action_pressed("toggle_map"):
		_toggle_full_map()
		get_viewport().set_input_as_handled()
	elif InputMap.has_action("toggle_quests") and event.is_action_pressed("toggle_quests"):
		if full_map.is_open():
			full_map.close_map()
		elif not menus.is_any_open():
			menus.open_quests()
		elif menus.active_modal == menus.quests_panel:
			menus.close_all()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("inventory") or (InputMap.has_action("character_tome") and event.is_action_pressed("character_tome")):
		if full_map.is_open():
			full_map.close_map()
		elif not menus.is_any_open():
			menus.open_inventory()
		elif menus.active_modal == menus.inventory_panel:
			menus.close_all()
		get_viewport().set_input_as_handled()


func _on_resume() -> void:
	if not SaveManager.is_touch_enabled() and DisplayServer.get_name() != "headless":
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _on_respawn() -> void:
	if world:
		world.respawn_player_at_checkpoint()
	_on_resume()


func _on_player_died() -> void:
	get_tree().create_timer(1.25, true, false, true).timeout.connect(func() -> void:
		if is_instance_valid(menus):
			menus.open_death()
	)


func _on_victory() -> void:
	if ending_seq != null:
		if hud:
			hud.visible = false
		ending_seq.start_ending(world)
	else:
		menus.open_victory()


func _on_return_menu() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _on_play_again() -> void:
	GameManager.reset_new_game()
	SaveManager.save_game()
	get_tree().change_scene_to_file("res://scenes/game_world.tscn")


func _on_start_ng_plus() -> void:
	GameManager.start_new_game_plus()
	SaveManager.save_game()
	get_tree().change_scene_to_file("res://scenes/game_world.tscn")
