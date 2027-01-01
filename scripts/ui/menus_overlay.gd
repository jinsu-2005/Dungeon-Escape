class_name MenusOverlay
extends CanvasLayer

signal resume_requested
signal respawn_requested
signal return_to_menu_requested
signal play_again_requested
signal ng_plus_requested
signal tome_requested(tab_idx: int)

var backdrop: ColorRect
var active_modal: Control = null

var pause_panel: PanelContainer
var inventory_panel: PanelContainer
var shrine_panel: PanelContainer
var merchant_panel: PanelContainer
var npc_dialogue_panel: PanelContainer
var settings_panel: PanelContainer
var death_panel: PanelContainer
var victory_panel: PanelContainer

var _inv_weapons_box: VBoxContainer
var _inv_relics_box: VBoxContainer
var _inv_items_box: VBoxContainer
var _inv_stats_label: Label
var _shrine_gold_label: Label
var _shrine_list_box: VBoxContainer
var _merchant_gold_label: Label
var _merchant_list_box: VBoxContainer
var _npc_title_label: Label
var _npc_greeting_label: Label
var _npc_quests_box: VBoxContainer
var _npc_shortcut_btn: Button
var _active_npc_id: String = ""
var _victory_stats_label: Label
var _settings_return_to_pause: bool = true
var _settings_inner: VBoxContainer
var _pause_tome_btn: Button
var _pause_inv_btn: Button
var _pause_sett_btn: Button
var _inv_tome_btn: Button
var _keybind_box: VBoxContainer
var _rebinding_action: String = ""
var _rebinding_btn: Button = null


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS

	var root := Control.new()
	root.name = "MenusRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UITheme.build_theme()
	add_child(root)

	backdrop = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.025, 0.045, 0.74)
	backdrop.visible = false
	root.add_child(backdrop)

	pause_panel = _build_pause_panel(root)
	inventory_panel = _build_inventory_panel(root)
	shrine_panel = _build_shrine_panel(root)
	merchant_panel = _build_merchant_panel(root)
	npc_dialogue_panel = _build_npc_dialogue_panel(root)
	settings_panel = _build_settings_panel(root)
	death_panel = _build_death_panel(root)
	victory_panel = _build_victory_panel(root)


func _input(event: InputEvent) -> void:
	if _rebinding_action.is_empty():
		return
	if event is InputEventKey and (event as InputEventKey).pressed:
		var ek := event as InputEventKey
		var code: int = ek.physical_keycode if ek.physical_keycode != 0 else ek.keycode
		if code != KEY_ESCAPE and code > 0:
			SaveManager.rebind_action_key(_rebinding_action, code)
			AudioManager.play_ui("ui_confirm")
		_rebinding_action = ""
		_rebinding_btn = null
		_populate_keybinds()
		get_viewport().set_input_as_handled()


func is_any_open() -> bool:
	return active_modal != null


func close_all() -> void:
	_rebinding_action = ""
	_rebinding_btn = null
	for p: PanelContainer in [pause_panel, inventory_panel, shrine_panel, merchant_panel, npc_dialogue_panel, settings_panel, death_panel, victory_panel]:
		p.visible = false
	backdrop.visible = false
	active_modal = null
	get_tree().paused = false
	resume_requested.emit()


func _open_modal(panel: PanelContainer, first_focus: Control = null) -> void:
	for p: PanelContainer in [pause_panel, inventory_panel, shrine_panel, merchant_panel, npc_dialogue_panel, settings_panel, death_panel, victory_panel]:
		p.visible = (p == panel)
	backdrop.visible = true
	active_modal = panel
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if first_focus and first_focus.is_inside_tree():
		first_focus.grab_focus()


func open_pause() -> void:
	AudioManager.play_ui("ui_click")
	var is_and := SaveManager.is_android_platform()
	if _pause_tome_btn:
		_pause_tome_btn.text = "Hero Book (Skills & Gear)" if is_and else "Hero Book (Skills & Gear) [U]"
	if _pause_inv_btn:
		_pause_inv_btn.text = "Weapons, Relics & Bag" if is_and else "Weapons, Relics & Bag [I]"
	if _pause_sett_btn:
		_pause_sett_btn.text = "Settings" if is_and else "Settings & Keys"
	_open_modal(pause_panel, pause_panel.find_child("ResumeBtn", true, false) as Control)


func open_inventory() -> void:
	AudioManager.play_ui("ui_click")
	if _inv_tome_btn:
		_inv_tome_btn.text = "Open Skills, Armor & Runes" if SaveManager.is_android_platform() else "Open Skills, Armor & Runes [U]"
	_populate_inventory()
	_open_modal(inventory_panel, inventory_panel.find_child("CloseInvBtn", true, false) as Control)


func open_shrine() -> void:
	_populate_shrine()
	_open_modal(shrine_panel, shrine_panel.find_child("CloseShrineBtn", true, false) as Control)


func open_merchant() -> void:
	_populate_merchant()
	_open_modal(merchant_panel, merchant_panel.find_child("CloseMerchantBtn", true, false) as Control)


func open_npc_dialogue(npc_id: String) -> void:
	_active_npc_id = npc_id
	_populate_npc_dialogue(npc_id)
	_open_modal(npc_dialogue_panel, npc_dialogue_panel.find_child("CloseNpcBtn", true, false) as Control)


func open_settings(return_to_pause: bool = true) -> void:
	_settings_return_to_pause = return_to_pause
	AudioManager.play_ui("ui_click")
	_populate_settings()
	_open_modal(settings_panel, settings_panel.find_child("CloseSettingsBtn", true, false) as Control)


func open_death() -> void:
	_open_modal(death_panel, death_panel.find_child("RespawnBtn", true, false) as Control)


func open_victory() -> void:
	var mins := int(GameManager.elapsed_time) / 60
	var secs := int(GameManager.elapsed_time) % 60
	var total_ups := 0
	for k in GameManager.upgrades.keys():
		total_ups += int(GameManager.upgrades[k])
	var bosses_slain := (
		int(GameManager.necrolord_defeated_flag)
		+ int(GameManager.frost_lich_defeated_flag)
		+ int(GameManager.forge_golem_defeated_flag)
		+ int(GameManager.matriarch_defeated_flag)
		+ int(GameManager.astral_seraph_defeated_flag)
		+ int(GameManager.boss_defeated_flag)
	)
	var extra_mode := ""
	if GameManager.game_mode == "boss_rush":
		var best := SaveManager.load_boss_rush_best()
		extra_mode = "\nBoss Rush Best: %.1fs (%s MEDAL)" % [float(best.get("best_time", 0.0)), str(best.get("best_medal", "BRONZE"))]
	_victory_stats_label.text = (
		"Level %d  |  NG+ Tier: %d  |  Time: %02d:%02d\n"
		+ "Monsters Defeated: %d  |  Gold: %d\n"
		+ "Rooms Discovered: %d / %d  |  Lore Tomes: %d / %d\n"
		+ "Act Bosses Vanquished: %d / 6  |  Weapons: %d / 10\n"
		+ "Feats of Valor: %d / %d  |  Shrine Upgrades: %d  |  Relics: %d / 4%s"
	) % [
		GameManager.skill_trees.player_level, GameManager.ng_plus_tier, mins, secs,
		GameManager.enemies_slain, GameManager.gold,
		GameManager.discovered_rooms.size(), DungeonData.ROOMS.size(),
		GameManager.quests.discovered_lore.size(), QuestSystem.LORE_TOMES_DB.size(),
		bosses_slain, GameManager.unlocked_weapons.size(),
		GameManager.achievements.get_unlocked_count(), GameManager.achievements.get_total_count(),
		total_ups, GameManager.owned_relics.size(), extra_mode
	]
	_open_modal(victory_panel, victory_panel.find_child("NGPlusBtn", true, false) as Control)


func _make_centered_panel(parent: Control, w: float, h: float, border_col: Color = UITheme.COL_BORDER) -> PanelContainer:
	var p := PanelContainer.new()
	p.anchor_left = 0.5
	p.anchor_top = 0.5
	p.anchor_right = 0.5
	p.anchor_bottom = 0.5
	p.offset_left = -w * 0.5
	p.offset_top = -h * 0.5
	p.offset_right = w * 0.5
	p.offset_bottom = h * 0.5
	p.visible = false
	p.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_PANEL, border_col, 2, 12, 18))
	parent.add_child(p)
	return p


func _make_title(text: String, col: Color = UITheme.COL_GOLD) -> Control:
	return UITheme.make_gradient_header(text, Color(0.15, 0.17, 0.28, 0.96), Color(0.08, 0.10, 0.17, 0.96), col)


func _build_pause_panel(parent: Control) -> PanelContainer:
	var p := _make_centered_panel(parent, 430.0, 460.0)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	p.add_child(vb)
	vb.add_child(_make_title("PAUSED"))

	var resume := Button.new()
	resume.name = "ResumeBtn"
	resume.text = "Resume Game"
	resume.custom_minimum_size = Vector2(0, UITheme.btn_h(42))
	resume.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		close_all()
	)
	vb.add_child(resume)

	_pause_tome_btn = Button.new()
	_pause_tome_btn.text = "Hero Book (Skills & Gear) [U]"
	_pause_tome_btn.custom_minimum_size = Vector2(0, UITheme.btn_h(42))
	_pause_tome_btn.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		tome_requested.emit(0)
	)
	vb.add_child(_pause_tome_btn)

	_pause_inv_btn = Button.new()
	_pause_inv_btn.text = "Weapons, Relics & Bag [I]"
	_pause_inv_btn.custom_minimum_size = Vector2(0, UITheme.btn_h(42))
	_pause_inv_btn.pressed.connect(open_inventory)
	vb.add_child(_pause_inv_btn)

	var save_b := Button.new()
	save_b.text = "Save Game"
	save_b.custom_minimum_size = Vector2(0, UITheme.btn_h(40))
	save_b.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_confirm")
		var err := SaveManager.save_game()
		GameManager.toast_requested.emit("Game Saved!" if err == OK else "Save Failed!", Color(0.45, 0.95, 0.65) if err == OK else Color(1.0, 0.35, 0.3))
	)
	vb.add_child(save_b)

	_pause_sett_btn = Button.new()
	_pause_sett_btn.text = "Settings & Keys"
	_pause_sett_btn.custom_minimum_size = Vector2(0, UITheme.btn_h(40))
	_pause_sett_btn.pressed.connect(func() -> void: open_settings(true))
	vb.add_child(_pause_sett_btn)

	var main_b := Button.new()
	main_b.text = "Main Menu"
	main_b.custom_minimum_size = Vector2(0, UITheme.btn_h(40))
	main_b.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		if GameManager.game_mode == "campaign":
			SaveManager.save_game()
		get_tree().paused = false
		return_to_menu_requested.emit()
	)
	vb.add_child(main_b)
	return p


func _build_inventory_panel(parent: Control) -> PanelContainer:
	var p := _make_centered_panel(parent, 900.0, 550.0)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 9)
	p.add_child(vb)
	vb.add_child(_make_title("ADVENTURER'S ARSENAL & SATCHEL"))

	_inv_stats_label = Label.new()
	_inv_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_inv_stats_label.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
	vb.add_child(_inv_stats_label)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 10)
	vb.add_child(cols)

	var col1 := VBoxContainer.new()
	col1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(col1)
	var wl := Label.new()
	wl.text = "WEAPONS (10)"
	wl.add_theme_color_override("font_color", UITheme.COL_GOLD)
	col1.add_child(wl)
	var w_scroll := ScrollContainer.new()
	w_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col1.add_child(w_scroll)
	_inv_weapons_box = VBoxContainer.new()
	_inv_weapons_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inv_weapons_box.add_theme_constant_override("separation", 5)
	w_scroll.add_child(_inv_weapons_box)

	var col2 := VBoxContainer.new()
	col2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(col2)
	var rl := Label.new()
	rl.text = "PASSIVE RELICS"
	rl.add_theme_color_override("font_color", Color(0.95, 0.72, 0.36))
	col2.add_child(rl)
	_inv_relics_box = VBoxContainer.new()
	_inv_relics_box.add_theme_constant_override("separation", 6)
	col2.add_child(_inv_relics_box)

	var col3 := VBoxContainer.new()
	col3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(col3)
	var cl := Label.new()
	cl.text = "CONSUMABLES (6)"
	cl.add_theme_color_override("font_color", UITheme.COL_ARCANE)
	col3.add_child(cl)
	var c_scroll := ScrollContainer.new()
	c_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col3.add_child(c_scroll)
	_inv_items_box = VBoxContainer.new()
	_inv_items_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inv_items_box.add_theme_constant_override("separation", 6)
	c_scroll.add_child(_inv_items_box)

	var bottom_row := HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation", 10)
	vb.add_child(bottom_row)

	_inv_tome_btn = Button.new()
	_inv_tome_btn.text = "Open Skills, Armor & Runes [U]"
	_inv_tome_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inv_tome_btn.custom_minimum_size = Vector2(0, UITheme.btn_h(40))
	_inv_tome_btn.pressed.connect(func() -> void: tome_requested.emit(1))
	bottom_row.add_child(_inv_tome_btn)

	var close_b := Button.new()
	close_b.name = "CloseInvBtn"
	close_b.text = "Close Bag"
	close_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_b.custom_minimum_size = Vector2(0, UITheme.btn_h(40))
	close_b.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		close_all()
	)
	bottom_row.add_child(close_b)
	return p


func _populate_inventory() -> void:
	for box: VBoxContainer in [_inv_weapons_box, _inv_relics_box, _inv_items_box]:
		for c in box.get_children():
			c.queue_free()

	_inv_stats_label.text = "Lv.%d  |  Gold: %d  |  HP: %d  |  MP: %d  |  Crit: %d%%  |  Slain: %d" % [
		GameManager.skill_trees.player_level,
		GameManager.gold,
		roundi(GameManager.get_max_hp()),
		roundi(GameManager.get_max_mana()),
		roundi(GameManager.get_crit_chance() * 100.0),
		GameManager.enemies_slain
	]

	var all_weapons: Array[String] = [
		"broadsword", "battleaxe", "greatsword", "ember_staff",
		"twin_daggers", "heavy_arbalest", "frostmourne_blade", "vulcan_maul",
		"venomfang_cleaver", "astral_greatspear"
	]
	for wid: String in all_weapons:
		var w: WeaponData = GameManager.weapons_db[wid]
		var unlocked := GameManager.unlocked_weapons.has(wid)
		var equipped := GameManager.equipped_weapon_id == wid
		var rcol := GameManager.equipment.get_rarity_color(w.rarity)
		var tmp_lvl := GameManager.crafting.get_weapon_temper_level(wid)
		var tmp_tag := " +%d" % tmp_lvl if tmp_lvl > 0 else ""
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 56)
		btn.disabled = not unlocked
		btn.add_theme_font_size_override("font_size", 11)
		if unlocked:
			btn.add_theme_color_override("font_color", rcol)
		var elem_tag := (" | " + w.status_id.to_upper()) if not w.status_id.is_empty() else ""
		if not unlocked:
			btn.text = "%s\n[Locked — Explore Acts I-VII / Quests]" % w.display_name
		elif equipped:
			btn.text = "★ %s%s [EQUIPPED]\nL:%d | H:%d | Blk:%d%%%s" % [w.display_name, tmp_tag, roundi(w.light_damage), roundi(w.heavy_damage), roundi(w.block_reduction * 100), elem_tag]
		else:
			btn.text = "%s%s\nL:%d | H:%d%s | Click to Equip" % [w.display_name, tmp_tag, roundi(w.light_damage), roundi(w.heavy_damage), elem_tag]
		btn.pressed.connect(func() -> void:
			if GameManager.equip_weapon(wid):
				AudioManager.play_sfx("weapon_swap", 0.05)
				_populate_inventory()
		)
		_inv_weapons_box.add_child(btn)

	for rid: String in ["vampiric_fang", "swift_boots", "runic_band", "titans_sigil"]:
		var r: RelicData = GameManager.relics_db[rid]
		var owned := GameManager.owned_relics.has(rid)
		var eq := GameManager.equipped_relic_id == rid
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 60)
		btn.disabled = not owned
		btn.add_theme_font_size_override("font_size", 12)
		if not owned:
			btn.text = "%s\n[Buy from Eldrin / Win Trial]" % r.display_name
		elif eq:
			btn.text = "★ %s [ACTIVE]\n%s" % [r.display_name, r.description]
		else:
			btn.text = "%s\n%s" % [r.display_name, r.description]
		btn.pressed.connect(func() -> void:
			if GameManager.equip_relic(rid):
				AudioManager.play_ui("ui_confirm")
				_populate_inventory()
		)
		_inv_relics_box.add_child(btn)

	for cid: String in ["health_potion", "stamina_tonic", "ironbark_elixir", "fury_draught", "cleansing_elixir", "overdrive_draft"]:
		var cd: ConsumableData = GameManager.consumables_db[cid]
		var cnt: int = int(GameManager.consumables.get(cid, 0))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_inv_items_box.add_child(row)

		var use_b := Button.new()
		use_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		use_b.custom_minimum_size = Vector2(0, 54)
		use_b.disabled = cnt <= 0
		use_b.add_theme_font_size_override("font_size", 12)
		use_b.text = "%s (x%d)\n%s" % [cd.display_name, cnt, cd.description]
		use_b.pressed.connect(func() -> void:
			GameManager.active_consumable_id = cid
			if GameManager.use_consumable(cid):
				AudioManager.play_sfx("potion", 0.06)
			_populate_inventory()
		)
		row.add_child(use_b)

		var slot_b := Button.new()
		var quick_tag := "Quick" if SaveManager.is_android_platform() else "R"
		slot_b.text = quick_tag if GameManager.active_consumable_id == cid else "Set"
		slot_b.custom_minimum_size = Vector2(58, 54)
		slot_b.pressed.connect(func() -> void:
			GameManager.active_consumable_id = cid
			GameManager.stats_changed.emit()
			AudioManager.play_ui("ui_click")
			_populate_inventory()
		)
		row.add_child(slot_b)


func _build_shrine_panel(parent: Control) -> PanelContainer:
	var p := _make_centered_panel(parent, 640.0, 560.0, UITheme.COL_ARCANE)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	p.add_child(vb)
	vb.add_child(_make_title("SHRINE & WAYSTONE SANCTUARY", UITheme.COL_ARCANE))

	_shrine_gold_label = Label.new()
	_shrine_gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shrine_gold_label.add_theme_color_override("font_color", UITheme.COL_GOLD)
	_shrine_gold_label.add_theme_font_size_override("font_size", 15)
	vb.add_child(_shrine_gold_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	_shrine_list_box = VBoxContainer.new()
	_shrine_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shrine_list_box.add_theme_constant_override("separation", 7)
	scroll.add_child(_shrine_list_box)

	var close_b := Button.new()
	close_b.name = "CloseShrineBtn"
	close_b.text = "Leave Shrine"
	close_b.custom_minimum_size = Vector2(0, 42)
	close_b.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		if GameManager.game_mode == "campaign":
			SaveManager.save_game()
		close_all()
	)
	vb.add_child(close_b)
	return p


func _populate_shrine() -> void:
	for c in _shrine_list_box.get_children():
		c.queue_free()
	_shrine_gold_label.text = "Available Gold: %d   (HP, Stamina, Mana Restored & Ailments Cleansed)" % GameManager.gold

	var specs: Array[Array] = [
		["vitality", "Vitality", "+25 Max HP per rank"],
		["might", "Might", "+18% Melee Weapon Damage per rank"],
		["endurance", "Endurance", "+20 Max Stamina & +15% Regen per rank"],
		["guard", "Iron Guard", "+8% Damage Reduction & stronger Shield Block"],
		["alchemist", "Alchemist's Satchel", "+1 Max Potion Capacity & +15% Healing"],
		["arcane", "Arcane Focus", "+20 Max Mana & +18% Skill/Spell Power"],
	]
	for sp in specs:
		var key: String = sp[0]
		var title: String = sp[1]
		var desc: String = sp[2]
		var lvl: int = int(GameManager.upgrades.get(key, 0))
		var cost: int = GameManager.get_upgrade_cost(key)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_shrine_list_box.add_child(row)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%s (Lv %d / %d)\n%s" % [title, lvl, GameManager.MAX_UPGRADE_LEVEL, desc]
		row.add_child(lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(148, 46)
		if cost < 0:
			btn.text = "MAXED"
			btn.disabled = true
		else:
			btn.text = "Forge (%d G)" % cost
			btn.disabled = GameManager.gold < cost
			btn.pressed.connect(func() -> void:
				if GameManager.purchase_upgrade(key):
					AudioManager.play_sfx("shrine_upgrade", 0.06)
					if GameManager.game_mode == "campaign":
						SaveManager.save_game()
					_populate_shrine()
			)
		row.add_child(btn)

	if GameManager.game_mode == "campaign":
		var sep := HSeparator.new()
		_shrine_list_box.add_child(sep)
		var w_hdr := Label.new()
		w_hdr.text = "WAYSTONE FAST TRAVEL (AWAKENED SHRINES)"
		w_hdr.add_theme_font_size_override("font_size", 14)
		w_hdr.add_theme_color_override("font_color", UITheme.COL_ARCANE)
		_shrine_list_box.add_child(w_hdr)

		for raw_rid in DungeonData.WAYSTONE_ROOMS.keys():
			var wrid: String = str(raw_rid)
			var wtitle: String = str(DungeonData.WAYSTONE_ROOMS[wrid])
			var unlocked := bool(GameManager.unlocked_waystones.get(wrid, false))
			var is_here := (GameManager.current_room_id == wrid)
			var wbtn := Button.new()
			wbtn.custom_minimum_size = Vector2(0, 36)
			wbtn.add_theme_font_size_override("font_size", 12)
			if is_here:
				wbtn.text = "★ %s [CURRENT LOCATION]" % wtitle
				wbtn.disabled = true
			elif unlocked:
				wbtn.text = "Teleport -> %s" % wtitle
				wbtn.add_theme_color_override("font_color", UITheme.COL_ARCANE)
				wbtn.pressed.connect(func() -> void:
					AudioManager.play_ui("ui_confirm")
					close_all()
					GameManager.request_fast_travel(wrid)
				)
			else:
				wbtn.text = "%s [Unawakened — Visit Shrine]" % wtitle
				wbtn.disabled = true
			_shrine_list_box.add_child(wbtn)


func _build_merchant_panel(parent: Control) -> PanelContainer:
	var p := _make_centered_panel(parent, 680.0, 540.0, UITheme.COL_GOLD)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	p.add_child(vb)
	vb.add_child(_make_title("ELDRIN THE RELIC KEEPER", UITheme.COL_GOLD))

	_merchant_gold_label = Label.new()
	_merchant_gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_merchant_gold_label.add_theme_color_override("font_color", UITheme.COL_TEXT)
	vb.add_child(_merchant_gold_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	_merchant_list_box = VBoxContainer.new()
	_merchant_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_merchant_list_box.add_theme_constant_override("separation", 7)
	scroll.add_child(_merchant_list_box)

	var close_b := Button.new()
	close_b.name = "CloseMerchantBtn"
	close_b.text = "Farewell"
	close_b.custom_minimum_size = Vector2(0, 42)
	close_b.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		SaveManager.save_game()
		close_all()
	)
	vb.add_child(close_b)
	return p


func _populate_merchant() -> void:
	for c in _merchant_list_box.get_children():
		c.queue_free()
	_merchant_gold_label.text = "Your Gold: %d   •   Relics, Armor Sets, Runes & Potions" % GameManager.gold

	var rh := Label.new()
	rh.text = "RARE RELICS"
	rh.add_theme_color_override("font_color", UITheme.COL_GOLD)
	_merchant_list_box.add_child(rh)

	for rid: String in ["vampiric_fang", "swift_boots", "runic_band", "titans_sigil"]:
		var r: RelicData = GameManager.relics_db[rid]
		var owned := GameManager.owned_relics.has(rid)
		var row := HBoxContainer.new()
		_merchant_list_box.add_child(row)
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%s\n%s" % [r.display_name, r.description]
		row.add_child(lbl)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(142, 46)
		if owned:
			btn.text = "EQUIP" if GameManager.equipped_relic_id != rid else "ACTIVE"
			btn.disabled = (GameManager.equipped_relic_id == rid)
			btn.pressed.connect(func() -> void:
				GameManager.equip_relic(rid)
				AudioManager.play_ui("ui_confirm")
				_populate_merchant()
			)
		else:
			btn.text = "Buy (%d G)" % r.price
			btn.disabled = GameManager.gold < r.price
			btn.pressed.connect(func() -> void:
				if GameManager.purchase_relic(rid):
					AudioManager.play_sfx("shrine_upgrade", 0.08)
					SaveManager.save_game()
					_populate_merchant()
			)
		row.add_child(btn)

	var ah := Label.new()
	ah.text = "ARMOR & MYSTERY RUNES"
	ah.add_theme_color_override("font_color", Color(0.78, 0.50, 1.0))
	_merchant_list_box.add_child(ah)

	var rune_row := HBoxContainer.new()
	_merchant_list_box.add_child(rune_row)
	var rl := Label.new()
	rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rl.text = "Mystery Weapon Rune Satchel\nGrants a random Uncommon, Rare, or Epic Elemental Rune."
	rune_row.add_child(rl)
	var rbtn := Button.new()
	rbtn.custom_minimum_size = Vector2(142, 44)
	rbtn.text = "Buy (95 G)"
	rbtn.disabled = GameManager.gold < 95
	rbtn.pressed.connect(func() -> void:
		if not GameManager.forge_new_rune(95).is_empty():
			AudioManager.play_sfx("shrine_upgrade", 0.08)
			SaveManager.save_game()
			_populate_merchant()
	)
	rune_row.add_child(rbtn)

	for aid: String in ["vanguard_helm", "vanguard_greaves", "glacial_greaves", "infernal_greaves"]:
		var adef := GameManager.equipment.get_armor_def(aid)
		var owned_a := GameManager.equipment.owned_armor.has(aid)
		var price_a: int = int(adef.get("price", 150))
		var row := HBoxContainer.new()
		_merchant_list_box.add_child(row)
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%s (+%d HP, +%d%% Def)\n%s" % [
			str(adef["display_name"]), roundi(float(adef["hp_bonus"])),
			roundi(float(adef["defense"]) * 100.0), str(adef["description"])
		]
		lbl.add_theme_color_override("font_color", GameManager.equipment.get_rarity_color(str(adef["rarity"])))
		row.add_child(lbl)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(142, 44)
		if owned_a:
			btn.text = "OWNED"
			btn.disabled = true
		else:
			btn.text = "Buy (%d G)" % price_a
			btn.disabled = GameManager.gold < price_a
			btn.pressed.connect(func() -> void:
				if GameManager.purchase_armor(aid):
					AudioManager.play_sfx("shrine_upgrade", 0.08)
					SaveManager.save_game()
					_populate_merchant()
			)
		row.add_child(btn)

	var ph := Label.new()
	ph.text = "SUPPLIES & POTIONS"
	ph.add_theme_color_override("font_color", UITheme.COL_ARCANE)
	_merchant_list_box.add_child(ph)

	for entry in [["health_potion", 25], ["stamina_tonic", 30], ["ironbark_elixir", 40], ["fury_draught", 45]]:
		var cid: String = entry[0]
		var price: int = int(entry[1])
		var cd: ConsumableData = GameManager.consumables_db[cid]
		var row := HBoxContainer.new()
		_merchant_list_box.add_child(row)
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%s (Owned: %d) — %s" % [cd.display_name, int(GameManager.consumables.get(cid, 0)), cd.description]
		row.add_child(lbl)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(142, 40)
		btn.text = "Buy (%d G)" % price
		btn.disabled = GameManager.gold < price
		btn.pressed.connect(func() -> void:
			if GameManager.purchase_consumable(cid, price):
				AudioManager.play_sfx("coin", 0.08)
				_populate_merchant()
		)
		row.add_child(btn)


func _build_npc_dialogue_panel(parent: Control) -> PanelContainer:
	var p := _make_centered_panel(parent, 660.0, 500.0, UITheme.COL_GOLD)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	p.add_child(vb)

	_npc_title_label = Label.new()
	_npc_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_npc_title_label.add_theme_font_size_override("font_size", UITheme.fs(21))
	_npc_title_label.add_theme_color_override("font_color", UITheme.COL_GOLD)
	vb.add_child(_npc_title_label)

	_npc_greeting_label = Label.new()
	_npc_greeting_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_npc_greeting_label.add_theme_color_override("font_color", Color(0.92, 0.94, 1.0))
	vb.add_child(_npc_greeting_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	_npc_quests_box = VBoxContainer.new()
	_npc_quests_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_npc_quests_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_npc_quests_box)

	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 10)
	vb.add_child(brow)

	_npc_shortcut_btn = Button.new()
	_npc_shortcut_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_npc_shortcut_btn.custom_minimum_size = Vector2(0, 40)
	_npc_shortcut_btn.pressed.connect(func() -> void:
		var tab := 1 if _active_npc_id == "torin" else (3 if _active_npc_id == "lyra" else (4 if _active_npc_id == "morwen" else 2))
		tome_requested.emit(tab)
	)
	brow.add_child(_npc_shortcut_btn)

	var close_b := Button.new()
	close_b.name = "CloseNpcBtn"
	close_b.text = "Farewell"
	close_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_b.custom_minimum_size = Vector2(0, 40)
	close_b.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		close_all()
	)
	brow.add_child(close_b)
	return p


func _populate_npc_dialogue(npc_id: String) -> void:
	for c in _npc_quests_box.get_children():
		c.queue_free()
	var payload := GameManager.quests.get_npc_dialogue_payload(npc_id)
	if payload.is_empty():
		return
	var npc: Dictionary = payload["npc"]
	var accent: Color = npc.get("accent", UITheme.COL_GOLD)
	_npc_title_label.text = "%s — %s" % [str(npc["name"]).to_upper(), str(npc["title"])]
	_npc_title_label.add_theme_color_override("font_color", accent)
	_npc_greeting_label.text = "\"%s\"" % str(npc["greeting"])

	if npc_id == "torin":
		_npc_shortcut_btn.text = "Open Rune & Armor Forge"
	elif npc_id == "lyra":
		_npc_shortcut_btn.text = "Open Lore Codex & Bestiary"
	elif npc_id == "morwen":
		_npc_shortcut_btn.text = "Open Alchemy & Familiar Forge"
	else:
		_npc_shortcut_btn.text = "Open Full Bounty Log"

	var all_q: Array = npc.get("quests", [])
	for raw_qid in all_q:
		var qid: String = str(raw_qid)
		var q: Dictionary = QuestSystem.QUEST_DB[qid]
		var st := GameManager.quests.get_quest_state(qid)
		var prog := GameManager.quests.get_quest_progress(qid)
		var goal := GameManager.quests.get_quest_goal(qid)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_npc_quests_box.add_child(row)

		var quote: String = str(q["complete_line"]) if st == "ready_to_claim" else str(q["offer_line"])
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.text = "%s [%s %d/%d]\n\"%s\"" % [str(q["title"]), st.to_upper().replace("_", " "), prog, goal, quote]
		if st == "ready_to_claim":
			lbl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.58))
		elif st == "completed":
			lbl.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
		row.add_child(lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(138, 44)
		match st:
			"ready_to_claim":
				btn.text = "CLAIM REWARD"
				btn.pressed.connect(func() -> void:
					if GameManager.claim_quest(qid):
						SaveManager.save_game()
						_populate_npc_dialogue(npc_id)
				)
			"available":
				btn.text = "Accept Quest"
				btn.pressed.connect(func() -> void:
					if GameManager.quests.accept_quest(qid):
						GameManager.quests_updated.emit()
						AudioManager.play_ui("ui_confirm")
						_populate_npc_dialogue(npc_id)
				)
			"active":
				btn.text = "In Progress"
				btn.disabled = true
			_:
				btn.text = "Completed"
				btn.disabled = true
		row.add_child(btn)


func _build_settings_panel(parent: Control) -> PanelContainer:
	var p := _make_centered_panel(parent, 610.0, 560.0)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	p.add_child(vb)
	vb.add_child(_make_title("SETTINGS"))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	_settings_inner = VBoxContainer.new()
	_settings_inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_inner.add_theme_constant_override("separation", 10)
	scroll.add_child(_settings_inner)

	var close_b := Button.new()
	close_b.name = "CloseSettingsBtn"
	close_b.text = "Save & Close"
	close_b.custom_minimum_size = Vector2(0, UITheme.btn_h(42))
	close_b.pressed.connect(func() -> void:
		_rebinding_action = ""
		AudioManager.play_ui("ui_confirm")
		SaveManager.save_settings()
		if _settings_return_to_pause:
			open_pause()
		else:
			close_all()
	)
	vb.add_child(close_b)
	return p


func _populate_settings() -> void:
	if _settings_inner == null:
		return
	for c in _settings_inner.get_children():
		c.queue_free()
	_keybind_box = null

	var is_and := SaveManager.is_android_platform()

	_add_slider_row(_settings_inner, "Master Volume", SaveManager.master_volume, 0.0, 1.0, func(v: float) -> void:
		SaveManager.master_volume = v
		SaveManager.apply_settings()
	)
	_add_slider_row(_settings_inner, "Music Volume", SaveManager.music_volume, 0.0, 1.0, func(v: float) -> void:
		SaveManager.music_volume = v
		SaveManager.apply_settings()
	)
	_add_slider_row(_settings_inner, "Sound Effects", SaveManager.sfx_volume, 0.0, 1.0, func(v: float) -> void:
		SaveManager.sfx_volume = v
		SaveManager.apply_settings()
	)
	_add_slider_row(_settings_inner, "Ambience", SaveManager.ambience_volume, 0.0, 1.0, func(v: float) -> void:
		SaveManager.ambience_volume = v
		SaveManager.apply_settings()
	)
	_add_slider_row(_settings_inner, "Camera Look Speed" if is_and else "Mouse Speed", SaveManager.mouse_sensitivity, 0.08, 0.80, func(v: float) -> void:
		SaveManager.mouse_sensitivity = v
	)
	_add_slider_row(_settings_inner, "Screen Shake", SaveManager.screen_shake_strength, 0.0, 1.0, func(v: float) -> void:
		SaveManager.screen_shake_strength = v
	)

	var g_row := HBoxContainer.new()
	_settings_inner.add_child(g_row)
	var gl := Label.new()
	gl.text = "Graphics"
	gl.add_theme_font_size_override("font_size", UITheme.fs(15))
	gl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_row.add_child(gl)
	var g_opt := OptionButton.new()
	g_opt.custom_minimum_size = Vector2(210, UITheme.btn_h(36))
	if is_and:
		g_opt.add_item("Battery Saver", 0)
		g_opt.add_item("Balanced", 1)
		g_opt.add_item("High", 2)
		g_opt.selected = clampi(SaveManager.graphics_quality, 0, 2)
	else:
		g_opt.add_item("Low", 0)
		g_opt.add_item("Medium", 1)
		g_opt.add_item("High", 2)
		g_opt.add_item("Ultra", 3)
		g_opt.selected = clampi(SaveManager.graphics_quality, 0, 3)
	g_opt.item_selected.connect(func(idx: int) -> void:
		SaveManager.graphics_quality = idx
		SaveManager.apply_settings()
	)
	g_row.add_child(g_opt)

	var flash_cb := CheckBox.new()
	flash_cb.text = "Reduce Bright Flashes"
	flash_cb.add_theme_font_size_override("font_size", UITheme.fs(15))
	flash_cb.button_pressed = SaveManager.reduce_flash
	flash_cb.toggled.connect(func(on: bool) -> void: SaveManager.reduce_flash = on)
	_settings_inner.add_child(flash_cb)

	# Desktop-ONLY settings: Button Prompts, FPS Overlay, Keyboard Controls
	if not is_and:
		var gl_row := HBoxContainer.new()
		_settings_inner.add_child(gl_row)
		var gyl := Label.new()
		gyl.text = "Button Prompts"
		gyl.add_theme_font_size_override("font_size", UITheme.fs(15))
		gyl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gl_row.add_child(gyl)
		var gy_opt := OptionButton.new()
		gy_opt.custom_minimum_size = Vector2(210, UITheme.btn_h(36))
		var glyph_modes: Array[String] = ["auto", "keyboard", "xbox", "playstation"]
		gy_opt.add_item("Auto", 0)
		gy_opt.add_item("Keyboard & Mouse", 1)
		gy_opt.add_item("Xbox", 2)
		gy_opt.add_item("PlayStation", 3)
		gy_opt.selected = maxi(0, glyph_modes.find(SaveManager.glyph_mode))
		gy_opt.item_selected.connect(func(idx: int) -> void:
			SaveManager.glyph_mode = glyph_modes[clampi(idx, 0, glyph_modes.size() - 1)]
			SaveManager.apply_settings()
		)
		gl_row.add_child(gy_opt)

		var perf_cb := CheckBox.new()
		perf_cb.text = "Show FPS Counter [F3]"
		perf_cb.add_theme_font_size_override("font_size", UITheme.fs(15))
		perf_cb.button_pressed = SaveManager.show_profiler_overlay
		perf_cb.toggled.connect(func(on: bool) -> void:
			SaveManager.show_profiler_overlay = on
			SaveManager.apply_settings()
		)
		_settings_inner.add_child(perf_cb)

		var kb_hdr := HBoxContainer.new()
		_settings_inner.add_child(kb_hdr)
		var kbl := Label.new()
		kbl.text = "KEYBOARD CONTROLS"
		kbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		kbl.add_theme_font_size_override("font_size", UITheme.fs(14))
		kbl.add_theme_color_override("font_color", UITheme.COL_GOLD)
		kb_hdr.add_child(kbl)
		var reset_kb := Button.new()
		reset_kb.text = "Reset Keys"
		reset_kb.custom_minimum_size = Vector2(124, 34)
		reset_kb.pressed.connect(func() -> void:
			SaveManager.reset_default_keybinds()
			_populate_keybinds()
		)
		kb_hdr.add_child(reset_kb)

		_keybind_box = VBoxContainer.new()
		_keybind_box.add_theme_constant_override("separation", 5)
		_settings_inner.add_child(_keybind_box)
		_populate_keybinds()


func _populate_keybinds() -> void:
	if _keybind_box == null:
		return
	for c in _keybind_box.get_children():
		c.queue_free()
	for act: String in SaveManager.REBINDABLE_ACTIONS:
		var row := HBoxContainer.new()
		_keybind_box.add_child(row)
		var lbl := Label.new()
		lbl.text = act.replace("_", " ").capitalize()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 13)
		row.add_child(lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(140, 30)
		btn.add_theme_font_size_override("font_size", 12)
		btn.text = "Press Key..." if _rebinding_action == act else SaveManager.get_action_glyph(act)
		btn.pressed.connect(func() -> void:
			_rebinding_action = act
			_rebinding_btn = btn
			btn.text = "Press Key..."
		)
		row.add_child(btn)


func _add_slider_row(parent: VBoxContainer, label_txt: String, init_val: float, min_v: float, max_v: float, on_change: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = label_txt
	lbl.custom_minimum_size = Vector2(180, 0)
	row.add_child(lbl)
	var sl := HSlider.new()
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = 0.02
	sl.value = init_val
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.value_changed.connect(on_change)
	row.add_child(sl)


func _build_death_panel(parent: Control) -> PanelContainer:
	var p := _make_centered_panel(parent, 420.0, 290.0, Color(0.92, 0.22, 0.18))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	p.add_child(vb)
	vb.add_child(_make_title("YOU HAVE FALLEN", Color(1.0, 0.30, 0.25)))

	var sub := Label.new()
	sub.text = "The Sunken Vaults claim another challenger.\nRise again at your last Shrine checkpoint."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(sub)

	var resp := Button.new()
	resp.name = "RespawnBtn"
	resp.text = "Respawn / Retry"
	resp.custom_minimum_size = Vector2(0, 46)
	resp.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_confirm")
		close_all()
		respawn_requested.emit()
	)
	vb.add_child(resp)

	var menu_b := Button.new()
	menu_b.text = "Return to Main Menu"
	menu_b.custom_minimum_size = Vector2(0, 42)
	menu_b.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		get_tree().paused = false
		return_to_menu_requested.emit()
	)
	vb.add_child(menu_b)
	return p


func _build_victory_panel(parent: Control) -> PanelContainer:
	var p := _make_centered_panel(parent, 540.0, 470.0, UITheme.COL_GOLD)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 11)
	p.add_child(vb)
	vb.add_child(_make_title("DUNGEON ESCAPED!", UITheme.COL_GOLD))

	var desc := Label.new()
	desc.text = "The Sovereign Guardians lie shattered.\nStep into the sunlit world above—or test your might in New Game+!"
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(desc)

	_victory_stats_label = Label.new()
	_victory_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_stats_label.add_theme_color_override("font_color", Color(0.86, 0.92, 1.0))
	vb.add_child(_victory_stats_label)

	var ng_btn := Button.new()
	ng_btn.name = "NGPlusBtn"
	ng_btn.text = "Continue to NEW GAME+ (Keep Level, Weapons & Armor)"
	ng_btn.custom_minimum_size = Vector2(0, 44)
	ng_btn.add_theme_color_override("font_color", UITheme.COL_GOLD)
	ng_btn.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_confirm")
		get_tree().paused = false
		ng_plus_requested.emit()
	)
	vb.add_child(ng_btn)

	var again := Button.new()
	again.name = "PlayAgainBtn"
	again.text = "Start Fresh Expedition"
	again.custom_minimum_size = Vector2(0, 42)
	again.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_confirm")
		get_tree().paused = false
		play_again_requested.emit()
	)
	vb.add_child(again)

	var menu_b := Button.new()
	menu_b.text = "Return to Main Menu"
	menu_b.custom_minimum_size = Vector2(0, 40)
	menu_b.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		get_tree().paused = false
		return_to_menu_requested.emit()
	)
	vb.add_child(menu_b)
	return p
