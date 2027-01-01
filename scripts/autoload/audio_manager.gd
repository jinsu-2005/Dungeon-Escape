extends Node

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_DIR := "res://assets/audio/music/"
const AMB_DIR := "res://assets/audio/ambience/"

const SFX_MAP: Dictionary = {
	"footstep": ["footstep_1.ogg", "footstep_2.ogg", "footstep_3.ogg", "footstep_4.ogg"],
	"swing_light": ["swing_light_1.wav", "swing_light_2.wav"],
	"swing_heavy": ["swing_heavy.wav"],
	"enemy_swing": ["enemy_swing.wav"],
	"weapon_swap": ["weapon_swap.wav"],
	"hit_flesh": ["hit_flesh_1.ogg", "hit_flesh_2.ogg"],
	"hit_heavy": ["hit_heavy.ogg"],
	"block_parry": ["block_parry.wav"],
	"player_hurt": ["player_hurt.wav"],
	"dodge": ["dodge_roll.ogg"],
	"potion": ["potion_drink.wav"],
	"shrine_upgrade": ["shrine_upgrade.wav"],
	"portal_activate": ["portal_activate.wav"],
	"coin": ["coin_pickup_1.ogg", "coin_pickup_2.ogg"],
	"key": ["key_pickup.ogg"],
	"chest_open": ["chest_open.ogg"],
	"door_open": ["door_open.ogg"],
	"door_locked": ["door_locked.ogg"],
	"trap": ["trap_trigger.ogg"],
	"crate_break": ["crate_break.wav"],
	"monster_aggro": ["monster_aggro.wav"],
	"monster_hit": ["monster_hit.wav"],
	"monster_death": ["monster_death.wav"],
	"boss_roar": ["boss_roar.wav"],
	"boss_slam": ["boss_slam.wav"],
	"slime_jump": ["slime_jump.wav"],
	"ui_click": ["ui_click.wav"],
	"ui_hover": ["ui_hover.wav"],
	"ui_confirm": ["ui_confirm.wav"],
}

const MUSIC_MAP: Dictionary = {
	"explore": "dungeon_explore.mp3",
	"combat": "combat_theme.mp3",
	"boss": "boss_battle.mp3",
}

const AMB_MAP: Dictionary = {
	"dungeon": "dungeon_ambience.ogg",
	"cavern": "dark_cavern_ambient.ogg",
}

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _ui_player: AudioStreamPlayer
var _sfx_cursor: int = 0
var _stream_cache: Dictionary = {}
var _current_music_id: String = ""
var _current_amb_id: String = ""
var _current_reverb_preset: String = "vault"
var _music_tween: Tween
var _reverb_fx: AudioEffectReverb = null
var _combat_intensity_timer: float = 0.0


func _exit_tree() -> void:
	_stream_cache.clear()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_a = _make_player(&"Music")
	_music_b = _make_player(&"Music")
	_ambience = _make_player(&"Ambience")
	_ui_player = _make_player(&"UI")
	_ui_player.max_polyphony = 4
	for _i in 10:
		var p := _make_player(&"SFX")
		p.max_polyphony = 2
		_sfx_pool.append(p)
	_init_sfx_reverb()
	if is_instance_valid(SaveManager):
		SaveManager.apply_settings()


func _init_sfx_reverb() -> void:
	var sfx_idx := AudioServer.get_bus_index(&"SFX")
	if sfx_idx == -1:
		return
	if AudioServer.get_bus_effect_count(sfx_idx) == 0:
		_reverb_fx = AudioEffectReverb.new()
		_reverb_fx.predelay_msec = 24.0
		_reverb_fx.spread = 0.85
		AudioServer.add_bus_effect(sfx_idx, _reverb_fx, 0)
	else:
		var existing := AudioServer.get_bus_effect(sfx_idx, 0)
		if existing is AudioEffectReverb:
			_reverb_fx = existing as AudioEffectReverb
	set_reverb_preset("vault")


func set_reverb_preset(preset: String) -> void:
	_current_reverb_preset = preset
	if _reverb_fx == null:
		return
	match preset:
		"ice":
			_reverb_fx.room_size = 0.78
			_reverb_fx.damping = 0.25
			_reverb_fx.wet = 0.30
		"foundry":
			_reverb_fx.room_size = 0.62
			_reverb_fx.damping = 0.65
			_reverb_fx.wet = 0.22
		"mire":
			_reverb_fx.room_size = 0.58
			_reverb_fx.damping = 0.74
			_reverb_fx.wet = 0.26
		"astral":
			_reverb_fx.room_size = 0.92
			_reverb_fx.damping = 0.18
			_reverb_fx.wet = 0.38
		_:
			_reverb_fx.room_size = 0.45
			_reverb_fx.damping = 0.55
			_reverb_fx.wet = 0.16


func get_reverb_preset() -> String:
	return _current_reverb_preset


func notify_combat_engagement(hold_secs: float = 8.0) -> void:
	if not GameManager.run_active:
		return
	_combat_intensity_timer = maxf(_combat_intensity_timer, hold_secs)
	if _current_music_id == "explore":
		play_music("combat", 1.0)


func _process(delta: float) -> void:
	if _combat_intensity_timer <= 0.0:
		return
	if get_tree().paused:
		return
	_combat_intensity_timer = maxf(0.0, _combat_intensity_timer - delta)
	if _combat_intensity_timer <= 0.0 and _current_music_id == "combat" and GameManager.run_active:
		play_music("explore", 2.2)


func _make_player(bus_name: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus_name
	add_child(p)
	return p


func _load_stream(path: String, enable_loop: bool = false) -> AudioStream:
	if _stream_cache.has(path):
		return _stream_cache[path] as AudioStream
	if not ResourceLoader.exists(path):
		return null
	var stream := load(path) as AudioStream
	if stream == null:
		return null
	if enable_loop:
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		elif stream is AudioStreamMP3:
			(stream as AudioStreamMP3).loop = true
	_stream_cache[path] = stream
	return stream


func set_bus_volume(bus_name: StringName, linear_val: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		push_error("[AudioManager] Unknown audio bus: %s" % bus_name)
		return
	AudioServer.set_bus_mute(idx, linear_val <= 0.001)
	if linear_val > 0.001:
		AudioServer.set_bus_volume_linear(idx, clampf(linear_val, 0.0, 1.5))


func play_sfx(id: String, pitch_jitter: float = 0.08, volume_db: float = 0.0) -> void:
	if not SFX_MAP.has(id):
		return
	var options: Array = SFX_MAP[id]
	if options.is_empty():
		return
	var fname: String = str(options[randi() % options.size()])
	var stream := _load_stream(SFX_DIR + fname, false)
	if stream == null:
		return
	var player: AudioStreamPlayer = _sfx_pool[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_pool.size()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	player.play()


func play_ui(id: String, volume_db: float = -2.0) -> void:
	if not SFX_MAP.has(id):
		return
	var options: Array = SFX_MAP[id]
	if options.is_empty():
		return
	var stream := _load_stream(SFX_DIR + str(options[0]), false)
	if stream == null:
		return
	_ui_player.stream = stream
	_ui_player.volume_db = volume_db
	_ui_player.pitch_scale = randf_range(0.97, 1.03)
	_ui_player.play()


func play_music(track_id: String, fade_secs: float = 1.4) -> void:
	if track_id == _current_music_id and _music_a.playing:
		return
	if not MUSIC_MAP.has(track_id):
		return
	var stream := _load_stream(MUSIC_DIR + str(MUSIC_MAP[track_id]), true)
	if stream == null:
		return
	_current_music_id = track_id
	if _music_tween and _music_tween.is_valid():
		_music_tween.kill()
	_music_b.stream = stream
	_music_b.volume_db = -36.0
	_music_b.play()
	_music_tween = create_tween().set_parallel(true)
	_music_tween.set_ignore_time_scale(true)
	if _music_a.playing:
		_music_tween.tween_property(_music_a, "volume_db", -36.0, fade_secs)
	_music_tween.tween_property(_music_b, "volume_db", -4.0, fade_secs)
	var old_a := _music_a
	_music_tween.chain().tween_callback(old_a.stop)
	_music_a = _music_b
	_music_b = old_a


func stop_music(fade_secs: float = 0.8) -> void:
	_current_music_id = ""
	_combat_intensity_timer = 0.0
	if _music_tween and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = create_tween()
	_music_tween.set_ignore_time_scale(true)
	_music_tween.tween_property(_music_a, "volume_db", -40.0, fade_secs)
	_music_tween.tween_callback(_music_a.stop)


func play_ambience(amb_id: String) -> void:
	if amb_id == _current_amb_id and _ambience.playing:
		return
	if not AMB_MAP.has(amb_id):
		return
	var stream := _load_stream(AMB_DIR + str(AMB_MAP[amb_id]), true)
	if stream == null:
		return
	_current_amb_id = amb_id
	_ambience.stream = stream
	_ambience.volume_db = -6.0
	_ambience.play()


func stop_ambience() -> void:
	_current_amb_id = ""
	_ambience.stop()
