class_name LoadingOverlay
extends CanvasLayer

# Lightweight Async Loading Screen Overlay shown when transitioning into the dungeon
# so players never see a frozen window on Windows or Android.

var _backdrop: ColorRect
var _title_lbl: Label
var _status_lbl: Label
var _bar: ProgressBar
var _tip_lbl: Label

const TIPS: Array[String] = [
	"Tip: Defeat all 5 Sub-Bosses across the dungeon to unseal the Obsidian Warden's gate.",
	"Tip: Drinking a Health Potion restores HP and instantly cures Poison & Burn.",
	"Tip: Buy Rare, Epic & Legendary Swords and Armors directly in the Gear menu — or find them in chests!",
	"Tip: Tap a glowing Blue Shrine on the Full Map to fast-travel anywhere you have visited.",
	"Tip: Claim finished Quest rewards anytime by tapping the glowing Quest icon!",
]


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.build_theme()
	add_child(root)

	_backdrop = ColorRect.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.03, 0.035, 0.06, 0.96)
	root.add_child(_backdrop)

	var card := PanelContainer.new()
	card.anchor_left = 0.5
	card.anchor_top = 0.5
	card.anchor_right = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -260.0
	card.offset_top = -105.0
	card.offset_right = 260.0
	card.offset_bottom = 105.0
	card.add_theme_stylebox_override("panel", UITheme.make_box(UITheme.COL_PANEL, UITheme.COL_GOLD, 2, 14, 22))
	root.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.text = "ENTERING THE DUNGEON"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", UITheme.fs(22))
	_title_lbl.add_theme_color_override("font_color", UITheme.COL_GOLD)
	vb.add_child(_title_lbl)

	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(420, 22)
	_bar.max_value = 100.0
	_bar.value = 18.0
	UITheme.style_progress_bar(_bar, UITheme.COL_GOLD)
	vb.add_child(_bar)

	_status_lbl = Label.new()
	_status_lbl.text = "Preparing dungeon chambers..."
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", UITheme.fs(14))
	_status_lbl.add_theme_color_override("font_color", UITheme.COL_ARCANE)
	vb.add_child(_status_lbl)

	_tip_lbl = Label.new()
	_tip_lbl.text = TIPS[randi() % TIPS.size()]
	_tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_lbl.add_theme_font_size_override("font_size", UITheme.fs(13))
	_tip_lbl.add_theme_color_override("font_color", UITheme.COL_TEXT_SUB)
	vb.add_child(_tip_lbl)


func set_progress(pct: float, status_text: String = "") -> void:
	if _bar != null:
		_bar.value = clampf(pct, 0.0, 100.0)
	if not status_text.is_empty() and _status_lbl != null:
		_status_lbl.text = status_text


func set_heading(heading: String) -> void:
	if _title_lbl != null:
		_title_lbl.text = heading


func fade_out_and_free() -> void:
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(_backdrop, "modulate:a", 0.0, 0.22)
	tw.tween_callback(queue_free)
