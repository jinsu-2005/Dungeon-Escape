@tool
extends SceneTree

# Exports exact Microsoft Store Partner Center promotional art dimensions & web-ready copies
# Run with: godot --headless --path . --script res://tools/export_ms_store_art.gd -- <hero_src> <action_src> <poster_src>

const WEB_OUT := "res://docs/assets"
const STORE_OUT := "res://packaging/ms_store/promotional"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 3:
		push_error("Usage: -- <hero_src> <action_src> <poster_src>")
		quit(1)
		return

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(WEB_OUT))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(STORE_OUT))

	var hero := _load_img(args[0])
	var action := _load_img(args[1])
	var poster := _load_img(args[2])
	var icon := _load_img(ProjectSettings.globalize_path("res://assets/icons/app/master_icon_1024.png"))

	# Web assets (high quality JPEG for super fast page load)
	_fit_cover(hero, 1920, 1080).save_jpg(WEB_OUT + "/hero-banner.jpg", 0.90)
	_fit_cover(action, 1600, 900).save_jpg(WEB_OUT + "/action-showcase.jpg", 0.90)

	# Microsoft Store Partner Center exact promotional dimensions (PNG)
	_fit_cover(hero, 1920, 1080).save_png(STORE_OUT + "/1920x1080_Hero_Art.png")
	_fit_cover(action, 1920, 1080).save_png(STORE_OUT + "/1920x1080_Action_Showcase.png")
	_fit_cover(poster, 720, 1080).save_png(STORE_OUT + "/720x1080_Poster_Art.png")
	_fit_cover(icon, 1080, 1080).save_png(STORE_OUT + "/1080x1080_Box_Art.png")

	print("[MSStoreArt] Exported all web and Microsoft Store promotional images cleanly.")
	quit(0)


func _load_img(p: String) -> Image:
	var img := Image.new()
	if img.load(p) != OK:
		push_error("Failed to load image: " + p)
		quit(1)
	img.convert(Image.FORMAT_RGB8)
	return img


func _fit_cover(src: Image, target_w: int, target_h: int) -> Image:
	var sw := float(src.get_width())
	var sh := float(src.get_height())
	var target_ratio := float(target_w) / float(target_h)
	var src_ratio := sw / sh
	var crop := src.duplicate() as Image
	if src_ratio > target_ratio:
		var nw := int(round(sh * target_ratio))
		var ox := int((src.get_width() - nw) / 2)
		crop = src.get_region(Rect2i(ox, 0, nw, src.get_height()))
	elif src_ratio < target_ratio:
		var nh := int(round(sw / target_ratio))
		var oy := int((src.get_height() - nh) / 2)
		crop = src.get_region(Rect2i(0, oy, src.get_width(), nh))
	crop.resize(target_w, target_h, Image.INTERPOLATE_LANCZOS)
	return crop
