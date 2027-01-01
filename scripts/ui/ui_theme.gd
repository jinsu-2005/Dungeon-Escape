class_name UITheme
extends RefCounted

# High-contrast dark-fantasy palette with warm gold, ivory, sky blue, emerald & ember accents.
const COL_BG_DARK := Color(0.06, 0.072, 0.115, 0.92)
const COL_PANEL := Color(0.09, 0.105, 0.165, 0.96)
const COL_PANEL_ALT := Color(0.14, 0.16, 0.24, 0.97)
const COL_BORDER := Color(0.84, 0.66, 0.30, 0.90)
const COL_BORDER_DIM := Color(0.38, 0.40, 0.52, 0.78)
const COL_TEXT := Color(0.97, 0.96, 0.92)
const COL_TEXT_SUB := Color(0.76, 0.84, 0.94)
const COL_TEXT_DIM := Color(0.72, 0.75, 0.82)
const COL_GOLD := Color(1.0, 0.85, 0.36)
const COL_HP := Color(0.88, 0.20, 0.20)
const COL_STAMINA := Color(0.22, 0.84, 0.46)
const COL_ARCANE := Color(0.38, 0.90, 1.0)
const COL_EMERALD := Color(0.36, 0.96, 0.56)
const COL_CORAL := Color(1.0, 0.44, 0.32)


static func fs(desktop_size: int) -> int:
	var sc := 1.0
	var is_and := false
	if is_instance_valid(SaveManager):
		is_and = SaveManager.is_android_platform()
		sc = clampf(SaveManager.ui_text_scale, 0.85, 1.40)
	var base := (desktop_size + 3) if is_and else desktop_size
	return maxi(15 if is_and else 13, roundi(float(base) * sc))


static func btn_h(desktop_h: int = 42) -> float:
	if is_instance_valid(SaveManager) and SaveManager.is_android_platform():
		return float(maxi(48, desktop_h + 8))
	return float(maxi(36, desktop_h))


static func build_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = fs(15)

	var panel_sb := make_box(COL_PANEL, COL_BORDER_DIM, 2, 10, 12)
	t.set_stylebox("panel", "PanelContainer", panel_sb)
	t.set_stylebox("panel", "Panel", panel_sb)

	var pad := 12 if (is_instance_valid(SaveManager) and SaveManager.is_android_platform()) else 9
	var btn_norm := make_box(Color(0.14, 0.165, 0.25, 0.96), COL_BORDER_DIM, 2, 8, pad)
	var btn_hover := make_box(Color(0.22, 0.25, 0.37, 0.98), COL_BORDER, 2, 8, pad)
	var btn_press := make_box(Color(0.32, 0.24, 0.12, 0.98), COL_GOLD, 2, 8, pad)
	var btn_focus := make_box(Color(0.21, 0.24, 0.36, 0.98), COL_GOLD, 2, 8, pad)
	var btn_dis := make_box(Color(0.09, 0.10, 0.14, 0.78), Color(0.25, 0.26, 0.32, 0.50), 1, 8, pad)

	t.set_stylebox("normal", "Button", btn_norm)
	t.set_stylebox("hover", "Button", btn_hover)
	t.set_stylebox("pressed", "Button", btn_press)
	t.set_stylebox("focus", "Button", btn_focus)
	t.set_stylebox("disabled", "Button", btn_dis)

	t.set_color("font_color", "Button", COL_TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", COL_GOLD)
	t.set_color("font_pressed_color", "Button", COL_GOLD)
	t.set_color("font_disabled_color", "Button", Color(0.52, 0.54, 0.60))
	t.set_color("font_color", "Label", COL_TEXT)

	var tab_sel := make_box(Color(0.20, 0.22, 0.34, 0.98), COL_GOLD, 2, 8, 8)
	var tab_unsel := make_box(Color(0.10, 0.115, 0.18, 0.90), COL_BORDER_DIM, 1, 8, 8)
	t.set_stylebox("tab_selected", "TabContainer", tab_sel)
	t.set_stylebox("tab_unselected", "TabContainer", tab_unsel)
	t.set_stylebox("tab_hovered", "TabContainer", btn_hover)
	t.set_color("font_selected_color", "TabContainer", COL_GOLD)
	t.set_color("font_unselected_color", "TabContainer", COL_TEXT_SUB)
	t.set_font_size("font_size", "TabContainer", fs(14))

	var bar_bg := make_box(Color(0.05, 0.055, 0.09, 0.95), COL_BORDER_DIM, 1, 5, 2)
	var bar_fg := make_box(COL_HP, Color(1.0, 0.55, 0.45, 0.45), 1, 5, 2)
	t.set_stylebox("background", "ProgressBar", bar_bg)
	t.set_stylebox("fill", "ProgressBar", bar_fg)

	return t


static func make_box(bg: Color, border: Color, border_w: int = 2, radius: int = 8, pad: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(float(pad))
	sb.shadow_size = 5
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.38)
	sb.shadow_offset = Vector2(0.0, 2.0)
	return sb


static func make_gradient_header(title_text: String, left_col: Color, right_col: Color, text_col: Color = COL_GOLD) -> PanelContainer:
	var wrap := PanelContainer.new()
	wrap.add_theme_stylebox_override("panel", make_box(left_col, text_col.darkened(0.15), 2, 8, 6))

	var bg_tex := TextureRect.new()
	bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gt := GradientTexture2D.new()
	var grad := Gradient.new()
	grad.colors = PackedColorArray([left_col, right_col])
	gt.gradient = grad
	gt.fill_from = Vector2(0.0, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128
	gt.height = 16
	bg_tex.texture = gt
	wrap.add_child(bg_tex)

	var lbl := Label.new()
	lbl.text = title_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", fs(20))
	lbl.add_theme_color_override("font_color", text_col)
	lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.06, 0.95))
	lbl.add_theme_constant_override("outline_size", 4)
	wrap.add_child(lbl)
	return wrap


static func style_progress_bar(bar: ProgressBar, fill_color: Color) -> void:
	bar.add_theme_stylebox_override("background", make_box(Color(0.045, 0.05, 0.085, 0.94), COL_BORDER_DIM, 1, 5, 1))
	bar.add_theme_stylebox_override("fill", make_box(fill_color, fill_color.lightened(0.28), 1, 5, 1))
	bar.show_percentage = false
