@tool
extends SceneTree

# Procedural Original Seamless Dungeon Stone Slate PBR Generator
# Authored for Dungeon Mode: The Escape (100% original, replaces external Poly Haven textures).
# Run via: Godot_v4.8-stable_win64_console.exe --headless --path "d:\dungeon game" --script res://tools/generate_stone_pbr.gd

const TEX_SIZE := 1024
const OUT_DIR := "res://assets/textures/pbr"
const COLS := 4
const ROWS := 8


func _init() -> void:
	print("[StonePBR] Generating original %dx%d seamless stone slate PBR set..." % [TEX_SIZE, TEX_SIZE])
	var diff_img := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGB8)
	var rough_img := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGB8)
	var nor_img := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGB8)

	var noise_macro := FastNoiseLite.new()
	noise_macro.seed = 4819
	noise_macro.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_macro.frequency = 3.5
	noise_macro.fractal_octaves = 4
	noise_macro.fractal_lacunarity = 2.1
	noise_macro.fractal_gain = 0.52

	var noise_micro := FastNoiseLite.new()
	noise_micro.seed = 9137
	noise_micro.noise_type = FastNoiseLite.TYPE_CELLULAR
	noise_micro.frequency = 14.0
	noise_micro.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB

	var noise_grain := FastNoiseLite.new()
	noise_grain.seed = 7331
	noise_grain.noise_type = FastNoiseLite.TYPE_PERLIN
	noise_grain.frequency = 28.0
	noise_grain.fractal_octaves = 3

	# Precompute tileable 4D torus projection tables for seamless noise
	var cos_u := PackedFloat32Array()
	var sin_u := PackedFloat32Array()
	cos_u.resize(TEX_SIZE)
	sin_u.resize(TEX_SIZE)
	for i in TEX_SIZE:
		var ang := TAU * float(i) / float(TEX_SIZE)
		cos_u[i] = cos(ang)
		sin_u[i] = sin(ang)

	# Precompute per-brick deterministic properties (color shift, tilt, height offset, roughness offset)
	var brick_hue := PackedFloat32Array()
	var brick_val := PackedFloat32Array()
	var brick_h := PackedFloat32Array()
	var brick_r := PackedFloat32Array()
	var brick_tx := PackedFloat32Array()
	var brick_ty := PackedFloat32Array()
	var brick_count := COLS * ROWS
	brick_hue.resize(brick_count)
	brick_val.resize(brick_count)
	brick_h.resize(brick_count)
	brick_r.resize(brick_count)
	brick_tx.resize(brick_count)
	brick_ty.resize(brick_count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20270101
	for b in brick_count:
		brick_hue[b] = rng.randf_range(-0.04, 0.04)
		brick_val[b] = rng.randf_range(0.84, 1.14)
		brick_h[b] = rng.randf_range(0.68, 0.92)
		brick_r[b] = rng.randf_range(-0.08, 0.08)
		brick_tx[b] = rng.randf_range(-0.06, 0.06)
		brick_ty[b] = rng.randf_range(-0.06, 0.06)

	var height_buf := PackedFloat32Array()
	height_buf.resize(TEX_SIZE * TEX_SIZE)

	for y in TEX_SIZE:
		var v := float(y) / float(TEX_SIZE)
		var row_f := v * float(ROWS)
		var row := int(floorf(row_f)) % ROWS
		var fy: float = row_f - floorf(row_f)
		var stagger := 0.5 if (row % 2) == 1 else 0.0

		var cy := cos_u[y]
		var sy := sin_u[y]

		for x in TEX_SIZE:
			var u := float(x) / float(TEX_SIZE)
			var cx := cos_u[x]
			var sx := sin_u[x]

			# Tileable 3D sample coords via double-torus mapping
			var nx := cx * 0.48 + 0.5
			var ny := sx * 0.48 + cy * 0.28
			var nz := sy * 0.48 + 0.5

			var warp := noise_macro.get_noise_3d(nx * 2.2, ny * 2.2, nz * 2.2) * 0.016
			var col_f := fposmod(u * float(COLS) + stagger + warp, float(COLS))
			var col := int(floorf(col_f)) % COLS
			var fx: float = col_f - floorf(col_f)

			var bidx := row * COLS + col

			# Chiseled mortar grooves with beveled stone edges
			var edge_x := minf(fx, 1.0 - fx)
			var edge_y := minf(fy, 1.0 - fy)
			var mortar_w_x := 0.030
			var mortar_w_y := 0.055
			var bevel_x := smoothstep(mortar_w_x, mortar_w_x + 0.065, edge_x)
			var bevel_y := smoothstep(mortar_w_y, mortar_w_y + 0.115, edge_y)
			var stone_mask := bevel_x * bevel_y

			# Layered seamless rock detail
			var macro_n := noise_macro.get_noise_3d(nx * 3.0, ny * 3.0, nz * 3.0) * 0.5 + 0.5
			var chip_n := clampf(noise_micro.get_noise_3d(nx * 4.5, ny * 4.5, nz * 4.5) * 1.4, 0.0, 1.0)
			var grain_n := noise_grain.get_noise_3d(nx * 6.0, ny * 6.0, nz * 6.0) * 0.5 + 0.5

			# Slight chisel tilt across each slate block
			var tilt := (fx - 0.5) * brick_tx[bidx] + (fy - 0.5) * brick_ty[bidx]
			var stone_height := brick_h[bidx] + tilt + (macro_n - 0.5) * 0.16 + (chip_n - 0.5) * 0.07 + (grain_n - 0.5) * 0.045
			var mortar_height := 0.10 + grain_n * 0.08
			var h := clampf(lerpf(mortar_height, stone_height, stone_mask), 0.0, 1.0)
			height_buf[y * TEX_SIZE + x] = h

			# Albedo: cool weathered castle slate with subtle warm mineral flecks & dark recessed mortar
			var base_r := 0.45 + brick_hue[bidx] * 0.7
			var base_g := 0.46 + brick_hue[bidx] * 0.3
			var base_b := 0.50 - brick_hue[bidx] * 0.5
			var shade := brick_val[bidx] * (0.82 + macro_n * 0.24 + (grain_n - 0.5) * 0.10)
			# Subtle edge highlight on beveled rims
			var rim := clampf((1.0 - stone_mask) * stone_mask * 3.2, 0.0, 0.35)
			var sr := clampf(base_r * shade + rim * 0.10, 0.0, 1.0)
			var sg := clampf(base_g * shade + rim * 0.10, 0.0, 1.0)
			var sb := clampf(base_b * shade + rim * 0.11, 0.0, 1.0)

			var mr := 0.16 + grain_n * 0.06
			var mg := 0.165 + grain_n * 0.06
			var mb := 0.185 + grain_n * 0.065

			var col_out := Color(
				lerpf(mr, sr, stone_mask),
				lerpf(mg, sg, stone_mask),
				lerpf(mb, sb, stone_mask)
			)
			diff_img.set_pixel(x, y, col_out)

			# Roughness: smoother worn slate centers, gritty rough mortar & pits
			var stone_rough := clampf(0.60 + brick_r[bidx] + (1.0 - macro_n) * 0.18 + (grain_n - 0.5) * 0.12, 0.38, 0.92)
			var rough_val := lerpf(0.95, stone_rough, stone_mask)
			rough_img.set_pixel(x, y, Color(rough_val, rough_val, rough_val))

	# Sobel filter with wrapping for seamless tangent-space normal map
	var strength := 5.8
	for y in TEX_SIZE:
		var ym := (y - 1 + TEX_SIZE) % TEX_SIZE
		var yp := (y + 1) % TEX_SIZE
		for x in TEX_SIZE:
			var xm := (x - 1 + TEX_SIZE) % TEX_SIZE
			var xp := (x + 1) % TEX_SIZE

			var tl := height_buf[ym * TEX_SIZE + xm]
			var t := height_buf[ym * TEX_SIZE + x]
			var tr := height_buf[ym * TEX_SIZE + xp]
			var l := height_buf[y * TEX_SIZE + xm]
			var r := height_buf[y * TEX_SIZE + xp]
			var bl := height_buf[yp * TEX_SIZE + xm]
			var b := height_buf[yp * TEX_SIZE + x]
			var br := height_buf[yp * TEX_SIZE + xp]

			var dx := (tr + 2.0 * r + br) - (tl + 2.0 * l + bl)
			var dy := (bl + 2.0 * b + br) - (tl + 2.0 * t + tr)
			var n := Vector3(-dx * strength, -dy * strength, 1.0).normalized()
			nor_img.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var diff_path := OUT_DIR + "/original_stone_diff.png"
	var nor_path := OUT_DIR + "/original_stone_nor.png"
	var rough_path := OUT_DIR + "/original_stone_rough.png"
	diff_img.save_png(diff_path)
	nor_img.save_png(nor_path)
	rough_img.save_png(rough_path)
	print("[StonePBR] Saved: ", diff_path, ", ", nor_path, ", ", rough_path)
	quit(0)
