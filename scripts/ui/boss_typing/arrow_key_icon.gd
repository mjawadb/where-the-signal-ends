class_name ArrowKeyIcon
extends Control
## Ikon panah keyboard vektor murni (UP / DOWN / LEFT / RIGHT) agar langsung dikenali
## sebagai tombol panah keyboard (bukan singkatan LT/RT seperti stik gamepad!).

var direction: String = "UP"
var icon_color: Color = Color(0.10, 0.10, 0.12)


func set_color(col: Color) -> void:
	icon_color = col
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var s := minf(size.x, size.y) * 0.34
	var pts: PackedVector2Array = []
	match direction:
		"UP":
			pts = PackedVector2Array([
				c + Vector2(0.0, -s),
				c + Vector2(s, s * 0.15),
				c + Vector2(s * 0.38, s * 0.15),
				c + Vector2(s * 0.38, s),
				c + Vector2(-s * 0.38, s),
				c + Vector2(-s * 0.38, s * 0.15),
				c + Vector2(-s, s * 0.15),
			])
		"DOWN":
			pts = PackedVector2Array([
				c + Vector2(0.0, s),
				c + Vector2(s, -s * 0.15),
				c + Vector2(s * 0.38, -s * 0.15),
				c + Vector2(s * 0.38, -s),
				c + Vector2(-s * 0.38, -s),
				c + Vector2(-s * 0.38, -s * 0.15),
				c + Vector2(-s, -s * 0.15),
			])
		"LEFT":
			pts = PackedVector2Array([
				c + Vector2(-s, 0.0),
				c + Vector2(-s * 0.15, -s),
				c + Vector2(-s * 0.15, -s * 0.38),
				c + Vector2(s, -s * 0.38),
				c + Vector2(s, s * 0.38),
				c + Vector2(-s * 0.15, s * 0.38),
				c + Vector2(-s * 0.15, s),
			])
		"RIGHT":
			pts = PackedVector2Array([
				c + Vector2(s, 0.0),
				c + Vector2(s * 0.15, -s),
				c + Vector2(s * 0.15, -s * 0.38),
				c + Vector2(-s, -s * 0.38),
				c + Vector2(-s, s * 0.38),
				c + Vector2(s * 0.15, s * 0.38),
				c + Vector2(s * 0.15, s),
			])
	if pts.size() >= 3:
		draw_colored_polygon(pts, icon_color)
