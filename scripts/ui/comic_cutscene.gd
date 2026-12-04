class_name ComicCutscene
extends CanvasLayer
## Sistem Cutscene Sinematik Full-Frame dengan Letterbox & Subtitle untuk Day 1, Day 2, dan Ending.

signal finished

var _bg_backdrop: ColorRect
var _art_stage: Control
var _panel_texture_rect: TextureRect
var _fallback_art_label: Label
var _bottom_scrim: TextureRect
var _top_letterbox: ColorRect
var _bottom_letterbox: ColorRect
var _tag_label: Label
var _narration_label: Label
var _next_hint_label: Label
var _fade_curtain: ColorRect

var _can_advance: bool = false
var _advance_requested: bool = false
var _is_done: bool = false
var _instant_open: bool = false


func _ready() -> void:
	layer = 48
	_build_ui()


## panels: Array of Dictionary -> [{"tag": "...", "text": "...", "texture": "res://..."}]
## keep_black_at_end: true jika setelah cutscene mau lanjut ke layar hitam / transisi scene
## instant_open: true jika dipanggil langsung dari MainMenu tanpa kedip hitam di awal
func play_sequence(panels: Array[Dictionary], keep_black_at_end: bool = true, instant_open: bool = false) -> void:
	if panels.is_empty():
		finished.emit()
		return

	_instant_open = instant_open
	GameManager.is_ui_locked = true

	if _instant_open:
		_fade_curtain.color.a = 0.0
	else:
		_fade_curtain.color.a = 1.0
		var open_tw := create_tween()
		open_tw.tween_property(_fade_curtain, "color:a", 0.0, 0.70)
		await open_tw.finished

	for i in range(panels.size()):
		await _show_panel(panels[i], i, panels.size())

	if keep_black_at_end:
		var end_tw := create_tween()
		end_tw.tween_property(_fade_curtain, "color:a", 1.0, 0.95).set_trans(Tween.TRANS_SINE)
		await end_tw.finished

	_is_done = true
	GameManager.is_ui_locked = false
	finished.emit()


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

	if not is_first:
		var out_tw := create_tween().set_parallel(true)
		out_tw.tween_property(_art_stage, "modulate:a", 0.0, 0.35)
		out_tw.tween_property(_narration_label, "modulate:a", 0.0, 0.25)
		out_tw.tween_property(_tag_label, "modulate:a", 0.0, 0.25)
		out_tw.tween_property(_next_hint_label, "modulate:a", 0.0, 0.20)
		await out_tw.finished

	_apply_panel_texture(str(data.get("texture", "")), index + 1)

	_tag_label.text = "%s  •  %d/%d" % [str(data.get("tag", "")), index + 1, total]
	_narration_label.text = str(data.get("text", ""))
	_narration_label.visible_ratio = 0.0
	_next_hint_label.visible = false

	var vp_size := get_viewport().get_visible_rect().size
	_panel_texture_rect.pivot_offset = vp_size * 0.5

	# Jika seamless dari MainMenu, mulai dari skala 1.0 agar menyambung mulus tanpa lompat
	var start_scale := 1.0 if seamless_first else (1.08 if (index % 2 == 0) else 1.02)
	var end_scale := 1.06 if seamless_first else (1.01 if (index % 2 == 0) else 1.08)
	_panel_texture_rect.scale = Vector2(start_scale, start_scale)

	_tag_label.modulate.a = 1.0
	_narration_label.modulate.a = 1.0
	_next_hint_label.modulate.a = 1.0

	var in_tw := create_tween().set_parallel(true)
	if seamless_first:
		_art_stage.modulate.a = 1.0
	else:
		_art_stage.modulate.a = 0.0
		in_tw.tween_property(_art_stage, "modulate:a", 1.0, 0.50).set_trans(Tween.TRANS_SINE)

	in_tw.tween_property(_panel_texture_rect, "scale", Vector2(end_scale, end_scale), 5.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	var text_len: int = _narration_label.text.length()
	var type_dur := clampf(float(text_len) * 0.020, 1.4, 3.4)
	var type_tw := create_tween()
	type_tw.tween_property(_narration_label, "visible_ratio", 1.0, type_dur)

	await get_tree().create_timer(0.30).timeout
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


func _apply_panel_texture(path: String, panel_num: int) -> void:
	if not path.is_empty() and ResourceLoader.exists(path):
		_panel_texture_rect.texture = load(path)
		_fallback_art_label.visible = false
	else:
		_panel_texture_rect.texture = null
		_fallback_art_label.visible = true
		_fallback_art_label.text = "[Slot Gambar Adegan %d]\n%s" % [panel_num, path]


func _build_ui() -> void:
	_bg_backdrop = ColorRect.new()
	_bg_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_backdrop.color = Color(0.03, 0.03, 0.04, 1.0)
	_bg_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_bg_backdrop)

	_art_stage = Control.new()
	_art_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_art_stage.offset_top = 46
	_art_stage.offset_bottom = -46
	_art_stage.clip_contents = true
	_art_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art_stage)

	_panel_texture_rect = TextureRect.new()
	_panel_texture_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel_texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_panel_texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art_stage.add_child(_panel_texture_rect)

	_fallback_art_label = Label.new()
	_fallback_art_label.set_anchors_preset(Control.PRESET_CENTER)
	_fallback_art_label.offset_left = -280
	_fallback_art_label.offset_right = 280
	_fallback_art_label.offset_top = -30
	_fallback_art_label.offset_bottom = 30
	_fallback_art_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fallback_art_label.add_theme_font_size_override("font_size", 15)
	_fallback_art_label.add_theme_color_override("font_color", Color(0.65, 0.70, 0.76, 0.85))
	_art_stage.add_child(_fallback_art_label)

	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.0, 0.0, 0.0, 0.0), Color(0.02, 0.02, 0.03, 0.88)])
	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = grad
	grad_tex.fill_from = Vector2(0.5, 0.0)
	grad_tex.fill_to = Vector2(0.5, 1.0)

	_bottom_scrim = TextureRect.new()
	_bottom_scrim.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom_scrim.offset_top = -230
	_bottom_scrim.offset_bottom = 0
	_bottom_scrim.texture = grad_tex
	_bottom_scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bottom_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art_stage.add_child(_bottom_scrim)

	_top_letterbox = ColorRect.new()
	_top_letterbox.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top_letterbox.offset_bottom = 46
	_top_letterbox.color = Color(0.02, 0.02, 0.03, 1.0)
	_top_letterbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_top_letterbox)

	_bottom_letterbox = ColorRect.new()
	_bottom_letterbox.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom_letterbox.offset_top = -46
	_bottom_letterbox.color = Color(0.02, 0.02, 0.03, 1.0)
	_bottom_letterbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bottom_letterbox)

	_tag_label = Label.new()
	_tag_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_tag_label.offset_left = 36
	_tag_label.offset_top = 13
	_tag_label.offset_right = 560
	_tag_label.offset_bottom = 35
	_tag_label.add_theme_font_size_override("font_size", 13)
	_tag_label.add_theme_color_override("font_color", Color(0.86, 0.78, 0.62, 0.85))
	add_child(_tag_label)

	_narration_label = Label.new()
	_narration_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_narration_label.offset_left = -460
	_narration_label.offset_right = 460
	_narration_label.offset_top = -148
	_narration_label.offset_bottom = -58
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
	_next_hint_label.text = "[Klik / Spasi / E] Lanjut ▸"
	_next_hint_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_next_hint_label.offset_left = -240
	_next_hint_label.offset_right = -36
	_next_hint_label.offset_top = -34
	_next_hint_label.offset_bottom = -12
	_next_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_next_hint_label.add_theme_font_size_override("font_size", 13)
	_next_hint_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.82, 0.78))
	add_child(_next_hint_label)

	_fade_curtain = ColorRect.new()
	_fade_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_curtain.color = Color(0.02, 0.02, 0.03, 0.0)
	_fade_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_curtain)
