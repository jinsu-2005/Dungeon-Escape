@tool
extends SceneTree

# Multi-Platform Icon & Store Visual Asset Generator for Dungeon Mode: The Escape
# Generates properly framed PNG sets for:
# - Godot runtime icon + dark custom Boot Splash (replaces default Godot splash)
# - Windows .ico source sizes (16..256)
# - macOS .icns source sizes (16..1024, proper Big Sur+ squircle safe padding)
# - Linux freedesktop PNG sizes (48, 128, 256, 512)
# - Android Adaptive Icons (foreground strictly inside 66% safe zone, full-bleed background, monochrome, legacy 192)
# - Microsoft Store / MSIX full visual asset matrix (packaging/msix/Assets/)
#
# Run via: Godot_v4.8-stable_win64_console.exe --headless --path "d:\dungeon game" --script res://tools/build_platform_icons.gd

const MASTER_SRC := "res://packaging/icon_sources/master_icon_source.jpg"
const ANDROID_BG_SRC := "res://packaging/icon_sources/android_bg_source.jpg"
const APP_OUT := "res://assets/icons/app"
const MSIX_OUT := "res://packaging/msix/Assets"
const LINUX_OUT := "res://packaging/linux/icons"
const TMP_PACK := "res://assets/icons/app/_pack_tmp"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(APP_OUT))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MSIX_OUT))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(LINUX_OUT))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TMP_PACK))

	var master := Image.new()
	if master.load(ProjectSettings.globalize_path(MASTER_SRC)) != OK:
		push_error("[Icons] Missing master icon source: " + MASTER_SRC)
		quit(1)
		return
	master.convert(Image.FORMAT_RGBA8)

	var android_bg := Image.new()
	if android_bg.load(ProjectSettings.globalize_path(ANDROID_BG_SRC)) != OK:
		push_error("[Icons] Missing Android BG source: " + ANDROID_BG_SRC)
		quit(1)
		return
	android_bg.convert(Image.FORMAT_RGBA8)

	# 1. Crop a punchy, balanced hero square focused on the archway + torches + cyan gem + golden sword
	var mw := master.get_width()
	var mh := master.get_height()
	var crop_size := int(round(minf(mw, mh) * 0.86))
	var crop_x := int(round((mw - crop_size) * 0.5))
	var crop_y := int(round((mh - crop_size) * 0.5 + mh * 0.02))
	crop_y = clampi(crop_y, 0, mh - crop_size)
	var hero_sq := master.get_region(Rect2i(crop_x, crop_y, crop_size, crop_size))
	hero_sq.resize(1024, 1024, Image.INTERPOLATE_LANCZOS)

	# Full-bleed master square (1024 & 512)
	hero_sq.save_png(APP_OUT + "/master_icon_1024.png")
	var runtime_512 := _resized(hero_sq, 512, 512)
	runtime_512.save_png(APP_OUT + "/app_icon_512.png")

	# 2. Windows ICO PNG frames (crisp rounded-corner desktop icon with subtle gold rim)
	var win_master := _make_rounded_icon(hero_sq, 1024, 0.96, 0.19, true)
	for sz: int in [16, 24, 32, 48, 64, 128, 256]:
		var img := _resized(win_master, sz, sz)
		img.save_png("%s/win_%d.png" % [TMP_PACK, sz])

	# 3. macOS ICNS PNG frames (Apple HIG squircle padding ~82.4% inside transparent canvas)
	var mac_master := _make_rounded_icon(hero_sq, 1024, 0.83, 0.225, true)
	for sz: int in [16, 32, 64, 128, 256, 512, 1024]:
		var img := _resized(mac_master, sz, sz)
		img.save_png("%s/mac_%d.png" % [TMP_PACK, sz])

	# 4. Linux freedesktop PNG icons
	for sz: int in [48, 128, 256, 512]:
		var img := _resized(win_master, sz, sz)
		img.save_png("%s/dungeon_mode_%d.png" % [LINUX_OUT, sz])

	# 5. Android Adaptive Icons (fixes over-expansion by framing emblem strictly inside the 66% safe zone!)
	var bg_432 := _resized(android_bg, 432, 432)
	bg_432.save_png(APP_OUT + "/android_background_432.png")

	var fg_432 := _make_android_adaptive_foreground(hero_sq, 432)
	fg_432.save_png(APP_OUT + "/android_foreground_432.png")

	var mono_432 := _make_android_monochrome(hero_sq, 432)
	mono_432.save_png(APP_OUT + "/android_monochrome_432.png")

	# Legacy 192x192 Android launcher icon (cleanly composed BG + safe-zone FG so it never feels zoomed in)
	var legacy_192 := _composite_over(bg_432, fg_432)
	legacy_192.resize(192, 192, Image.INTERPOLATE_LANCZOS)
	legacy_192.save_png(APP_OUT + "/android_main_192.png")

	# Preview sheet showing Circle + Squircle Android masks so we can visually inspect!
	var preview := _make_android_preview(bg_432, fg_432)
	preview.save_png(TMP_PACK + "/android_safezone_preview.png")

	# 6. Custom Godot Boot Splash (1280x720 midnight backdrop + crisp glowing emblem — kills Godot robot splash!)
	var splash := _make_wide_banner(android_bg, win_master, 1280, 720, 320)
	splash.save_png(APP_OUT + "/boot_splash.png")

	# 7. Microsoft Store / MSIX Visual Asset Matrix
	_resized(hero_sq, 50, 50).save_png(MSIX_OUT + "/StoreLogo.png")
	_resized(hero_sq, 100, 100).save_png(MSIX_OUT + "/StoreLogo.scale-200.png")

	_resized(win_master, 44, 44).save_png(MSIX_OUT + "/Square44x44Logo.png")
	_resized(win_master, 88, 88).save_png(MSIX_OUT + "/Square44x44Logo.scale-200.png")
	_resized(win_master, 176, 176).save_png(MSIX_OUT + "/Square44x44Logo.scale-400.png")
	for tsz: int in [16, 24, 32, 48, 256]:
		var timg := _resized(win_master, tsz, tsz)
		timg.save_png("%s/Square44x44Logo.targetsize-%d.png" % [MSIX_OUT, tsz])
		timg.save_png("%s/Square44x44Logo.targetsize-%d_altform-unplated.png" % [MSIX_OUT, tsz])

	_resized(hero_sq, 150, 150).save_png(MSIX_OUT + "/Square150x150Logo.png")
	_resized(hero_sq, 300, 300).save_png(MSIX_OUT + "/Square150x150Logo.scale-200.png")

	_resized(hero_sq, 310, 310).save_png(MSIX_OUT + "/Square310x310Logo.png")
	_resized(hero_sq, 620, 620).save_png(MSIX_OUT + "/Square310x310Logo.scale-200.png")

	_make_wide_banner(android_bg, win_master, 310, 150, 118).save_png(MSIX_OUT + "/Wide310x150Logo.png")
	_make_wide_banner(android_bg, win_master, 620, 300, 236).save_png(MSIX_OUT + "/Wide310x150Logo.scale-200.png")

	_make_wide_banner(android_bg, win_master, 620, 300, 210).save_png(MSIX_OUT + "/SplashScreen.png")
	_make_wide_banner(android_bg, win_master, 1240, 600, 420).save_png(MSIX_OUT + "/SplashScreen.scale-200.png")

	print("[Icons] All platform PNGs generated cleanly.")
	quit(0)


func _resized(src: Image, w: int, h: int) -> Image:
	var c := src.duplicate() as Image
	c.resize(w, h, Image.INTERPOLATE_LANCZOS)
	return c


func _make_rounded_icon(src: Image, out_sz: int, scale_ratio: float, corner_ratio: float, gold_rim: bool) -> Image:
	var canvas := Image.create(out_sz, out_sz, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0, 0, 0, 0))
	var inner_sz := int(round(float(out_sz) * scale_ratio))
	var scaled := _resized(src, inner_sz, inner_sz)
	var ox := int((out_sz - inner_sz) / 2)
	var oy := int((out_sz - inner_sz) / 2)
	var half := float(inner_sz) * 0.5
	var rad := float(inner_sz) * corner_ratio
	var rim_w := maxf(2.0, float(inner_sz) * 0.022)

	for y in inner_sz:
		var py := absf((float(y) + 0.5) - half) - (half - rad)
		for x in inner_sz:
			var px := absf((float(x) + 0.5) - half) - (half - rad)
			var qx := maxf(px, 0.0)
			var qy := maxf(py, 0.0)
			var dist := sqrt(qx * qx + qy * qy) + minf(maxf(px, py), 0.0) - rad
			var alpha := clampf(0.5 - dist, 0.0, 1.0)
			if alpha <= 0.001:
				continue
			var col := scaled.get_pixel(x, y)
			if gold_rim and dist > -rim_w:
				var t := clampf((dist + rim_w) / rim_w, 0.0, 1.0)
				var rim_col := Color(0.95, 0.76, 0.34).lerp(Color(0.52, 0.36, 0.14), clampf(float(y) / float(inner_sz), 0.0, 1.0))
				col = col.lerp(rim_col, smoothstep(0.0, 0.7, t) * 0.85)
			col.a = alpha
			canvas.set_pixel(ox + x, oy + y, col)
	return canvas


func _make_android_adaptive_foreground(src: Image, sz: int) -> Image:
	# Strictly center artwork inside ~66% safe zone (286x286 inside 432x432) with soft radial feather
	# so it blends seamlessly over android_background_432.png and NEVER looks over-zoomed on any Android launcher!
	var out := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	var safe_sz := int(round(float(sz) * 0.67))
	var scaled := _resized(src, safe_sz, safe_sz)
	var ox := int((sz - safe_sz) / 2)
	var oy := int((sz - safe_sz) / 2)
	var c := float(safe_sz) * 0.5

	for y in safe_sz:
		var dy := (float(y) + 0.5 - c) / c
		for x in safe_sz:
			var dx := (float(x) + 0.5 - c) / c
			var r := sqrt(dx * dx + dy * dy)
			# Soft smooth fade between r=0.76 and r=1.00 so outer stone dissolves into adaptive BG
			var mask := 1.0 - smoothstep(0.76, 0.99, r)
			if mask <= 0.001:
				continue
			var col := scaled.get_pixel(x, y)
			col.a = mask
			out.set_pixel(ox + x, oy + y, col)
	return out


func _make_android_monochrome(src: Image, sz: int) -> Image:
	# High-contrast clean white silhouette of the glowing archway, cyan gem, torches & sword for Android 13+ themed icons
	var out := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	var safe_sz := int(round(float(sz) * 0.60))
	var scaled := _resized(src, safe_sz, safe_sz)
	var ox := int((sz - safe_sz) / 2)
	var oy := int((sz - safe_sz) / 2)
	var c := float(safe_sz) * 0.5

	for y in safe_sz:
		var dy := (float(y) + 0.5 - c) / c
		for x in safe_sz:
			var dx := (float(x) + 0.5 - c) / c
			var r := sqrt(dx * dx + dy * dy)
			if r > 0.96:
				continue
			var col := scaled.get_pixel(x, y)
			var lum := col.r * 0.299 + col.g * 0.587 + col.b * 0.114
			var sat := maxf(col.r, maxf(col.g, col.b)) - minf(col.r, minf(col.g, col.b))
			var energy := maxf(lum, sat * 0.92)
			var a := smoothstep(0.32, 0.58, energy) * (1.0 - smoothstep(0.82, 0.96, r))
			if a > 0.01:
				out.set_pixel(ox + x, oy + y, Color(1.0, 1.0, 1.0, a))
	return out


func _composite_over(bg: Image, fg: Image) -> Image:
	var out := bg.duplicate() as Image
	var w := out.get_width()
	var h := out.get_height()
	for y in h:
		for x in w:
			var f := fg.get_pixel(x, y)
			if f.a <= 0.001:
				continue
			var b := out.get_pixel(x, y)
			out.set_pixel(x, y, b.lerp(Color(f.r, f.g, f.b, 1.0), f.a))
	return out


func _make_android_preview(bg: Image, fg: Image) -> Image:
	var full := _composite_over(bg, fg)
	var p := Image.create(900, 460, false, Image.FORMAT_RGBA8)
	p.fill(Color(0.08, 0.09, 0.13, 1.0))
	var sz := 360
	var cropped := full.get_region(Rect2i(72, 72, 288, 288))
	cropped.resize(sz, sz, Image.INTERPOLATE_LANCZOS)
	# Left: Circle mask (Pixel/Android)
	var c := float(sz) * 0.5
	for y in sz:
		for x in sz:
			var d := Vector2(x + 0.5 - c, y + 0.5 - c).length()
			if d <= c - 1.0:
				p.set_pixel(50 + x, 50 + y, cropped.get_pixel(x, y))
	# Right: Squircle/Rounded-Square mask (Samsung/MIUI)
	var sq := _make_rounded_icon(cropped, sz, 1.0, 0.28, false)
	for y in sz:
		for x in sz:
			var col := sq.get_pixel(x, y)
			if col.a > 0.01:
				p.set_pixel(490 + x, 50 + y, Color(0.08, 0.09, 0.13).lerp(Color(col.r, col.g, col.b), col.a))
	return p


func _make_wide_banner(bg_src: Image, icon_src: Image, w: int, h: int, icon_sz: int) -> Image:
	# Center-crop atmospheric stone BG to aspect ratio, darken slightly for depth, then blend glowing icon in center
	var bg_w := bg_src.get_width()
	var bg_h := bg_src.get_height()
	var target_aspect := float(w) / float(h)
	var crop_h := int(round(float(bg_w) / target_aspect))
	crop_h = clampi(crop_h, 1, bg_h)
	var cy := int((bg_h - crop_h) / 2)
	var out := bg_src.get_region(Rect2i(0, cy, bg_w, crop_h))
	out.resize(w, h, Image.INTERPOLATE_LANCZOS)

	# Soft radial vignette so center icon pops cleanly
	var hw := float(w) * 0.5
	var hh := float(h) * 0.5
	for y in h:
		var ny := (float(y) - hh) / hh
		for x in w:
			var nx := (float(x) - hw) / hw
			var d := sqrt(nx * nx * 0.65 + ny * ny)
			var dark := lerpf(0.55, 0.22, clampf(d, 0.0, 1.0))
			var px := out.get_pixel(x, y)
			out.set_pixel(x, y, Color(px.r * dark, px.g * dark, px.b * dark * 1.15, 1.0))

	var emblem := _resized(icon_src, icon_sz, icon_sz)
	var ox := int((w - icon_sz) / 2)
	var oy := int((h - icon_sz) / 2)
	for y in icon_sz:
		for x in icon_sz:
			var f := emblem.get_pixel(x, y)
			if f.a <= 0.001:
				continue
			var b := out.get_pixel(ox + x, oy + y)
			out.set_pixel(ox + x, oy + y, b.lerp(Color(f.r, f.g, f.b, 1.0), f.a))
	return out
