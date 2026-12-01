extends CanvasLayer
## Reusable Timing Bar Minigame — Menyeduh Teh Herbal, Memancing di Danau, Menyalakan Api Unggun.
## API: start_minigame(title: String, subtitle: String, rounds_needed: int, on_complete: Callable)

const INK := Color(0.10, 0.09, 0.09)
const PAPER := Color(0.97, 0.96, 0.92)
const GREEN := Color(0.28, 0.68, 0.40)
const TRACK_W := 440.0
const TRACK_H := 36.0

var _overlay: ColorRect
var _panel: PanelContainer
var _title_lbl: Label
var _sub_lbl: Label
var _progress_lbl: Label
var _status_lbl: Label
var _track_panel: Panel
var _zone_rect: ColorRect
var _cursor_rect: ColorRect
var _hit_btn: Button

var _active: bool = false
var _finishing: bool = false
var _cursor_pos: float = 0.0
var _cursor_dir: float = 1.0
var _speed: float = 1.25
var _zone_min: float = 0.34
var _zone_max: float = 0.66
var _hits: int = 0
var _rounds_needed: int = 3
var _callback: Callable = Callable()


func _ready() -> void:
	_build_ui()
	_overlay.visible = false


func start_minigame(title: String, subtitle: String, rounds_needed: int, on_complete: Callable) -> void:
	_title_lbl.text = title
	_sub_lbl.text = subtitle
	_rounds_needed = maxi(1, rounds_needed)
	_hits = 0
	_cursor_pos = 0.1
	_cursor_dir = 1.0
	_zone_min = 0.34
	_zone_max = 0.66
	_callback = on_complete
	_active = true
	_finishing = false
	_hit_btn.disabled = false
	_status_lbl.text = "Tekan tombol saat penanda berada di zona hijau!"
	_status_lbl.add_theme_color_override("font_color", Color(0.32, 0.30, 0.28))
	_update_progress()
	_update_visuals()
	GameManager.is_ui_locked = true
	_overlay.visible = true
	AudioManager.play_sfx("interact", -6.0, 0.04)


func _process(delta: float) -> void:
	if not _active or _finishing:
		return
	_cursor_pos += _cursor_dir * _speed * delta
	if _cursor_pos >= 1.0:
		_cursor_pos = 1.0
		_cursor_dir = -1.0
	elif _cursor_pos <= 0.0:
		_cursor_pos = 0.0
		_cursor_dir = 1.0
	_update_visuals()


func _unhandled_input(event: InputEvent) -> void:
	if not _active or _finishing:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_on_hit_pressed()


func _on_hit_pressed() -> void:
	if not _active or _finishing:
		return
	if _cursor_pos >= _zone_min and _cursor_pos <= _zone_max:
		_hits += 1
		AudioManager.play_sfx("pickup", -3.5, 0.06)
		_status_lbl.text = "Pas banget!"
		_status_lbl.add_theme_color_override("font_color", GREEN)
		_update_progress()
		if _hits >= _rounds_needed:
			_finishing = true
			_hit_btn.disabled = true
			_status_lbl.text = "Berhasil! Mantap!"
			await get_tree().create_timer(0.45).timeout
			_close_and_finish()
		else:
			if _hits % 2 == 1:
				_zone_min = 0.25
				_zone_max = 0.55
			else:
				_zone_min = 0.45
				_zone_max = 0.75
			_update_visuals()
	else:
		AudioManager.play_sfx("ui_click", -5.0, 0.05)
		_status_lbl.text = "Kurang pas, coba lagi!"
		_status_lbl.add_theme_color_override("font_color", Color(0.84, 0.28, 0.24))
		var orig := _track_panel.position.x
		var tw := create_tween()
		tw.tween_property(_track_panel, "position:x", orig + 7.0, 0.04)
		tw.tween_property(_track_panel, "position:x", orig - 7.0, 0.04)
		tw.tween_property(_track_panel, "position:x", orig, 0.04)


func _close_and_finish() -> void:
	_active = false
	_finishing = false
	_overlay.visible = false
	GameManager.is_ui_locked = false
	var cb := _callback
	_callback = Callable()
	if cb.is_valid():
		cb.call()


func _update_progress() -> void:
	_progress_lbl.text = "Berhasil: %d / %d" % [_hits, _rounds_needed]


func _update_visuals() -> void:
	_zone_rect.position.x = _zone_min * TRACK_W
	_zone_rect.size.x = (_zone_max - _zone_min) * TRACK_W
	var cur_w := _cursor_rect.size.x
	_cursor_rect.position.x = clampf(_cursor_pos * (TRACK_W - cur_w), 0.0, TRACK_W - cur_w)


func _build_ui() -> void:
	_overlay = ColorRect.new()
	_overlay.color = Color(0.06, 0.08, 0.07, 0.55)
	add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(520, 260)
	var ps := StyleBoxFlat.new()
	ps.bg_color = PAPER
	ps.border_color = INK
	ps.set_border_width_all(4)
	ps.set_corner_radius_all(14)
	ps.content_margin_left = 26
	ps.content_margin_right = 26
	ps.content_margin_top = 20
	ps.content_margin_bottom = 20
	_panel.add_theme_stylebox_override("panel", ps)
	center.add_child(_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_panel.add_child(v)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.add_theme_color_override("font_color", INK)
	v.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.add_theme_font_size_override("font_size", 13)
	_sub_lbl.add_theme_color_override("font_color", Color(0.35, 0.34, 0.32))
	v.add_child(_sub_lbl)

	_progress_lbl = Label.new()
	_progress_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_progress_lbl.add_theme_font_size_override("font_size", 15)
	_progress_lbl.add_theme_color_override("font_color", Color(0.20, 0.42, 0.62))
	v.add_child(_progress_lbl)

	var track_wrap := CenterContainer.new()
	v.add_child(track_wrap)

	_track_panel = Panel.new()
	_track_panel.custom_minimum_size = Vector2(TRACK_W, TRACK_H)
	_track_panel.clip_contents = true
	var ts := StyleBoxFlat.new()
	ts.bg_color = Color(0.84, 0.82, 0.77)
	ts.border_color = INK
	ts.set_border_width_all(3)
	ts.set_corner_radius_all(10)
	_track_panel.add_theme_stylebox_override("panel", ts)
	track_wrap.add_child(_track_panel)

	_zone_rect = ColorRect.new()
	_zone_rect.color = Color(0.34, 0.78, 0.44)
	_zone_rect.position = Vector2(0.34 * TRACK_W, 3)
	_zone_rect.size = Vector2(0.32 * TRACK_W, TRACK_H - 6)
	_track_panel.add_child(_zone_rect)

	_cursor_rect = ColorRect.new()
	_cursor_rect.color = Color(0.98, 0.65, 0.14)
	_cursor_rect.position = Vector2(0, 2)
	_cursor_rect.size = Vector2(14, TRACK_H - 4)
	_track_panel.add_child(_cursor_rect)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 14)
	v.add_child(_status_lbl)

	_hit_btn = Button.new()
	_hit_btn.text = "TEKAN SEKARANG! [Spasi / E]"
	_hit_btn.custom_minimum_size = Vector2(280, 44)
	_hit_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var bs := StyleBoxFlat.new()
	bs.bg_color = GREEN
	bs.border_color = INK
	bs.set_border_width_all(3)
	bs.set_corner_radius_all(10)
	_hit_btn.add_theme_stylebox_override("normal", bs)
	var bh := bs.duplicate() as StyleBoxFlat
	bh.bg_color = GREEN.lightened(0.12)
	_hit_btn.add_theme_stylebox_override("hover", bh)
	_hit_btn.add_theme_color_override("font_color", Color.WHITE)
	_hit_btn.add_theme_font_size_override("font_size", 15)
	_hit_btn.pressed.connect(_on_hit_pressed)
	v.add_child(_hit_btn)
