class_name MenusOverlay
extends CanvasLayer

signal resume_requested
signal respawn_requested
signal return_to_menu_requested
signal play_again_requested
signal ng_plus_requested
signal map_requested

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
var _inv_armor_box: VBoxContainer
var _inv_potions_row: HBoxContainer
var _inv_keys_label: Label
var _inv_stats_label: Label
var _shrine_gold_label: Label
var _shrine_list_box: VBoxContainer
var _merchant_gold_label: Label
var _merchant_list_box: VBoxContainer
var _npc_title_label: Label
var _npc_greeting_label: Label
var _npc_quests_box: VBoxContainer
var _active_npc_id: String = ""
var _victory_stats_label: Label
var _settings_return_to_pause: bool = true
var _settings_inner: VBoxContainer
var _pause_inv_btn: Button
var _pause_map_btn: Button
var _pause_sett_btn: Button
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
	if _pause_inv_btn:
		_pause_inv_btn.text = "Gear & Potions" if is_and else "Gear & Potions [I]"
	if _pause_map_btn:
		_pause_map_btn.text = "Dungeon Map" if is_and else "Dungeon Map [M]"
	if _pause_sett_btn:
		_pause_sett_btn.text = "Settings" if is_and else "Settings & Keys"
	_open_modal(pause_panel, pause_panel.find_child("ResumeBtn", true, false) as Control)


func open_inventory() -> void:
	AudioManager.play_ui("ui_click")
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
	var p := _make_centered_panel(parent, 410.0, 440.0)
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

	_pause_inv_btn = Button.new()
	_pause_inv_btn.text = "Gear & Potions [I]"
	_pause_inv_btn.custom_minimum_size = Vector2(0, UITheme.btn_h(42))
	_pause_inv_btn.pressed.connect(open_inventory)
	vb.add_child(_pause_inv_btn)

	_pause_map_btn = Button.new()
	_pause_map_btn.text = "Dungeon Map [M]"
	_pause_map_btn.custom_minimum_size = Vector2(0, UITheme.btn_h(42))
	_pause_map_btn.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		close_all()
		map_requested.emit()
	)
	vb.add_child(_pause_map_btn)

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
	var p := _make_centered_panel(parent, 860.0, 540.0, UITheme.COL_GOLD)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	p.add_child(vb)
	vb.add_child(_make_title("GEAR & POTIONS"))

	_inv_stats_label = Label.new()
	_inv_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_inv_stats_label.add_theme_font_size_override("font_size", UITheme.fs(14))
	_inv_stats_label.add_theme_color_override("font_color", UITheme.COL_GOLD)
	vb.add_child(_inv_stats_label)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	vb.add_child(cols)

	# Left Column: Owned Weapons
	var col1 := VBoxContainer.new()
	col1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col1.add_theme_constant_override("separation", 6)
	cols.add_child(col1)
	var wl := Label.new()
	wl.name = "WeaponsHeading"
	wl.text = "WEAPONS"
	wl.add_theme_font_size_override("font_size", UITheme.fs(15))
	wl.add_theme_color_override("font_color", UITheme.COL_GOLD)
	col1.add_child(wl)
	var w_scroll := ScrollContainer.new()
	w_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col1.add_child(w_scroll)
	_inv_weapons_box = VBoxContainer.new()
	_inv_weapons_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inv_weapons_box.add_theme_constant_override("separation", 6)
	w_scroll.add_child(_inv_weapons_box)

	# Right Column: Owned Armor / Outfits
	var col2 := VBoxContainer.new()
	col2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col2.add_theme_constant_override("separation", 6)
	cols.add_child(col2)
	var al := Label.new()
	al.text = "ARMOR & OUTFITS"
	al.add_theme_font_size_override("font_size", UITheme.fs(15))
	al.add_theme_color_override("font_color", UITheme.COL_ARCANE)
	col2.add_child(al)
	var a_scroll := ScrollContainer.new()
	a_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col2.add_child(a_scroll)
	_inv_armor_box = VBoxContainer.new()
	_inv_armor_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inv_armor_box.add_theme_constant_override("separation", 6)
	a_scroll.add_child(_inv_armor_box)

	vb.add_child(HSeparator.new())

	# Bottom Strip: Potions & Keys
	var pot_hdr := HBoxContainer.new()
	pot_hdr.add_theme_constant_override("separation", 10)
	vb.add_child(pot_hdr)
	var pl := Label.new()
	pl.text = "POTIONS:"
	pl.add_theme_font_size_override("font_size", UITheme.fs(14))
	pl.add_theme_color_override("font_color", UITheme.COL_EMERALD)
	pot_hdr.add_child(pl)
	_inv_keys_label = Label.new()
	_inv_keys_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inv_keys_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_inv_keys_label.add_theme_font_size_override("font_size", UITheme.fs(14))
	_inv_keys_label.add_theme_color_override("font_color", UITheme.COL_GOLD)
	pot_hdr.add_child(_inv_keys_label)

	_inv_potions_row = HBoxContainer.new()
	_inv_potions_row.add_theme_constant_override("separation", 8)
	vb.add_child(_inv_potions_row)

	var close_b := Button.new()
	close_b.name = "CloseInvBtn"
	close_b.text = "Close"
	close_b.custom_minimum_size = Vector2(0, UITheme.btn_h(42))
	close_b.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		close_all()
	)
	vb.add_child(close_b)
	return p


func _populate_inventory() -> void:
	for box: Container in [_inv_weapons_box, _inv_armor_box, _inv_potions_row]:
		for c in box.get_children():
			c.queue_free()

	var is_and := SaveManager.is_android_platform()
	var action_word := "Tap" if is_and else "Click"
	_inv_stats_label.text = "Health: %d / %d   •   Gold: %d   •   Defense: %d%%" % [
		ceili(GameManager.player_hp),
		roundi(GameManager.get_max_hp()),
		GameManager.gold,
		roundi(GameManager.equipment.get_total_defense_reduction() * 100.0),
	]

	# 1. Owned Weapons only (clean simple stats: Damage & Speed)
	for wid: String in GameManager.unlocked_weapons:
		if not GameManager.weapons_db.has(wid):
			continue
		var w: WeaponData = GameManager.weapons_db[wid]
		var equipped := (GameManager.equipped_weapon_id == wid)
		var rcol := GameManager.equipment.get_rarity_color(w.rarity)
		var spd := "Fast" if w.light_duration <= 0.36 else ("Medium" if w.light_duration <= 0.46 else "Heavy")
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, UITheme.btn_h(54))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", UITheme.fs(13))
		btn.add_theme_color_override("font_color", UITheme.COL_GOLD if equipped else rcol)
		var tag := "★ Equipped" if equipped else ("%s to Equip" % action_word)
		btn.text = "%s  —  %s\nDamage: %d  •  Speed: %s" % [w.display_name, tag, roundi(w.light_damage), spd]
		btn.disabled = equipped
		btn.pressed.connect(func() -> void:
			if GameManager.equip_weapon(wid):
				AudioManager.play_sfx("weapon_swap", 0.05)
				_populate_inventory()
		)
		_inv_weapons_box.add_child(btn)

	var w_tip := Label.new()
	w_tip.text = "Found %d / %d weapons — Open chests & beat bosses for more!" % [GameManager.unlocked_weapons.size(), GameManager.weapons_db.size()]
	w_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	w_tip.add_theme_font_size_override("font_size", UITheme.fs(12))
	w_tip.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
	_inv_weapons_box.add_child(w_tip)

	# 2. Owned Armor / Outfits (1-click equip, simple HP & Defense stats)
	var eq := GameManager.equipment
	for aid: String in eq.owned_armor:
		var adef := eq.get_armor_def(aid)
		if adef.is_empty():
			continue
		var slot: String = str(adef.get("slot", "helm"))
		var slot_nice := "Helm" if slot == "helm" else ("Armor" if slot == "cuirass" else "Boots")
		var wearing := (eq.get_equipped_armor_id(slot) == aid)
		var rcol := eq.get_rarity_color(str(adef.get("rarity", "common")))
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, UITheme.btn_h(52))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", UITheme.fs(13))
		btn.add_theme_color_override("font_color", UITheme.COL_GOLD if wearing else rcol)
		var tag := "★ Wearing" if wearing else ("%s to Wear" % action_word)
		btn.text = "[%s] %s  —  %s\n+%d Max Health  •  +%d%% Defense" % [
			slot_nice, str(adef.get("display_name", aid)), tag,
			roundi(float(adef.get("hp_bonus", 0.0))),
			roundi(float(adef.get("defense", 0.0)) * 100.0),
		]
		btn.disabled = wearing
		btn.pressed.connect(func() -> void:
			if GameManager.equip_armor_piece(aid):
				AudioManager.play_sfx("weapon_swap", 0.06)
				_populate_inventory()
		)
		_inv_armor_box.add_child(btn)

	# 3. Potions Strip
	var any_pot := false
	for cid: String in ["health_potion", "stamina_tonic", "ironbark_elixir", "fury_draught", "cleansing_elixir"]:
		var cnt: int = int(GameManager.consumables.get(cid, 0))
		if cnt <= 0 and cid != "health_potion":
			continue
		any_pot = true
		var cd: ConsumableData = GameManager.consumables_db[cid]
		var pbtn := Button.new()
		pbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pbtn.custom_minimum_size = Vector2(0, UITheme.btn_h(44))
		pbtn.disabled = cnt <= 0
		pbtn.add_theme_font_size_override("font_size", UITheme.fs(13))
		pbtn.text = "%s (x%d)" % [cd.display_name, cnt]
		pbtn.pressed.connect(func() -> void:
			GameManager.active_consumable_id = cid
			if GameManager.use_consumable(cid):
				AudioManager.play_sfx("potion", 0.06)
			_populate_inventory()
		)
		_inv_potions_row.add_child(pbtn)
	if not any_pot:
		var empty_p := Label.new()
		empty_p.text = "No potions — Buy more at any Shrine!"
		_inv_potions_row.add_child(empty_p)

	# 4. Keys Readout
	var held_keys: PackedStringArray = []
	for pair in [
		["bronze_key", "Bronze"], ["crypt_key", "Crypt"], ["rime_seal_key", "Rime"],
		["foundry_master_key", "Foundry"], ["glacial_heart_key", "Glacial"],
		["abyssal_core_key", "Abyssal"], ["mire_seal_key", "Mire"],
		["mire_crown_key", "MireCrown"], ["astral_cipher_key", "Astral"],
		["starlight_sigil", "Starlight"], ["escape_sigil", "Escape Sigil"]
	]:
		if GameManager.has_key(str(pair[0])):
			held_keys.append(str(pair[1]))
	_inv_keys_label.text = "Keys: " + (", ".join(held_keys) if not held_keys.is_empty() else "None yet")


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
	_shrine_gold_label.text = "Gold: %d   •   Health Restored & Game Saved" % GameManager.gold

	# 3 Simple Gold Upgrades + 1 Instant Potion Refill Button
	var specs: Array[Array] = [
		["vitality", "+Max Health", "+25 Max HP"],
		["might", "+Attack Power", "+18% Weapon Damage"],
		["endurance", "+Stamina & Magic", "+20 Stamina, Mana & Spell Power"],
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
		lbl.add_theme_font_size_override("font_size", UITheme.fs(14))
		lbl.text = "%s (Lv %d / %d)\n%s" % [title, lvl, GameManager.MAX_UPGRADE_LEVEL, desc]
		row.add_child(lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(160, UITheme.btn_h(46))
		if cost < 0:
			btn.text = "MAXED"
			btn.disabled = true
		else:
			btn.text = "Upgrade (%d G)" % cost
			btn.disabled = GameManager.gold < cost
			btn.pressed.connect(func() -> void:
				if GameManager.purchase_upgrade(key):
					AudioManager.play_sfx("shrine_upgrade", 0.06)
					if GameManager.game_mode == "campaign":
						SaveManager.save_game()
					_populate_shrine()
			)
		row.add_child(btn)

	# 4th Obvious Button: Refill Health Potions for Gold
	var pot_row := HBoxContainer.new()
	pot_row.add_theme_constant_override("separation", 10)
	_shrine_list_box.add_child(pot_row)
	var pot_cnt := int(GameManager.consumables.get("health_potion", 0))
	var pot_cap := GameManager.get_max_potions()
	var plbl := Label.new()
	plbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	plbl.add_theme_font_size_override("font_size", UITheme.fs(14))
	plbl.text = "Refill Health Potions (%d / %d)\nRestores 45+ HP in battle" % [pot_cnt, pot_cap]
	pot_row.add_child(plbl)
	var pbtn := Button.new()
	pbtn.custom_minimum_size = Vector2(160, UITheme.btn_h(46))
	if pot_cnt >= pot_cap:
		pbtn.text = "FULL"
		pbtn.disabled = true
	else:
		pbtn.text = "Buy Potion (25 G)"
		pbtn.disabled = GameManager.gold < 25
		pbtn.pressed.connect(func() -> void:
			if GameManager.purchase_consumable("health_potion", 25):
				AudioManager.play_sfx("coin", 0.08)
				_populate_shrine()
		)
	pot_row.add_child(pbtn)

	# Fast Travel — show ONLY visited/awakened Shrines (no locked spam)
	if GameManager.game_mode == "campaign":
		var travel_targets: Array[String] = []
		for raw_rid in DungeonData.WAYSTONE_ROOMS.keys():
			var wrid: String = str(raw_rid)
			if bool(GameManager.unlocked_waystones.get(wrid, false)) and wrid != GameManager.current_room_id:
				travel_targets.append(wrid)
		if not travel_targets.is_empty():
			_shrine_list_box.add_child(HSeparator.new())
			var w_hdr := Label.new()
			w_hdr.text = "FAST TRAVEL"
			w_hdr.add_theme_font_size_override("font_size", UITheme.fs(14))
			w_hdr.add_theme_color_override("font_color", UITheme.COL_ARCANE)
			_shrine_list_box.add_child(w_hdr)
			for wrid: String in travel_targets:
				var wtitle: String = str(DungeonData.WAYSTONE_ROOMS[wrid])
				var wbtn := Button.new()
				wbtn.custom_minimum_size = Vector2(0, UITheme.btn_h(38))
				wbtn.text = "Travel to %s" % wtitle
				wbtn.add_theme_color_override("font_color", UITheme.COL_ARCANE)
				wbtn.pressed.connect(func() -> void:
					AudioManager.play_ui("ui_confirm")
					close_all()
					GameManager.request_fast_travel(wrid)
				)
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
	ah.text = "ARMOR"
	ah.add_theme_color_override("font_color", UITheme.COL_ARCANE)
	_merchant_list_box.add_child(ah)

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

	var close_b := Button.new()
	close_b.name = "CloseNpcBtn"
	close_b.text = "Goodbye"
	close_b.custom_minimum_size = Vector2(0, UITheme.btn_h(40))
	close_b.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		close_all()
	)
	vb.add_child(close_b)
	return p


func _populate_npc_dialogue(npc_id: String) -> void:
	for c in _npc_quests_box.get_children():
		c.queue_free()
	var payload := GameManager.quests.get_npc_dialogue_payload(npc_id)
	if payload.is_empty():
		return
	var npc: Dictionary = payload["npc"]
	var accent: Color = npc.get("accent", UITheme.COL_GOLD)
	_npc_title_label.text = str(npc["name"]).to_upper()
	_npc_title_label.add_theme_color_override("font_color", accent)
	_npc_greeting_label.text = "\"%s\"" % str(npc["greeting"])

	# Show ONLY the single most relevant quest (claimable -> active -> next available)
	var pick_qid := ""
	var claimable: Array = payload.get("claimable", [])
	var active_l: Array = payload.get("active", [])
	var avail_l: Array = payload.get("available", [])
	if not claimable.is_empty():
		pick_qid = str(claimable[0])
	elif not active_l.is_empty():
		pick_qid = str(active_l[0])
	elif not avail_l.is_empty():
		pick_qid = str(avail_l[0])

	if pick_qid.is_empty():
		var done_l := Label.new()
		done_l.text = "You helped with everything here! Good luck in the dungeon."
		done_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_npc_quests_box.add_child(done_l)
		return

	var all_q: Array = [pick_qid]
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
