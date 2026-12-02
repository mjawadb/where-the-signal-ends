class_name CampfireStageView
extends Control
## Visual & gauge kustom untuk Minigame Api Unggun & Bakar Ikan Hari ke-6.
## Menggambar kayu bakar, bara menyala, lidah api dinamis, percikan bara,
## tusuk ikan/jagung bakar, serta bar ritme (Tahap 1) / bar suhu (Tahap 2).

var stage: int = 1 # 1 = Kipas Bara (Ritme), 2 = Bakar Ikan (Jaga Suhu)
var fire_level: float = 0.0 # 0..1
var marker_pos: float = 0.5 # 0..1 (Stage 1 rhythm cursor / Stage 2 heat needle)
var sweet_center: float = 0.5
var sweet_green_half: float = 0.14
var sweet_gold_half: float = 0.055
var heat_danger_start: float = 0.74

var cook_progress: float = 0.0 # 0..1
var burn_level: float = 0.0 # 0..1
var cooking_fish: bool = true
var flash_color: Color = Color.TRANSPARENT
var flash_alpha: float = 0.0

var _anim_t: float = 0.0
var _sparks: Array[Vector3] = [] # (x_norm, y_norm, speed)


func _ready() -> void:
	custom_minimum_size = Vector2(680, 290)
	for i in range(18):
		_sparks.append(Vector3(randf_range(0.32, 0.68), randf_range(0.10, 0.62), randf_range(0.18, 0.44)))


func tick_visual(delta: float) -> void:
	_anim_t += delta
	if flash_alpha > 0.0:
		flash_alpha = maxf(0.0, flash_alpha - delta * 2.8)

	var spark_mult := 0.35 + fire_level * 1.15
	for i in range(_sparks.size()):
		var s: Vector3 = _sparks[i]
		s.y -= s.z * delta * spark_mult
		s.x += sin(_anim_t * 3.5 + float(i)) * 0.025 * delta
		if s.y < 0.06:
			s.y = 0.64
			s.x = randf_range(0.38, 0.62)
		_sparks[i] = s
	queue_redraw()


func trigger_flash(col: Color) -> void:
	flash_color = col
	flash_alpha = 0.55


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 10.0 or h <= 10.0:
		return

	# 1. Latar malam berbintang di bukit
	var scene_h := h - 76.0
	draw_rect(Rect2(0.0, 0.0, w, scene_h), Color(0.06, 0.09, 0.15))
	draw_rect(Rect2(0.0, scene_h * 0.72, w, scene_h * 0.28), Color(0.10, 0.16, 0.12))

	# Bintang malam kelap-kelip
	var star_pts: Array[Vector2] = [
		Vector2(0.08, 0.14), Vector2(0.18, 0.28), Vector2(0.29, 0.12),
		Vector2(0.71, 0.15), Vector2(0.84, 0.24), Vector2(0.92, 0.12),
		Vector2(0.12, 0.42), Vector2(0.86, 0.40)
	]
	for idx in range(star_pts.size()):
		var sp: Vector2 = star_pts[idx]
		var tw := 0.5 + 0.5 * sin(_anim_t * 2.6 + float(idx) * 1.4)
		draw_circle(Vector2(sp.x * w, sp.y * scene_h), 2.2, Color(0.98, 0.95, 0.76, 0.35 + tw * 0.55))

	var cx := w * 0.5
	var base_y := scene_h * 0.80

	# 2. Pendar cahaya hangat api di tanah
	var glow_intensity := clampf(fire_level if stage == 1 else (0.45 + marker_pos * 0.65), 0.12, 1.15)
	draw_circle(Vector2(cx, base_y - 16.0), 115.0 * glow_intensity, Color(1.0, 0.52, 0.12, 0.14 * glow_intensity))
	draw_circle(Vector2(cx, base_y - 14.0), 66.0 * glow_intensity, Color(1.0, 0.72, 0.22, 0.22 * glow_intensity))

	# 3. Batu melingkar & Kayu Bakar silang
	var stone_xs: Array[float] = [-64.0, -38.0, -12.0, 14.0, 40.0, 64.0]
	for bx: float in stone_xs:
		draw_circle(Vector2(cx + bx, base_y + 6.0), 11.0, Color(0.32, 0.34, 0.38))
		draw_circle(Vector2(cx + bx - 2.0, base_y + 3.0), 7.5, Color(0.42, 0.45, 0.50))

	draw_line(Vector2(cx - 56.0, base_y + 2.0), Vector2(cx + 46.0, base_y - 20.0), Color(0.42, 0.24, 0.12), 14.0)
	draw_line(Vector2(cx + 56.0, base_y + 2.0), Vector2(cx - 46.0, base_y - 20.0), Color(0.36, 0.20, 0.10), 14.0)
	draw_circle(Vector2(cx, base_y - 8.0), 22.0, Color(0.85, 0.24, 0.08, 0.55 + glow_intensity * 0.35))

	# 4. Lidah Api Dinamis (tumbuh besar sesuai fire_level / suhu)
	var flame_h := (24.0 + glow_intensity * 84.0) + sin(_anim_t * 14.0) * 6.0
	var flame_w := 24.0 + glow_intensity * 32.0
	var sway := sin(_anim_t * 9.5) * 7.0
	var outer_poly := PackedVector2Array([
		Vector2(cx - flame_w, base_y - 10.0),
		Vector2(cx - flame_w * 0.6, base_y - flame_h * 0.65),
		Vector2(cx + sway, base_y - flame_h),
		Vector2(cx + flame_w * 0.6, base_y - flame_h * 0.62),
		Vector2(cx + flame_w, base_y - 10.0),
	])
	draw_colored_polygon(outer_poly, Color(0.96, 0.34, 0.08, 0.92))

	var mid_poly := PackedVector2Array([
		Vector2(cx - flame_w * 0.66, base_y - 10.0),
		Vector2(cx - flame_w * 0.34, base_y - flame_h * 0.52),
		Vector2(cx - sway * 0.5, base_y - flame_h * 0.78),
		Vector2(cx + flame_w * 0.34, base_y - flame_h * 0.50),
		Vector2(cx + flame_w * 0.66, base_y - 10.0),
	])
	draw_colored_polygon(mid_poly, Color(1.0, 0.68, 0.14, 0.96))

	var core_poly := PackedVector2Array([
		Vector2(cx - flame_w * 0.36, base_y - 10.0),
		Vector2(cx + sway * 0.3, base_y - flame_h * 0.48),
		Vector2(cx + flame_w * 0.36, base_y - 10.0),
	])
	draw_colored_polygon(core_poly, Color(1.0, 0.96, 0.64, 0.98))

	# 5. Percikan Bara Melayang
	if glow_intensity > 0.25:
		for sp3 in _sparks:
			var p3: Vector3 = sp3
			draw_circle(Vector2(p3.x * w, p3.y * scene_h), 2.5, Color(1.0, 0.80, 0.28, 0.80))

	# 6. Di Tahap 2: Gambar Ikan Bakar / Jagung Bakar di atas panggangan!
	if stage == 2:
		var grill_y := base_y - 92.0 + sin(_anim_t * 4.0) * 2.5
		# Tiang penyangga kayu
		draw_line(Vector2(cx - 108.0, base_y + 10.0), Vector2(cx - 98.0, grill_y - 8.0), Color(0.46, 0.32, 0.18), 6.0)
		draw_line(Vector2(cx + 108.0, base_y + 10.0), Vector2(cx + 98.0, grill_y - 8.0), Color(0.46, 0.32, 0.18), 6.0)
		# Tusuk besi/bambu
		draw_line(Vector2(cx - 104.0, grill_y), Vector2(cx + 104.0, grill_y), Color(0.84, 0.78, 0.64), 4.0)

		# Warna kematangan: Mentah -> Cokelat Keemasan -> Gosong Hitam
		var raw_col := Color(0.68, 0.78, 0.86) if cooking_fish else Color(0.98, 0.90, 0.38)
		var cooked_col := Color(0.86, 0.54, 0.20) if cooking_fish else Color(0.92, 0.64, 0.16)
		var burnt_col := Color(0.16, 0.12, 0.10)
		var food_col := raw_col.lerp(cooked_col, cook_progress).lerp(burnt_col, burn_level * 0.90)

		if cooking_fish:
			# Siluet Ikan Danau
			var fish_body := PackedVector2Array([
				Vector2(cx - 48.0, grill_y),
				Vector2(cx - 20.0, grill_y - 20.0),
				Vector2(cx + 28.0, grill_y - 18.0),
				Vector2(cx + 46.0, grill_y),
				Vector2(cx + 28.0, grill_y + 18.0),
				Vector2(cx - 20.0, grill_y + 20.0),
			])
			draw_colored_polygon(fish_body, food_col)
			var tail := PackedVector2Array([
				Vector2(cx - 44.0, grill_y),
				Vector2(cx - 66.0, grill_y - 16.0),
				Vector2(cx - 66.0, grill_y + 16.0),
			])
			draw_colored_polygon(tail, food_col.darkened(0.12))
			draw_circle(Vector2(cx + 26.0, grill_y - 4.0), 3.5, Color(0.08, 0.08, 0.08))
		else:
			# Siluet Jagung Bakar
			draw_rect(Rect2(cx - 44.0, grill_y - 14.0, 88.0, 28.0), food_col)
			for kx in range(-32, 36, 14):
				draw_line(Vector2(cx + float(kx), grill_y - 12.0), Vector2(cx + float(kx), grill_y + 12.0), food_col.darkened(0.22), 2.0)

	# 7. Bar Interaktif di bagian bawah view
	var bar_y := scene_h + 18.0
	var bar_h := 38.0
	var pad := 18.0
	var bw := w - pad * 2.0

	if stage == 1:
		# Tahap 1: Bar Ritme Kipas (Merah / Kuning / Hijau / Emas)
		draw_rect(Rect2(pad, bar_y, bw, bar_h), Color(0.76, 0.20, 0.18))
		var y_min := clampf(sweet_center - sweet_green_half - 0.12, 0.0, 1.0)
		var y_max := clampf(sweet_center + sweet_green_half + 0.12, 0.0, 1.0)
		draw_rect(Rect2(pad + y_min * bw, bar_y, (y_max - y_min) * bw, bar_h), Color(0.92, 0.72, 0.18))

		var g_min := clampf(sweet_center - sweet_green_half, 0.0, 1.0)
		var g_max := clampf(sweet_center + sweet_green_half, 0.0, 1.0)
		draw_rect(Rect2(pad + g_min * bw, bar_y, (g_max - g_min) * bw, bar_h), Color(0.22, 0.78, 0.42))

		var p_min := clampf(sweet_center - sweet_gold_half, 0.0, 1.0)
		var p_max := clampf(sweet_center + sweet_gold_half, 0.0, 1.0)
		draw_rect(Rect2(pad + p_min * bw, bar_y, (p_max - p_min) * bw, bar_h), Color(1.0, 0.88, 0.24))
	else:
		# Tahap 2: Bar Suhu Panggangan (Dingin -> Matang Sempurna -> GOSONG!)
		var sweet_lo := sweet_center - sweet_green_half
		var sweet_hi := sweet_center + sweet_green_half
		draw_rect(Rect2(pad, bar_y, bw * sweet_lo, bar_h), Color(0.24, 0.36, 0.54))
		draw_rect(Rect2(pad + sweet_lo * bw, bar_y, (sweet_hi - sweet_lo) * bw, bar_h), Color(0.22, 0.78, 0.42))
		var gold_lo := sweet_center - sweet_gold_half
		var gold_hi := sweet_center + sweet_gold_half
		draw_rect(Rect2(pad + gold_lo * bw, bar_y, (gold_hi - gold_lo) * bw, bar_h), Color(1.0, 0.88, 0.24))
		draw_rect(Rect2(pad + sweet_hi * bw, bar_y, (heat_danger_start - sweet_hi) * bw, bar_h), Color(0.94, 0.64, 0.16))
		draw_rect(Rect2(pad + heat_danger_start * bw, bar_y, (1.0 - heat_danger_start) * bw, bar_h), Color(0.84, 0.18, 0.16))

	# Flash feedback
	if flash_alpha > 0.01:
		draw_rect(Rect2(pad, bar_y, bw, bar_h), Color(flash_color.r, flash_color.g, flash_color.b, flash_alpha))

	# Border bar & Jarum Marker
	draw_rect(Rect2(pad, bar_y, bw, bar_h), Color(0.95, 0.90, 0.78), false, 3.0)
	var mx := pad + clampf(marker_pos, 0.0, 1.0) * bw
	draw_rect(Rect2(mx - 6.0, bar_y - 5.0, 12.0, bar_h + 10.0), Color(0.08, 0.08, 0.10))
	draw_rect(Rect2(mx - 3.5, bar_y - 2.0, 7.0, bar_h + 4.0), Color.WHITE)
