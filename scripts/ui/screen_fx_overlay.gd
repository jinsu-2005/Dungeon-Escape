class_name ScreenFXOverlay
extends CanvasLayer

# Full-screen Shader Post-FX Overlay (screen_fx.gdshader):
# - Radial crimson damage vignette & low-HP heartbeat pulse
# - Sovereign Overdrive golden edge surge
# - Brief elemental impact flash (ice shatter / gold parry) respecting SaveManager.reduce_flash

var _rect: ColorRect
var _mat: ShaderMaterial
var _dmg_intensity: float = 0.0
var _flash_intensity: float = 0.0
var _flash_color: Color = Color(1.0, 0.92, 0.72, 1.0)


func _ready() -> void:
	layer = 4
	process_mode = Node.PROCESS_MODE_PAUSABLE

	_rect = ColorRect.new()
	_rect.name = "ScreenFXRect"
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.color = Color.WHITE

	if ResourceLoader.exists("res://assets/shaders/screen_fx.gdshader"):
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://assets/shaders/screen_fx.gdshader") as Shader
		_rect.material = _mat
	else:
		_rect.visible = false
	add_child(_rect)

	GameManager.screen_fx_pulse.connect(_on_fx_pulse)


func _on_fx_pulse(kind: String, intensity: float) -> void:
	if SaveManager.reduce_flash:
		intensity *= 0.35
	match kind:
		"damage":
			_dmg_intensity = clampf(maxf(_dmg_intensity, intensity), 0.0, 1.0)
		"overdrive":
			_flash_color = Color(1.0, 0.86, 0.32, 1.0)
			_flash_intensity = clampf(intensity * 0.85, 0.0, 1.0)
		"flash_gold":
			_flash_color = Color(1.0, 0.90, 0.45, 1.0)
			_flash_intensity = clampf(intensity * 0.65, 0.0, 1.0)
		"flash_ice":
			_flash_color = Color(0.45, 0.92, 1.0, 1.0)
			_flash_intensity = clampf(intensity * 0.65, 0.0, 1.0)


func _process(delta: float) -> void:
	if _mat == null:
		return
	if _dmg_intensity > 0.0:
		_dmg_intensity = maxf(0.0, _dmg_intensity - delta * 2.1)
	if _flash_intensity > 0.0:
		_flash_intensity = maxf(0.0, _flash_intensity - delta * 3.4)

	var max_hp := maxf(1.0, GameManager.get_max_hp())
	var hp_ratio := clampf(GameManager.player_hp / max_hp, 0.0, 1.0)
	var low_hp := clampf((0.28 - hp_ratio) / 0.28, 0.0, 1.0) if GameManager.player_hp > 0.0 else 0.0
	var od_val := 0.88 if GameManager.combo_style.is_overdrive_active() else 0.0
	if SaveManager.reduce_flash:
		low_hp *= 0.4
		od_val *= 0.45

	_mat.set_shader_parameter("damage_intensity", _dmg_intensity)
	_mat.set_shader_parameter("overdrive_intensity", od_val)
	_mat.set_shader_parameter("low_hp_pulse", low_hp)
	_mat.set_shader_parameter("flash_intensity", _flash_intensity)
	_mat.set_shader_parameter("flash_color", _flash_color)
