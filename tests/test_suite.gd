extends Node

# Comprehensive headless automated QA test suite for Dungeon Escape v4.0.0 (Godot 4.8)
# Run with: godot --headless --path . res://tests/test_suite.tscn

var passed: int = 0
var failed: int = 0


func _ready() -> void:
	await _run_all()
	print("Results: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)


func assert_true(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("FAIL: %s" % label)


func assert_eq(actual, expected, label: String) -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected %s, got %s" % [label, str(expected), str(actual)])


func _run_all() -> void:
	await get_tree().process_frame
	_test_52_room_graph_and_5_boss_gate()
	_test_svg_icon_pack()
	_test_v4_swords_armors_potions_and_quests()
	_test_save_v1_to_v5_migration_and_corruption_recovery()
	await _test_status_effects_and_poison_cure()
	await _test_platform_separation_and_ending()
	await _test_ui_layout_multi_resolution()
	await _test_live_world_culling_lazy_enemies_chests_and_gate()
	await _test_endless_abyss_and_boss_rush()


func _test_52_room_graph_and_5_boss_gate() -> void:
	assert_eq(DungeonData.ROOMS.size(), 52, "52 handcrafted 7-Act dungeon rooms defined")
	assert_eq(DungeonData.DOORS.size(), 58, "58 physical DoorGates defined across Acts I-VII")
	assert_eq(DungeonData.WAYSTONE_ROOMS.size(), 7, "7 Shrine Waystone fast-travel hubs defined")
	assert_eq(DungeonData.SUB_BOSS_ROOMS.size(), 5, "5 Sub-Boss Seal rooms defined")
	assert_eq(DungeonData.check_room_overlaps().size(), 0, "Zero overlapping room grid cells across all 52 rooms")
	var unreachable := DungeonData.check_all_rooms_reachable("room_01_entrance")
	assert_eq(unreachable.size(), 0, "All 52 rooms reachable even with 5-Sub-Boss Final Gate (unreachable=%s)" % str(unreachable))
	assert_true(DungeonData.goal_reachable("room_01_entrance", "room_12_boss_arena"), "Obsidian Warden Arena reachable after 5 Sub-Bosses")
	for rid: String in DungeonData.ROOMS.keys():
		assert_true(DungeonData.goal_reachable(rid, "room_01_entrance"), "Room %s can return to entrance (zero soft-lock)" % rid)
	assert_eq(DungeonData.pacing_problems().size(), 0, "Critical path pacing curve passes rest-before-climax rules")


func _test_svg_icon_pack() -> void:
	assert_true(IconRegistry.ICON_PATHS.size() >= 30, "At least 30 custom SVG icons registered")
	for raw_id in IconRegistry.ICON_PATHS.keys():
		var icon_id: String = str(raw_id)
		var tex := IconRegistry.get_icon(icon_id)
		assert_true(tex != null, "SVG icon '%s' loads cleanly as Texture2D" % icon_id)


func _test_v4_swords_armors_potions_and_quests() -> void:
	GameManager.reset_new_game(4242)
	assert_eq(GameManager.gold, 35, "Starting gold is 35")
	assert_eq(GameManager.weapons_db.size(), 4, "Exactly 4 Swords registered (Common/Rare/Epic/Legendary)")
	assert_eq(GameManager.WEAPON_ORDER, ["common_sword", "rare_sword", "epic_sword", "legendary_sword"], "4 clean Sword IDs")
	assert_eq(EquipmentSystem.ARMOR_DB.size(), 4, "Exactly 4 Armors registered (Common/Rare/Epic/Legendary)")
	assert_eq(EquipmentSystem.ARMOR_ORDER, ["common_armor", "rare_armor", "epic_armor", "legendary_armor"], "4 clean Armor IDs")
	assert_eq(GameManager.consumables_db.size(), 3, "Exactly 3 Potions registered (Health/Power/Shield)")
	assert_eq(GameManager.get_max_potions(), 10, "Max carried potions is 10 each")
	assert_eq(QuestSystem.QUEST_ORDER.size(), 8, "Exactly 8 streamlined Gold/Potion quests defined")
	assert_eq(QuestSystem.NPC_DB.size(), 4, "4 Hub Quest NPCs defined (Vex, Lyra, Torin, Morwen)")

	# Verify NO quest rewards weapons, armor, or runes
	for qid: String in QuestSystem.QUEST_ORDER:
		var q: Dictionary = QuestSystem.QUEST_DB[qid]
		assert_true(int(q.get("reward_gold", 0)) > 0, "Quest %s grants Gold" % qid)
		assert_true(not q.has("reward_weapon") and not q.has("reward_armor") and not q.has("reward_rune_type"), "Quest %s rewards ONLY Gold & Potions" % qid)

	# Direct Gold buying for Swords & Armors + duplicate chest unlocks convert to Gold
	GameManager.add_gold(2000)
	assert_true(GameManager.purchase_weapon("rare_sword"), "Buy Rare Sword with Gold")
	assert_eq(GameManager.equipped_weapon_id, "rare_sword", "Purchased Rare Sword auto-equips")
	var gold_before_dup := GameManager.gold
	GameManager.unlock_weapon("rare_sword")
	assert_true(GameManager.gold > gold_before_dup, "Duplicate Rare Sword chest unlock converts to Gold")

	assert_true(GameManager.purchase_armor("epic_armor"), "Buy Epic Armor with Gold")
	assert_eq(GameManager.equipment.equipped_armor_id, "epic_armor", "Purchased Epic Armor auto-equips")
	assert_true(GameManager.equipment.is_poison_immune(), "Epic Armor grants Poison Immunity")
	var gold_before_adup := GameManager.gold
	GameManager.grant_armor("epic_armor", false)
	assert_true(GameManager.gold > gold_before_adup, "Duplicate Epic Armor chest unlock converts to Gold")

	# Buy up to max 10 potions each
	GameManager.add_gold(1500)
	var added := GameManager.add_consumable("health_potion", 20)
	assert_eq(int(GameManager.consumables.get("health_potion", 0)), 10, "Health Potions cap cleanly at 10")
	assert_eq(added, 7, "add_consumable returns exact count added (10 - 3 = 7)")
	assert_true(not GameManager.purchase_consumable("health_potion", 25), "Cannot buy Health Potion above cap 10")

	# Meeting an NPC unlocks ALL of that NPC's quests + Claim anywhere via Quest badge
	var lyra_unlocked := GameManager.quests.unlock_all_for_npc("lyra")
	assert_eq(lyra_unlocked, 2, "Meeting Archivist Lyra unlocks all 2 of her quests immediately")
	for _k in range(6):
		GameManager.on_enemy_killed_detailed("skeleton_warrior", Vector3.ZERO, false, false)
	assert_true(GameManager.quests.get_claimable_count() >= 1, "Killing 6 monsters makes Vex quest claimable on HUD badge")
	var gold_before_claim := GameManager.gold
	assert_true(GameManager.claim_quest("q_vex_crypt_cull"), "Claim Vex quest reward anywhere")
	assert_true(GameManager.gold >= gold_before_claim + 120, "Claimed Vex quest awarded Gold")

	# Torin's Shrine Upgrade quest (replaced broken Rune quest)
	GameManager.quests.unlock_all_for_npc("torin")
	assert_true(GameManager.purchase_upgrade("vitality"), "Purchase Shrine Vitality upgrade")
	assert_true(GameManager.quests.can_claim_quest("q_torin_shrine_upgrade"), "Shrine upgrade completes Torin's 1st quest")
	assert_true(GameManager.claim_quest("q_torin_shrine_upgrade"), "Claim Torin Shrine Upgrade quest reward")


func _test_save_v1_to_v5_migration_and_corruption_recovery() -> void:
	const TEST_PATH := "user://qa_test_save_v5.json"
	var v1_legacy := {"version": 1, "gold": 111, "current_room_id": "room_07_shrine", "run_seed": "9999", "upgrades": {"vitality": 1}, "unlocked_weapons": ["broadsword", "frostmourne_blade"], "equipped_weapon_id": "frostmourne_blade", "consumables": {"health_potion": 2, "overdrive_draft": 2, "ironbark_elixir": 1}}
	var v5_latest := {"version": 5, "gold": 444, "current_room_id": "room_51_shrine_of_stars", "run_seed": "9999", "ng_plus_tier": 1}
	assert_eq(SaveManager.save_atomic(TEST_PATH, v1_legacy), OK, "Atomic save v1 succeeds")
	var mig := SaveManager.load_save_file(TEST_PATH)
	assert_eq(int(mig.get("version", 0)), 5, "Legacy v1 save migrates cleanly to v5")
	assert_eq(str(mig.get("equipped_weapon_id", "")), "epic_sword", "Legacy frostmourne_blade migrates to epic_sword")
	var cons: Dictionary = mig.get("consumables", {})
	assert_eq(int(cons.get("power_potion", 0)), 2, "Legacy overdrive_draft migrates to power_potion")
	assert_eq(int(cons.get("shield_potion", 0)), 1, "Legacy ironbark_elixir migrates to shield_potion")
	assert_eq(SaveManager.save_atomic(TEST_PATH, v5_latest), OK, "Atomic save v5 succeeds (.bak holds v1)")
	var f := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	f.store_string("{\"version\": 5, \"gold\": ")
	f.close()
	var recovered := SaveManager.load_save_file(TEST_PATH)
	assert_eq(int(recovered.get("gold", 0)), 111, "Recovers valid .bak gold=111 on primary corruption")
	assert_eq(int(recovered.get("version", 0)), 5, "Recovered .bak migrated cleanly to v5")
	for p: String in [TEST_PATH, TEST_PATH + ".bak", TEST_PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _test_status_effects_and_poison_cure() -> void:
	GameManager.reset_new_game(4444)
	# Test Poison Rebalance on Player + Health Potion curing Poison!
	var p := PlayerController.new()
	add_child(p)
	await get_tree().physics_frame
	assert_true(p.find_child("FloorGuideChevron", true, false) == null, "3D floor guide arrow removed from PlayerController")
	assert_true(p.status.apply_status("poison", 14.0, 6.0, 5, false), "Apply Poison to player")
	assert_eq(p.status.get_stacks("poison"), 2, "Player Poison stacks capped at 2 (rebalanced)")
	assert_eq(p.status.get_healing_multiplier(), 1.0, "Poison no longer reduces Health Potion healing")
	GameManager.player_hp = GameManager.get_max_hp() - 20.0
	assert_true(GameManager.use_consumable("health_potion"), "Health Potion usable while poisoned")
	assert_true(not p.status.has_status("poison"), "Health Potion immediately cures Poison!")
	p.queue_free()
	await get_tree().process_frame

	# Enemy Frostbite Shatter + Bleed Hemorrhage
	var dummy := Node3D.new()
	var hc := HealthComponent.new()
	hc.name = "HealthComponent"
	dummy.add_child(hc)
	hc.setup(200.0, 50.0)
	var sc := StatusComponent.new()
	sc.name = "StatusComponent"
	dummy.add_child(sc)
	sc.setup_owner(false, false)
	add_child(dummy)
	await get_tree().process_frame

	var hp_before_shatter := hc.current_hp
	sc.apply_status("frostbite", 15.0, 5.0, 3, true)
	assert_true(hc.current_hp < hp_before_shatter - 20.0, "3-stack Frostbite triggers SHATTER burst damage")
	var hp_before_bleed := hc.current_hp
	sc.apply_status("bleed", 14.0, 5.0, 3, true)
	assert_true(hc.current_hp < hp_before_bleed - 25.0, "3-stack Bleed triggers HEMORRHAGE burst")
	dummy.queue_free()
	await get_tree().process_frame


func _test_platform_separation_and_ending() -> void:
	GameManager.reset_new_game(3101, "campaign")
	var true_g := EndingSequence.calculate_ending_grade(6, 52, 20, 900.0)
	assert_eq(str(true_g["grade"]), "S+", "All 6 bosses awards S+ grade")
	assert_true(bool(true_g["is_true"]), "All 6 bosses unlocks True Secret Ending")

	var menus := MenusOverlay.new()
	add_child(menus)
	await get_tree().process_frame

	SaveManager.platform_preview_override = "desktop"
	SaveManager.apply_settings()
	assert_true(SaveManager.format_prompt("interact", "Open Chest").begins_with("["), "Desktop prompt shows key glyph")
	menus.open_settings(false)
	await get_tree().process_frame
	var desk_texts := _collect_control_texts(menus.settings_panel)
	assert_true(desk_texts.contains("Text Size") and desk_texts.contains("Mouse Speed") and desk_texts.contains("FPS Limit") and desk_texts.contains("KEYBOARD CONTROLS"), "Desktop Settings shows Text Size, Mouse Speed, FPS Limit & Keyboard Controls")
	assert_true(not desk_texts.contains("Touch") and not desk_texts.contains("Android") and not desk_texts.contains("Control Size"), "Desktop Settings NEVER mentions Touch, Android, or Control Size")
	menus.close_all()

	SaveManager.platform_preview_override = "android"
	SaveManager.apply_settings()
	assert_eq(SaveManager.format_prompt("interact", "Open"), "Open", "Android prompt is crisp 1-word action pill")
	menus.open_settings(false)
	await get_tree().process_frame
	var and_texts := _collect_control_texts(menus.settings_panel)
	assert_true(and_texts.contains("Text Size") and and_texts.contains("Control Size") and and_texts.contains("Camera Look Speed") and and_texts.contains("Battery Saver"), "Android Settings shows Text Size, Control Size, Camera Look Speed & Battery Saver")
	assert_true(not and_texts.contains("Keyboard") and not and_texts.contains("Mouse") and not and_texts.contains("FPS Limit") and not and_texts.contains("[F3]"), "Android Settings NEVER mentions Keyboard, Mouse, FPS Limit, or [F3]")
	menus.close_all()

	SaveManager.platform_preview_override = ""
	SaveManager.apply_settings()
	menus.queue_free()
	await get_tree().process_frame


func _collect_control_texts(root_node: Node) -> String:
	var parts: PackedStringArray = []
	for n in root_node.find_children("*", "Control", true, false):
		if n is OptionButton:
			var ob := n as OptionButton
			for i in ob.item_count:
				parts.append(ob.get_item_text(i))
		elif n is Label:
			parts.append((n as Label).text)
		elif n is Button:
			parts.append((n as Button).text)
	return " | ".join(parts)


func _test_ui_layout_multi_resolution() -> void:
	var sizes: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1536, 648), Vector2i(1600, 720)]
	var menu_ps := load("res://scenes/main_menu.tscn") as PackedScene
	assert_true(menu_ps != null, "MainMenu scene loads")
	for sz in sizes:
		var vp := SubViewport.new()
		vp.size = sz
		add_child(vp)
		var ui := menu_ps.instantiate() as Control
		vp.add_child(ui)
		await get_tree().process_frame
		await get_tree().process_frame
		var screen := Rect2(Vector2.ZERO, Vector2(sz))
		var offscreen_count := 0
		for n in ui.find_children("*", "Button", true, false):
			var c := n as Control
			if c.is_visible_in_tree() and not screen.encloses(c.get_global_rect()):
				offscreen_count += 1
				push_error("Off-screen button %s at %s: %s" % [c.name, str(sz), str(c.get_global_rect())])
		assert_eq(offscreen_count, 0, "MainMenu buttons enclosed at %s" % str(sz))
		assert_true(vp.gui_get_focus_owner() != null, "MainMenu has initial focus at %s" % str(sz))
		vp.queue_free()
		await get_tree().process_frame


func _test_live_world_culling_lazy_enemies_chests_and_gate() -> void:
	GameManager.reset_new_game(7777, "campaign")
	var gw_ps := load("res://scenes/game_world.tscn") as PackedScene
	var session := gw_ps.instantiate() as GameSession
	add_child(session)
	for _i in 20:
		await get_tree().physics_frame

	var world := session.world
	var player := world.player
	assert_true(world != null and player != null, "DungeonWorld & Player spawned")
	assert_true(player.is_on_floor(), "Player stands cleanly on MultiMesh dungeon floor")
	assert_eq(world.doors_by_id.size(), DungeonData.DOORS.size(), "All 58 DoorGates spawned")

	# 1. Verify True Room Visibility & Process Culling + Lazy Enemy Spawning!
	var active_rooms := 0
	var culled_rooms := 0
	for raw_rid in world.room_nodes.keys():
		var rn := world.room_nodes[str(raw_rid)] as Node3D
		if rn.visible and rn.process_mode == Node.PROCESS_MODE_INHERIT:
			active_rooms += 1
		elif not rn.visible and rn.process_mode == Node.PROCESS_MODE_DISABLED:
			culled_rooms += 1
	assert_true(active_rooms >= 2 and active_rooms <= 6, "Only current + neighbor rooms active at spawn (%d active)" % active_rooms)
	assert_true(culled_rooms >= 45, "At least 45 distant rooms fully hidden & process-disabled (%d culled)" % culled_rooms)

	var spawned_enemies := get_tree().get_nodes_in_group("enemies").size()
	assert_true(spawned_enemies < 15, "Lazy enemy spawning avoids spawning all 71 enemies at startup (live=%d)" % spawned_enemies)

	# 2. Verify Gold Chest Lid Fix & Post-Collection Empty Swap!
	var gold_chest := world.room_nodes["room_04_armory"].find_children("*", "TreasureChest", false, false)[0] as TreasureChest
	assert_true(gold_chest != null and gold_chest.is_gold_chest, "Act I Armory Gold Chest exists")
	assert_true(gold_chest._lid_node != null, "Gold Chest found chest_gold_lid node (lid animation fixed!)")
	assert_true(gold_chest.get_interact_prompt().ends_with("Open"), "Chest prompt is clean 1-word Open")

	# 3. Verify 5-Sub-Boss Final Boss Gate (door_11_12)
	var final_door := world.doors_by_id.get("door_11_12") as DoorGate
	assert_true(final_door != null and final_door.locked_by_mechanism and not final_door.is_open, "Final Boss Gate (door_11_12) starts sealed by 5 Sub-Bosses")
	assert_true(final_door.get_interact_prompt().contains("0/5"), "Final Boss Gate prompt displays 0/5 progress")
	GameManager.necrolord_defeated_flag = true
	GameManager.frost_lich_defeated_flag = true
	GameManager.forge_golem_defeated_flag = true
	GameManager.matriarch_defeated_flag = true
	GameManager.notify_sub_boss_defeated()
	assert_true(not final_door.is_open, "Final Boss Gate stays sealed at 4 / 5 Sub-Bosses")
	GameManager.astral_seraph_defeated_flag = true
	GameManager.notify_sub_boss_defeated()
	assert_true(final_door.is_open and not final_door.locked_by_mechanism, "Final Boss Gate automatically unseals at 5 / 5 Sub-Bosses!")

	# 4. Verify v1.0.0 / v4.2 Features: Desktop Utility Bar, No Shift Roll, Story Flashback, Original Stone PBR, Aegis Dome!
	var lore_books := world.find_children("*", "LoreTomePedestal", true, false)
	assert_eq(lore_books.size(), 0, "All 20 leftover Lore Book pedestals removed")
	assert_true(session.hud.root_ctrl.find_child("DesktopMapBtn", true, false) != null, "Desktop HUD has Map [M] button")
	assert_true(session.hud.root_ctrl.find_child("DesktopGearBtn", true, false) != null, "Desktop HUD has Gear [I] button")
	assert_true(session.hud.root_ctrl.find_child("DesktopQuestBtn", true, false) != null, "Desktop HUD has Quest [J] button")
	assert_true(session.hud.root_ctrl.find_child("DesktopPauseBtn", true, false) != null, "Desktop HUD has Pause [ESC] button")
	var has_shift_dodge := false
	for ev: InputEvent in InputMap.action_get_events("dodge"):
		if ev is InputEventKey and ((ev as InputEventKey).physical_keycode == KEY_SHIFT or (ev as InputEventKey).keycode == KEY_SHIFT):
			has_shift_dodge = true
	assert_true(not has_shift_dodge, "Desktop Shift key roll binding removed from dodge action")
	var has_j_attack := false
	for ev: InputEvent in InputMap.action_get_events("attack_light"):
		if ev is InputEventKey and ((ev as InputEventKey).physical_keycode == KEY_J or (ev as InputEventKey).keycode == KEY_J):
			has_j_attack = true
	assert_true(not has_j_attack, "J key conflict removed from attack_light (dedicated to Quests)")
	assert_true(ResourceLoader.exists("res://assets/textures/pbr/original_stone_diff.png"), "Original procedural stone PBR diffuse texture exists")
	assert_true(not ResourceLoader.exists("res://assets/textures/pbr/castle_slates_diff.jpg"), "Poly Haven castle_slates removed cleanly")
	assert_true(ResourceLoader.exists("res://assets/icons/app/app_icon_512.png"), "New app icon PNG exists")
	assert_true(ResourceLoader.exists("res://assets/icons/app/android_foreground_432.png"), "Android safe-zone adaptive foreground icon exists")
	assert_true(ResourceLoader.exists("res://assets/icons/app/boot_splash.png"), "Custom boot splash image exists")

	# Verify StoryOverlay 4-slide flashback
	var story := StoryOverlay.new()
	session.add_child(story)
	story.open_story()
	assert_true(story.visible and story._title_lbl.text.contains("TRAPPED"), "StoryOverlay opens on Slide 1 (Trapped)")
	story._show_slide(3)
	assert_true(story._play_btn.visible and not story._next_btn.visible, "StoryOverlay final slide shows Start Escape button")
	story.queue_free()

	# Verify EndingSequence Finale Surprise (Secret Developer Gift + Cliffhanger)
	var gold_before := GameManager.gold
	session.ending_seq.show_epilogue_card_immediately(2)
	assert_true(GameManager.gold == gold_before + 500, "Finale Surprise grants +500 Bonus Gold reward")
	assert_true(session.ending_seq._card_body.text.contains("JINSU J") and session.ending_seq._card_body.text.contains("horizon"), "Finale Surprise includes Developer gift & cliffhanger tease")
	session.ending_seq._on_keep_exploring()
	var goal_card := session.hud.root_ctrl.find_child("GoalCard", true, false) as Control
	assert_true(goal_card != null and not goal_card.visible, "Noisy right-side GoalCard permanently hidden in v4.2")
	assert_true(session.hud.root_ctrl.find_child("ToastFeed", true, false) == null, "Left-side ToastFeed wall removed in v4.2")
	assert_true(session.hud.root_ctrl.find_child("TopNoticePill", true, false) != null, "Sleek top-center notice pill present")
	assert_true(session.hud.touch_controls.find_child("QuestBtn", true, false) != null, "Android TouchControls has Quest Icon button")
	var tc_cluster := session.hud.touch_controls.find_child("ActionCluster", true, false)
	assert_eq(tc_cluster.get_child_count(), 7, "Android combat cluster has exactly 7 clean ARPG buttons (Attack, Jump, 4 Skills, Heal)")

	# Buying Epic Armor must NEVER unlock or auto-equip Epic Sword!
	GameManager.reset_new_game(4200, "campaign")
	GameManager.add_gold(600)
	assert_true(GameManager.purchase_armor("epic_armor"), "Purchased Epic Armor cleanly")
	assert_eq(GameManager.equipment.equipped_armor_id, "epic_armor", "Wearing Epic Armor")
	assert_eq(GameManager.equipped_weapon_id, "common_sword", "Buying Epic Armor NEVER equips Epic Sword")
	assert_true(not GameManager.unlocked_weapons.has("epic_sword"), "Buying Epic Armor NEVER unlocks Epic Sword")
	var spk_sh := player.knight_model.find_child("Spike_Shield", true, false) as Node3D
	var sw_1h := player.knight_model.find_child("1H_Sword", true, false) as Node3D
	var sw_2h := player.knight_model.find_child("2H_Sword", true, false) as Node3D
	assert_true(spk_sh != null and spk_sh.visible, "Epic Armor equips Spike Shield visually")
	assert_true(sw_1h != null and sw_1h.visible and (sw_2h == null or not sw_2h.visible), "Common Sword stays equipped visually when buying Epic Armor")

	# Shield Skill [3] triggers Block_Attack + shows 3D Aegis Dome!
	assert_true(player.aegis_dome != null and not player.aegis_dome.visible, "3D Aegis Dome starts hidden")
	GameManager.player_mana = GameManager.get_max_mana()
	GameManager.skill_cooldowns = [0.0, 0.0, 0.0, 0.0]
	assert_true(player.try_cast_skill(2), "Cast Shield Skill [3] (Aegis Frost-Nova)")
	player._update_aegis_dome(0.05)
	assert_eq(player._current_anim, "Block_Attack", "Shield Skill plays punchy Block_Attack shield slam animation")
	assert_true(player.aegis_dome.visible, "3D Cyan Aegis Energy Dome becomes visible on Shield Skill cast!")

	# Verify Android Control Size & Text Size scaling + Zoomable Map
	assert_true(SaveManager.android_control_scale >= 1.20, "Default Android control scale is boosted (>= 1.20x)")
	var base_fs := UITheme.fs(15)
	SaveManager.ui_text_scale = 1.30
	assert_true(UITheme.fs(15) > base_fs, "UITheme.fs() scales dynamically with ui_text_scale")
	SaveManager.ui_text_scale = 1.0
	session.full_map.open_map(false)
	var mc := session.full_map._map_canvas
	var z0 := mc.zoom_level
	mc.zoom_by(1.35)
	assert_true(mc.zoom_level > z0 + 0.1, "FullMapOverlay supports zooming in")
	session.full_map.close_map()

	# Verify Difficulty Modes (Easy / Hard / Hell)
	GameManager.set_difficulty_mode("easy")
	assert_true(GameManager.get_difficulty_enemy_hp_mult() < 0.8 and GameManager.get_difficulty_gold_mult() > 1.1, "Easy mode lowers enemy HP & boosts Gold")
	GameManager.set_difficulty_mode("hell")
	assert_true(GameManager.get_difficulty_enemy_hp_mult() > 1.5 and GameManager.get_difficulty_enemy_speed_mult() > 1.1, "Hell mode boosts enemy HP, damage & speed")
	GameManager.set_difficulty_mode("hard")

	# Verify Eldrin opens Gear & Shop with 10% Discount
	session.menus.open_merchant()
	assert_true(session.menus.active_modal == session.menus.inventory_panel and GameManager.eldrin_discount_active, "Eldrin opens Gear & Shop with 10% discount")
	assert_eq(GameManager.get_shop_price(150), 135, "Eldrin 10% discount reduces 150 G -> 135 G")
	session.menus.close_all()
	assert_true(not GameManager.eldrin_discount_active, "Closing shop clears Eldrin discount")

	# Verify Shrine Teleport Map Mode
	session.menus.open_shrine()
	assert_true(session.menus.shrine_panel.find_child("ShrineTeleportBtn", true, false) != null, "Shrine panel has single Teleport on Map button")
	session.menus.close_all()
	session.full_map.open_map(true)
	assert_true(session.full_map.is_open() and session.full_map.teleport_mode, "FullMapOverlay opens in Shrine Teleport Mode")
	session.full_map.close_map()

	session.menus.open_quests()
	assert_true(session.menus.active_modal == session.menus.quests_panel, "Quest Claim overlay opens cleanly")
	session.menus.close_all()

	session.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _test_endless_abyss_and_boss_rush() -> void:
	GameManager.reset_new_game(5555, "endless_abyss")
	var abyss_ps := load("res://scenes/endless_abyss.tscn") as PackedScene
	var abyss := abyss_ps.instantiate() as EndlessAbyssController
	add_child(abyss)
	for _i in 15:
		await get_tree().physics_frame
	assert_eq(GameManager.game_mode, "endless_abyss", "GameMode switched to endless_abyss")
	assert_true(not EndlessAbyssController.get_affix_label("treasure_surge").contains("Rune"), "Endless Abyss affix copy cleaned (no stale Runes)")
	abyss.build_floor(4)
	await get_tree().physics_frame
	assert_eq(AudioManager.get_reverb_preset(), "mire", "Endless Abyss Floor 4 uses Mire biome")
	abyss.queue_free()
	await get_tree().process_frame

	# Simulate retrying Boss Rush right after dying (player_hp == 0 -> must restore full HP!)
	GameManager.reset_new_game(6666, "boss_rush")
	GameManager.player_hp = 0.0
	var rush_ps := load("res://scenes/boss_rush.tscn") as PackedScene
	var rush := rush_ps.instantiate() as BossRushController
	add_child(rush)
	for _i in 15:
		await get_tree().physics_frame
	assert_eq(BossRushController.TOTAL_ROUNDS, 6, "Boss Rush has 6 Boss Rounds")
	assert_true(GameManager.player_hp >= GameManager.get_max_hp() - 0.1, "Boss Rush retry restores full player HP (no 0 HP bug)")
	assert_true(not GameManager.unlocked_weapons.has("epic_sword"), "Boss Rush no longer silently unlocks unbought Epic Sword")
	assert_true(rush.current_boss is CryptNecrolord, "Round 1 spawns Crypt Necrolord")
	var mm := rush.hud.root_ctrl.find_child("MinimapPanel", true, false) as Control
	assert_true(mm != null and not mm.visible, "Empty circular Minimap hidden in Boss Rush")
	var rush_goal := rush.hud.root_ctrl.find_child("GoalCard", true, false) as Control
	assert_true(rush_goal != null and not rush_goal.visible, "Annoying right-side yellow GoalCard hidden in Boss Rush too")
	rush.menus.open_victory()
	var ng_btn := rush.menus.victory_panel.find_child("NGPlusBtn", true, false) as Control
	var dev_lbl := rush.menus.victory_panel.find_child("DevCreditLabel", true, false) as Label
	assert_true(ng_btn != null and not ng_btn.visible, "Boss Rush Victory hides Campaign New Game+ button")
	assert_true(dev_lbl != null and dev_lbl.text.contains("Jinsu J"), "Boss Rush Victory displays Game Developer: Jinsu J")
	rush.menus.close_all()
	rush.queue_free()
	await get_tree().process_frame
