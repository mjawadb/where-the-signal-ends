class_name TimingTrackView
extends Control
## Menggambar bar timing multi-zona (Merah - Kuning - Hijau - Emas - Hijau - Kuning - Merah)
## beserta garis pembatas tajam dan jarum penanda kontras tinggi.

const COL_RED := Color(0.84, 0.24, 0.22)
const COL_RED_DARK := Color(0.72, 0.18, 0.17)
const COL_YELLOW := Color(0.96, 0.78, 0.20)
const COL_GREEN := Color(0.24, 0.76, 0.40)
const COL_GOLD := Color(1.0, 0.95, 0.45)
const COL_INK := Color(0.10, 0.09, 0.09)

var model: TimingZoneModel
var flash_color: Color = Color(1, 1, 1, 0)
var flash_alpha: float = 0.0


func trigger_flash(col: Color) -> void:
	flash_color = col
	flash_alpha = 0.65
	queue_redraw()


func tick_visual(delta: float) -> void:
	if flash_alpha > 0.0:
		flash_alpha = maxf(0.0, flash_alpha - delta * 2.8)
	queue_redraw()


func _draw() -> void:
	if model == null:
		return

	var w := size.x
	var h := size.y
	var pad := 3.0
	var inner_w := w - pad * 2.0
	var inner_h := h - pad * 2.0

	# 1. Dasar Zona Merah (Bahaya / Gagal)
	draw_rect(Rect2(pad, pad, inner_w, inner_h), COL_RED)
	# Garis diagonal halus di zona merah biar langsung terbaca "zona bahaya"
	var step := 18.0
	var sx := -inner_h
	while sx < inner_w:
		var p1 := Vector2(pad + clampf(sx, 0.0, inner_w), pad + inner_h)
		var p2 := Vector2(pad + clampf(sx + inner_h * 0.55, 0.0, inner_w), pad)
		draw_line(p1, p2, COL_RED_DARK, 3.0)
		sx += step

	# 2. Zona Kuning (Lumayan / Hati-hati)
	var y_min := clampf(model.zone_center - model.yellow_half, 0.0, 1.0)
	var y_max := clampf(model.zone_center + model.yellow_half, 0.0, 1.0)
	draw_rect(Rect2(pad + y_min * inner_w, pad, (y_max - y_min) * inner_w, inner_h), COL_YELLOW)

	# 3. Zona Hijau (Bagus!)
	var g_min := clampf(model.zone_center - model.green_half, 0.0, 1.0)
	var g_max := clampf(model.zone_center + model.green_half, 0.0, 1.0)
	draw_rect(Rect2(pad + g_min * inner_w, pad, (g_max - g_min) * inner_w, inner_h), COL_GREEN)

	# 4. Zona Emas di Tengah (PERFECT!)
	var p_min := clampf(model.zone_center - model.gold_half, 0.0, 1.0)
	var p_max := clampf(model.zone_center + model.gold_half, 0.0, 1.0)
	draw_rect(Rect2(pad + p_min * inner_w, pad, (p_max - p_min) * inner_w, inner_h), COL_GOLD)

	# Garis batas tipis antar zona agar sangat jelas
	var boundaries: Array[float] = [y_min, y_max, g_min, g_max]
	for bx in boundaries:
		var gx: float = pad + bx * inner_w
		draw_line(Vector2(gx, pad), Vector2(gx, h - pad), Color(0.10, 0.10, 0.10, 0.45), 2.0)

	# Kilatan highlight atas kaca tipis
	draw_rect(Rect2(pad, pad, inner_w, inner_h * 0.24), Color(1.0, 1.0, 1.0, 0.18))

	# Flash feedback saat menekan tombol
	if flash_alpha > 0.01:
		draw_rect(Rect2(pad, pad, inner_w, inner_h), Color(flash_color.r, flash_color.g, flash_color.b, flash_alpha))

	# 5. Bingkai Luar Tegas (Outline Hitam Comic)
	draw_rect(Rect2(1.5, 1.5, w - 3.0, h - 3.0), COL_INK, false, 3.5)

	# 6. Jarum Penanda (High-Contrast White + Black Outline + Top Triangle Pointer)
	var cur_x := pad + clampf(model.cursor_pos, 0.0, 1.0) * inner_w
	var needle_w := 10.0
	var needle_col := Color(1.0, 0.45, 0.16) if model.burst_timer > 0.0 else Color.WHITE
	draw_rect(Rect2(cur_x - needle_w * 0.5 - 2.0, 0.0, needle_w + 4.0, h), COL_INK)
	draw_rect(Rect2(cur_x - needle_w * 0.5, 2.0, needle_w, h - 4.0), needle_col)
	var tri := PackedVector2Array([
		Vector2(cur_x - 8.0, 0.0),
		Vector2(cur_x + 8.0, 0.0),
		Vector2(cur_x, 9.0),
	])
	draw_colored_polygon(tri, COL_INK)
