extends Node

signal settings_changed
signal input_glyphs_changed

const SAVE_VERSION := 5
const SAVE_PATH := "user://save_slot_0.json"
const SETTINGS_PATH := "user://settings.cfg"
const ABYSS_LEADERBOARD_PATH := "user://abyss_leaderboard.json"
const BOSS_RUSH_RECORDS_PATH := "user://boss_rush_records.json"

const REBINDABLE_ACTIONS: Array[String] = [
	"move_forward", "move_back", "move_left", "move_right",
	"jump", "dodge", "sprint", "block", "interact", "use_potion",
	"swap_weapon", "lock_on", "skill_1", "skill_2", "skill_3", "skill_4", "overdrive",
]

var master_volume: float = 0.85
var music_volume: float = 0.65
var sfx_volume: float = 0.90
var ambience_volume: float = 0.60
var ui_volume: float = 0.80
var mouse_sensitivity: float = 0.25
var screen_shake_strength: float = 0.85
var reduce_flash: bool = false
var android_control_scale: float = 1.22 # Android touch controls size (0.85 - 1.50)
var ui_text_scale: float = 1.0 # Global UI text scale (0.85 - 1.40; defaults to 1.12 on Android)
var graphics_quality: int = 2 # Desktop: 0=Low, 1=Medium, 2=High (default), 3=Ultra | Android: 0=Battery Saver, 1=Balanced, 2=High
var fps_limit: int = 60 # Desktop: 60, 120, or 0 (Unlimited). Android auto-caps 45/60.
var difficulty_mode: String = "hard" # "easy", "hard", "hell"
var touch_controls_mode: String = "auto" # Kept for settings backward-compatibility
var platform_preview_override: String = "" # "", "desktop", or "android" (QA / preview switch)
var glyph_mode: String = "auto" # "auto", "keyboard", "xbox", "playstation"
var show_profiler_overlay: bool = false
var custom_keybinds: Dictionary = {} # action_name -> physical_keycode (int)

var _last_detected_device: String = "keyboard" # "keyboard", "xbox", "playstation", "touch"
var _default_keybinds: Dictionary = {}


func _ready() -> void:
	_capture_default_keybinds()
	load_settings()


func _input(event: InputEvent) -> void:
	var detected := ""
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		detected = "touch"
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.35):
		var joy_name := Input.get_joy_name(event.device).to_lower()
		if joy_name.contains("ps") or joy_name.contains("dualshock") or joy_name.contains("dualsense") or joy_name.contains("sony"):
			detected = "playstation"
		else:
			detected = "xbox"
	elif event is InputEventKey or event is InputEventMouseButton:
		detected = "keyboard"

	if not detected.is_empty() and detected != _last_detected_device:
		_last_detected_device = detected
		input_glyphs_changed.emit()


func _capture_default_keybinds() -> void:
	for act: String in REBINDABLE_ACTIONS:
		if not InputMap.has_action(act):
			continue
		for ev: InputEvent in InputMap.action_get_events(act):
			if ev is InputEventKey:
				var ek := ev as InputEventKey
				var code: int = ek.physical_keycode if ek.physical_keycode != 0 else ek.keycode
				if code != 0:
					_default_keybinds[act] = code
					break


func get_active_glyph_family() -> String:
	if is_touch_enabled():
		return "touch"
	if glyph_mode != "auto":
		return glyph_mode
	return _last_detected_device


func get_action_glyph(action_name: String) -> String:
	var fam := get_active_glyph_family()
	if fam == "touch":
		var touch_labels: Dictionary = {
			"interact": "TAP ACT", "use_potion": "POTION", "swap_weapon": "SWAP",
			"dodge": "ROLL", "block": "GUARD", "jump": "JUMP", "lock_on": "LOCK",
			"skill_1": "S1", "skill_2": "S2", "skill_3": "S3", "skill_4": "S4", "overdrive": "ULT",
		}
		return str(touch_labels.get(action_name, action_name.to_upper()))
	if fam == "playstation":
		var ps_labels: Dictionary = {
			"interact": "△", "use_potion": "D-Up", "swap_weapon": "D-Right",
			"dodge": "○", "block": "L1", "jump": "✕", "lock_on": "R3",
			"attack_light": "□/R1", "attack_heavy": "△", "inventory": "Share", "pause": "Options",
			"skill_1": "L2+□", "skill_2": "L2+△", "skill_3": "L2+○", "skill_4": "L2+✕", "overdrive": "D-Down",
		}
		return str(ps_labels.get(action_name, action_name.to_upper()))
	if fam == "xbox":
		var xb_labels: Dictionary = {
			"interact": "Y", "use_potion": "D-Up", "swap_weapon": "D-Right",
			"dodge": "B", "block": "LB", "jump": "A", "lock_on": "RS",
			"attack_light": "X/RB", "attack_heavy": "Y", "inventory": "View", "pause": "Menu",
			"skill_1": "LT+X", "skill_2": "LT+Y", "skill_3": "LT+B", "skill_4": "LT+A", "overdrive": "D-Down",
		}
		return str(xb_labels.get(action_name, action_name.to_upper()))

	# Keyboard glyph lookup from live InputMap
	if InputMap.has_action(action_name):
		for ev: InputEvent in InputMap.action_get_events(action_name):
			if ev is InputEventKey:
				var ek := ev as InputEventKey
				var code: int = ek.physical_keycode if ek.physical_keycode != 0 else ek.keycode
				if code != 0:
					return OS.get_keycode_string(code as Key)
	return action_name.to_upper()


func rebind_action_key(action_name: String, physical_keycode: int) -> void:
	if not InputMap.has_action(action_name) or physical_keycode <= 0:
		return
	var retained: Array[InputEvent] = []
	for ev: InputEvent in InputMap.action_get_events(action_name):
		if not (ev is InputEventKey):
			retained.append(ev)
	InputMap.action_erase_events(action_name)
	var new_key := InputEventKey.new()
	new_key.physical_keycode = physical_keycode as Key
	InputMap.action_add_event(action_name, new_key)
	for ev: InputEvent in retained:
		InputMap.action_add_event(action_name, ev)
	custom_keybinds[action_name] = physical_keycode
	input_glyphs_changed.emit()


func reset_default_keybinds() -> void:
	custom_keybinds.clear()
	for raw_act in _default_keybinds.keys():
		var act: String = str(raw_act)
		var code: int = int(_default_keybinds[act])
		rebind_action_key(act, code)
	custom_keybinds.clear()
	save_settings()


func is_android_platform() -> bool:
	if platform_preview_override == "android":
		return true
	if platform_preview_override == "desktop":
		return false
	return OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("android_release")


func is_touch_enabled() -> bool:
	return is_android_platform()


func format_prompt(action_name: String, verb_text: String) -> String:
	if is_android_platform():
		return verb_text
	return "[%s] %s" % [get_action_glyph(action_name), verb_text]


func save_atomic(path: String, data: Dictionary) -> Error:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	if not f.store_string(JSON.stringify(data, "\t")):
		f.close()
		return ERR_FILE_CANT_WRITE
	f.close()
	var abs_path := ProjectSettings.globalize_path(path)
	var abs_tmp := ProjectSettings.globalize_path(tmp)
	var abs_bak := ProjectSettings.globalize_path(path + ".bak")
	if FileAccess.file_exists(path):
		var bak_err := DirAccess.rename_absolute(abs_path, abs_bak)
		if bak_err != OK:
			DirAccess.copy_absolute(abs_path, abs_bak)
	return DirAccess.rename_absolute(abs_tmp, abs_path)


func load_save_file(path: String) -> Dictionary:
	for candidate: String in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var txt := FileAccess.get_file_as_string(candidate)
		var parser := JSON.new()
		if parser.parse(txt) != OK:
			continue
		var data = parser.data
		if data is Dictionary and data.has("version"):
			var v: int = int(data["version"])
			if v > SAVE_VERSION:
				push_warning("[SaveManager] Refusing newer save version %d > %d" % [v, SAVE_VERSION])
				return {}
			data = _migrate_save(data, v)
			data["version"] = SAVE_VERSION
			return data
	return {}


func _migrate_save(data: Dictionary, from_version: int) -> Dictionary:
	var v := from_version
	while v < SAVE_VERSION:
		if v == 1:
			# Migrate v1 -> v2 (Milestone 1: Relics, Mana, Arcane Focus, Arenas, Necrolord)
			if not data.has("owned_relics"):
				data["owned_relics"] = []
			if not data.has("equipped_relic_id"):
				data["equipped_relic_id"] = ""
			if not data.has("player_mana"):
				data["player_mana"] = 100.0
			if not data.has("completed_arenas"):
				data["completed_arenas"] = {}
			if not data.has("necrolord_defeated_flag"):
				data["necrolord_defeated_flag"] = false
			var ups: Dictionary = data.get("upgrades", {})
			if not ups.has("arcane"):
				ups["arcane"] = 0
			data["upgrades"] = ups
		elif v == 2:
			# Migrate v2 -> v3 (Milestones 2-5: Skill Trees, Armor & Runes, Quests/Codex, Acts IV & V Bosses, NG+)
			if not data.has("skill_trees"):
				data["skill_trees"] = {
					"player_level": 1,
					"player_xp": 0,
					"skill_points": 1,
					"total_xp_earned": 0,
					"allocated_ranks": {},
				}
			if not data.has("equipment"):
				data["equipment"] = {
					"owned_armor": ["iron_helm", "iron_cuirass", "iron_greaves"],
					"equipped_armor": {"helm": "iron_helm", "cuirass": "iron_cuirass", "greaves": "iron_greaves"},
					"owned_runes": [{"uid": "rune_1", "type": "ember", "rarity": "common"}],
					"weapon_sockets": {},
					"next_rune_seq": 2,
				}
			if not data.has("quests"):
				data["quests"] = {}
			if not data.has("ng_plus_tier"):
				data["ng_plus_tier"] = 0
			if not data.has("frost_lich_defeated_flag"):
				data["frost_lich_defeated_flag"] = false
			if not data.has("forge_golem_defeated_flag"):
				data["forge_golem_defeated_flag"] = false
		elif v == 3:
			# Migrate v3 -> v4 (v3.0.0 Blighted & Astral Expansion: Style/Overdrive, Crafting, Achievements, Familiar, Waystones, Acts VI-VII)
			if not data.has("combo_style"):
				data["combo_style"] = {"overdrive_charge": 0.0, "peak_rank_index": 0, "peak_combo_hits": 0, "overdrives_triggered": 0}
			if not data.has("crafting"):
				data["crafting"] = {"materials": {"bone_dust": 3, "mire_spore": 1}, "weapon_temper_levels": {}, "total_potions_brewed": 0, "total_weapons_tempered": 0}
			if not data.has("achievements"):
				data["achievements"] = {"unlocked": {}, "counters": {"parries": 0, "shatters": 0, "waystone_travels": 0}}
			if not data.has("familiar_stance"):
				data["familiar_stance"] = "ember"
			if not data.has("unlocked_waystones"):
				data["unlocked_waystones"] = {"room_01_entrance": true}
			if not data.has("matriarch_defeated_flag"):
				data["matriarch_defeated_flag"] = false
			if not data.has("astral_seraph_defeated_flag"):
				data["astral_seraph_defeated_flag"] = false
			var cons: Dictionary = data.get("consumables", {})
			if not cons.has("cleansing_elixir"):
				cons["cleansing_elixir"] = 0
			if not cons.has("overdrive_draft"):
				cons["overdrive_draft"] = 0
			data["consumables"] = cons
		elif v == 4:
			# Migrate v4 -> v5 (v4.0 Simplified 4 Swords, 4 Armors, 3 Potions max 10, 8 Gold/Potion Quests)
			var old_cons: Dictionary = data.get("consumables", {})
			var new_cons: Dictionary = {"health_potion": 0, "power_potion": 0, "shield_potion": 0}
			for raw_ck in old_cons.keys():
				var nck := GameManager.normalize_consumable_id(str(raw_ck))
				new_cons[nck] = mini(10, int(new_cons.get(nck, 0)) + int(old_cons[raw_ck]))
			data["consumables"] = new_cons
			data["active_consumable_id"] = GameManager.normalize_consumable_id(str(data.get("active_consumable_id", "health_potion")))
			var new_weps: Array = []
			for rw in data.get("unlocked_weapons", ["common_sword"]):
				var nwid := GameManager.normalize_weapon_id(str(rw))
				if not new_weps.has(nwid):
					new_weps.append(nwid)
			if not new_weps.has("common_sword"):
				new_weps.insert(0, "common_sword")
			data["unlocked_weapons"] = new_weps
			data["equipped_weapon_id"] = GameManager.normalize_weapon_id(str(data.get("equipped_weapon_id", "common_sword")))
		v += 1
	return data


func save_game() -> Error:
	var payload := GameManager.capture_save_data()
	payload["version"] = SAVE_VERSION
	var err := save_atomic(SAVE_PATH, payload)
	if err == OK:
		print("[SaveManager] Saved v%d to %s (room=%s, lvl=%d, gold=%d)" % [
			SAVE_VERSION, SAVE_PATH, GameManager.current_room_id, GameManager.skill_trees.player_level, GameManager.gold
		])
	else:
		push_error("[SaveManager] Save failed with code %d" % err)
	return err


func has_save_game() -> bool:
	return not load_save_file(SAVE_PATH).is_empty()


func load_game() -> bool:
	var data := load_save_file(SAVE_PATH)
	if data.is_empty():
		return false
	GameManager.apply_save_data(data)
	print("[SaveManager] Loaded save v%d (room=%s, lvl=%d, gold=%d)" % [
		SAVE_VERSION, GameManager.current_room_id, GameManager.skill_trees.player_level, GameManager.gold
	])
	return true


func delete_save_game() -> void:
	for p: String in [SAVE_PATH, SAVE_PATH + ".bak", SAVE_PATH + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


# ================= ENDLESS ABYSS & BOSS RUSH LEADERBOARDS =================

func record_abyss_run(floor_reached: int, kills: int, gold_earned: int, seed_val: int) -> void:
	var board := load_abyss_leaderboard()
	board.append({
		"floor": floor_reached,
		"kills": kills,
		"gold": gold_earned,
		"level": GameManager.skill_trees.player_level,
		"weapon": GameManager.equipped_weapon_id,
		"seed": seed_val,
	})
	board.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.get("floor", 0)) != int(b.get("floor", 0)):
			return int(a.get("floor", 0)) > int(b.get("floor", 0))
		return int(a.get("kills", 0)) > int(b.get("kills", 0))
	)
	if board.size() > 10:
		board.resize(10)
	save_atomic(ABYSS_LEADERBOARD_PATH, {"entries": board})


func load_abyss_leaderboard() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not FileAccess.file_exists(ABYSS_LEADERBOARD_PATH):
		return out
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(ABYSS_LEADERBOARD_PATH)) == OK and parser.data is Dictionary:
		var entries: Array = (parser.data as Dictionary).get("entries", [])
		for e in entries:
			if e is Dictionary:
				out.append(e as Dictionary)
	return out


func record_boss_rush_result(clear_time_sec: float, medal: String) -> void:
	var cur := load_boss_rush_best()
	var prev_best: float = float(cur.get("best_time", 99999.0))
	var best_t := clear_time_sec if clear_time_sec < prev_best else prev_best
	var best_m := medal if clear_time_sec < prev_best else str(cur.get("best_medal", medal))
	save_atomic(BOSS_RUSH_RECORDS_PATH, {
		"best_time": best_t,
		"best_medal": best_m,
		"last_time": clear_time_sec,
		"last_medal": medal,
		"clears": int(cur.get("clears", 0)) + 1,
	})


func load_boss_rush_best() -> Dictionary:
	if not FileAccess.file_exists(BOSS_RUSH_RECORDS_PATH):
		return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(BOSS_RUSH_RECORDS_PATH)) == OK and parser.data is Dictionary:
		return parser.data as Dictionary
	return {}


# ================= SETTINGS & KEYBINDS PERSISTENCE =================

func save_settings() -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("audio", "ambience", ambience_volume)
	cfg.set_value("audio", "ui", ui_volume)
	cfg.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("controls", "touch_controls_mode", touch_controls_mode)
	cfg.set_value("controls", "glyph_mode", glyph_mode)
	cfg.set_value("controls", "custom_keybinds", custom_keybinds)
	cfg.set_value("accessibility", "screen_shake_strength", screen_shake_strength)
	cfg.set_value("accessibility", "reduce_flash", reduce_flash)
	cfg.set_value("ui", "android_control_scale", android_control_scale)
	cfg.set_value("ui", "ui_text_scale", ui_text_scale)
	cfg.set_value("graphics", "quality", graphics_quality)
	cfg.set_value("graphics", "fps_limit", fps_limit)
	cfg.set_value("graphics", "show_profiler_overlay", show_profiler_overlay)
	cfg.set_value("gameplay", "difficulty_mode", difficulty_mode)
	var err := cfg.save(SETTINGS_PATH)
	apply_settings()
	return err


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		master_volume = float(cfg.get_value("audio", "master", master_volume))
		music_volume = float(cfg.get_value("audio", "music", music_volume))
		sfx_volume = float(cfg.get_value("audio", "sfx", sfx_volume))
		ambience_volume = float(cfg.get_value("audio", "ambience", ambience_volume))
		ui_volume = float(cfg.get_value("audio", "ui", ui_volume))
		mouse_sensitivity = float(cfg.get_value("controls", "mouse_sensitivity", mouse_sensitivity))
		touch_controls_mode = str(cfg.get_value("controls", "touch_controls_mode", touch_controls_mode))
		glyph_mode = str(cfg.get_value("controls", "glyph_mode", glyph_mode))
		var saved_binds = cfg.get_value("controls", "custom_keybinds", {})
		if saved_binds is Dictionary:
			var sb := saved_binds as Dictionary
			for raw_act in sb.keys():
				var act: String = str(raw_act)
				var code: int = int(sb[act])
				if code > 0:
					rebind_action_key(act, code)
		screen_shake_strength = float(cfg.get_value("accessibility", "screen_shake_strength", screen_shake_strength))
		reduce_flash = bool(cfg.get_value("accessibility", "reduce_flash", reduce_flash))
		android_control_scale = clampf(float(cfg.get_value("ui", "android_control_scale", 1.22)), 0.85, 1.50)
		var def_txt_sc := 1.12 if is_android_platform() else 1.0
		ui_text_scale = clampf(float(cfg.get_value("ui", "ui_text_scale", def_txt_sc)), 0.85, 1.40)
		graphics_quality = clampi(int(cfg.get_value("graphics", "quality", graphics_quality)), 0, 2 if is_android_platform() else 3)
		fps_limit = int(cfg.get_value("graphics", "fps_limit", 60))
		show_profiler_overlay = false if is_android_platform() else bool(cfg.get_value("graphics", "show_profiler_overlay", show_profiler_overlay))
		difficulty_mode = str(cfg.get_value("gameplay", "difficulty_mode", "hard")).to_lower()
		if not GameManager.DIFFICULTY_MODES.has(difficulty_mode):
			difficulty_mode = "hard"
		GameManager.difficulty_mode = difficulty_mode
	else:
		android_control_scale = 1.22
		ui_text_scale = 1.12 if is_android_platform() else 1.0
		if is_android_platform():
			graphics_quality = 1
		elif RenderingServer.get_current_rendering_method() == "forward_plus":
			graphics_quality = 2
		else:
			graphics_quality = 1
		fps_limit = 60
	apply_settings()


func apply_settings() -> void:
	if is_instance_valid(AudioManager):
		AudioManager.set_bus_volume(&"Master", master_volume)
		AudioManager.set_bus_volume(&"Music", music_volume)
		AudioManager.set_bus_volume(&"SFX", sfx_volume)
		AudioManager.set_bus_volume(&"Ambience", ambience_volume)
		AudioManager.set_bus_volume(&"UI", ui_volume)
	var vp := get_viewport()
	if is_android_platform():
		if vp:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.scaling_3d_scale = 0.68 if graphics_quality == 0 else (0.78 if graphics_quality == 1 else 0.88)
		Engine.max_fps = 45 if graphics_quality == 0 else 60
	else:
		if vp:
			vp.scaling_3d_scale = 1.0
			match graphics_quality:
				0:
					vp.msaa_3d = Viewport.MSAA_DISABLED
				_:
					vp.msaa_3d = Viewport.MSAA_2X
		if DisplayServer.get_name() != "headless":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if fps_limit > 0 else DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = maxi(0, fps_limit)
	settings_changed.emit()
	input_glyphs_changed.emit()
