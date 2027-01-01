class_name MenusOverlay
extends CanvasLayer

signal resume_requested
signal respawn_requested
signal return_to_menu_requested
signal play_again_requested
signal ng_plus_requested
signal map_requested
signal shrine_teleport_requested

var backdrop: ColorRect
var active_modal: Control = null

var pause_panel: PanelContainer
var inventory_panel: PanelContainer
var quests_panel: PanelContainer
var shrine_panel: PanelContainer
var merchant_panel: PanelContainer
var npc_dialogue_panel: PanelContainer
var settings_panel: PanelContainer
var death_panel: PanelContainer
var victory_panel: PanelContainer

# Gear & Shop refs + Live 3D Hero Preview
var _inv_weapons_grid: GridContainer
var _inv_armor_grid: GridContainer
var _inv_potions_row: HBoxContainer
var _inv_weapons_hdr: Label
var _inv_armor_hdr: Label
var _inv_keys_label: Label
var _inv_hp_lbl: Label
var _inv_def_lbl: Label
var _inv_gold_lbl: Label
var _preview_knight: Node3D = null
var _preview_pivot: Node3D = null
var _preview_viewport: SubViewport = null

var _quests_list_box: VBoxContainer
var _quests_summary_lbl: Label
var _shrine_gold_label: Label
var _shrine_list_box: VBoxContainer
var _merchant_gold_label: Label
var _merchant_list_box: VBoxContainer
var _npc_title_label: Label
var _npc_greeting_label: Label
var _npc_quests_box: VBoxContainer
var _active_npc_id: String = ""
var _victory_title_lbl: Label
var _victory_desc_lbl: Label
var _victory_stats_label: Label
var _victory_dev_lbl: Label
var _victory_ng_btn: Button
var _victory_again_btn: Button
var _settings_return_to_pause: bool = true
var _settings_inner: VBoxContainer
var _pause_inv_btn: Button
var _pause_quest_btn: Button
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
	backdrop.color = Color(0.02, 0.025, 0.045, 0.78)
	backdrop.visible = false
	root.add_child(backdrop)

	pause_panel = _build_pause_panel(root)
	inventory_panel = _build_inventory_panel(root)
	quests_panel = _build_quests_panel(root)
	shrine_panel = _build_shrine_panel(root)
	merchant_panel = _build_merchant_panel(root)
	npc_dialogue_panel = _build_npc_dialogue_panel(root)
	settings_panel = _build_settings_panel(root)
	death_panel = _build_death_panel(root)
	victory_panel = _build_victory_panel(root)


func _process(delta: float) -> void:
	if inventory_panel != null and inventory_panel.visible and _preview_pivot != null:
		_preview_pivot.rotation.y += delta * 0.75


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


func _all_modals() -> Array[PanelContainer]:
	return [
		pause_panel, inventory_panel, quests_panel, shrine_panel,
		merchant_panel, npc_dialogue_panel, settings_panel, death_panel, victory_panel
	]


func close_all() -> void:
	_rebinding_action = ""
	_rebinding_btn = null
	GameManager.eldrin_discount_active = false
	for p: PanelContainer in _all_modals():
		if p != null:
			p.visible = false
	if _preview_viewport != null:
		_preview_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	backdrop.visible = false
	active_modal = null
	get_tree().paused = false
	resume_requested.emit()


func _open_modal(panel: PanelContainer, first_focus: Control = null) -> void:
	for p: PanelContainer in _all_modals():
		if p != null:
			p.visible = (p == panel)
	if _preview_viewport != null:
		_preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if (panel == inventory_panel) else SubViewport.UPDATE_DISABLED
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
		_pause_inv_btn.text = "Gear & Shop" if is_and else "Gear & Shop [I]"
	if _pause_quest_btn:
		var q_rdy := GameManager.quests.get_claimable_count()
		var q_sfx := ("  (%d Ready!)" % q_rdy) if q_rdy > 0 else ""
		_pause_quest_btn.text = ("Quests" if is_and else "Quests [J]") + q_sfx
	if _pause_map_btn:
		_pause_map_btn.text = "Dungeon Map" if is_and else "Dungeon Map [M]"
	if _pause_sett_btn:
		_pause_sett_btn.text = "Settings" if is_and else "Settings & Keys"
	_open_modal(pause_panel, pause_panel.find_child("ResumeBtn", true, false) as Control)


func open_inventory() -> void:
	AudioManager.play_ui("ui_click")
	_populate_inventory()
	_open_modal(inventory_panel, inventory_panel.find_child("CloseInvBtn", true, false) as Control)


func open_quests() -> void:
	AudioManager.play_ui("ui_click")
	_populate_quests()
	_open_modal(quests_panel, quests_panel.find_child("CloseQuestsBtn", true, false) as Control)


func open_shrine() -> void:
	_populate_shrine()
	_open_modal(shrine_panel, shrine_panel.find_child("CloseShrineBtn", true, false) as Control)


func open_merchant() -> void:
	AudioManager.play_ui("ui_click")
	GameManager.eldrin_discount_active = true
	_populate_inventory()
	_open_modal(inventory_panel, inventory_panel.find_child("CloseInvBtn", true, false) as Control)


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
	var diff_lbl := GameManager.get_difficulty_label().to_upper()
	var hell_line := "\n★ HELL CONQUEROR ★" if GameManager.difficulty_mode == "hell" else ""
	if GameManager.game_mode == "boss_rush":
		var best := SaveManager.load_boss_rush_best()
		var clear_t := float(best.get("last_time", best.get("best_time", 0.0)))
		var medal := str(best.get("last_medal", best.get("best_medal", "GOLD")))
		if _victory_title_lbl:
			_victory_title_lbl.text = "BOSS RUSH CHAMPION!"
		if _victory_desc_lbl:
			_victory_desc_lbl.text = "Woohoo! All 6 bosses smashed in %.1fs!\nYou're an absolute dungeon legend!%s" % [clear_t, hell_line]
		_victory_stats_label.text = (
			"Medal Earned: ★ %s MEDAL ★   •   Difficulty: %s\n"
			+ "Clear Time: %.1fs   •   Best Time: %.1fs\n"
			+ "Gold Earned: %d   •   Swords: %d/4   •   Armors: %d/4"
		) % [
			medal, diff_lbl,
			clear_t, float(best.get("best_time", clear_t)),
			GameManager.gold, GameManager.unlocked_weapons.size(), GameManager.equipment.owned_armor.size()
		]
		if _victory_ng_btn:
			_victory_ng_btn.visible = false
		if _victory_again_btn:
			_victory_again_btn.text = "Play Boss Rush Again!"
		_open_modal(victory_panel, _victory_again_btn)
	else:
		var bosses_slain := GameManager.get_sub_bosses_defeated_count() + int(GameManager.boss_defeated_flag)
		if _victory_title_lbl:
			_victory_title_lbl.text = "THE ESCAPE COMPLETE!"
		if _victory_desc_lbl:
			_victory_desc_lbl.text = "Woohoo! You conquered Dungeon Mode: The Escape and stepped into the sun!%s" % hell_line
		_victory_stats_label.text = (
			"Time: %02d:%02d   •   Difficulty: %s\n"
			+ "Bosses Beaten: %d / 6   •   Rooms Found: %d / %d\n"
			+ "Swords: %d / 4   •   Armors: %d / 4   •   Gold: %d"
		) % [
			mins, secs, diff_lbl,
			bosses_slain, GameManager.discovered_rooms.size(), DungeonData.ROOMS.size(),
			GameManager.unlocked_weapons.size(), GameManager.equipment.owned_armor.size(), GameManager.gold
		]
		if _victory_ng_btn:
			_victory_ng_btn.visible = true
		if _victory_again_btn:
			_victory_again_btn.text = "Play Fresh Run"
		_open_modal(victory_panel, _victory_ng_btn)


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
	p.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_PANEL, border_col, 2, 12, 16))
	parent.add_child(p)
	return p


func _make_title(text: String, col: Color = UITheme.COL_GOLD) -> Control:
	return UITheme.make_gradient_header(text, Color(0.15, 0.17, 0.28, 0.96), Color(0.08, 0.10, 0.17, 0.96), col)


# ================= PAUSE MENU =================

func _build_pause_panel(parent: Control) -> PanelContainer:
	var p := _make_centered_panel(parent, 410.0, 480.0)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 9)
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
	_pause_inv_btn.text = "Gear & Shop [I]"
	_pause_inv_btn.custom_minimum_size = Vector2(0, UITheme.btn_h(42))
	_pause_inv_btn.pressed.connect(open_inventory)
	vb.add_child(_pause_inv_btn)

	_pause_quest_btn = Button.new()
	_pause_quest_btn.text = "Quests [J]"
	_pause_quest_btn.custom_minimum_size = Vector2(0, UITheme.btn_h(42))
	_pause_quest_btn.pressed.connect(open_quests)
	vb.add_child(_pause_quest_btn)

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


# ================= GAMIFIED GEAR & SHOP MODAL (NO WEAPON STAT BARS!) =================

func _build_inventory_panel(parent: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.anchor_left = 0.02 if SaveManager.is_android_platform() else 0.04
	p.anchor_top = 0.02 if SaveManager.is_android_platform() else 0.04
	p.anchor_right = 0.98 if SaveManager.is_android_platform() else 0.96
	p.anchor_bottom = 0.98 if SaveManager.is_android_platform() else 0.96
	p.visible = false
	p.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_PANEL, UITheme.COL_GOLD, 2, 14, 10))
	parent.add_child(p)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	p.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	vb.add_child(hdr)
	var title_box := _make_title("GEAR & SHOP")
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title_box)

	var close_b := Button.new()
	close_b.name = "CloseInvBtn"
	close_b.text = "Close"
	close_b.custom_minimum_size = Vector2(116, UITheme.btn_h(40))
	close_b.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		close_all()
	)
	hdr.add_child(close_b)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	vb.add_child(body)

	# LEFT STRIP: Slimmer 3D Hero Preview + Bold Icon Stats
	var left_card := PanelContainer.new()
	left_card.custom_minimum_size = Vector2(186, 0)
	left_card.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.06, 0.075, 0.125, 0.96), UITheme.COL_BORDER_DIM, 2, 10, 8))
	body.add_child(left_card)

	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 6)
	left_card.add_child(lvb)

	var hero_lbl := Label.new()
	hero_lbl.text = "HERO"
	hero_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hero_lbl.add_theme_font_size_override("font_size", UITheme.fs(16))
	hero_lbl.add_theme_color_override("font_color", UITheme.COL_GOLD)
	lvb.add_child(hero_lbl)

	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svc.custom_minimum_size = Vector2(164, 210)
	lvb.add_child(svc)

	_preview_viewport = SubViewport.new()
	_preview_viewport.own_world_3d = true
	_preview_viewport.transparent_bg = true
	_preview_viewport.size = Vector2i(200, 240)
	_preview_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	svc.add_child(_preview_viewport)
	_setup_hero_preview_scene(_preview_viewport)

	var stat_grid := VBoxContainer.new()
	stat_grid.add_theme_constant_override("separation", 4)
	lvb.add_child(stat_grid)

	_inv_hp_lbl = _make_icon_stat_row(stat_grid, "hud_heart", UITheme.COL_CORAL)
	_inv_def_lbl = _make_icon_stat_row(stat_grid, "hud_shield", UITheme.COL_ARCANE)
	_inv_gold_lbl = _make_icon_stat_row(stat_grid, "hud_coin", UITheme.COL_GOLD)

	# RIGHT MAIN AREA: Bold Condensed Swords (4), Armors (4), Instant-Buy Potions (3)
	var right_scroll := ScrollContainer.new()
	right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(right_scroll)

	var rvb := VBoxContainer.new()
	rvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rvb.add_theme_constant_override("separation", 7)
	right_scroll.add_child(rvb)

	# SWORDS SECTION
	_inv_weapons_hdr = Label.new()
	_inv_weapons_hdr.name = "WeaponsHeading"
	_inv_weapons_hdr.text = "SWORDS"
	_inv_weapons_hdr.add_theme_font_size_override("font_size", UITheme.fs(15))
	_inv_weapons_hdr.add_theme_color_override("font_color", UITheme.COL_GOLD)
	rvb.add_child(_inv_weapons_hdr)

	_inv_weapons_grid = GridContainer.new()
	_inv_weapons_grid.columns = 2
	_inv_weapons_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inv_weapons_grid.add_theme_constant_override("h_separation", 8)
	_inv_weapons_grid.add_theme_constant_override("v_separation", 6)
	rvb.add_child(_inv_weapons_grid)

	# ARMORS SECTION
	_inv_armor_hdr = Label.new()
	_inv_armor_hdr.text = "ARMORS"
	_inv_armor_hdr.add_theme_font_size_override("font_size", UITheme.fs(15))
	_inv_armor_hdr.add_theme_color_override("font_color", UITheme.COL_ARCANE)
	rvb.add_child(_inv_armor_hdr)

	_inv_armor_grid = GridContainer.new()
	_inv_armor_grid.columns = 2
	_inv_armor_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inv_armor_grid.add_theme_constant_override("h_separation", 8)
	_inv_armor_grid.add_theme_constant_override("v_separation", 6)
	rvb.add_child(_inv_armor_grid)

	# POTIONS & KEYS SECTION
	var pot_hdr := HBoxContainer.new()
	pot_hdr.add_theme_constant_override("separation", 10)
	rvb.add_child(pot_hdr)
	var pl := Label.new()
	pl.text = "POTIONS"
	pl.add_theme_font_size_override("font_size", UITheme.fs(15))
	pl.add_theme_color_override("font_color", UITheme.COL_EMERALD)
	pot_hdr.add_child(pl)
	_inv_keys_label = Label.new()
	_inv_keys_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inv_keys_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_inv_keys_label.add_theme_font_size_override("font_size", UITheme.fs(14))
	_inv_keys_label.add_theme_color_override("font_color", UITheme.COL_GOLD)
	pot_hdr.add_child(_inv_keys_label)

	_inv_potions_row = HBoxContainer.new()
	_inv_potions_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inv_potions_row.add_theme_constant_override("separation", 8)
	rvb.add_child(_inv_potions_row)

	return p


func _make_icon_stat_row(parent: VBoxContainer, icon_id: String, col: Color) -> Label:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 7)
	parent.add_child(hb)
	hb.add_child(IconRegistry.make_icon_rect(icon_id, Vector2(20, 20)))
	var l := Label.new()
	l.add_theme_font_size_override("font_size", UITheme.fs(14))
	l.add_theme_color_override("font_color", col)
	hb.add_child(l)
	return l


func _setup_hero_preview_scene(vp: SubViewport) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.06, 0.075, 0.13, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.80, 0.96)
	env.ambient_light_energy = 0.85
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 1.25, 3.65)
	cam.fov = 42.0
	vp.add_child(cam)
	cam.look_at(Vector3(0.0, 1.05, 0.0), Vector3.UP)

	var key_l := DirectionalLight3D.new()
	key_l.rotation_degrees = Vector3(-32.0, 28.0, 0.0)
	key_l.light_energy = 1.35
	key_l.light_color = Color(1.0, 0.92, 0.80)
	vp.add_child(key_l)

	var rim_l := OmniLight3D.new()
	rim_l.position = Vector3(-1.4, 1.8, -1.2)
	rim_l.light_color = Color(0.42, 0.78, 1.0)
	rim_l.light_energy = 2.0
	rim_l.omni_range = 6.0
	vp.add_child(rim_l)

	_preview_pivot = Node3D.new()
	vp.add_child(_preview_pivot)

	if ResourceLoader.exists("res://assets/models/characters/Knight.glb"):
		var ps := load("res://assets/models/characters/Knight.glb") as PackedScene
		if ps != null:
			_preview_knight = ps.instantiate() as Node3D
			_preview_pivot.add_child(_preview_knight)
			var ap := _preview_knight.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if ap != null and ap.has_animation("Idle"):
				ap.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
				ap.play("Idle")


func _sync_preview_knight() -> void:
	if _preview_knight == null:
		return
	PlayerController.apply_sword_visuals_to_knight(_preview_knight, GameManager.equipped_weapon_id)
	GameManager.equipment.apply_armor_visuals_to_knight(_preview_knight)


func _populate_inventory() -> void:
	for box: Container in [_inv_weapons_grid, _inv_armor_grid, _inv_potions_row]:
		for c in box.get_children():
			c.queue_free()

	_sync_preview_knight()

	_inv_hp_lbl.text = "%d / %d HP" % [ceili(GameManager.player_hp), roundi(GameManager.get_max_hp())]
	_inv_def_lbl.text = "%d%% Defense" % roundi(GameManager.equipment.get_total_defense_reduction() * 100.0)
	_inv_gold_lbl.text = "%d Gold" % GameManager.gold

	var disc_tag := "  •  ELDRIN 10% OFF!" if GameManager.eldrin_discount_active else ""
	_inv_weapons_hdr.text = "SWORDS (%d/%d)%s" % [
		GameManager.unlocked_weapons.size(), GameManager.WEAPON_ORDER.size(), disc_tag
	]
	_inv_armor_hdr.text = "ARMORS (%d/%d)" % [
		GameManager.equipment.owned_armor.size(), EquipmentSystem.ARMOR_ORDER.size()
	]

	# 1. All 4 Swords — Bold, Condensed Rarity Cards (zero fluff!)
	for wid: String in GameManager.WEAPON_ORDER:
		if not GameManager.weapons_db.has(wid):
			continue
		var w: WeaponData = GameManager.weapons_db[wid]
		var owned := GameManager.unlocked_weapons.has(wid)
		var equipped := (GameManager.equipped_weapon_id == wid)
		var rcol := IconRegistry.get_rarity_color(w.rarity)
		var rbg := IconRegistry.get_rarity_bg(w.rarity)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UITheme.make_box(rbg, UITheme.COL_GOLD if equipped else rcol, 2 if not equipped else 3, 10, 7))
		_inv_weapons_grid.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 9)
		card.add_child(row)

		var ic_box := PanelContainer.new()
		ic_box.custom_minimum_size = Vector2(50, 50)
		ic_box.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.05, 0.06, 0.10, 0.92), rcol, 2, 10, 4))
		row.add_child(ic_box)
		var ic := TextureRect.new()
		ic.texture = IconRegistry.get_weapon_icon(wid)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.modulate = Color.WHITE if owned else Color(0.58, 0.58, 0.66, 0.85)
		ic_box.add_child(ic)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		info.add_theme_constant_override("separation", 2)
		row.add_child(info)

		var name_l := Label.new()
		name_l.text = w.display_name
		name_l.add_theme_font_size_override("font_size", UITheme.fs(16))
		name_l.add_theme_color_override("font_color", rcol)
		info.add_child(name_l)

		var sub_l := Label.new()
		sub_l.add_theme_font_size_override("font_size", UITheme.fs(14))
		sub_l.add_theme_color_override("font_color", UITheme.COL_TEXT)
		sub_l.text = "DMG %d" % roundi(w.light_damage)
		info.add_child(sub_l)

		var w_price := GameManager.get_shop_price(w.price)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(106, UITheme.btn_h(40))
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.add_theme_font_size_override("font_size", UITheme.fs(14))
		if equipped:
			btn.text = "Equipped"
			btn.disabled = true
			btn.add_theme_color_override("font_color", UITheme.COL_GOLD)
		elif owned:
			btn.text = "Equip"
			btn.pressed.connect(func() -> void:
				if GameManager.equip_weapon(wid):
					AudioManager.play_sfx("weapon_swap", 0.05)
					_populate_inventory()
			)
		else:
			btn.text = "%d G" % w_price
			btn.disabled = GameManager.gold < w_price
			btn.add_theme_color_override("font_color", UITheme.COL_GOLD if GameManager.gold >= w_price else UITheme.COL_TEXT_DIM)
			btn.pressed.connect(func() -> void:
				if GameManager.purchase_weapon(wid):
					_populate_inventory()
			)
		row.add_child(btn)

	# 2. All 4 Armors — Bold, Condensed Rarity Cards (zero fluff!)
	var eq := GameManager.equipment
	for aid: String in EquipmentSystem.ARMOR_ORDER:
		var adef := eq.get_armor_def(aid)
		if adef.is_empty():
			continue
		var owned_a := eq.owned_armor.has(aid)
		var wearing := (eq.equipped_armor_id == aid)
		var rar: String = str(adef.get("rarity", "common"))
		var rcol := IconRegistry.get_rarity_color(rar)
		var rbg := IconRegistry.get_rarity_bg(rar)
		var price_a: int = GameManager.get_shop_price(int(adef.get("price", 0)))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UITheme.make_box(rbg, UITheme.COL_GOLD if wearing else rcol, 2 if not wearing else 3, 10, 7))
		_inv_armor_grid.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 9)
		card.add_child(row)

		var ic_box := PanelContainer.new()
		ic_box.custom_minimum_size = Vector2(50, 50)
		ic_box.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.05, 0.06, 0.10, 0.92), rcol, 2, 10, 4))
		row.add_child(ic_box)
		var ic := TextureRect.new()
		ic.texture = IconRegistry.get_armor_icon(aid)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.modulate = Color.WHITE if owned_a else Color(0.58, 0.58, 0.66, 0.85)
		ic_box.add_child(ic)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		info.add_theme_constant_override("separation", 2)
		row.add_child(info)

		var name_l := Label.new()
		name_l.text = str(adef.get("display_name", aid))
		name_l.add_theme_font_size_override("font_size", UITheme.fs(16))
		name_l.add_theme_color_override("font_color", rcol)
		info.add_child(name_l)

		var sub_l := Label.new()
		sub_l.add_theme_font_size_override("font_size", UITheme.fs(14))
		sub_l.add_theme_color_override("font_color", UITheme.COL_TEXT)
		sub_l.text = "+%d HP • %d%%" % [roundi(float(adef.get("hp_bonus", 0.0))), roundi(float(adef.get("defense", 0.0)) * 100.0)]
		info.add_child(sub_l)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(106, UITheme.btn_h(40))
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.add_theme_font_size_override("font_size", UITheme.fs(14))
		if wearing:
			btn.text = "Wearing"
			btn.disabled = true
			btn.add_theme_color_override("font_color", UITheme.COL_GOLD)
		elif owned_a:
			btn.text = "Wear"
			btn.pressed.connect(func() -> void:
				if GameManager.equip_armor_piece(aid):
					AudioManager.play_sfx("weapon_swap", 0.06)
					_populate_inventory()
			)
		else:
			btn.text = "%d G" % price_a
			btn.disabled = GameManager.gold < price_a
			btn.add_theme_color_override("font_color", UITheme.COL_GOLD if GameManager.gold >= price_a else UITheme.COL_TEXT_DIM)
			btn.pressed.connect(func() -> void:
				if GameManager.purchase_armor(aid):
					_populate_inventory()
			)
		row.add_child(btn)

	# 3. 3 Ultra-Clean Instant-Buy Potion Cards (ZERO explanation text, bold counts & instant Buy!)
	var pot_cap := GameManager.get_max_potions()
	var short_pot_names := {"health_potion": "Health", "power_potion": "Power", "shield_potion": "Shield"}
	for cid: String in GameManager.POTION_ORDER:
		var cd: ConsumableData = GameManager.consumables_db.get(cid)
		if cd == null:
			continue
		var cnt: int = int(GameManager.consumables.get(cid, 0))
		var p_price := GameManager.get_shop_price(cd.price)
		var rcol := IconRegistry.get_rarity_color(cd.rarity)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UITheme.make_box(IconRegistry.get_rarity_bg(cd.rarity), rcol, 2, 10, 7))
		_inv_potions_row.add_child(card)

		var pvb := VBoxContainer.new()
		pvb.add_theme_constant_override("separation", 6)
		card.add_child(pvb)

		var top_r := HBoxContainer.new()
		top_r.add_theme_constant_override("separation", 8)
		top_r.alignment = BoxContainer.ALIGNMENT_CENTER
		pvb.add_child(top_r)
		var pic := TextureRect.new()
		pic.texture = IconRegistry.get_potion_icon(cid)
		pic.custom_minimum_size = Vector2(34, 34)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		top_r.add_child(pic)

		var pname := Label.new()
		pname.text = "%s  %d/%d" % [str(short_pot_names.get(cid, cd.display_name)), cnt, pot_cap]
		pname.add_theme_font_size_override("font_size", UITheme.fs(15))
		pname.add_theme_color_override("font_color", rcol)
		top_r.add_child(pname)

		var act_r := HBoxContainer.new()
		act_r.add_theme_constant_override("separation", 6)
		pvb.add_child(act_r)

		var use_b := Button.new()
		use_b.text = "Use"
		use_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		use_b.custom_minimum_size = Vector2(0, UITheme.btn_h(36))
		use_b.add_theme_font_size_override("font_size", UITheme.fs(14))
		use_b.disabled = cnt <= 0
		use_b.pressed.connect(func() -> void:
			if GameManager.use_consumable(cid):
				AudioManager.play_sfx("potion", 0.06)
			_populate_inventory()
		)
		act_r.add_child(use_b)

		var buy_b := Button.new()
		buy_b.text = "Full" if cnt >= pot_cap else "+%d G" % p_price
		buy_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buy_b.custom_minimum_size = Vector2(0, UITheme.btn_h(36))
		buy_b.add_theme_font_size_override("font_size", UITheme.fs(14))
		buy_b.disabled = (cnt >= pot_cap or GameManager.gold < p_price)
		buy_b.add_theme_color_override("font_color", UITheme.COL_GOLD if (cnt < pot_cap and GameManager.gold >= p_price) else UITheme.COL_TEXT_DIM)
		buy_b.pressed.connect(func() -> void:
			if GameManager.purchase_consumable(cid, p_price):
				AudioManager.play_sfx("coin", 0.08)
				_populate_inventory()
		)
		act_r.add_child(buy_b)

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


# ================= QUESTS CLAIM OVERLAY (1-TAP REWARD CLAIM!) =================

func _build_quests_panel(parent: Control) -> PanelContainer:
	var p := _make_centered_panel(parent, 700.0, 520.0, UITheme.COL_GOLD)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	p.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	vb.add_child(hdr)
	var tbox := _make_title("DUNGEON QUESTS", UITheme.COL_GOLD)
	tbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(tbox)

	var close_b := Button.new()
	close_b.name = "CloseQuestsBtn"
	close_b.text = "Close"
	close_b.custom_minimum_size = Vector2(110, UITheme.btn_h(40))
	close_b.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		close_all()
	)
	hdr.add_child(close_b)

	_quests_summary_lbl = Label.new()
	_quests_summary_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quests_summary_lbl.add_theme_font_size_override("font_size", UITheme.fs(13))
	_quests_summary_lbl.add_theme_color_override("font_color", UITheme.COL_ARCANE)
	vb.add_child(_quests_summary_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	_quests_list_box = VBoxContainer.new()
	_quests_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quests_list_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_quests_list_box)

	return p


func _populate_quests() -> void:
	for c in _quests_list_box.get_children():
		c.queue_free()

	var ready_cnt := GameManager.quests.get_claimable_count()
	var sub_done := GameManager.get_sub_bosses_defeated_count()
	_quests_summary_lbl.text = "Sub-Bosses Beaten: %d / 5   •   %s" % [
		sub_done,
		("%d Reward(s) Ready to Claim!" % ready_cnt) if ready_cnt > 0 else "Meet dungeon guides to unlock more quests!"
	]

	var vis := GameManager.quests.get_all_visible_quests()
	if vis.is_empty():
		var empty_l := Label.new()
		empty_l.text = "Talk to guides in each dungeon wing to unlock quests!"
		empty_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_quests_list_box.add_child(empty_l)
		return

	for qid: String in vis:
		var q: Dictionary = QuestSystem.QUEST_DB[qid]
		var st := GameManager.quests.get_quest_state(qid)
		var prog := GameManager.quests.get_quest_progress(qid)
		var goal := GameManager.quests.get_quest_goal(qid)
		var npc_id: String = str(q.get("npc_id", "vex"))
		var npc: Dictionary = QuestSystem.NPC_DB.get(npc_id, {})

		var is_ready := (st == "ready_to_claim")
		var is_done := (st == "completed")
		var border_c := Color(0.40, 1.0, 0.56) if is_ready else (UITheme.COL_BORDER_DIM if is_done else UITheme.COL_BORDER)
		var bg_c := Color(0.08, 0.18, 0.12, 0.94) if is_ready else (Color(0.07, 0.08, 0.12, 0.72) if is_done else Color(0.09, 0.11, 0.18, 0.92))

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.make_box(bg_c, border_c, 2, 10, 10))
		_quests_list_box.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		row.add_child(IconRegistry.make_icon_rect("hud_quest", Vector2(30, 30)))

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 3)
		row.add_child(info)

		var title_l := Label.new()
		title_l.text = "%s  (%d / %d)  —  %s" % [str(q["title"]), prog, goal, str(npc.get("name", "Guide"))]
		title_l.add_theme_font_size_override("font_size", UITheme.fs(15))
		title_l.add_theme_color_override("font_color", Color(0.48, 1.0, 0.62) if is_ready else (UITheme.COL_TEXT_DIM if is_done else Color.WHITE))
		info.add_child(title_l)

		var desc_l := Label.new()
		desc_l.text = str(q["description"])
		desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_l.add_theme_font_size_override("font_size", UITheme.fs(12))
		desc_l.add_theme_color_override("font_color", UITheme.COL_TEXT_SUB)
		info.add_child(desc_l)

		# Visual reward icons row (Gold + Potions ONLY)
		var rew_row := HBoxContainer.new()
		rew_row.add_theme_constant_override("separation", 6)
		info.add_child(rew_row)
		rew_row.add_child(IconRegistry.make_icon_rect("hud_coin", Vector2(18, 18)))
		var g_l := Label.new()
		g_l.text = "+%d Gold" % int(q.get("reward_gold", 0))
		g_l.add_theme_font_size_override("font_size", 12)
		g_l.add_theme_color_override("font_color", UITheme.COL_GOLD)
		rew_row.add_child(g_l)

		var rpot: String = str(q.get("reward_potion_id", ""))
		var rcnt: int = int(q.get("reward_potion_count", 0))
		if not rpot.is_empty() and rcnt > 0:
			var pic := TextureRect.new()
			pic.texture = IconRegistry.get_potion_icon(rpot)
			pic.custom_minimum_size = Vector2(18, 18)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			rew_row.add_child(pic)
			var p_l := Label.new()
			var cdata: ConsumableData = GameManager.consumables_db.get(rpot)
			p_l.text = "+%d %s" % [rcnt, cdata.display_name if cdata else rpot]
			p_l.add_theme_font_size_override("font_size", 12)
			p_l.add_theme_color_override("font_color", IconRegistry.get_rarity_color(cdata.rarity if cdata else "common"))
			rew_row.add_child(p_l)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(132, UITheme.btn_h(42))
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if is_ready:
			btn.text = "CLAIM"
			btn.add_theme_color_override("font_color", Color(0.10, 0.06, 0.02))
			btn.add_theme_stylebox_override("normal", UITheme.make_box(Color(1.0, 0.78, 0.20, 0.98), Color.WHITE, 2, 8, 6))
			btn.add_theme_stylebox_override("hover", UITheme.make_box(Color(1.0, 0.86, 0.36, 1.0), Color.WHITE, 2, 8, 6))
			btn.pressed.connect(func() -> void:
				if GameManager.claim_quest(qid):
					_populate_quests()
			)
		elif is_done:
			btn.text = "Claimed ✓"
			btn.disabled = true
		else:
			btn.text = "%d / %d" % [prog, goal]
			btn.disabled = true
		row.add_child(btn)


# ================= SHRINE MODAL =================

func _build_shrine_panel(parent: Control) -> PanelContainer:
	var p := _make_centered_panel(parent, 640.0, 540.0, UITheme.COL_ARCANE)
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

	var specs: Array[Array] = [
		["vitality", "+Max Health", "+25 Max HP"],
		["might", "+Attack Power", "+18% Sword Damage"],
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
					_populate_shrine()
			)
		row.add_child(btn)

	# 4th Button: Refill Health Potions (up to 10)
	var pot_row := HBoxContainer.new()
	pot_row.add_theme_constant_override("separation", 10)
	_shrine_list_box.add_child(pot_row)
	var pot_cnt := int(GameManager.consumables.get("health_potion", 0))
	var pot_cap := GameManager.get_max_potions()
	pot_row.add_child(IconRegistry.make_icon_rect("potion_health", Vector2(28, 28)))
	var plbl := Label.new()
	plbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	plbl.add_theme_font_size_override("font_size", UITheme.fs(14))
	plbl.text = "Health Potions (%d / %d)\nRestores 55+ HP & cures Poison" % [pot_cnt, pot_cap]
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

	if GameManager.game_mode == "campaign":
		var unlocked_cnt := 0
		for raw_rid in DungeonData.WAYSTONE_ROOMS.keys():
			if bool(GameManager.unlocked_waystones.get(str(raw_rid), false)):
				unlocked_cnt += 1
		_shrine_list_box.add_child(HSeparator.new())
		var tele_btn := Button.new()
		tele_btn.name = "ShrineTeleportBtn"
		tele_btn.custom_minimum_size = Vector2(0, UITheme.btn_h(48))
		tele_btn.text = "Teleport on Map  (%d / %d Shrines)" % [unlocked_cnt, DungeonData.WAYSTONE_ROOMS.size()]
		tele_btn.add_theme_font_size_override("font_size", UITheme.fs(15))
		tele_btn.add_theme_color_override("font_color", UITheme.COL_ARCANE)
		tele_btn.add_theme_stylebox_override("normal", UITheme.make_box(Color(0.08, 0.22, 0.34, 0.96), UITheme.COL_ARCANE, 2, 10, 6))
		tele_btn.disabled = unlocked_cnt <= 1
		tele_btn.pressed.connect(func() -> void:
			AudioManager.play_ui("ui_confirm")
			close_all()
			shrine_teleport_requested.emit()
		)
		_shrine_list_box.add_child(tele_btn)


# ================= MERCHANT ELDRIN MODAL =================

func _build_merchant_panel(parent: Control) -> PanelContainer:
	var p := _make_centered_panel(parent, 680.0, 540.0, UITheme.COL_GOLD)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	p.add_child(vb)
	vb.add_child(_make_title("ELDRIN'S GEAR & POTION SHOP", UITheme.COL_GOLD))

	_merchant_gold_label = Label.new()
	_merchant_gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_merchant_gold_label.add_theme_color_override("font_color", UITheme.COL_GOLD)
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
	_merchant_gold_label.text = "Your Gold: %d   •   Swords, Armors & Potions" % GameManager.gold

	var ph := Label.new()
	ph.text = "POTIONS (MAX 10 EACH)"
	ph.add_theme_color_override("font_color", UITheme.COL_EMERALD)
	_merchant_list_box.add_child(ph)

	var pot_cap := GameManager.get_max_potions()
	var short_pots := {"health_potion": "Health", "power_potion": "Power", "shield_potion": "Shield"}
	for cid: String in GameManager.POTION_ORDER:
		var cd: ConsumableData = GameManager.consumables_db[cid]
		var cnt: int = int(GameManager.consumables.get(cid, 0))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_merchant_list_box.add_child(row)
		var pic := TextureRect.new()
		pic.texture = IconRegistry.get_potion_icon(cid)
		pic.custom_minimum_size = Vector2(32, 32)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(pic)
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", UITheme.fs(16))
		lbl.text = "%s Potion  (%d/%d)" % [str(short_pots.get(cid, cd.display_name)), cnt, pot_cap]
		lbl.add_theme_color_override("font_color", IconRegistry.get_rarity_color(cd.rarity))
		row.add_child(lbl)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(132, UITheme.btn_h(40))
		btn.add_theme_font_size_override("font_size", UITheme.fs(14))
		btn.text = "Full" if cnt >= pot_cap else "+%d G" % cd.price
		btn.disabled = (cnt >= pot_cap or GameManager.gold < cd.price)
		btn.pressed.connect(func() -> void:
			if GameManager.purchase_consumable(cid, cd.price):
				AudioManager.play_sfx("coin", 0.08)
				_populate_merchant()
		)
		row.add_child(btn)

	var wh := Label.new()
	wh.text = "SWORDS"
	wh.add_theme_font_size_override("font_size", UITheme.fs(15))
	wh.add_theme_color_override("font_color", UITheme.COL_GOLD)
	_merchant_list_box.add_child(wh)

	for wid: String in ["rare_sword", "epic_sword", "legendary_sword"]:
		var w: WeaponData = GameManager.weapons_db[wid]
		var owned := GameManager.unlocked_weapons.has(wid)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_merchant_list_box.add_child(row)
		var wic := TextureRect.new()
		wic.texture = IconRegistry.get_weapon_icon(wid)
		wic.custom_minimum_size = Vector2(32, 32)
		wic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		wic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(wic)
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", UITheme.fs(16))
		lbl.text = "%s  •  DMG %d" % [w.display_name, roundi(w.light_damage)]
		lbl.add_theme_color_override("font_color", IconRegistry.get_rarity_color(w.rarity))
		row.add_child(lbl)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(132, UITheme.btn_h(40))
		btn.add_theme_font_size_override("font_size", UITheme.fs(14))
		if owned:
			btn.text = "Owned"
			btn.disabled = true
		else:
			btn.text = "%d G" % w.price
			btn.disabled = GameManager.gold < w.price
			btn.pressed.connect(func() -> void:
				if GameManager.purchase_weapon(wid):
					_populate_merchant()
			)
		row.add_child(btn)

	var ah := Label.new()
	ah.text = "ARMORS"
	ah.add_theme_font_size_override("font_size", UITheme.fs(15))
	ah.add_theme_color_override("font_color", UITheme.COL_ARCANE)
	_merchant_list_box.add_child(ah)

	for aid: String in ["rare_armor", "epic_armor", "legendary_armor"]:
		var adef := GameManager.equipment.get_armor_def(aid)
		var owned_a := GameManager.equipment.owned_armor.has(aid)
		var price_a: int = int(adef.get("price", 180))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_merchant_list_box.add_child(row)
		var aic := TextureRect.new()
		aic.texture = IconRegistry.get_armor_icon(aid)
		aic.custom_minimum_size = Vector2(32, 32)
		aic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		aic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(aic)
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", UITheme.fs(16))
		lbl.text = "%s  •  +%d HP • %d%%" % [str(adef["display_name"]), roundi(float(adef["hp_bonus"])), roundi(float(adef["defense"]) * 100.0)]
		lbl.add_theme_color_override("font_color", IconRegistry.get_rarity_color(str(adef["rarity"])))
		row.add_child(lbl)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(132, UITheme.btn_h(40))
		btn.add_theme_font_size_override("font_size", UITheme.fs(14))
		if owned_a:
			btn.text = "Owned"
			btn.disabled = true
		else:
			btn.text = "%d G" % price_a
			btn.disabled = GameManager.gold < price_a
			btn.pressed.connect(func() -> void:
				if GameManager.purchase_armor(aid):
					_populate_merchant()
			)
		row.add_child(btn)


# ================= NPC DIALOGUE MODAL =================

func _build_npc_dialogue_panel(parent: Control) -> PanelContainer:
	var p := _make_centered_panel(parent, 660.0, 480.0, UITheme.COL_GOLD)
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
	close_b.text = "Close"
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
	# Unlock ALL quests for this NPC immediately on meeting them
	GameManager.quests.unlock_all_for_npc(npc_id)
	GameManager.quests_updated.emit()

	var payload := GameManager.quests.get_npc_dialogue_payload(npc_id)
	if payload.is_empty():
		return
	var npc: Dictionary = payload["npc"]
	var accent: Color = npc.get("accent", UITheme.COL_GOLD) as Color
	_npc_title_label.text = str(npc["name"]).to_upper()
	_npc_title_label.add_theme_color_override("font_color", accent)
	_npc_greeting_label.text = "\"%s\"" % str(npc["greeting"])

	var qlist: Array = npc.get("quests", [])
	for raw_qid in qlist:
		var qid: String = str(raw_qid)
		var q: Dictionary = QuestSystem.QUEST_DB[qid]
		var st := GameManager.quests.get_quest_state(qid)
		var prog := GameManager.quests.get_quest_progress(qid)
		var goal := GameManager.quests.get_quest_goal(qid)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_npc_quests_box.add_child(row)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", UITheme.fs(14))
		lbl.text = "%s (%d/%d)  •  +%d G" % [str(q["title"]), prog, goal, int(q.get("reward_gold", 0))]
		if st == "ready_to_claim":
			lbl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.58))
		elif st == "completed":
			lbl.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
		row.add_child(lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(132, 42)
		match st:
			"ready_to_claim":
				btn.text = "CLAIM"
				btn.pressed.connect(func() -> void:
					if GameManager.claim_quest(qid):
						_populate_npc_dialogue(npc_id)
				)
			"active":
				btn.text = "Active"
				btn.disabled = true
			_:
				btn.text = "Claimed ✓"
				btn.disabled = true
		row.add_child(btn)


# ================= SETTINGS MODAL =================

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

	_add_slider_row(_settings_inner, "Text Size", SaveManager.ui_text_scale, 0.85, 1.40, func(v: float) -> void:
		SaveManager.ui_text_scale = v
		SaveManager.apply_settings()
	, true)
	if is_and:
		_add_slider_row(_settings_inner, "Control Size", SaveManager.android_control_scale, 0.85, 1.50, func(v: float) -> void:
			SaveManager.android_control_scale = v
			SaveManager.apply_settings()
		, true)
	_add_slider_row(_settings_inner, "Master Volume", SaveManager.master_volume, 0.0, 1.0, func(v: float) -> void:
		SaveManager.master_volume = v
		SaveManager.apply_settings()
	, true)
	_add_slider_row(_settings_inner, "Music Volume", SaveManager.music_volume, 0.0, 1.0, func(v: float) -> void:
		SaveManager.music_volume = v
		SaveManager.apply_settings()
	, true)
	_add_slider_row(_settings_inner, "Sound Effects", SaveManager.sfx_volume, 0.0, 1.0, func(v: float) -> void:
		SaveManager.sfx_volume = v
		SaveManager.apply_settings()
	, true)
	_add_slider_row(_settings_inner, "Ambience", SaveManager.ambience_volume, 0.0, 1.0, func(v: float) -> void:
		SaveManager.ambience_volume = v
		SaveManager.apply_settings()
	, true)
	_add_slider_row(_settings_inner, "Camera Look Speed" if is_and else "Mouse Speed", SaveManager.mouse_sensitivity, 0.08, 0.80, func(v: float) -> void:
		SaveManager.mouse_sensitivity = v
	)
	_add_slider_row(_settings_inner, "Screen Shake", SaveManager.screen_shake_strength, 0.0, 1.0, func(v: float) -> void:
		SaveManager.screen_shake_strength = v
	, true)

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
		g_opt.add_item("Battery Saver (45 FPS)", 0)
		g_opt.add_item("Balanced (60 FPS)", 1)
		g_opt.add_item("High (60 FPS)", 2)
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

	# Desktop-ONLY settings: FPS Cap, Button Prompts, FPS Overlay, Keyboard Controls
	if not is_and:
		var fps_row := HBoxContainer.new()
		_settings_inner.add_child(fps_row)
		var fl := Label.new()
		fl.text = "FPS Limit"
		fl.add_theme_font_size_override("font_size", UITheme.fs(15))
		fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fps_row.add_child(fl)
		var f_opt := OptionButton.new()
		f_opt.custom_minimum_size = Vector2(210, UITheme.btn_h(36))
		var fps_vals: Array[int] = [60, 120, 0]
		f_opt.add_item("60 FPS (Cool & Quiet)", 0)
		f_opt.add_item("120 FPS", 1)
		f_opt.add_item("Unlimited", 2)
		f_opt.selected = maxi(0, fps_vals.find(SaveManager.fps_limit))
		f_opt.item_selected.connect(func(idx: int) -> void:
			SaveManager.fps_limit = fps_vals[clampi(idx, 0, fps_vals.size() - 1)]
			SaveManager.apply_settings()
		)
		fps_row.add_child(f_opt)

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


func _add_slider_row(parent: VBoxContainer, label_txt: String, init_val: float, min_v: float, max_v: float, on_change: Callable, show_pct: bool = false) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = label_txt
	lbl.custom_minimum_size = Vector2(180, 0)
	lbl.add_theme_font_size_override("font_size", UITheme.fs(15))
	row.add_child(lbl)
	var sl := HSlider.new()
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = 0.02
	sl.value = init_val
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sl)
	var val_l := Label.new()
	val_l.custom_minimum_size = Vector2(58, 0)
	val_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_l.add_theme_font_size_override("font_size", UITheme.fs(14))
	val_l.add_theme_color_override("font_color", UITheme.COL_GOLD)
	val_l.text = ("%d%%" % roundi(init_val * 100.0)) if show_pct else ("%.2f" % init_val)
	row.add_child(val_l)
	sl.value_changed.connect(func(v: float) -> void:
		val_l.text = ("%d%%" % roundi(v * 100.0)) if show_pct else ("%.2f" % v)
		on_change.call(v)
	)


func _build_death_panel(parent: Control) -> PanelContainer:
	var p := _make_centered_panel(parent, 420.0, 290.0, Color(0.92, 0.22, 0.18))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	p.add_child(vb)
	vb.add_child(_make_title("YOU HAVE FALLEN", Color(1.0, 0.30, 0.25)))

	var sub := Label.new()
	sub.text = "Rise again at your last Shrine checkpoint."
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
	var p := _make_centered_panel(parent, 560.0, 470.0, UITheme.COL_GOLD)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	p.add_child(vb)
	var hdr := _make_title("DUNGEON ESCAPED!", UITheme.COL_GOLD)
	vb.add_child(hdr)
	var v_labels := hdr.find_children("*", "Label", true, false)
	if not v_labels.is_empty():
		_victory_title_lbl = v_labels[0] as Label

	_victory_desc_lbl = Label.new()
	_victory_desc_lbl.text = "Woohoo! You beat the dungeon!"
	_victory_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_victory_desc_lbl.add_theme_font_size_override("font_size", UITheme.fs(15))
	_victory_desc_lbl.add_theme_color_override("font_color", Color(0.98, 0.96, 0.88))
	vb.add_child(_victory_desc_lbl)

	_victory_stats_label = Label.new()
	_victory_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_stats_label.add_theme_font_size_override("font_size", UITheme.fs(14))
	_victory_stats_label.add_theme_color_override("font_color", Color(0.86, 0.92, 1.0))
	vb.add_child(_victory_stats_label)

	_victory_dev_lbl = Label.new()
	_victory_dev_lbl.name = "DevCreditLabel"
	_victory_dev_lbl.text = "★  Game Developer: Jinsu J  —  Thanks for Playing!  ★"
	_victory_dev_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_dev_lbl.add_theme_font_size_override("font_size", UITheme.fs(14))
	_victory_dev_lbl.add_theme_color_override("font_color", UITheme.COL_GOLD)
	vb.add_child(_victory_dev_lbl)

	_victory_ng_btn = Button.new()
	_victory_ng_btn.name = "NGPlusBtn"
	_victory_ng_btn.text = "Continue to NEW GAME+"
	_victory_ng_btn.custom_minimum_size = Vector2(0, UITheme.btn_h(44))
	_victory_ng_btn.add_theme_color_override("font_color", UITheme.COL_GOLD)
	_victory_ng_btn.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_confirm")
		get_tree().paused = false
		ng_plus_requested.emit()
	)
	vb.add_child(_victory_ng_btn)

	_victory_again_btn = Button.new()
	_victory_again_btn.name = "PlayAgainBtn"
	_victory_again_btn.text = "Play Again"
	_victory_again_btn.custom_minimum_size = Vector2(0, UITheme.btn_h(42))
	_victory_again_btn.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_confirm")
		get_tree().paused = false
		play_again_requested.emit()
	)
	vb.add_child(_victory_again_btn)

	var menu_b := Button.new()
	menu_b.text = "Main Menu"
	menu_b.custom_minimum_size = Vector2(0, UITheme.btn_h(40))
	menu_b.pressed.connect(func() -> void:
		AudioManager.play_ui("ui_click")
		get_tree().paused = false
		return_to_menu_requested.emit()
	)
	vb.add_child(menu_b)
	return p
