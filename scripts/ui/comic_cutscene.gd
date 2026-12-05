class_name ComicCutscene
extends CanvasLayer
## Sistem Cutscene Sinematik 35mm Filmstrip — Geser horizontal antar-frame dengan perforasi pita film.

signal finished

const LETTERBOX_H := 52.0
const FRAME_GAP := 36.0
const SPROCKET_W := 18.0
const SPROCKET_H := 11.0
const SPROCKET_STEP := 44.0

var _bg_backdrop: ColorRect
var _film_viewport: Control
var _film_strip: Control
var _frame_slots: Array[Dictionary] = []

var _bottom_scrim: TextureRect
var _top_letterbox: ColorRect
var _bottom_letterbox: ColorRect
var _top_sprockets: Control
var _bottom_sprockets: Control
var _frame_counter_label: Label
var _narration_label: Label
var _next_hint_label: Label
var _fade_curtain: ColorRect

var _can_advance: bool = false
var _advance_requested: bool = false
var _is_done: bool = false
var _instant_open: bool = false
var _vp_size: Vector2 = Vector2(1280.0, 720.0)


func _ready() -> void:
	layer = 48
	_vp_size = get_viewport().get_visible_rect().size
	if _vp_size.x <= 0.0 or _vp_size.y <= 0.0:
		_vp_size = Vector2(1280.0, 720.0)
	_build_ui()


## panels: Array of Dictionary -> [{"tag": "...", "text": "...", "texture": "res://..."}]
func play_sequence(panels: Array[Dictionary], keep_black_at_end: bool = true, instant_open: bool = false) -> void:
	if panels.is_empty():
		finished.emit()
		return

	_instant_open = instant_open
	GameManager.is_ui_locked = true

	_build_filmstrip_frames(panels)

	if _instant_open:
		_fade_curtain.color.a = 0.0
	else:
		_fade_curtain.color.a = 1.0
		var open_tw := create_tween()
		open_tw.tween_property(_fade_curtain, "color:a", 0.0, 0.70)
		await open_tw.finished

	_animate_letterbox_in()

	for i in range(panels.size()):
		await _show_panel(panels[i], i, panels.size())

	if keep_black_at_end:
		var end_tw := create_tween()
		end_tw.tween_property(_fade_curtain, "color:a", 1.0, 0.95).set_trans(Tween.TRANS_SINE)
		await end_tw.finished

	_is_done = true
	GameManager.is_ui_locked = false
	finished.emit()


func _build_filmstrip_frames(panels: Array[Dictionary]) -> void:
	for child in _film_strip.get_children():
		child.queue_free()
	_frame_slots.clear()

	var stride := _vp_size.x + FRAME_GAP
	_film_strip.position = Vector2.ZERO
	_film_strip.size = Vector2(stride * float(panels.size()), _vp_size.y)

	for i in range(panels.size()):
		var data := panels[i]
		var slot := Control.new()
		slot.position = Vector2(float(i) * stride, 0.0)
		slot.size = _vp_size
		slot.clip_contents = true
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_film_strip.add_child(slot)

		var tex_rect := TextureRect.new()
		tex_rect.position = Vector2.ZERO
		tex_rect.size = _vp_size
		tex_rect.pivot_offset = _vp_size * 0.5
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		slot.add_child(tex_rect)

		var fallback := Label.new()
		fallback.set_anchors_preset(Control.PRESET_CENTER)
		fallback.offset_left = -280
		fallback.offset_right = 280
		fallback.offset_top = -30
		fallback.offset_bottom = 30
		fallback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fallback.add_theme_font_size_override("font_size", 15)
		fallback.add_theme_color_override("font_color", Color(0.65, 0.70, 0.76, 0.85))
		slot.add_child(fallback)

		var path := str(data.get("texture", ""))
		if not path.is_empty() and ResourceLoader.exists(path):
			tex_rect.texture = load(path)
			fallback.visible = false
		else:
			tex_rect.texture = null
			fallback.visible = true
			fallback.text = "[Slot Gambar Adegan %d]\n%s" % [i + 1, path]

		# Bingkai tipis sisi kiri & kanan tiap seluloid
		var border_l := ColorRect.new()
		border_l.position = Vector2.ZERO
		border_l.size = Vector2(3.0, _vp_size.y)
		border_l.color = Color(0.14, 0.14, 0.16, 0.85)
		slot.add_child(border_l)

		var border_r := ColorRect.new()
		border_r.position = Vector2(_vp_size.x - 3.0, 0.0)
		border_r.size = Vector2(3.0, _vp_size.y)
		border_r.color = Color(0.14, 0.14, 0.16, 0.85)
		slot.add_child(border_r)

		_frame_slots.append({
			"slot": slot,
			"tex_rect": tex_rect
		})


func _animate_letterbox_in() -> void:
	var lb_tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	lb_tw.tween_property(_top_letterbox, "offset_top", 0.0, 0.65)
	lb_tw.tween_property(_top_letterbox, "offset_bottom", LETTERBOX_H, 0.65)
	lb_tw.tween_property(_bottom_letterbox, "offset_top", -LETTERBOX_H, 0.65)
	lb_tw.tween_property(_bottom_letterbox, "offset_bottom", 0.0, 0.65)
	lb_tw.tween_property(_film_viewport, "offset_top", LETTERBOX_H, 0.65)
	lb_tw.tween_property(_film_viewport, "offset_bottom", -LETTERBOX_H, 0.65)
	lb_tw.tween_property(_frame_counter_label, "modulate:a", 1.0, 0.45).set_delay(0.25)


func _unhandled_input(event: InputEvent) -> void:
	if _is_done or not _can_advance:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("interact") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		get_viewport().set_input_as_handled()
		_advance_requested = true


func _show_panel(data: Dictionary, index: int, total: int) -> void:
	_can_advance = false
	_advance_requested = false
	var is_first := (index == 0)
	var seamless_first := (is_first and _instant_open)

	var stride := _vp_size.x + FRAME_GAP
	var target_strip_x := -float(index) * stride
	var target_sprocket_x := -float(index) * 176.0

	var slot_info := _frame_slots[index]
	var tex_rect: TextureRect = slot_info["tex_rect"]
	tex_rect.pivot_offset = _vp_size * 0.5

	var start_scale := 1.0 if seamless_first else 1.03
	var end_scale := 1.06 if (index % 2 == 0) else 1.07
	tex_rect.scale = Vector2(start_scale, start_scale)

	_frame_counter_label.text = "35MM // %02dA / %02dA" % [index + 1, total]

	if not is_first:
		# Teks lama memudar sementara pita film bergeser ke frame berikutnya di kanan
		var out_txt := create_tween().set_parallel(true)
		out_txt.tween_property(_narration_label, "modulate:a", 0.0, 0.18)
		out_txt.tween_property(_next_hint_label, "modulate:a", 0.0, 0.15)
		await out_txt.finished

		AudioManager.play_sfx("ui_click", -8.0, 0.08)

		var slide_tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		slide_tw.tween_property(_film_strip, "position:x", target_strip_x, 0.62)
		slide_tw.tween_property(_top_sprockets, "position:x", target_sprocket_x, 0.62)
		slide_tw.tween_property(_bottom_sprockets, "position:x", target_sprocket_x, 0.62)
		await slide_tw.finished
	else:
		_film_strip.position.x = target_strip_x
		_top_sprockets.position.x = target_sprocket_x
		_bottom_sprockets.position.x = target_sprocket_x

	_narration_label.text = str(data.get("text", ""))
	_narration_label.visible_ratio = 0.0
	_narration_label.modulate.a = 1.0
	_next_hint_label.visible = false
	_next_hint_label.modulate.a = 1.0

	# Subtle slow push-in selama narasi dibaca
	var drift_tw := create_tween()
	drift_tw.tween_property(tex_rect, "scale", Vector2(end_scale, end_scale), 5.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	var text_len: int = _narration_label.text.length()
	var type_dur := clampf(float(text_len) * 0.020, 1.4, 3.4)
	var type_tw := create_tween()
	type_tw.tween_property(_narration_label, "visible_ratio", 1.0, type_dur)

	await get_tree().create_timer(0.25).timeout
	_can_advance = true

	while true:
		await get_tree().process_frame
		if _narration_label.visible_ratio >= 0.99 and not _next_hint_label.visible:
			_next_hint_label.visible = true
		if _advance_requested:
			_advance_requested = false
			if _narration_label.visible_ratio < 0.99:
				type_tw.kill()
				_narration_label.visible_ratio = 1.0
				_next_hint_label.visible = true
				await get_tree().create_timer(0.16).timeout
			else:
				break


func _populate_sprocket_holes(container: Control) -> void:
	# Buat deretan lubang perforasi film cukup panjang untuk seluruh geseran slide
	var total_w := _vp_size.x + 1600.0
	var count := int(total_w / SPROCKET_STEP) + 2
	var y_pos := (LETTERBOX_H - SPROCKET_H) * 0.5
	for i in range(count):
		var hole := ColorRect.new()
		hole.position = Vector2(float(i) * SPROCKET_STEP, y_pos)
		hole.size = Vector2(SPROCKET_W, SPROCKET_H)
		hole.color = Color(0.13, 0.13, 0.15, 0.92)
		hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
		container.add_child(hole)


func _build_ui() -> void:
	_bg_backdrop = ColorRect.new()
	_bg_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_backdrop.color = Color(0.02, 0.02, 0.03, 1.0)
	_bg_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_bg_backdrop)

	# Viewport area gambar filmstrip (menyusut vertikal saat letterbox masuk)
	_film_viewport = Control.new()
	_film_viewport.set_anchors_preset(Control.PRESET_FULL_RECT)
	_film_viewport.offset_top = 0.0
	_film_viewport.offset_bottom = 0.0
	_film_viewport.clip_contents = true
	_film_viewport.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_film_viewport)

	# Pita horizontal berisi seluruh frame berjejer ke kanan
	_film_strip = Control.new()
	_film_strip.position = Vector2.ZERO
	_film_strip.size = _vp_size
	_film_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_film_viewport.add_child(_film_strip)

	# Scrim gelap bawah agar subtitle selalu kontras di atas frame mana pun
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.0, 0.0, 0.0, 0.0), Color(0.015, 0.015, 0.025, 0.90)])
	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = grad
	grad_tex.fill_from = Vector2(0.5, 0.0)
	grad_tex.fill_to = Vector2(0.5, 1.0)

	_bottom_scrim = TextureRect.new()
	_bottom_scrim.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom_scrim.offset_top = -235
	_bottom_scrim.offset_bottom = 0
	_bottom_scrim.texture = grad_tex
	_bottom_scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bottom_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_film_viewport.add_child(_bottom_scrim)

	# Letterbox atas & bawah dengan lubang perforasi 35mm yang ikut bergeser
	_top_letterbox = ColorRect.new()
	_top_letterbox.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top_letterbox.offset_top = -LETTERBOX_H
	_top_letterbox.offset_bottom = 0.0
	_top_letterbox.color = Color(0.02, 0.02, 0.025, 1.0)
	_top_letterbox.clip_contents = true
	_top_letterbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_top_letterbox)

	_top_sprockets = Control.new()
	_top_sprockets.position = Vector2.ZERO
	_top_sprockets.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_letterbox.add_child(_top_sprockets)
	_populate_sprocket_holes(_top_sprockets)

	_bottom_letterbox = ColorRect.new()
	_bottom_letterbox.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom_letterbox.offset_top = 0.0
	_bottom_letterbox.offset_bottom = LETTERBOX_H
	_bottom_letterbox.color = Color(0.02, 0.02, 0.025, 1.0)
	_bottom_letterbox.clip_contents = true
	_bottom_letterbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bottom_letterbox)

	_bottom_sprockets = Control.new()
	_bottom_sprockets.position = Vector2.ZERO
	_bottom_sprockets.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_letterbox.add_child(_bottom_sprockets)
	_populate_sprocket_holes(_bottom_sprockets)

	# Kode frame seluloid kecil di pojok kiri atas
	_frame_counter_label = Label.new()
	_frame_counter_label.text = "35MM // 01A"
	_frame_counter_label.position = Vector2(28.0, LETTERBOX_H + 14.0)
	_frame_counter_label.modulate.a = 0.0
	_frame_counter_label.add_theme_font_size_override("font_size", 12)
	_frame_counter_label.add_theme_color_override("font_color", Color(0.96, 0.78, 0.28, 0.75))
	add_child(_frame_counter_label)

	_narration_label = Label.new()
	_narration_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_narration_label.offset_left = -460
	_narration_label.offset_right = 460
	_narration_label.offset_top = -152
	_narration_label.offset_bottom = -62
	_narration_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_narration_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_narration_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_narration_label.add_theme_font_size_override("font_size", 19)
	_narration_label.add_theme_color_override("font_color", Color(0.97, 0.96, 0.93, 1.0))
	_narration_label.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.05, 0.95))
	_narration_label.add_theme_constant_override("outline_size", 5)
	_narration_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	_narration_label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(_narration_label)

	_next_hint_label = Label.new()
	_next_hint_label.text = "[Klik / Spasi / E] Frame Berikutnya ▸"
	_next_hint_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_next_hint_label.offset_left = -290
	_next_hint_label.offset_right = -32
	_next_hint_label.offset_top = -34
	_next_hint_label.offset_bottom = -12
	_next_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_next_hint_label.add_theme_font_size_override("font_size", 12)
	_next_hint_label.add_theme_color_override("font_color", Color(0.92, 0.88, 0.78, 0.85))
	add_child(_next_hint_label)

	_fade_curtain = ColorRect.new()
	_fade_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_curtain.color = Color(0.02, 0.02, 0.03, 0.0)
	_fade_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_curtain)
