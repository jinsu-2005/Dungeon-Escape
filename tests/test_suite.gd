extends Node

# Comprehensive headless automated QA test suite for Dungeon Escape v3.0.0 (Godot 4.8)
# Run with: godot --headless --path . --scene res://tests/test_suite.tscn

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
	_test_52_room_graph_and_pacing()
	_test_rpg_weapons_armor_runes_skills_quests()
	_test_v3_style_crafting_achievements_familiar()
	_test_save_v1_to_v4_migration_and_corruption_recovery()
	await _test_status_effects_engine()
	await _test_v31_platform_separation_wayfinder_and_ending()
	await _test_ui_layout_multi_resolution()
	await _test_live_52_room_world_simulation()
	await _test_endless_abyss_and_boss_rush()


func _test_52_room_graph_and_pacing() -> void:
	assert_eq(DungeonData.ROOMS.size(), 52, "52 handcrafted 7-Act dungeon rooms defined")
	assert_eq(DungeonData.DOORS.size(), 58, "58 physical DoorGates defined across Acts I-VII")
	assert_eq(DungeonData.WAYSTONE_ROOMS.size(), 7, "7 Shrine Waystone fast-travel hubs defined")
	assert_eq(DungeonData.check_room_overlaps().size(), 0, "Zero overlapping room grid cells across all 52 rooms")
	var unreachable := DungeonData.check_all_rooms_reachable("room_01_entrance")
	assert_eq(unreachable.size(), 0, "All 52 rooms reachable from entrance (unreachable=%s)" % str(unreachable))
	assert_true(DungeonData.goal_reachable("room_01_entrance", "room_12_boss_arena"), "Act III Obsidian Warden Arena reachable")
	assert_true(DungeonData.goal_reachable("room_01_entrance", "room_26_throne_of_permafrost"), "Act IV Frost Lich Sovereign Arena reachable")
	assert_true(DungeonData.goal_reachable("room_01_entrance", "room_36_core_crucible"), "Act V Infernal Forge Golem Arena reachable")
	assert_true(DungeonData.goal_reachable("room_01_entrance", "room_44_matriarch_bog"), "Act VI Blighted Matriarch Arena reachable")
	assert_true(DungeonData.goal_reachable("room_01_entrance", "room_52_astral_sanctum"), "Act VII Astral Seraph Arena reachable")
	for rid: String in DungeonData.ROOMS.keys():
		assert_true(DungeonData.goal_reachable(rid, "room_01_entrance"), "Room %s can return to entrance (zero soft-lock)" % rid)
	assert_eq(DungeonData.pacing_problems().size(), 0, "Critical path pacing curve passes rest-before-climax rules")


func _test_rpg_weapons_armor_runes_skills_quests() -> void:
	GameManager.reset_new_game(4242)
	assert_eq(GameManager.gold, 35, "Starting gold is 35")
	assert_eq(GameManager.weapons_db.size(), 10, "10 playable weapons registered")
	assert_eq(GameManager.consumables_db.size(), 6, "6 consumables registered")
	assert_eq(GameManager.relics_db.size(), 4, "4 passive relics registered")
	assert_eq(GameManager.upgrades.size(), 6, "6 Shrine upgrade tracks registered")
	assert_eq(EquipmentSystem.ARMOR_DB.size(), 21, "21 equippable armor pieces across 7 sets")
	assert_eq(EquipmentSystem.SET_DEFINITIONS.size(), 7, "7 armor sets defined")
	assert_eq(EquipmentSystem.RUNE_TYPES.size(), 6, "6 elemental/utility rune types defined")
	assert_eq(SkillTreeSystem.NODES_LIST.size(), 18, "18 skill tree nodes across 3 branches")
	assert_eq(QuestSystem.QUEST_ORDER.size(), 16, "16 quests & bounties defined")
	assert_eq(QuestSystem.NPC_DB.size(), 4, "4 Hub Quest NPCs defined (Torin, Lyra, Vex, Morwen)")
	assert_eq(QuestSystem.LORE_TOMES_DB.size(), 20, "20 Lore Tomes defined")
	assert_eq(QuestSystem.BESTIARY_DB.size(), 20, "20 Bestiary species defined")

	# Weapons unlock & equip all 10
	for wid: String in ["battleaxe", "greatsword", "ember_staff", "twin_daggers", "heavy_arbalest", "frostmourne_blade", "vulcan_maul", "venomfang_cleaver", "astral_greatspear"]:
		GameManager.unlock_weapon(wid)
		assert_true(GameManager.equip_weapon(wid), "Equip weapon %s" % wid)

	# XP Leveling + Skill Tree investment & Respec
	var start_lvl := GameManager.skill_trees.player_level
	GameManager.award_xp(400)
	assert_true(GameManager.skill_trees.player_level > start_lvl, "Awarding 400 XP triggers level up")
	var sp_before := GameManager.skill_trees.skill_points
	assert_true(GameManager.allocate_skill_node("van_iron_blood"), "Allocate Vanguard Tier 1 node")
	assert_eq(GameManager.skill_trees.skill_points, sp_before - 1, "Skill point decremented")
	var refunded := GameManager.respec_skill_trees()
	assert_eq(refunded, 1, "Respec refunds allocated skill point")
	assert_eq(GameManager.skill_trees.skill_points, sp_before, "Skill points restored after respec")

	# Armor Set Bonuses (Glacial Runemail, Blighted Stalker Poison Immunity, Celestial Seraph)
	GameManager.grant_armor("glacial_helm", true)
	GameManager.grant_armor("glacial_cuirass", true)
	assert_true(GameManager.equipment.has_set_bonus("glacial_runemail", 2), "Glacial Runemail 2pc bonus active")
	GameManager.grant_armor("glacial_greaves", true)
	assert_true(GameManager.equipment.has_set_bonus("glacial_runemail", 3), "Glacial Runemail 3pc bonus active")

	GameManager.grant_armor("blighted_helm", false)
	GameManager.grant_armor("blighted_cuirass", false)
	GameManager.equip_armor_piece("blighted_helm")
	GameManager.equip_armor_piece("blighted_cuirass")
	assert_true(GameManager.equipment.is_poison_immune(), "Blighted Stalker 2pc grants complete Poison Immunity")

	GameManager.grant_armor("seraph_helm", false)
	GameManager.grant_armor("seraph_cuirass", false)
	GameManager.equip_armor_piece("seraph_helm")
	GameManager.equip_armor_piece("seraph_cuirass")
	assert_true(GameManager.equipment.get_overdrive_charge_mult() > 1.20, "Celestial Seraph 2pc boosts Overdrive charge rate")

	# 3-to-1 Rune Fusion + Weapon Rune Socket
	var r1 := GameManager.grant_rune("ember", "common")
	var r2 := GameManager.grant_rune("frost", "common")
	var r3 := GameManager.grant_rune("venom", "common")
	var fused := GameManager.equipment.combine_three_runes(str(r1["uid"]), str(r2["uid"]), str(r3["uid"]))
	assert_eq(str(fused.get("rarity", "")), "uncommon", "3 Common runes fuse into 1 Uncommon rune")
	assert_true(GameManager.socket_weapon_rune("astral_greatspear", 0, str(fused["uid"])), "Socket fused rune into weapon")
	assert_true(GameManager.quests.get_quest_state("q_torin_rune_craft") == "ready_to_claim", "Socketing rune completes Torin's starter quest")

	# Shrine & Relic & Potion checks
	GameManager.add_gold(400)
	var base_hp := GameManager.get_max_hp()
	assert_true(GameManager.purchase_upgrade("vitality"), "Purchase Vitality rank 1")
	assert_true(GameManager.get_max_hp() > base_hp, "Vitality increases max HP")
	assert_true(GameManager.purchase_relic("titans_sigil"), "Purchase Titan's Sigil relic")
	assert_eq(GameManager.equipped_relic_id, "titans_sigil", "Titan's Sigil auto-equips")
	GameManager.player_hp = 50.0
	assert_true(GameManager.use_consumable("health_potion"), "Uses Health Potion")
	assert_true(GameManager.player_hp > 50.0, "Health Potion restores HP")


func _test_v3_style_crafting_achievements_familiar() -> void:
	GameManager.reset_new_game(4343)
	assert_eq(AchievementSystem.ACHIEVEMENTS_DB.size(), 20, "20 Feats of Valor achievements defined")
	assert_eq(CraftingSystem.MATERIALS_DB.size(), 5, "5 dungeon crafting materials defined")
	assert_eq(CraftingSystem.ALCHEMY_RECIPES.size(), 6, "6 alchemy brewing recipes defined")

	# Style Rank D -> SSS & Overdrive activation
	var tags: Array[String] = ["light_1", "heavy", "skill_0", "parry", "finisher", "skill_1", "kill"]
	for i in range(18):
		GameManager.register_style_action(tags[i % tags.size()], 18.0, 10.0, true)
	assert_eq(GameManager.combo_style.get_rank_label(), "SSS", "Varied combat climbs to peak Style Rank SSS")
	assert_true(GameManager.combo_style.can_trigger_overdrive(), "Overdrive reaches 100% charge")
	assert_true(GameManager.try_trigger_overdrive(), "Sovereign Overdrive activates cleanly")
	assert_true(GameManager.combo_style.is_overdrive_active(), "Sovereign Overdrive active state true")
	assert_eq(GameManager.get_dodge_stamina_mult(), 0.0, "Dodges cost 0 stamina during Sovereign Overdrive")
	assert_true(GameManager.achievements.is_unlocked("ach_style_s") and GameManager.achievements.is_unlocked("ach_style_sss") and GameManager.achievements.is_unlocked("ach_overdrive"), "Style & Overdrive achievements unlocked automatically")
	assert_true(GameManager.achievements.get_passive_reward_bonus() >= 0.06, "Unlocked achievements grant passive Gold/XP bonus")

	# Alchemy Brewing & Weapon Tempering +1..+5
	GameManager.add_gold(1500)
	for mid: String in ["bone_dust", "frost_essence", "obsidian_slag", "mire_spore", "astral_shard"]:
		GameManager.crafting.add_material(mid, 12)
	var before_cleanse := int(GameManager.consumables.get("cleansing_elixir", 0))
	assert_true(GameManager.brew_alchemy_recipe("brew_cleansing_elixir"), "Brew Purifying Mire Elixir")
	assert_eq(int(GameManager.consumables.get("cleansing_elixir", 0)), before_cleanse + 1, "Cleansing Elixir added to satchel")
	assert_true(GameManager.brew_alchemy_recipe("brew_overdrive_draft"), "Brew Astral Overdrive Draft")

	var base_mult := GameManager.crafting.get_weapon_temper_multiplier("broadsword")
	for rank in range(1, 6):
		assert_true(GameManager.temper_weapon("broadsword"), "Temper Broadsword to +%d" % rank)
	assert_eq(GameManager.crafting.get_weapon_temper_level("broadsword"), 5, "Weapon reaches max +5 Temper level")
	assert_true(GameManager.crafting.get_weapon_temper_multiplier("broadsword") > base_mult + 0.39, "+5 Temper provides +40% weapon damage")
	assert_true(GameManager.achievements.is_unlocked("ach_blacksmith"), "Grand Forgemaster achievement unlocked at +3+ Temper")

	# Arcane Familiar Stances
	for st: String in ["rime", "aegis", "ember"]:
		assert_true(GameManager.set_familiar_stance(st), "Switch Arcane Familiar stance to %s" % st)
		assert_eq(GameManager.familiar_stance, st, "Familiar stance updated to %s" % st)


func _test_save_v1_to_v4_migration_and_corruption_recovery() -> void:
	const TEST_PATH := "user://qa_test_save_v4.json"
	var v1_legacy := {"version": 1, "gold": 111, "current_room_id": "room_07_shrine", "run_seed": "9999", "upgrades": {"vitality": 1}}
	var v4_latest := {"version": 4, "gold": 444, "current_room_id": "room_51_shrine_of_stars", "run_seed": "9999", "ng_plus_tier": 1}
	assert_eq(SaveManager.save_atomic(TEST_PATH, v1_legacy), OK, "Atomic save v1 succeeds")
	var mig := SaveManager.load_save_file(TEST_PATH)
	assert_eq(int(mig.get("version", 0)), 4, "Legacy v1 save migrates cleanly through v2 -> v3 -> v4")
	assert_true(mig.has("skill_trees") and mig.has("equipment") and mig.has("quests") and mig.has("combo_style") and mig.has("crafting") and mig.has("achievements") and mig.has("unlocked_waystones"), "Migrated v4 has all v2 + v3 fields")
	assert_eq(SaveManager.save_atomic(TEST_PATH, v4_latest), OK, "Atomic save v4 succeeds (.bak holds v1)")
	var f := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	f.store_string("{\"version\": 4, \"gold\": ")
	f.close()
	var recovered := SaveManager.load_save_file(TEST_PATH)
	assert_eq(int(recovered.get("gold", 0)), 111, "Recovers valid .bak gold=111 on primary corruption")
	assert_eq(int(recovered.get("version", 0)), 4, "Recovered .bak migrated cleanly to v4")
	for p: String in [TEST_PATH, TEST_PATH + ".bak", TEST_PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _test_status_effects_engine() -> void:
	GameManager.reset_new_game(4444)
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

	# Poison armor shred
	assert_true(sc.apply_status("poison", 12.0, 5.0, 2, true), "Apply 2 stacks of Poison")
	assert_true(sc.get_damage_taken_multiplier() > 1.15, "Poison increases incoming damage multiplier")

	# Frostbite slow + 3-stack SHATTER burst
	var hp_before_shatter := hc.current_hp
	sc.apply_status("frostbite", 15.0, 5.0, 1, true)
	assert_true(sc.get_move_speed_multiplier() < 0.90, "Frostbite slows movement speed")
	sc.apply_status("frostbite", 15.0, 5.0, 2, true)
	assert_true(hc.current_hp < hp_before_shatter - 20.0, "3-stack Frostbite triggers SHATTER burst damage")
	assert_true(not sc.has_status("frostbite"), "SHATTER consumes Frostbite stacks")

	# Bleed 3-stack HEMORRHAGE burst
	var hp_before_bleed := hc.current_hp
	sc.apply_status("bleed", 14.0, 5.0, 3, true)
	assert_true(hc.current_hp < hp_before_bleed - 25.0, "3-stack Bleed triggers HEMORRHAGE %HP burst")

	# Burn DoT ticks
	var hp_before_burn := hc.current_hp
	sc.apply_status("burn", 16.0, 4.0, 2, true)
	for _i in 45:
		await get_tree().physics_frame
	assert_true(hc.current_hp < hp_before_burn, "Burn deals periodic fire DoT damage")

	dummy.queue_free()
	await get_tree().process_frame


func _test_v31_platform_separation_wayfinder_and_ending() -> void:
	# 1. BFS Wayfinder & Goal Guidance
	GameManager.reset_new_game(3101, "campaign")
	var path := DungeonData.find_bfs_path("room_01_entrance", "room_04_armory")
	assert_true(path.size() >= 2 and path[0] == "room_01_entrance" and path[path.size() - 1] == "room_04_armory", "BFS Wayfinder computes entrance->armory path")
	var step := DungeonData.get_wayfinder_step("room_01_entrance")
	assert_true(not step.is_empty() and str(step.get("goal_room", "")) == "room_04_armory", "Wayfinder targets Bronze Key in Armory initially")
	assert_true(not str(step.get("direction", "")).is_empty(), "Wayfinder provides cardinal direction")

	# 2. Ending Grade Calculator (True 6-Boss S+ vs Normal)
	var true_g := EndingSequence.calculate_ending_grade(6, 52, 20, 900.0)
	assert_eq(str(true_g["grade"]), "S+", "All 6 bosses awards S+ True Secret Ending grade")
	assert_true(bool(true_g["is_true"]), "All 6 bosses unlocks True Secret Ending")
	var norm_g := EndingSequence.calculate_ending_grade(1, 14, 4, 1500.0)
	assert_eq(str(norm_g["grade"]), "A", "Fast 1-boss victory awards A grade")
	assert_true(not bool(norm_g["is_true"]), "1-boss victory is Normal Ending")

	# 3. Strict Desktop vs Android Settings & Prompt Separation
	var menus := MenusOverlay.new()
	add_child(menus)
	await get_tree().process_frame

	SaveManager.platform_preview_override = "desktop"
	SaveManager.apply_settings()
	assert_true(SaveManager.format_prompt("interact", "Open Chest").begins_with("["), "Desktop prompt shows key glyph")
	menus.open_settings(false)
	await get_tree().process_frame
	var desk_texts := _collect_control_texts(menus.settings_panel)
	assert_true(desk_texts.contains("Mouse Speed") and desk_texts.contains("KEYBOARD CONTROLS"), "Desktop Settings shows Mouse Speed & Keyboard Controls")
	assert_true(not desk_texts.contains("Touch") and not desk_texts.contains("Android"), "Desktop Settings NEVER mentions Touch or Android")
	menus.close_all()

	SaveManager.platform_preview_override = "android"
	SaveManager.apply_settings()
	assert_eq(SaveManager.format_prompt("interact", "Open Chest"), "Tap to Open Chest", "Android prompt shows 'Tap to ...' with zero key glyph")
	menus.open_settings(false)
	await get_tree().process_frame
	var and_texts := _collect_control_texts(menus.settings_panel)
	assert_true(and_texts.contains("Camera Look Speed") and and_texts.contains("Battery Saver"), "Android Settings shows Camera Look Speed & Battery Saver")
	assert_true(not and_texts.contains("Keyboard") and not and_texts.contains("Mouse") and not and_texts.contains("[F3]") and not and_texts.contains("Xbox"), "Android Settings NEVER mentions Keyboard, Mouse, [F3] or Xbox")
	menus.close_all()

	SaveManager.platform_preview_override = ""
	SaveManager.apply_settings()
	menus.queue_free()
	await get_tree().process_frame

	# 4. Enemy Wake-Up on Hit + Post-Stagger Hyper-Armor (No Frozen / Permastunned Enemies)
	var skel := SkeletonWarrior.new()
	add_child(skel)
	skel.ai_active = false
	skel.ai_state = EnemyBase.AIState.IDLE
	await get_tree().physics_frame
	skel.take_damage(10.0, Vector3.ZERO, 5.0, false)
	assert_true(skel.ai_active, "Sleeping enemy immediately activates AI when struck")
	assert_eq(skel.ai_state, EnemyBase.AIState.CHASE, "Struck idle enemy immediately enters CHASE to fight back")
	skel.apply_stagger(0.5, false)
	assert_eq(skel.ai_state, EnemyBase.AIState.STAGGER, "First stagger succeeds")
	skel.ai_state = EnemyBase.AIState.CHASE
	skel.apply_stagger(0.5, false)
	assert_eq(skel.ai_state, EnemyBase.AIState.CHASE, "Post-stagger hyper-armor prevents permanent stunlock")
	skel.apply_stagger(0.5, true)
	assert_eq(skel.ai_state, EnemyBase.AIState.STAGGER, "Perfect Parry force_stagger bypasses hyper-armor")
	skel.queue_free()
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


func _test_live_52_room_world_simulation() -> void:
	GameManager.reset_new_game(7777, "campaign")
	var gw_ps := load("res://scenes/game_world.tscn") as PackedScene
	assert_true(gw_ps != null, "GameWorld scene loads")
	var session := gw_ps.instantiate() as GameSession
	add_child(session)
	for _i in 25:
		await get_tree().physics_frame

	assert_true(session.world != null and session.world.player != null, "DungeonWorld and Player spawned")
	assert_true(session.screen_fx != null and session.profiler != null and session.full_map != null and session.ending_seq != null, "ScreenFX, FullMap, EndingSequence, and Profiler attached (6-Tab Tome removed)")
	assert_true(session.hud.root_ctrl.find_child("StyleOverdrivePanel", true, false) == null, "HUD removed Style/Overdrive clutter")
	assert_true(session.hud.root_ctrl.find_child("AchievementBanner", true, false) == null, "HUD removed Achievement banner spam")
	assert_true(session.hud.root_ctrl.find_child("GoalCard", true, false) != null, "HUD shows clean 1-line GoalCard")
	var touch_texts := _collect_control_texts(session.hud.touch_controls)
	assert_true(touch_texts.contains("MAP") and touch_texts.contains("GEAR") and touch_texts.contains("PAUSE"), "Android TouchControls has clean MAP/GEAR/PAUSE bar")
	assert_true(not touch_texts.contains("HERO") and not touch_texts.contains("ULT"), "Android TouchControls removed HERO & ULT clutter")
	session.menus.open_pause()
	var pause_texts := _collect_control_texts(session.menus.pause_panel)
	assert_true(pause_texts.contains("Gear & Potions") and pause_texts.contains("Dungeon Map") and not pause_texts.contains("Hero Book"), "Pause menu has Gear & Potions + Dungeon Map and NO Hero Book")
	session.menus.close_all()
	session.menus.open_shrine()
	var shrine_texts := _collect_control_texts(session.menus.shrine_panel)
	assert_true(shrine_texts.contains("+Max Health") and shrine_texts.contains("+Attack Power") and shrine_texts.contains("+Stamina & Magic") and shrine_texts.contains("Refill Health Potions"), "Shrine displays 4 simple Gold buttons")
	session.menus.close_all()
	session.full_map.open_map()
	assert_true(session.full_map.is_open(), "FullMapOverlay opens cleanly")
	session.full_map.close_map()
	assert_true(not session.full_map.is_open(), "FullMapOverlay closes cleanly")
	var player := session.world.player
	assert_true(player.familiar != null, "ArcaneFamiliar mounted on Player")
	assert_true(player.camera != null and player.camera.current, "Player 3D camera is active")
	assert_true(player.is_on_floor(), "Player stands cleanly on modular dungeon floor")
	assert_eq(session.world.doors_by_id.size(), DungeonData.DOORS.size(), "All 58 interconnected DoorGates spawned")
	assert_eq(get_tree().get_nodes_in_group("waystones").size(), 7, "All 7 Shrine WaystonePedestals spawned")

	var enemies := get_tree().get_nodes_in_group("enemies")
	assert_true(enemies.size() >= 65, "Populated 52-room campaign with %d enemies across 7 Acts" % enemies.size())

	var has_alchemist := false
	var has_behemoth := false
	var has_sentinel := false
	var has_weaver := false
	var necrolord: CryptNecrolord = null
	var frost_lich: FrostLichSovereign = null
	var forge_golem: InfernalForgeGolem = null
	var matriarch: BlightedMatriarch = null
	var seraph: AstralSeraph = null
	var boss: ObsidianWarden = null
	for e in enemies:
		if e is BlightedAlchemist:
			has_alchemist = true
		elif e is SwampBehemoth:
			has_behemoth = true
		elif e is AstralSentinel:
			has_sentinel = true
		elif e is VoidWeaver:
			has_weaver = true
		elif e is CryptNecrolord:
			necrolord = e as CryptNecrolord
		elif e is FrostLichSovereign:
			frost_lich = e as FrostLichSovereign
		elif e is InfernalForgeGolem:
			forge_golem = e as InfernalForgeGolem
		elif e is BlightedMatriarch:
			matriarch = e as BlightedMatriarch
		elif e is AstralSeraph:
			seraph = e as AstralSeraph
		elif e is ObsidianWarden:
			boss = e as ObsidianWarden

	assert_true(has_alchemist and has_behemoth and has_sentinel and has_weaver, "All 4 Act VI & VII enemy archetypes spawned")
	assert_true(necrolord != null and frost_lich != null and forge_golem != null and matriarch != null and seraph != null and boss != null, "All 6 Dungeon Bosses spawned")

	# Verify EscapePortal stays sealed if Act VI/VII bosses die before Obsidian Warden
	var portal := session.world.find_child("EscapePortal", true, false) as EscapePortal
	assert_true(portal != null and not portal.portal_active, "EscapePortal starts sealed")
	if matriarch:
		matriarch.take_damage(9999.0, Vector3.ZERO, 100.0, true)
		await get_tree().physics_frame
		assert_true(GameManager.matriarch_defeated_flag, "Blighted Matriarch defeated flag set")
		assert_true(not portal.portal_active, "EscapePortal remains sealed when Matriarch falls before Obsidian Warden")

	# Waystone Fast Travel & Biome Acoustics
	GameManager.unlock_waystone("room_43_shrine_of_blight", "Shrine of Blight")
	assert_true(GameManager.request_fast_travel("room_43_shrine_of_blight"), "Waystone fast travel to Act VI succeeds")
	assert_eq(GameManager.current_room_id, "room_43_shrine_of_blight", "Player arrived at Shrine of Blight")
	assert_eq(AudioManager.get_reverb_preset(), "mire", "Act VI activates Mire biome reverb preset")

	GameManager.unlock_waystone("room_51_shrine_of_stars", "Shrine of Stars")
	assert_true(GameManager.request_fast_travel("room_51_shrine_of_stars"), "Waystone fast travel to Act VII succeeds")
	assert_eq(GameManager.current_room_id, "room_51_shrine_of_stars", "Player arrived at Shrine of Stars")
	assert_eq(AudioManager.get_reverb_preset(), "astral", "Act VII activates Astral biome reverb preset")

	# Simple Gear & Potions screen & Morwen NPC Dialogue
	session.menus.open_inventory()
	assert_true(session.menus.active_modal == session.menus.inventory_panel, "Simple Gear & Potions screen opens cleanly")
	session.menus.close_all()

	session.menus.open_npc_dialogue("morwen")
	assert_true(session.menus.active_modal == session.menus.npc_dialogue_panel, "Alchemist Morwen dialogue opens cleanly")
	session.menus.close_all()

	session.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _test_endless_abyss_and_boss_rush() -> void:
	# 1. Endless Abyss Mode (5 Biomes including Mire & Astral)
	GameManager.reset_new_game(5555, "endless_abyss")
	var abyss_ps := load("res://scenes/endless_abyss.tscn") as PackedScene
	assert_true(abyss_ps != null, "EndlessAbyss scene loads")
	var abyss := abyss_ps.instantiate() as EndlessAbyssController
	add_child(abyss)
	for _i in 15:
		await get_tree().physics_frame
	assert_eq(GameManager.game_mode, "endless_abyss", "GameMode switched to endless_abyss")
	abyss.build_floor(4) # Mire biome
	await get_tree().physics_frame
	assert_eq(AudioManager.get_reverb_preset(), "mire", "Endless Abyss Floor 4 uses Mire biome")
	abyss.build_floor(5) # Astral biome
	await get_tree().physics_frame
	assert_eq(AudioManager.get_reverb_preset(), "astral", "Endless Abyss Floor 5 uses Astral biome")
	abyss.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame

	# 2. 6-Boss Rush Gauntlet
	GameManager.reset_new_game(6666, "boss_rush")
	var rush_ps := load("res://scenes/boss_rush.tscn") as PackedScene
	assert_true(rush_ps != null, "BossRush scene loads")
	var rush := rush_ps.instantiate() as BossRushController
	add_child(rush)
	for _i in 15:
		await get_tree().physics_frame
	assert_eq(BossRushController.TOTAL_ROUNDS, 6, "Boss Rush has 6 Boss Rounds")
	assert_eq(rush.current_round, 1, "Boss Rush starts at Round 1")
	assert_true(rush.current_boss is CryptNecrolord, "Round 1 spawns Crypt Necrolord")
	assert_eq(BossRushController.get_medal_for_time(200.0), "MYTHIC", "Boss Rush <=240s awards MYTHIC medal")
	assert_eq(BossRushController.get_medal_for_time(320.0), "GOLD", "Boss Rush <=360s awards GOLD medal")
	assert_eq(BossRushController.get_medal_for_time(480.0), "SILVER", "Boss Rush <=520s awards SILVER medal")
	assert_eq(BossRushController.get_medal_for_time(600.0), "BRONZE", "Boss Rush >520s awards BRONZE medal")
	rush.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
