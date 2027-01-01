class_name CharacterTomeUI
extends CanvasLayer

signal closed

var backdrop: ColorRect
var main_panel: PanelContainer
var tabs: TabContainer
var _close_btn: Button

var _skills_header_lbl: Label
var _skills_xp_bar: ProgressBar
var _skills_columns: HBoxContainer

var _armor_slots_box: VBoxContainer
var _armor_owned_box: VBoxContainer
var _armor_sets_lbl: Label
var _rune_sockets_box: VBoxContainer
var _rune_owned_box: VBoxContainer
var _rune_weapon_lbl: Label
var _selected_socket_idx: int = 0

var _quests_list_box: VBoxContainer
var _bestiary_list_box: VBoxContainer
var _lore_list_box: VBoxContainer
var _lore_header_lbl: Label

var _alchemy_mats_lbl: Label
var _alchemy_recipes_box: VBoxContainer
var _temper_weapons_box: VBoxContainer
var _familiar_stances_box: HBoxContainer
var _feats_header_lbl: Label
var _feats_list_box: VBoxContainer


func _ready() -> void:
	layer = 22
	process_mode = Node.PROCESS_MODE_ALWAYS

	var root := Control.new()
	root.name = "CharacterTomeRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UITheme.build_theme()
	add_child(root)

	backdrop = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.025, 0.045, 0.78)
	backdrop.visible = false
	root.add_child(backdrop)

	main_panel = PanelContainer.new()
	main_panel.anchor_left = 0.5
	main_panel.anchor_top = 0.5
	main_panel.anchor_right = 0.5
	main_panel.anchor_bottom = 0.5
	main_panel.offset_left = -470.0
	main_panel.offset_top = -290.0
	main_panel.offset_right = 470.0
	main_panel.offset_bottom = 290.0
	main_panel.visible = false
	main_panel.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_PANEL, UITheme.COL_GOLD, 2, 12, 14))
	root.add_child(main_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	main_panel.add_child(vb)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	vb.add_child(top_row)
	var title_box := UITheme.make_gradient_header("HERO BOOK", Color(0.15, 0.18, 0.30, 0.96), Color(0.09, 0.11, 0.18, 0.96), UITheme.COL_GOLD)
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(title_box)

	_close_btn = Button.new()
	_close_btn.name = "CloseTomeBtn"
	_close_btn.text = "Close" if SaveManager.is_android_platform() else "Close [U / Esc]"
	_close_btn.custom_minimum_size = Vector2(148, UITheme.btn_h(40))
	_close_btn.pressed.connect(close_tome)
	top_row.add_child(_close_btn)

	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(tabs)

	_build_skill_trees_tab()
	_build_armor_runes_tab()
	_build_quests_tab()
	_build_codex_tab()
	_build_alchemy_forge_tab()
	_build_feats_tab()

	tabs.tab_changed.connect(func(_idx: int) -> void:
		if is_open():
			AudioManager.play_ui("ui_click")
			refresh_all()
	)


func is_open() -> bool:
	return main_panel != null and main_panel.visible


func open_tome(tab_idx: int = 0) -> void:
	AudioManager.play_ui("ui_click")
	if _close_btn:
		_close_btn.text = "Close" if SaveManager.is_android_platform() else "Close [U / Esc]"
	if SaveManager.is_android_platform():
		main_panel.anchor_left = 0.04
		main_panel.anchor_top = 0.04
		main_panel.anchor_right = 0.96
		main_panel.anchor_bottom = 0.96
		main_panel.offset_left = 0.0
		main_panel.offset_top = 0.0
		main_panel.offset_right = 0.0
		main_panel.offset_bottom = 0.0
	else:
		main_panel.anchor_left = 0.5
		main_panel.anchor_top = 0.5
		main_panel.anchor_right = 0.5
		main_panel.anchor_bottom = 0.5
		main_panel.offset_left = -480.0
		main_panel.offset_top = -295.0
		main_panel.offset_right = 480.0
		main_panel.offset_bottom = 295.0
	tabs.current_tab = clampi(tab_idx, 0, tabs.get_tab_count() - 1)
	refresh_all()
	backdrop.visible = true
	main_panel.visible = true
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	var btn := main_panel.find_child("CloseTomeBtn", true, false) as Control
	if btn and btn.is_inside_tree():
		btn.grab_focus()


func close_tome() -> void:
	if not is_open():
		return
	AudioManager.play_ui("ui_click")
	backdrop.visible = false
	main_panel.visible = false
	get_tree().paused = false
	closed.emit()


func refresh_all() -> void:
	if _skills_header_lbl == null or _lore_list_box == null or _feats_list_box == null:
		return
	_populate_skill_trees()
	_populate_armor_and_runes()
	_populate_quests()
	_populate_codex()
	_populate_alchemy_and_forge()
	_populate_feats()


# ================= TAB 1: SKILL TREES =================

func _build_skill_trees_tab() -> void:
	var root_vb := VBoxContainer.new()
	root_vb.name = "Skills"
	root_vb.add_theme_constant_override("separation", 8)
	tabs.add_child(root_vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	root_vb.add_child(hdr)

	_skills_header_lbl = Label.new()
	_skills_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skills_header_lbl.add_theme_font_size_override("font_size", 15)
	_skills_header_lbl.add_theme_color_override("font_color", UITheme.COL_GOLD)
	hdr.add_child(_skills_header_lbl)

	var respec_btn := Button.new()
	respec_btn.text = "Respec All Points"
	respec_btn.custom_minimum_size = Vector2(158, 34)
	respec_btn.pressed.connect(func() -> void:
		if GameManager.respec_skill_trees() > 0:
			AudioManager.play_ui("ui_confirm")
			SaveManager.save_game()
			refresh_all()
	)
	hdr.add_child(respec_btn)

	_skills_xp_bar = ProgressBar.new()
	_skills_xp_bar.custom_minimum_size = Vector2(0, 14)
	UITheme.style_progress_bar(_skills_xp_bar, Color(0.86, 0.66, 0.22))
	root_vb.add_child(_skills_xp_bar)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(scroll)

	_skills_columns = HBoxContainer.new()
	_skills_columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skills_columns.add_theme_constant_override("separation", 10)
	scroll.add_child(_skills_columns)


func _populate_skill_trees() -> void:
	var st := GameManager.skill_trees
	var next_xp := st.get_xp_for_next_level()
	_skills_header_lbl.text = "Level %d  |  XP: %d / %d  |  Unspent Skill Points: %d  (Allocated: %d)" % [
		st.player_level, st.player_xp, next_xp, st.skill_points, st.get_total_allocated_points()
	]
	_skills_xp_bar.max_value = float(maxi(1, next_xp))
	_skills_xp_bar.value = float(st.player_xp)

	for c in _skills_columns.get_children():
		c.queue_free()

	for branch_id: String in ["vanguard", "pyromancer", "frostblade"]:
		var bdef: Dictionary = SkillTreeSystem.BRANCHES[branch_id]
		var bcol: Color = bdef.get("color", UITheme.COL_GOLD)
		var col_panel := PanelContainer.new()
		col_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col_panel.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.08, 0.09, 0.14, 0.94), bcol, 1, 8, 8))
		_skills_columns.add_child(col_panel)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 6)
		col_panel.add_child(cvb)

		var bt := Label.new()
		bt.text = "%s (%d pts)" % [str(bdef["title"]).to_upper(), st.get_branch_points(branch_id)]
		bt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bt.add_theme_font_size_override("font_size", 16)
		bt.add_theme_color_override("font_color", bcol)
		cvb.add_child(bt)

		var bsub := Label.new()
		bsub.text = str(bdef["subtitle"])
		bsub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bsub.add_theme_font_size_override("font_size", 11)
		bsub.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
		cvb.add_child(bsub)

		for nd: Dictionary in st.get_branch_nodes(branch_id):
			var nid: String = str(nd["id"])
			var rank: int = st.get_rank(nid)
			var max_r: int = int(nd["max_rank"])
			var can_buy := st.can_invest(nid)
			var is_cap := bool(nd.get("is_capstone", false))
			var req_pts: int = int(nd.get("req_branch_pts", 0))

			var btn := Button.new()
			btn.custom_minimum_size = Vector2(0, 74 if is_cap else 64)
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			btn.add_theme_font_size_override("font_size", 12)
			var badge := "[MAX]" if rank >= max_r else ("[%d/%d]" % [rank, max_r])
			var lock_note := "" if (can_buy or rank >= max_r) else (" (Req %d pts)" % req_pts if req_pts > 0 else "")
			btn.text = "%s %s%s\n%s" % [str(nd["title"]), badge, lock_note, str(nd["description"])]
			btn.disabled = not can_buy
			if rank > 0:
				btn.add_theme_color_override("font_color", bcol.lightened(0.22))
				btn.add_theme_color_override("font_disabled_color", bcol)
			btn.pressed.connect(func() -> void:
				if GameManager.allocate_skill_node(nid):
					AudioManager.play_sfx("shrine_upgrade", 0.08, 1.0)
					SaveManager.save_game()
					refresh_all()
			)
			cvb.add_child(btn)


# ================= TAB 2: ARMOR & RUNE FORGE =================

func _build_armor_runes_tab() -> void:
	var cols := HBoxContainer.new()
	cols.name = "Gear & Runes"
	cols.add_theme_constant_override("separation", 12)
	tabs.add_child(cols)

	# Left Column: 3-Slot Equippable Armor + Set Bonuses
	var left_vb := VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.add_theme_constant_override("separation", 6)
	cols.add_child(left_vb)

	var ah := Label.new()
	ah.text = "EQUIPPED ARMOR & SET BONUSES"
	ah.add_theme_color_override("font_color", UITheme.COL_GOLD)
	left_vb.add_child(ah)

	_armor_slots_box = VBoxContainer.new()
	_armor_slots_box.add_theme_constant_override("separation", 4)
	left_vb.add_child(_armor_slots_box)

	_armor_sets_lbl = Label.new()
	_armor_sets_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_armor_sets_lbl.add_theme_font_size_override("font_size", 12)
	_armor_sets_lbl.add_theme_color_override("font_color", UITheme.COL_ARCANE)
	left_vb.add_child(_armor_sets_lbl)

	var owned_h := Label.new()
	owned_h.text = "OWNED ARMOR PIECES (CLICK TO EQUIP)"
	owned_h.add_theme_font_size_override("font_size", 13)
	owned_h.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
	left_vb.add_child(owned_h)

	var a_scroll := ScrollContainer.new()
	a_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vb.add_child(a_scroll)

	_armor_owned_box = VBoxContainer.new()
	_armor_owned_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_armor_owned_box.add_theme_constant_override("separation", 5)
	a_scroll.add_child(_armor_owned_box)

	# Right Column: 2-Socket Weapon Rune Forge & 3-to-1 Fusion
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 6)
	cols.add_child(right_vb)

	_rune_weapon_lbl = Label.new()
	_rune_weapon_lbl.add_theme_color_override("font_color", UITheme.COL_GOLD)
	right_vb.add_child(_rune_weapon_lbl)

	_rune_sockets_box = VBoxContainer.new()
	_rune_sockets_box.add_theme_constant_override("separation", 5)
	right_vb.add_child(_rune_sockets_box)

	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 8)
	right_vb.add_child(action_row)

	var forge_btn := Button.new()
	forge_btn.name = "ForgeRuneBtn"
	forge_btn.text = "Forge Random Rune (95 G)"
	forge_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	forge_btn.custom_minimum_size = Vector2(0, 36)
	forge_btn.pressed.connect(func() -> void:
		var r := GameManager.forge_new_rune(95)
		if not r.is_empty():
			AudioManager.play_sfx("shrine_upgrade", 0.08)
			SaveManager.save_game()
			refresh_all()
		else:
			GameManager.toast_requested.emit("Need 95 Gold to forge a Rune!", Color(1.0, 0.45, 0.35))
	)
	action_row.add_child(forge_btn)

	var fuse_btn := Button.new()
	fuse_btn.name = "FuseRunesBtn"
	fuse_btn.text = "Fuse 3 Same-Rarity"
	fuse_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fuse_btn.custom_minimum_size = Vector2(0, 36)
	fuse_btn.pressed.connect(_try_auto_fuse_three_runes)
	action_row.add_child(fuse_btn)

	var rh := Label.new()
	rh.text = "RUNE SATCHEL (CLICK TO BIND TO SELECTED SOCKET)"
	rh.add_theme_font_size_override("font_size", 13)
	rh.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
	right_vb.add_child(rh)

	var r_scroll := ScrollContainer.new()
	r_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_child(r_scroll)

	_rune_owned_box = VBoxContainer.new()
	_rune_owned_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rune_owned_box.add_theme_constant_override("separation", 5)
	r_scroll.add_child(_rune_owned_box)


func _populate_armor_and_runes() -> void:
	for box: VBoxContainer in [_armor_slots_box, _armor_owned_box, _rune_sockets_box, _rune_owned_box]:
		for c in box.get_children():
			c.queue_free()

	var eq := GameManager.equipment
	for slot: String in EquipmentSystem.ARMOR_SLOTS:
		var aid := eq.get_equipped_armor_id(slot)
		var adef := eq.get_armor_def(aid)
		var col := eq.get_rarity_color(str(adef.get("rarity", "common")))
		var lbl := Label.new()
		lbl.text = "%s: %s  (+%d HP, +%d%% Def)" % [
			slot.capitalize(),
			str(adef.get("display_name", "None")),
			roundi(float(adef.get("hp_bonus", 0.0))),
			roundi(float(adef.get("defense", 0.0)) * 100.0)
		]
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", col)
		_armor_slots_box.add_child(lbl)

	var active_sets := eq.get_active_set_summaries()
	_armor_sets_lbl.text = "Active Sets:\n• " + "\n• ".join(active_sets) if not active_sets.is_empty() else "Equip 2 or 3 matching set pieces for Set Bonuses."

	for aid: String in eq.owned_armor:
		var adef := eq.get_armor_def(aid)
		if adef.is_empty():
			continue
		var slot: String = str(adef.get("slot", "helm"))
		var is_eq := (eq.get_equipped_armor_id(slot) == aid)
		var rar: String = str(adef.get("rarity", "common"))
		var col := eq.get_rarity_color(rar)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 48)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 12)
		btn.add_theme_color_override("font_color", col)
		var mark := "★ " if is_eq else ""
		btn.text = "%s[%s %s] %s\nHP +%d | Def +%d%% | Melee +%d%% | Spell +%d%%" % [
			mark,
			eq.get_rarity_title(rar),
			slot.to_upper(),
			str(adef.get("display_name", aid)),
			roundi(float(adef.get("hp_bonus", 0.0))),
			roundi(float(adef.get("defense", 0.0)) * 100.0),
			roundi(float(adef.get("melee_bonus", 0.0)) * 100.0),
			roundi(float(adef.get("spell_bonus", 0.0)) * 100.0),
		]
		btn.disabled = is_eq
		btn.pressed.connect(func() -> void:
			if GameManager.equip_armor_piece(aid):
				AudioManager.play_sfx("weapon_swap", 0.06)
				SaveManager.save_game()
				refresh_all()
		)
		_armor_owned_box.add_child(btn)

	# Weapon Rune Sockets
	var w := GameManager.get_equipped_weapon()
	_rune_weapon_lbl.text = "WEAPON RUNES — %s (Gold: %d)" % [w.display_name, GameManager.gold]
	var sock_arr := eq.ensure_weapon_sockets(w.id)
	for s_idx in range(2):
		var uid: String = sock_arr[s_idx]
		var r := eq.get_rune_by_uid(uid)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_rune_sockets_box.add_child(row)

		var sel_btn := Button.new()
		sel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sel_btn.custom_minimum_size = Vector2(0, 44)
		sel_btn.add_theme_font_size_override("font_size", 12)
		var sel_tag := " ◀ ACTIVE" if _selected_socket_idx == s_idx else ""
		sel_btn.text = "Socket %d%s: %s" % [s_idx + 1, sel_tag, eq.format_rune_title(r)]
		if not r.is_empty():
			sel_btn.add_theme_color_override("font_color", eq.get_rarity_color(str(r.get("rarity", "common"))))
		sel_btn.pressed.connect(func() -> void:
			_selected_socket_idx = s_idx
			AudioManager.play_ui("ui_click")
			refresh_all()
		)
		row.add_child(sel_btn)

		var clr_btn := Button.new()
		clr_btn.text = "Clear"
		clr_btn.custom_minimum_size = Vector2(64, 44)
		clr_btn.disabled = uid.is_empty()
		clr_btn.pressed.connect(func() -> void:
			GameManager.socket_weapon_rune(w.id, s_idx, "")
			AudioManager.play_ui("ui_click")
			refresh_all()
		)
		row.add_child(clr_btn)

	if eq.owned_runes.is_empty():
		var empty_l := Label.new()
		empty_l.text = "No runes yet. Defeat monsters, complete quests, or Forge a Rune!"
		empty_l.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
		_rune_owned_box.add_child(empty_l)
	else:
		for r: Dictionary in eq.owned_runes:
			var uid: String = str(r.get("uid", ""))
			var rar: String = str(r.get("rarity", "common"))
			var col := eq.get_rarity_color(rar)
			var bound_w := eq.is_rune_socketed(uid)
			var bound_txt := " [Socketed: %s]" % bound_w if not bound_w.is_empty() else ""
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(0, 52)
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.add_theme_font_size_override("font_size", 12)
			btn.add_theme_color_override("font_color", col)
			btn.text = "%s%s\n%s" % [eq.format_rune_title(r), bound_txt, eq.format_rune_description(r)]
			btn.pressed.connect(func() -> void:
				if GameManager.socket_weapon_rune(w.id, _selected_socket_idx, uid):
					AudioManager.play_sfx("shrine_upgrade", 0.10, 1.5)
					SaveManager.save_game()
					refresh_all()
			)
			_rune_owned_box.add_child(btn)


func _try_auto_fuse_three_runes() -> void:
	var eq := GameManager.equipment
	var by_rarity: Dictionary = {}
	for r: Dictionary in eq.owned_runes:
		var rar: String = str(r.get("rarity", "common"))
		if rar == "mythic":
			continue
		if not by_rarity.has(rar):
			by_rarity[rar] = []
		(by_rarity[rar] as Array).append(str(r.get("uid", "")))

	for rar: String in ["common", "uncommon", "rare", "epic"]:
		var list: Array = by_rarity.get(rar, [])
		if list.size() >= 3:
			var created := eq.combine_three_runes(str(list[0]), str(list[1]), str(list[2]))
			if not created.is_empty():
				AudioManager.play_sfx("shrine_upgrade", 0.05, 2.0)
				GameManager.toast_requested.emit("Fused 3 Runes -> %s!" % eq.format_rune_title(created), eq.get_rarity_color(str(created["rarity"])))
				GameManager.runes_changed.emit()
				SaveManager.save_game()
				refresh_all()
				return
	GameManager.toast_requested.emit("Need 3 runes of the same non-Mythic rarity to fuse!", Color(0.96, 0.56, 0.34))


# ================= TAB 3: QUESTS & BOUNTIES =================

func _build_quests_tab() -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "Quests"
	tabs.add_child(scroll)

	_quests_list_box = VBoxContainer.new()
	_quests_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quests_list_box.add_theme_constant_override("separation", 7)
	scroll.add_child(_quests_list_box)


func _populate_quests() -> void:
	for c in _quests_list_box.get_children():
		c.queue_free()

	var qs := GameManager.quests
	var ordered: Array[String] = []
	for state_group: String in ["ready_to_claim", "active", "available", "completed"]:
		for qid: String in QuestSystem.QUEST_ORDER:
			if qs.get_quest_state(qid) == state_group:
				ordered.append(qid)

	for qid: String in ordered:
		var q: Dictionary = QuestSystem.QUEST_DB[qid]
		var st := qs.get_quest_state(qid)
		var prog := qs.get_quest_progress(qid)
		var goal := qs.get_quest_goal(qid)
		var npc_def: Dictionary = QuestSystem.NPC_DB.get(str(q.get("npc_id", "vex")), {})
		var accent: Color = npc_def.get("accent", UITheme.COL_GOLD)

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.09, 0.10, 0.15, 0.94), accent if st == "ready_to_claim" else UITheme.COL_BORDER_DIM, 2 if st == "ready_to_claim" else 1, 8, 8))
		_quests_list_box.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var ttl := Label.new()
		ttl.text = "[%s] %s  —  %s (%d/%d)" % [str(npc_def.get("name", "")), str(q["title"]), st.to_upper().replace("_", " "), prog, goal]
		ttl.add_theme_font_size_override("font_size", 14)
		ttl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.58) if st == "ready_to_claim" else (accent if st == "active" else UITheme.COL_TEXT_DIM))
		info.add_child(ttl)

		var desc := Label.new()
		desc.text = "%s\nRewards: +%d XP, +%d Gold%s%s" % [
			str(q["description"]),
			int(q.get("reward_xp", 0)),
			int(q.get("reward_gold", 0)),
			(" | Weapon" if not str(q.get("reward_weapon", "")).is_empty() else ""),
			(" | Armor & Rune" if not str(q.get("reward_armor", "")).is_empty() else " | Rune"),
		]
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 12)
		desc.add_theme_color_override("font_color", UITheme.COL_TEXT)
		info.add_child(desc)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(138, 44)
		match st:
			"ready_to_claim":
				btn.text = "CLAIM REWARD"
				btn.pressed.connect(func() -> void:
					if GameManager.claim_quest(qid):
						SaveManager.save_game()
						refresh_all()
				)
			"available":
				btn.text = "Accept Quest"
				btn.pressed.connect(func() -> void:
					if GameManager.quests.accept_quest(qid):
						GameManager.quests_updated.emit()
						AudioManager.play_ui("ui_confirm")
						refresh_all()
				)
			"active":
				btn.text = "TRACKED" if qs.active_tracked_quest_id == qid else "Track on HUD"
				btn.disabled = (qs.active_tracked_quest_id == qid)
				btn.pressed.connect(func() -> void:
					qs.active_tracked_quest_id = qid
					GameManager.quests_updated.emit()
					AudioManager.play_ui("ui_click")
					refresh_all()
				)
			_:
				btn.text = "COMPLETED"
				btn.disabled = true
		row.add_child(btn)


# ================= TAB 4: BESTIARY & LORE CODEX =================

func _build_codex_tab() -> void:
	var cols := HBoxContainer.new()
	cols.name = "Bestiary & Lore"
	cols.add_theme_constant_override("separation", 12)
	tabs.add_child(cols)

	var left_vb := VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(left_vb)
	var bh := Label.new()
	bh.text = "MONSTER BESTIARY (MASTERY: +8% DAMAGE)"
	bh.add_theme_color_override("font_color", UITheme.COL_GOLD)
	left_vb.add_child(bh)
	var b_scroll := ScrollContainer.new()
	b_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vb.add_child(b_scroll)
	_bestiary_list_box = VBoxContainer.new()
	_bestiary_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bestiary_list_box.add_theme_constant_override("separation", 6)
	b_scroll.add_child(_bestiary_list_box)

	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right_vb)
	_lore_header_lbl = Label.new()
	_lore_header_lbl.add_theme_color_override("font_color", UITheme.COL_ARCANE)
	right_vb.add_child(_lore_header_lbl)
	var l_scroll := ScrollContainer.new()
	l_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_child(l_scroll)
	_lore_list_box = VBoxContainer.new()
	_lore_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lore_list_box.add_theme_constant_override("separation", 6)
	l_scroll.add_child(_lore_list_box)


func _populate_codex() -> void:
	for box: VBoxContainer in [_bestiary_list_box, _lore_list_box]:
		for c in box.get_children():
			c.queue_free()

	var qs := GameManager.quests
	for raw_sid in QuestSystem.BESTIARY_DB.keys():
		var sid: String = str(raw_sid)
		var b: Dictionary = QuestSystem.BESTIARY_DB[sid]
		var kills := qs.get_species_kills(sid)
		var mastered := qs.has_bestiary_mastery(sid)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.08, 0.09, 0.14, 0.92), UITheme.COL_GOLD if mastered else UITheme.COL_BORDER_DIM, 1, 6, 6))
		_bestiary_list_box.add_child(card)
		var lbl := Label.new()
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 12)
		var badge := " ★ MASTERED (+8% DMG)" if mastered else ""
		lbl.text = "%s [%s] — Slain: %d%s\nWeak: %s | Resist: %s\n%s" % [
			str(b["name"]), str(b["category"]), kills, badge,
			str(b["weakness"]), str(b["resistance"]), str(b["summary"])
		]
		if mastered:
			lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62))
		card.add_child(lbl)

	_lore_header_lbl.text = "LORE CODEX (%d / %d DISCOVERED)" % [qs.discovered_lore.size(), QuestSystem.LORE_TOMES_DB.size()]
	for tome: Dictionary in QuestSystem.LORE_TOMES_DB:
		var tid: String = str(tome["id"])
		var found := qs.discovered_lore.has(tid)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.08, 0.09, 0.14, 0.92), UITheme.COL_ARCANE if found else UITheme.COL_BORDER_DIM, 1, 6, 6))
		_lore_list_box.add_child(card)
		var lbl := Label.new()
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 12)
		if found:
			lbl.text = "%s  (%s)\n%s" % [str(tome["title"]), str(tome["act"]), str(tome["text"])]
			lbl.add_theme_color_override("font_color", Color(0.84, 0.94, 1.0))
		else:
			lbl.text = "??? — Unread Codex (%s)\nExplore this wing to study the glowing stone lectern." % str(tome["act"])
			lbl.add_theme_color_override("font_color", UITheme.COL_TEXT_DIM)
		card.add_child(lbl)


# ================= TAB 5: ALCHEMY, TEMPERING & ARCANE FAMILIAR =================

func _build_alchemy_forge_tab() -> void:
	var root_vb := VBoxContainer.new()
	root_vb.name = "Alchemy & Forge"
	root_vb.add_theme_constant_override("separation", 8)
	tabs.add_child(root_vb)

	_alchemy_mats_lbl = Label.new()
	_alchemy_mats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_alchemy_mats_lbl.add_theme_font_size_override("font_size", 13)
	_alchemy_mats_lbl.add_theme_color_override("font_color", Color(0.56, 0.96, 0.62))
	root_vb.add_child(_alchemy_mats_lbl)

	var fam_row := HBoxContainer.new()
	fam_row.add_theme_constant_override("separation", 8)
	root_vb.add_child(fam_row)
	var flbl := Label.new()
	flbl.text = "ARCANE FAMILIAR STANCE:"
	flbl.add_theme_font_size_override("font_size", 13)
	flbl.add_theme_color_override("font_color", UITheme.COL_ARCANE)
	fam_row.add_child(flbl)
	_familiar_stances_box = HBoxContainer.new()
	_familiar_stances_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_familiar_stances_box.add_theme_constant_override("separation", 8)
	fam_row.add_child(_familiar_stances_box)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 12)
	root_vb.add_child(cols)

	var left_vb := VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(left_vb)
	var alch_h := Label.new()
	alch_h.text = "ALCHEMY CAULDRON — BREW ELIXIRS"
	alch_h.add_theme_color_override("font_color", Color(0.42, 0.96, 0.56))
	left_vb.add_child(alch_h)
	var a_scroll := ScrollContainer.new()
	a_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vb.add_child(a_scroll)
	_alchemy_recipes_box = VBoxContainer.new()
	_alchemy_recipes_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_alchemy_recipes_box.add_theme_constant_override("separation", 6)
	a_scroll.add_child(_alchemy_recipes_box)

	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right_vb)
	var tmp_h := Label.new()
	tmp_h.text = "WEAPON TEMPERING FORGE (+8% DMG PER RANK, MAX +5)"
	tmp_h.add_theme_color_override("font_color", UITheme.COL_GOLD)
	right_vb.add_child(tmp_h)
	var t_scroll := ScrollContainer.new()
	t_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_child(t_scroll)
	_temper_weapons_box = VBoxContainer.new()
	_temper_weapons_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_temper_weapons_box.add_theme_constant_override("separation", 6)
	t_scroll.add_child(_temper_weapons_box)


func _populate_alchemy_and_forge() -> void:
	for box: Container in [_familiar_stances_box, _alchemy_recipes_box, _temper_weapons_box]:
		for c in box.get_children():
			c.queue_free()

	var cr := GameManager.crafting
	var mat_parts: PackedStringArray = []
	for mid: String in ["bone_dust", "frost_essence", "obsidian_slag", "mire_spore", "astral_shard"]:
		var mdef: Dictionary = CraftingSystem.MATERIALS_DB[mid]
		mat_parts.append("%s: %d" % [str(mdef["title"]), cr.get_material_count(mid)])
	_alchemy_mats_lbl.text = "Gold: %d  |  Materials — %s" % [GameManager.gold, "  •  ".join(mat_parts)]

	for sid: String in ["ember", "rime", "aegis"]:
		var smeta: Dictionary = ArcaneFamiliar.STANCE_META[sid]
		var active := GameManager.familiar_stance == sid
		var sbtn := Button.new()
		sbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sbtn.custom_minimum_size = Vector2(0, 34)
		sbtn.add_theme_font_size_override("font_size", 12)
		sbtn.text = ("★ " if active else "") + str(smeta["title"])
		sbtn.tooltip_text = str(smeta["summary"])
		sbtn.disabled = active
		sbtn.add_theme_color_override("font_color", smeta.get("color", Color.WHITE))
		sbtn.pressed.connect(func() -> void:
			if GameManager.set_familiar_stance(sid):
				AudioManager.play_ui("ui_confirm")
				SaveManager.save_game()
				refresh_all()
		)
		_familiar_stances_box.add_child(sbtn)

	for r: Dictionary in CraftingSystem.ALCHEMY_RECIPES:
		var rid: String = str(r["id"])
		var item_id: String = str(r["item_id"])
		var gcost: int = int(r["gold_cost"])
		var req: Dictionary = r["materials"] as Dictionary
		var req_parts: PackedStringArray = []
		for mk in req.keys():
			var mname: String = str((CraftingSystem.MATERIALS_DB.get(str(mk), {}) as Dictionary).get("title", str(mk)))
			req_parts.append("%s x%d" % [mname, int(req[mk])])
		var owned_cnt := int(GameManager.consumables.get(item_id, 0))
		var can_brew := cr.can_brew_recipe(rid, GameManager.gold) and owned_cnt < GameManager.get_max_potions()

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 62)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.add_theme_font_size_override("font_size", 12)
		btn.disabled = not can_brew
		btn.text = "%s (Owned: %d/%d) — %d G + %s\n%s" % [
			str(r["title"]), owned_cnt, GameManager.get_max_potions(), gcost, ", ".join(req_parts), str(r["description"])
		]
		btn.pressed.connect(func() -> void:
			if GameManager.brew_alchemy_recipe(rid):
				SaveManager.save_game()
				refresh_all()
		)
		_alchemy_recipes_box.add_child(btn)

	for wid: String in GameManager.unlocked_weapons:
		var w: WeaponData = GameManager.weapons_db[wid]
		var lvl := cr.get_weapon_temper_level(wid)
		var cost := cr.get_temper_cost(wid)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 60)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.add_theme_font_size_override("font_size", 12)
		btn.add_theme_color_override("font_color", GameManager.equipment.get_rarity_color(w.rarity))
		if cost.is_empty():
			btn.text = "%s +%d [MAXED +%d%% DMG]\nPeak Temper Mastery Achieved." % [w.display_name, lvl, lvl * 8]
			btn.disabled = true
		else:
			var req_m: Dictionary = cost["materials"] as Dictionary
			var rparts: PackedStringArray = []
			for mk in req_m.keys():
				var mname: String = str((CraftingSystem.MATERIALS_DB.get(str(mk), {}) as Dictionary).get("title", str(mk)))
				rparts.append("%s x%d" % [mname, int(req_m[mk])])
			btn.text = "%s +%d -> +%d (+%d%% DMG)\nCost: %d G + %s" % [
				w.display_name, lvl, lvl + 1, (lvl + 1) * 8, int(cost["gold"]), ", ".join(rparts)
			]
			btn.disabled = not cr.can_temper_weapon(wid, GameManager.gold)
			btn.pressed.connect(func() -> void:
				if GameManager.temper_weapon(wid):
					SaveManager.save_game()
					refresh_all()
			)
		_temper_weapons_box.add_child(btn)


# ================= TAB 6: FEATS OF VALOR (ACHIEVEMENTS) =================

func _build_feats_tab() -> void:
	var root_vb := VBoxContainer.new()
	root_vb.name = "Feats"
	root_vb.add_theme_constant_override("separation", 8)
	tabs.add_child(root_vb)

	_feats_header_lbl = Label.new()
	_feats_header_lbl.add_theme_font_size_override("font_size", 15)
	_feats_header_lbl.add_theme_color_override("font_color", UITheme.COL_GOLD)
	root_vb.add_child(_feats_header_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(scroll)

	_feats_list_box = VBoxContainer.new()
	_feats_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_feats_list_box.add_theme_constant_override("separation", 6)
	scroll.add_child(_feats_list_box)


func _populate_feats() -> void:
	for c in _feats_list_box.get_children():
		c.queue_free()

	var ach_sys := GameManager.achievements
	var bonus_pct := roundi(ach_sys.get_passive_reward_bonus() * 100.0)
	_feats_header_lbl.text = "FEATS OF VALOR: %d / %d UNLOCKED  |  Passive Gold & XP Bonus: +%d%%  |  Peak Style: %s (%d Hits)" % [
		ach_sys.get_unlocked_count(),
		ach_sys.get_total_count(),
		bonus_pct,
		ComboStyleSystem.RANK_LABELS[GameManager.combo_style.peak_rank_index],
		GameManager.combo_style.peak_combo_hits,
	]

	for a: Dictionary in AchievementSystem.ACHIEVEMENTS_DB:
		var aid: String = str(a["id"])
		var done := ach_sys.is_unlocked(aid)
		var col: Color = a.get("color", UITheme.COL_GOLD)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.make_box(Color(0.09, 0.10, 0.15, 0.94), col if done else UITheme.COL_BORDER_DIM, 2 if done else 1, 8, 7))
		_feats_list_box.add_child(card)

		var lbl := Label.new()
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 12)
		var prog := ach_sys.get_progress_text(aid, GameManager)
		var mark := "★ " if done else "○ "
		lbl.text = "%s[%s] %s  —  %s\n%s" % [mark, str(a["category"]).to_upper(), str(a["title"]), prog, str(a["description"])]
		lbl.add_theme_color_override("font_color", col.lightened(0.15) if done else UITheme.COL_TEXT_DIM)
		card.add_child(lbl)
