extends Node

# Full 7-Act Desktop End-to-End Playthrough Test (v3.0.0)
# Exercises Acts I-VII (52 Rooms), all 6 Bosses, all 4 Hub NPCs, Waystone Fast Travel,
# Alchemy Brewing, Weapon Tempering, Arcane Familiar Stances, Style Rank & Sovereign Overdrive,
# 6-Tab Tome UI, Achievements, Escape Portal Victory, New Game+, and Save v4 persistence!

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

	# 1. Act I: Entrance Chest, Vex, Waystone, Lore Tome I, Forgotten Armory
	var c01 := _find_of_type(world.room_nodes["room_01_entrance"], TreasureChest) as TreasureChest
	var vex := _find_of_type(world.room_nodes["room_01_entrance"], QuestNPC) as QuestNPC
	var ws01 := _find_of_type(world.room_nodes["room_01_entrance"], WaystonePedestal) as WaystonePedestal
	var tome1 := _find_of_type(world.room_nodes["room_01_entrance"], LoreTomePedestal) as LoreTomePedestal
	check(c01 != null and vex != null and ws01 != null and tome1 != null, "Act I Chest, Vex, Waystone, and Lore Tome I present")
	if c01:
		c01.interact(player)
	if tome1:
		tome1.interact(player)
	check(GameManager.quests.discovered_lore.has("tome_01_oath"), "Discovered Lore Tome I")

	var armory_chest := _find_of_type(world.room_nodes["room_04_armory"], TreasureChest) as TreasureChest
	if armory_chest:
		armory_chest.interact(player)
	check(GameManager.has_key("bronze_key") and GameManager.unlocked_weapons.has("battleaxe"), "Obtained Bronze Key & Battleaxe")

	var door_02_05 := world.doors_by_id.get("door_02_05") as DoorGate
	if door_02_05:
		door_02_05.interact(player)
		check(door_02_05.is_open, "Unlocked Bronze Key Door (02->05)")

	# 2. Act II: Shrine of Iron, Secret Lever, Ossuary Crypt Necrolord
	GameManager.add_gold(150)
	check(GameManager.purchase_relic("swift_boots"), "Purchased Windstep Greaves relic")
	var lever := _find_of_type(world.room_nodes["room_07_shrine"], RunicLever) as RunicLever
	if lever:
		lever.interact(player)
	check((world.doors_by_id.get("door_07_09") as DoorGate).is_open, "Hidden Shrine lever opened Secret Reliquary")

	var necro := _find_of_type(world.room_nodes["room_13_ossuary_vault"], CryptNecrolord) as CryptNecrolord
	if necro:
		necro.take_damage(999.0, Vector3.ZERO, 50.0, true)
		await get_tree().physics_frame
	check(GameManager.necrolord_defeated_flag and GameManager.unlocked_weapons.has("greatsword"), "Defeated Crypt Necrolord -> Sunforged Greatsword")

	var c08 := _find_of_type(world.room_nodes["room_08_stalkers_lair"], TreasureChest) as TreasureChest
	if c08:
		c08.interact(player)
	var door_05_10 := world.doors_by_id.get("door_05_10") as DoorGate
	if door_05_10:
		door_05_10.interact(player)
		check(door_05_10.is_open, "Unlocked Crypt Key Door (05->10)")

	# 3. Act III: Runic Pressure Plates, Alchemist's Study (Ember Staff)
	for c in world.room_nodes["room_10_puzzle"].get_children():
		if c is PressurePlate:
			(c as PressurePlate)._on_body_entered(player)
	check((world.doors_by_id.get("door_10_11") as DoorGate).is_open, "Twin Pressure Plates unsealed Sanctum Gate")

	var c15 := _find_of_type(world.room_nodes["room_15_alchemist_study"], TreasureChest) as TreasureChest
	if c15:
		c15.interact(player)
	check(GameManager.unlocked_weapons.has("ember_staff"), "Unlocked Archmage's Ember Staff")

	# 4. Act IV: Frozen Catacombs — Archivist Lyra, Rime Key, Lever, Frost Lich Sovereign
	var lyra := _find_of_type(world.room_nodes["room_17_glacial_vestibule"], QuestNPC) as QuestNPC
	check(lyra != null and lyra.npc_id == "lyra", "Archivist Lyra present in Act IV")
	world._activate_room("room_17_glacial_vestibule")
	check(AudioManager.get_reverb_preset() == "ice", "Act IV activates Ice acoustics")

	var c22 := _find_of_type(world.room_nodes["room_22_icicle_ambush"], TreasureChest) as TreasureChest
	if c22:
		c22.interact(player)
	var door_21_24 := world.doors_by_id.get("door_21_24") as DoorGate
	if door_21_24:
		door_21_24.interact(player)
		check(door_21_24.is_open, "Unlocked Rime Seal Door")

	var lich := _find_of_type(world.room_nodes["room_26_throne_of_permafrost"], FrostLichSovereign) as FrostLichSovereign
	if lich:
		lich.take_damage(9999.0, Vector3.ZERO, 100.0, true)
		await get_tree().physics_frame
	check(GameManager.frost_lich_defeated_flag and GameManager.unlocked_weapons.has("frostmourne_blade"), "Defeated Frost Lich -> Frostmourne")

	# 5. Act V: Abyssal Forge — Master Torin, Foundry Key, Arbalest, Infernal Forge Golem
	var torin := _find_of_type(world.room_nodes["room_27_slag_intake"], QuestNPC) as QuestNPC
	check(torin != null and torin.npc_id == "torin", "Master Torin present in Act V")
	world._activate_room("room_27_slag_intake")
	check(AudioManager.get_reverb_preset() == "foundry", "Act V activates Foundry acoustics")

	var c32 := _find_of_type(world.room_nodes["room_32_torin_smeltery"], TreasureChest) as TreasureChest
	if c32:
		c32.interact(player)
	var door_31_35 := world.doors_by_id.get("door_31_35") as DoorGate
	if door_31_35:
		door_31_35.interact(player)
		check(door_31_35.is_open, "Unlocked Foundry Master Door")

	var golem := _find_of_type(world.room_nodes["room_36_core_crucible"], InfernalForgeGolem) as InfernalForgeGolem
	if golem:
		golem.take_damage(9999.0, Vector3.ZERO, 100.0, true)
		await get_tree().physics_frame
	check(GameManager.forge_golem_defeated_flag and GameManager.unlocked_weapons.has("vulcan_maul"), "Defeated Forge Golem -> Vulcan's Maul")

	# 6. Act VI: The Blighted Mire — Alchemist Morwen, Grotto Lever, Mire Seal Key, Blighted Matriarch
	var morwen := _find_of_type(world.room_nodes["room_37_mire_descent"], QuestNPC) as QuestNPC
	check(morwen != null and morwen.npc_id == "morwen", "Alchemist Morwen present in Act VI")
	world._activate_room("room_37_mire_descent")
	check(AudioManager.get_reverb_preset() == "mire", "Act VI activates Mire acoustics")

	var mire_lever := _find_of_type(world.room_nodes["room_40_bone_orchard"], RunicLever) as RunicLever
	if mire_lever:
		mire_lever.interact(player)
	check((world.doors_by_id.get("door_40_41") as DoorGate).is_open, "Bone Orchard lever unsealed Secret Apothecary Grotto")

	var c42 := _find_of_type(world.room_nodes["room_42_venom_aqueduct"], TreasureChest) as TreasureChest
	if c42:
		c42.interact(player)
	check(GameManager.has_key("mire_seal_key"), "Obtained Mire Seal Key")
	var door_42_43 := world.doors_by_id.get("door_42_43") as DoorGate
	if door_42_43:
		door_42_43.interact(player)
		check(door_42_43.is_open, "Unlocked Mire Seal Door to Shrine of Blight")

	var matriarch := _find_of_type(world.room_nodes["room_44_matriarch_bog"], BlightedMatriarch) as BlightedMatriarch
	check(matriarch != null, "Blighted Matriarch present in The Matriarch's Bog")
	if matriarch:
		matriarch.take_damage(9999.0, Vector3.ZERO, 100.0, true)
		await get_tree().physics_frame
	check(GameManager.matriarch_defeated_flag and GameManager.unlocked_weapons.has("venomfang_cleaver") and GameManager.has_key("mire_crown_key"), "Defeated Blighted Matriarch -> Venomfang Cleaver & Mire Crown Key")

	# 7. Act VII: The Astral Citadel — Orrery Lever, Astral Cipher Key, Waystone Teleport, Astral Seraph
	world._activate_room("room_45_astral_gatehouse")
	check(AudioManager.get_reverb_preset() == "astral", "Act VII activates Astral acoustics")

	var orrery_lever := _find_of_type(world.room_nodes["room_48_celestial_orrery"], RunicLever) as RunicLever
	if orrery_lever:
		orrery_lever.interact(player)
	check((world.doors_by_id.get("door_48_49") as DoorGate).is_open, "Celestial Orrery lever unsealed Starlight Reliquary")

	var c50 := _find_of_type(world.room_nodes["room_50_void_gallery"], TreasureChest) as TreasureChest
	if c50:
		c50.interact(player)
	check(GameManager.has_key("astral_cipher_key"), "Obtained Astral Cipher Key")
	var door_50_51 := world.doors_by_id.get("door_50_51") as DoorGate
	if door_50_51:
		door_50_51.interact(player)
		check(door_50_51.is_open, "Unlocked Astral Cipher Door to Shrine of Stars")

	var seraph := _find_of_type(world.room_nodes["room_52_astral_sanctum"], AstralSeraph) as AstralSeraph
	check(seraph != null, "Astral Seraph present in The Astral Sanctum")
	if seraph:
		seraph.take_damage(9999.0, Vector3.ZERO, 100.0, true)
		await get_tree().physics_frame
	check(GameManager.astral_seraph_defeated_flag and GameManager.unlocked_weapons.has("astral_greatspear") and GameManager.has_key("starlight_sigil"), "Defeated Astral Seraph -> Astral Greatspear & Starlight Sigil")

	# 8. v3.0.0 ARPG Loop: Waystone Fast Travel, Alchemy, Tempering, Familiar, Style/Overdrive, 6-Tab Tome
	GameManager.unlock_waystone("room_43_shrine_of_blight", "Shrine of Blight")
	GameManager.unlock_waystone("room_51_shrine_of_stars", "Shrine of Stars")
	check(GameManager.request_fast_travel("room_51_shrine_of_stars"), "Waystone teleport to Shrine of Stars succeeded")

	GameManager.add_gold(600)
	for mid: String in ["bone_dust", "frost_essence", "obsidian_slag", "mire_spore", "astral_shard"]:
		GameManager.crafting.add_material(mid, 6)
	check(GameManager.brew_alchemy_recipe("brew_overdrive_draft"), "Brewed Astral Overdrive Draft via Alchemy")
	check(GameManager.temper_weapon("astral_greatspear"), "Tempered Astral Greatspear to +1")
	check(GameManager.equip_weapon("astral_greatspear"), "Equipped Astral Greatspear")
	check(GameManager.set_familiar_stance("rime"), "Switched Arcane Familiar to Rime Sprite")

	GameManager.combo_style.add_overdrive_charge(100.0)
	check(GameManager.try_trigger_overdrive(), "Triggered Sovereign Overdrive in live session")
	session.menus.open_inventory()
	check(session.menus.active_modal == session.menus.inventory_panel, "Simple Gear & Potions screen opens cleanly")
	session.menus.close_all()
	session.full_map.open_map()
	check(session.full_map.is_open(), "Always-visible Full Map opens cleanly")
	session.full_map.close_map()

	# 9. Final Climax: Obsidian Warden -> Escape Portal -> Victory -> Save v4 Reload -> New Game+
	var boss := _find_of_type(world.room_nodes["room_12_boss_arena"], ObsidianWarden) as ObsidianWarden
	var portal := _find_of_type(world.room_nodes["room_12_boss_arena"], EscapePortal) as EscapePortal
	check(boss != null and portal != null and not portal.portal_active, "Obsidian Warden present & Escape Portal sealed prior to Warden defeat")
	if boss and portal:
		boss.take_damage(9999.0, Vector3.ZERO, 100.0, true)
		await get_tree().physics_frame
		check(GameManager.boss_defeated_flag and portal.portal_active, "Obsidian Warden fell & Escape Portal unsealed")
		portal.interact(player)
		check(session.ending_seq.is_active(), "Cinematic Dawn EndingSequence started!")
		session.ending_seq.show_epilogue_card_immediately(2)
		check(session.ending_seq.is_active(), "EndingSequence True 6-Boss Epilogue Card displayed!")
		session.ending_seq._on_keep_exploring()
		check(not session.ending_seq.is_active() and player.controls_enabled, "Keep Exploring restores playable free-roam cleanly!")

	check(SaveManager.save_game() == OK, "Saved full v4 7-Act completion state")
	GameManager.reset_new_game(1234)
	check(SaveManager.load_game(), "Reloaded saved v4 run state")
	check(
		GameManager.boss_defeated_flag and GameManager.frost_lich_defeated_flag and GameManager.forge_golem_defeated_flag
		and GameManager.necrolord_defeated_flag and GameManager.matriarch_defeated_flag and GameManager.astral_seraph_defeated_flag,
		"All 6 Boss defeat flags persisted in Save v4"
	)
	check(GameManager.crafting.get_weapon_temper_level("astral_greatspear") == 1, "Weapon temper level persisted in Save v4")
	check(GameManager.familiar_stance == "rime", "Familiar stance persisted in Save v4")
	check(GameManager.achievements.get_unlocked_count() >= 6, "Achievements persisted in Save v4 (%d unlocked)" % GameManager.achievements.get_unlocked_count())

	GameManager.start_new_game_plus()
	check(GameManager.ng_plus_tier == 1 and GameManager.unlocked_weapons.size() >= 8 and not GameManager.boss_defeated_flag, "New Game+ 1 retains 7-Act arsenal while resetting world")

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
