class_name QuestWaypointHUD
extends CanvasLayer
## Penunjuk arah quest selektif ala Assassin's Creed (hanya muncul untuk quest lokasi tertentu).
## Menampilkan berlian emas + panah arah + jarak (meter) di tepi layar saat target di luar layar,
## dan penanda melayang lembut di atas target saat sudah masuk layar.

var _world: Node3D
var _player: CharacterBody3D
var _cam: Camera3D
var _props: Dictionary = {}
var _drawer: Control

var _has_target: bool = false
var _target_world_pos: Vector3 = Vector3.ZERO
var _target_label: String = ""
var _target_dist: float = 0.0
var _pulse_time: float = 0.0
var _alpha: float = 0.0


func setup(p_world: Node3D, p_player: CharacterBody3D, p_cam: Camera3D, p_props: Dictionary) -> void:
	_world = p_world
	_player = p_player
	_cam = p_cam
	_props = p_props
	layer = 8
	_build_draw_layer()


func _build_draw_layer() -> void:
	var root := _WaypointCanvas.new()
	root.name = "WaypointCanvas"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.owner_hud = self
	add_child(root)
	_drawer = root


func _process(delta: float) -> void:
	_pulse_time += delta
	_resolve_active_waypoint()

	var should_show := _has_target and not _should_hide_ui()
	var target_a := 0.0
	if should_show:
		# Haluskan pudar saat pemain sudah sangat dekat (< 3.5m) supaya tidak menutupi prompt [E]
		target_a = clampf(inverse_lerp(2.4, 5.2, _target_dist), 0.0, 1.0)

	_alpha = lerpf(_alpha, target_a, clampf(10.0 * delta, 0.0, 1.0))
	if is_instance_valid(_drawer):
		_drawer.visible = _alpha > 0.02
		if _drawer.visible:
			_drawer.queue_redraw()


func _should_hide_ui() -> bool:
	if GameManager.is_ui_locked:
		return true
	if is_instance_valid(_world):
		var cabin := _world.get("_cabin_interior") as CabinInterior
		if cabin != null and cabin.is_inside_cabin():
			return true
		var pov := _world.get("_overlook_pov") as OverlookPOVController
		if pov != null and pov.is_active():
			return true
	return false


func _resolve_active_waypoint() -> void:
	_has_target = false
	if not is_instance_valid(_player):
		return

	var todo := GameManager.current_todo.to_lower()
	if todo.is_empty():
		return

	# Quest pencarian bebas / misteri sengaja TIDAK diberi panah agar eksplorasi tetap seru!
	if todo.contains("tukang bengkel") or todo.contains("berita kemalingan") or todo.contains("jamur bercahaya") or todo.contains("kayu bakar"):
		return

	var prop_id := ""
	var label := ""
	var y_off := 1.6

	if todo.contains("layang-layang") and _is_prop_active("quest_kite"):
		prop_id = "quest_kite"
		label = "Layang-Layang Bima"
		y_off = 1.45
	elif todo.contains("puncak hutan"):
		prop_id = "overlook"
		label = "Puncak Hutan Utara"
		y_off = 1.55
	elif todo.contains("dermaga danau"):
		prop_id = "lake_dock"
		label = "Dermaga Danau"
		y_off = 1.45
	elif todo.contains("gubuk hutan"):
		prop_id = "npc_bang_jaka"
		label = "Gubuk Hutan Utara"
		y_off = 1.85
	elif todo.contains("peti barang desa") and todo.contains("ambil"):
		prop_id = "stolen_crate"
		label = "Peti Barang Desa"
		y_off = 1.30
	elif todo.contains("kembalikan peti"):
		prop_id = "npc_pak_rt"
		label = "Pak RT / Pak Budi"
		y_off = 1.85
	elif todo.contains("pos ronda"):
		prop_id = "npc_pak_rt"
		label = "Pos Ronda Pak RT"
		y_off = 1.85
	elif todo.contains("api unggun") or todo.contains("seduh teh"):
		prop_id = "campfire"
		label = "Perapian Kabin"
		y_off = 1.35
	elif todo.contains("naik van") or todo.contains("van di selatan"):
		prop_id = "van"
		label = "Van Kepulangan"
		y_off = 2.15
	elif todo.contains("masuk kabin") or todo.contains("tidur di kabin") or todo.contains("istirahat di kabin"):
		prop_id = "cabin_sleep"
		label = "Kabin Bukit"
		y_off = 1.75

	if prop_id.is_empty() or not _props.has(prop_id):
		return
	var node := _props[prop_id] as Node3D
	if not is_instance_valid(node):
		return

	_has_target = true
	_target_world_pos = node.global_position + Vector3(0.0, y_off, 0.0)
	_target_label = label
	var flat_a := Vector2(_player.global_position.x, _player.global_position.z)
	var flat_b := Vector2(node.global_position.x, node.global_position.z)
	_target_dist = flat_a.distance_to(flat_b)


func _is_prop_active(prop_id: String) -> bool:
	if not _props.has(prop_id):
		return false
	var p := _props[prop_id] as Node3D
	return is_instance_valid(p) and p.visible


func draw_waypoint(canvas: Control) -> void:
	if not _has_target or _alpha <= 0.02 or not is_instance_valid(_cam):
		return

	var vp_size := canvas.get_viewport_rect().size
	if vp_size.x < 100.0 or vp_size.y < 100.0:
		return

	# Area aman layar (hindari kartu Raka kiri-atas, HP kanan, dan tombol Tas kiri-bawah)
	var min_x := 86.0
	var max_x := vp_size.x - 268.0
	var min_y := 136.0
	var max_y := vp_size.y - 84.0
	var safe_center := Vector2((min_x + max_x) * 0.5, (min_y + max_y) * 0.5)

	var behind := _cam.is_position_behind(_target_world_pos)
	var proj := _cam.unproject_position(_target_world_pos)

	var on_screen := (not behind) and proj.x >= min_x and proj.x <= max_x and proj.y >= min_y and proj.y <= max_y
	var draw_pos := proj
	var arrow_angle := PI * 0.5 # menunjuk ke bawah saat on-screen

	if not on_screen:
		var dir := proj - safe_center
		if behind:
			dir = -dir
		if dir.length_squared() < 0.001:
			dir = Vector2(0.0, -1.0)
		else:
			dir = dir.normalized()

		# Hitung perpotongan sinar dengan batas aman (safe rectangle)
		var half_w := (max_x - min_x) * 0.5
		var half_h := (max_y - min_y) * 0.5
		var scale_x := half_w / maxf(absf(dir.x), 0.0001)
		var scale_y := half_h / maxf(absf(dir.y), 0.0001)
		var t := minf(scale_x, scale_y)
		draw_pos = safe_center + dir * t
		arrow_angle = dir.angle()
	else:
		# Melayang lembut naik-turun di atas target
		draw_pos.y -= 18.0 + sin(_pulse_time * 3.6) * 4.5

	var a := _alpha
	var gold := Color(0.98, 0.80, 0.28, a)
	var gold_bright := Color(1.0, 0.94, 0.68, a)
	var ink := Color(0.11, 0.09, 0.07, a)
	var halo_a := (0.22 + sin(_pulse_time * 3.2) * 0.10) * a

	# Halo lembut berdenyut
	canvas.draw_circle(draw_pos, 22.0 + sin(_pulse_time * 3.2) * 2.5, Color(0.98, 0.82, 0.30, halo_a))

	# Berlian emas ala Assassin's Creed dengan outline tinta komik
	var r := 12.5
	var outer_pts := PackedVector2Array([
		draw_pos + Vector2(0.0, -r - 2.6),
		draw_pos + Vector2(r + 2.6, 0.0),
		draw_pos + Vector2(0.0, r + 2.6),
		draw_pos + Vector2(-r - 2.6, 0.0),
	])
	var inner_pts := PackedVector2Array([
		draw_pos + Vector2(0.0, -r),
		draw_pos + Vector2(r, 0.0),
		draw_pos + Vector2(0.0, r),
		draw_pos + Vector2(-r, 0.0),
	])
	var core_pts := PackedVector2Array([
		draw_pos + Vector2(0.0, -4.8),
		draw_pos + Vector2(4.8, 0.0),
		draw_pos + Vector2(0.0, 4.8),
		draw_pos + Vector2(-4.8, 0.0),
	])
	canvas.draw_colored_polygon(outer_pts, ink)
	canvas.draw_colored_polygon(inner_pts, gold)
	canvas.draw_colored_polygon(core_pts, gold_bright)

	# Panah penunjuk arah (mengelilingi berlian menuju arah target)
	var fwd := Vector2(cos(arrow_angle), sin(arrow_angle))
	var side := Vector2(-fwd.y, fwd.x)
	var tip := draw_pos + fwd * 27.5
	var base := draw_pos + fwd * 17.0
	var arrow_out := PackedVector2Array([
		tip + fwd * 2.5,
		base + side * 9.5 - fwd * 1.5,
		base - side * 9.5 - fwd * 1.5,
	])
	var arrow_in := PackedVector2Array([
		tip,
		base + side * 6.5,
		base - side * 6.5,
	])
	canvas.draw_colored_polygon(arrow_out, ink)
	canvas.draw_colored_polygon(arrow_in, gold_bright)

	# Pil teks nama lokasi + jarak meter yang bersih & mudah dibaca
	var font := canvas.get_theme_default_font()
	var font_size := 13
	var dist_int := maxi(1, int(round(_target_dist)))
	var label_text := "%s  |  %dm" % [_target_label, dist_int]
	var text_sz := font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var pad_x := 10.0
	var pad_y := 5.0
	var pill_w := text_sz.x + pad_x * 2.0
	var pill_h := text_sz.y + pad_y * 2.0

	var pill_pos := Vector2(draw_pos.x - pill_w * 0.5, draw_pos.y - r - pill_h - 14.0)
	if pill_pos.y < min_y - 24.0:
		pill_pos.y = draw_pos.y + r + 20.0
	pill_pos.x = clampf(pill_pos.x, min_x - 36.0, max_x - pill_w + 36.0)

	var pill_rect := Rect2(pill_pos, Vector2(pill_w, pill_h))
	var pill_sb := StyleBoxFlat.new()
	pill_sb.bg_color = Color(0.11, 0.13, 0.16, 0.86 * a)
	pill_sb.border_color = Color(0.97, 0.82, 0.34, 0.94 * a)
	pill_sb.set_border_width_all(2)
	pill_sb.set_corner_radius_all(9)
	canvas.draw_style_box(pill_sb, pill_rect)

	var text_pos := Vector2(pill_pos.x + pad_x, pill_pos.y + pad_y + font.get_ascent(font_size) - 1.0)
	canvas.draw_string(font, text_pos, label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.99, 0.96, 0.87, a))


class _WaypointCanvas extends Control:
	var owner_hud: QuestWaypointHUD

	func _draw() -> void:
		if is_instance_valid(owner_hud):
			owner_hud.draw_waypoint(self)
