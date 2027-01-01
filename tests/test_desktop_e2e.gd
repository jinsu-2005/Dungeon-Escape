extends Node

# Full 7-Act Desktop End-to-End Playthrough Test (v4.0.0)
# Exercises Acts I-VII (52 Rooms), Lazy Room Spawning & Culling, 4 Swords & 4 Armors (Chest + Gold Shop),
# 3 Potions (Max 10), 8 Gold/Potion Quests + Instant Claim, All 5 Sub-Bosses unsealing Final Boss Gate,
# Obsidian Warden -> Escape Portal -> EndingSequence -> Save v5 Reload -> New Game+!

var passed: int = 0
var failed: int = 0


func _ready() -> void:
	await _run_e2e()
	print("DESKTOP E2E Results: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)


func check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("E2E FAIL: %s" % label)


func _run_e2e() -> void:
	GameManager.reset_new_game(9001, "campaign")
	var gw_ps := load("res://scenes/game_world.tscn") as PackedScene
	var session := gw_ps.instantiate() as GameSession
	add_child(session)
	for _i in 10:
		await get_tree().physics_frame

	var world := session.world
	var player := world.player

	# 1. Act I: Entrance Chest & Vex (0 Lore Books!), Armory Gold Chest (Rare Sword + Bronze Key)
	var c01 := _find_of_type(world.room_nodes["room_01_entrance"], TreasureChest) as TreasureChest
	var vex := _find_of_type(world.room_nodes["room_01_entrance"], QuestNPC) as QuestNPC
	var tome1 := _find_of_type(world.room_nodes["room_01_entrance"], LoreTomePedestal) as LoreTomePedestal
	check(c01 != null and vex != null and tome1 == null, "Act I Chest & Vex present and Lore Books cleanly removed")
	if c01:
		c01.interact(player)

	world._activate_room("room_04_armory")
	var armory_chest := _find_of_type(world.room_nodes["room_04_armory"], TreasureChest) as TreasureChest
	if armory_chest:
		check(armory_chest._lid_node != null, "Armory Gold Chest lid found (chest_gold_lid)")
		armory_chest.interact(player)
	check(GameManager.has_key("bronze_key") and GameManager.unlocked_weapons.has("rare_sword"), "Obtained Bronze Key & Rare Sword from Armory Gold Chest")

	var door_02_05 := world.doors_by_id.get("door_02_05") as DoorGate
	if door_02_05:
		door_02_05.interact(player)
		check(door_02_05.is_open, "Unlocked Bronze Key Door (02->05)")

	# 2. Act II: Secret Reliquary (Rare Armor) + Sub-Boss #1 Crypt Necrolord
	world._activate_room("room_07_shrine")
	var lever := _find_of_type(world.room_nodes["room_07_shrine"], RunicLever) as RunicLever
	if lever:
		lever.interact(player)
	check((world.doors_by_id.get("door_07_09") as DoorGate).is_open, "Hidden Shrine lever opened Secret Reliquary")
	world._activate_room("room_09_secret_reliquary")
	var c09 := _find_of_type(world.room_nodes["room_09_secret_reliquary"], TreasureChest) as TreasureChest
	if c09:
		c09.interact(player)
	check(GameManager.equipment.owned_armor.has("rare_armor"), "Found Rare Armor in Secret Reliquary Chest")

	world._activate_room("room_13_ossuary_vault")
	var necro := _find_of_type(world.room_nodes["room_13_ossuary_vault"], CryptNecrolord) as CryptNecrolord
	check(necro != null, "Lazy spawning materialized Crypt Necrolord on entering Ossuary")
	if necro:
		player.global_position = necro.global_position + Vector3(0.0, 0.0, 2.5)
		await get_tree().physics_frame
		necro.take_damage(999.0, Vector3.ZERO, 50.0, true)
		await get_tree().physics_frame
	check(GameManager.necrolord_defeated_flag and GameManager.get_sub_bosses_defeated_count() == 1, "Sub-Boss 1/5 Crypt Necrolord defeated")
	check(GameManager.quests.can_claim_quest("q_vex_necrolord"), "Vex Necrolord quest ready to claim via Quest Icon")
	check(GameManager.claim_quest("q_vex_necrolord"), "Claimed Vex Necrolord Gold & Power Potions")

	world._activate_room("room_08_stalkers_lair")
	var c08 := _find_of_type(world.room_nodes["room_08_stalkers_lair"], TreasureChest) as TreasureChest
	if c08:
		c08.interact(player)
	var door_05_10 := world.doors_by_id.get("door_05_10") as DoorGate
	if door_05_10:
		door_05_10.interact(player)
		check(door_05_10.is_open, "Unlocked Crypt Key Door (05->10)")

	# 3. Act III: Runic Pressure Plates, Alchemist Study (Epic Sword), Final Door still sealed!
	world._activate_room("room_10_puzzle")
	for c in world.room_nodes["room_10_puzzle"].get_children():
		if c is PressurePlate:
			(c as PressurePlate)._on_body_entered(player)
	check((world.doors_by_id.get("door_10_11") as DoorGate).is_open, "Twin Pressure Plates unsealed Sanctum Threshold")
	var final_door := world.doors_by_id.get("door_11_12") as DoorGate
	check(final_door != null and not final_door.is_open, "Final Boss Gate stays sealed while only 1/5 Sub-Bosses beaten")

	world._activate_room("room_15_alchemist_study")
	var c15 := _find_of_type(world.room_nodes["room_15_alchemist_study"], TreasureChest) as TreasureChest
	if c15:
		c15.interact(player)
	check(GameManager.unlocked_weapons.has("epic_sword"), "Found Epic Sword in Alchemist's Study")

	# 4. Act IV: Ice Vaults — Lyra unlocks both quests, Sub-Boss #2 Frost Lich
	world._activate_room("room_17_glacial_vestibule")
	check(AudioManager.get_reverb_preset() == "ice", "Act IV activates Ice acoustics")
	check(GameManager.quests.get_quest_state("q_lyra_frost_lich") == "active", "Entering Ice Vaults unlocks all Lyra quests")
	world._activate_room("room_26_throne_of_permafrost")
	var lich := _find_of_type(world.room_nodes["room_26_throne_of_permafrost"], FrostLichSovereign) as FrostLichSovereign
	check(lich != null, "Lazy spawning materialized Frost Lich on entering Throne of Permafrost")
	if lich:
		player.global_position = lich.global_position + Vector3(0.0, 0.0, 2.5)
		await get_tree().physics_frame
		lich.take_damage(9999.0, Vector3.ZERO, 100.0, true)
		await get_tree().physics_frame
	check(GameManager.frost_lich_defeated_flag and GameManager.get_sub_bosses_defeated_count() == 2, "Sub-Boss 2/5 Frost Lich defeated")

	# 5. Act V: Lava Forge — Torin unlocks both quests, Sub-Boss #3 Forge Golem
	world._activate_room("room_27_slag_intake")
	check(AudioManager.get_reverb_preset() == "foundry", "Act V activates Foundry acoustics")
	world._activate_room("room_36_core_crucible")
	var golem := _find_of_type(world.room_nodes["room_36_core_crucible"], InfernalForgeGolem) as InfernalForgeGolem
	check(golem != null, "Lazy spawning materialized Forge Golem")
	if golem:
		player.global_position = golem.global_position + Vector3(0.0, 0.0, 2.5)
		await get_tree().physics_frame
		golem.take_damage(9999.0, Vector3.ZERO, 100.0, true)
		await get_tree().physics_frame
	check(GameManager.forge_golem_defeated_flag and GameManager.get_sub_bosses_defeated_count() == 3, "Sub-Boss 3/5 Forge Golem defeated")

	# 6. Act VI: Blighted Mire — Morwen unlocks both quests, Sub-Boss #4 Blighted Matriarch
	world._activate_room("room_37_mire_descent")
	check(AudioManager.get_reverb_preset() == "mire", "Act VI activates Mire acoustics")
	world._activate_room("room_44_matriarch_bog")
	var matriarch := _find_of_type(world.room_nodes["room_44_matriarch_bog"], BlightedMatriarch) as BlightedMatriarch
	check(matriarch != null, "Lazy spawning materialized Blighted Matriarch")
	if matriarch:
		player.global_position = matriarch.global_position + Vector3(0.0, 0.0, 2.5)
		await get_tree().physics_frame
		matriarch.take_damage(9999.0, Vector3.ZERO, 100.0, true)
		await get_tree().physics_frame
	check(GameManager.matriarch_defeated_flag and GameManager.get_sub_bosses_defeated_count() == 4, "Sub-Boss 4/5 Blighted Matriarch defeated")
	check(not final_door.is_open, "Final Boss Gate still sealed at 4/5 Sub-Bosses")

	# Verify Final Boss Door Cheese Exploit is 100% BLOCKED!
	world._activate_room("room_11_threshold")
	var warden_check := _find_of_type(world.room_nodes["room_12_boss_arena"], ObsidianWarden) as ObsidianWarden
	if warden_check:
		var hp_before := warden_check.health.current_hp
		player.global_position = Vector3(6.0, 0.25, -58.5) # Right outside sealed door_11_12!
		await get_tree().physics_frame
		warden_check.take_damage(500.0, Vector3.ZERO, 50.0, true)
		check(is_equal_approx(warden_check.health.current_hp, hp_before), "Sealed Final Boss Gate blocks hitting Obsidian Warden through the door!")

	# 7. Act VII: Star Citadel — Legendary Sword & Armor Chests + Sub-Boss #5 Astral Seraph unseals Final Gate!
	world._activate_room("room_49_star_reliquary")
	var c49 := _find_of_type(world.room_nodes["room_49_star_reliquary"], TreasureChest) as TreasureChest
	if c49:
		c49.interact(player)
	check(GameManager.unlocked_weapons.has("legendary_sword"), "Found Legendary Sword in Starlight Reliquary")

	world._activate_room("room_50_void_gallery")
	var c50 := _find_of_type(world.room_nodes["room_50_void_gallery"], TreasureChest) as TreasureChest
	if c50:
		c50.interact(player)
	check(GameManager.equipment.owned_armor.has("legendary_armor"), "Found Legendary Armor in Void Gallery")

	world._activate_room("room_52_astral_sanctum")
	var seraph := _find_of_type(world.room_nodes["room_52_astral_sanctum"], AstralSeraph) as AstralSeraph
	check(seraph != null, "Lazy spawning materialized Astral Seraph")
	if seraph:
		player.global_position = seraph.global_position + Vector3(0.0, 0.0, 2.5)
		await get_tree().physics_frame
		seraph.take_damage(9999.0, Vector3.ZERO, 100.0, true)
		await get_tree().physics_frame
	check(GameManager.astral_seraph_defeated_flag and GameManager.are_all_sub_bosses_defeated(), "Sub-Boss 5/5 Astral Seraph defeated")
	check(final_door.is_open, "All 5 Sub-Bosses defeated -> Final Boss Gate (door_11_12) AUTOMATICALLY UNSEALED!")

	# 8. Equip Legendary Gear + Test Gear Shop, Quests Overlay & Full Map
	check(GameManager.equip_weapon("legendary_sword"), "Equipped Legendary Sword")
	check(GameManager.equip_armor_piece("legendary_armor"), "Equipped Legendary Armor")
	session.menus.open_inventory()
	check(session.menus.active_modal == session.menus.inventory_panel, "Gamified 3D Gear & Shop screen opens cleanly")
	session.menus.close_all()
	session.menus.open_quests()
	check(session.menus.active_modal == session.menus.quests_panel, "Quest Claim overlay opens cleanly")
	session.menus.close_all()
	session.full_map.open_map()
	check(session.full_map.is_open(), "Full Map opens cleanly")
	session.full_map.close_map()

	# 9. Final Climax: Obsidian Warden -> Escape Portal -> EndingSequence -> Save v5 Reload -> New Game+
	world._activate_room("room_12_boss_arena")
	var boss := _find_of_type(world.room_nodes["room_12_boss_arena"], ObsidianWarden) as ObsidianWarden
	var portal := _find_of_type(world.room_nodes["room_12_boss_arena"], EscapePortal) as EscapePortal
	check(boss != null and portal != null and not portal.portal_active, "Obsidian Warden materialized & Escape Portal sealed prior to Warden defeat")
	if boss and portal:
		player.global_position = boss.global_position + Vector3(0.0, 0.0, 3.0)
		await get_tree().physics_frame
		boss.take_damage(9999.0, Vector3.ZERO, 100.0, true)
		await get_tree().physics_frame
		check(GameManager.boss_defeated_flag and portal.portal_active, "Obsidian Warden fell & Escape Portal unsealed")
		portal.interact(player)
		check(session.ending_seq.is_active(), "Cinematic Dawn EndingSequence started!")
		session.ending_seq.show_epilogue_card_immediately(1)
		check(session.ending_seq._card_body.text.contains("Jinsu J"), "Campaign Ending credits Game Developer: Jinsu J")
		session.ending_seq._on_keep_exploring()
		check(not session.ending_seq.is_active() and player.controls_enabled, "Keep Exploring restores free-roam cleanly")

	check(SaveManager.save_game() == OK, "Saved full v5 7-Act completion state")
	GameManager.reset_new_game(1234)
	check(SaveManager.load_game(), "Reloaded saved v5 run state")
	check(
		GameManager.boss_defeated_flag and GameManager.are_all_sub_bosses_defeated()
		and GameManager.equipped_weapon_id == "legendary_sword"
		and GameManager.equipment.equipped_armor_id == "legendary_armor",
		"All 6 Bosses, Legendary Sword & Legendary Armor persisted in Save v5"
	)

	GameManager.start_new_game_plus()
	check(GameManager.ng_plus_tier == 1 and GameManager.unlocked_weapons.size() == 4 and not GameManager.boss_defeated_flag, "New Game+ 1 retains all 4 Swords while resetting world")

	session.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _find_of_type(parent: Node, klass) -> Node:
	if parent == null:
		return null
	for c in parent.get_children():
		if is_instance_of(c, klass):
			return c
	return null
