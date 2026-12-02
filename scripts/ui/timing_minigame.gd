extends CanvasLayer
## Orkestrator UI Minigame Timing Presisi (Mancing, Perbaikan Van, dll.).
## Logika fisika & visual 4-zona (Merah-Kuning-Hijau-Emas) dipisah modular di scripts/ui/timing_minigame/.
## API tetap kompatibel: start_minigame(title: String, subtitle: String, rounds_needed: int, on_complete: Callable)

const INK := Color(0.10, 0.09, 0.09)
const PAPER := Color(0.97, 0.96, 0.92)
const GREEN := Color(0.24, 0.68, 0.38)
const TRACK_W := 470.0
const TRACK_H := 42.0

var _model := TimingZoneModel.new()
var _overlay: ColorRect
var _panel: PanelContainer
var _title_lbl: Label
var _sub_lbl: Label
var _stats_row_lbl: Label
var _catch_bar: ProgressBar
var _catch_fill: StyleBoxFlat
var _track_view: TimingTrackView
var _status_lbl: Label
var _hit_btn: Button

var _active: bool = false
var _finishing: bool = false
var _callback: Callable = Callable()


func _ready() -> void:
	_build_ui()
	_overlay.visible = false


func start_minigame(title: String, subtitle: String, rounds_needed: int, on_complete: Callable) -> void:
	_model.reset(rounds_needed)
	_title_lbl.text = title
	_sub_lbl.text = subtitle
	_callback = on_complete
	_active = true
	_finishing = false
	_hit_btn.disabled = false
	_status_lbl.text = "Bidik zona HIJAU / EMAS! Hindari zona MERAH!"
	_status_lbl.add_theme_color_override("font_color", Color(0.26, 0.24, 0.22))
	_refresh_hud()
	_track_view.queue_redraw()
	GameManager.is_ui_locked = true
	_overlay.visible = true
	AudioManager.play_sfx("interact", -6.0, 0.04)


func _process(delta: float) -> void:
	if not _active or _finishing:
		return
	var burst_started := _model.tick(delta)
	if burst_started:
		AudioManager.play_sfx("ui_click", -3.0, 0.15)
		_status_lbl.text = "!! TARIKAN MENDADAK! FOKUS !!"
		_status_lbl.add_theme_color_override("font_color", Color(0.88, 0.36, 0.10))
	_refresh_hud()
	_track_view.tick_visual(delta)


func _unhandled_input(event: InputEvent) -> void:
	if not _active or _finishing:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_on_hit_pressed()


func _on_hit_pressed() -> void:
	if not _active or _finishing:
		return
	var res := _model.evaluate_hit()
	var grade: String = res["grade"]
	_refresh_hud()

	match grade:
		"PERFECT":
			AudioManager.play_sfx("pickup", -1.5, 0.10)
			_track_view.trigger_flash(Color(1.0, 0.94, 0.35))
			_status_lbl.text = "SEMPURNA (EMAS)! +%d%%  (Streak x%d)" % [int(res["delta"]), _model.streak]
			_status_lbl.add_theme_color_override("font_color", Color(0.76, 0.54, 0.04))
		"GOOD":
			AudioManager.play_sfx("pickup", -3.5, 0.05)
			_track_view.trigger_flash(Color(0.26, 0.85, 0.44))
			_status_lbl.text = "BAGUS (HIJAU)! +%d%%" % int(res["delta"])
			_status_lbl.add_theme_color_override("font_color", GREEN)
		"OKAY":
			AudioManager.play_sfx("ui_click", -3.5, 0.06)
			_track_view.trigger_flash(Color(0.98, 0.80, 0.22))
			_status_lbl.text = "LUMAYAN (KUNING) +%d%% — Sedikit lagi ke tengah!" % int(res["delta"])
			_status_lbl.add_theme_color_override("font_color", Color(0.76, 0.52, 0.06))
		_:
			AudioManager.play_sfx("boss_notif", -4.0, 0.12)
			_track_view.trigger_flash(Color(0.95, 0.18, 0.18))
			_shake_track()
			if bool(res["reset_round"]):
				_status_lbl.text = "ZONA MERAH! Kesempatan habis — progres diulang, tetap tenang!"
			else:
				_status_lbl.text = "ZONA MERAH! Progres -22%% (Sisa kesempatan: %d)" % _model.lives
			_status_lbl.add_theme_color_override("font_color", Color(0.84, 0.18, 0.18))

	if bool(res["completed"]):
		_finishing = true
		_hit_btn.disabled = true
		_status_lbl.text = "BERHASIL 100%! MANTAP!"
		_status_lbl.add_theme_color_override("font_color", GREEN)
		await get_tree().create_timer(0.50).timeout
		_close_and_finish()


func _shake_track() -> void:
	var orig := _track_view.position.x
	var tw := create_tween()
	tw.tween_property(_track_view, "position:x", orig + 8.0, 0.04)
	tw.tween_property(_track_view, "position:x", orig - 8.0, 0.04)
	tw.tween_property(_track_view, "position:x", orig + 5.0, 0.03)
	tw.tween_property(_track_view, "position:x", orig, 0.03)


func _refresh_hud() -> void:
	var pct := int(round(_model.progress))
	_catch_bar.value = _model.progress
	if _model.progress >= 70.0:
		_catch_fill.bg_color = Color(0.22, 0.78, 0.42)
	elif _model.progress >= 35.0:
		_catch_fill.bg_color = Color(0.94, 0.72, 0.18)
	else:
		_catch_fill.bg_color = Color(0.28, 0.58, 0.86)

	var hearts := ""
	for i in range(_model.max_lives):
		hearts += "[O]" if i < _model.lives else "[X]"
	_stats_row_lbl.text = "Progres: %d%%   |   Kesempatan: %s   |   Streak: %d" % [pct, hearts, _model.streak]


func _close_and_finish() -> void:
	_active = false
	_finishing = false
	_overlay.visible = false
	GameManager.is_ui_locked = false
	var cb := _callback
	_callback = Callable()
	if cb.is_valid():
		cb.call()


func _build_ui() -> void:
	_overlay = ColorRect.new()
	_overlay.color = Color(0.06, 0.08, 0.07, 0.58)
	add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(548, 326)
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

	_stats_row_lbl = Label.new()
	_stats_row_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_row_lbl.add_theme_font_size_override("font_size", 14)
	_stats_row_lbl.add_theme_color_override("font_color", Color(0.18, 0.36, 0.56))
	v.add_child(_stats_row_lbl)

	# Bar Progres Keseluruhan (0..100%)
	_catch_bar = ProgressBar.new()
	_catch_bar.custom_minimum_size = Vector2(TRACK_W, 14)
	_catch_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_catch_bar.max_value = 100.0
	_catch_bar.value = 0.0
	_catch_bar.show_percentage = false
	var cbg := StyleBoxFlat.new()
	cbg.bg_color = Color(0.84, 0.82, 0.77)
	cbg.border_color = INK
	cbg.set_border_width_all(2)
	cbg.set_corner_radius_all(6)
	_catch_bar.add_theme_stylebox_override("background", cbg)
	_catch_fill = StyleBoxFlat.new()
	_catch_fill.bg_color = GREEN
	_catch_fill.set_corner_radius_all(5)
	_catch_bar.add_theme_stylebox_override("fill", _catch_fill)
	v.add_child(_catch_bar)

	# Track 4-Zona (Merah - Kuning - Hijau - Emas)
	var track_wrap := CenterContainer.new()
	v.add_child(track_wrap)

	_track_view = TimingTrackView.new()
	_track_view.model = _model
	_track_view.custom_minimum_size = Vector2(TRACK_W, TRACK_H)
	track_wrap.add_child(_track_view)

	# Legenda warna ringkas agar pemain langsung paham arti Merah/Kuning/Hijau/Emas
	var legend := HBoxContainer.new()
	legend.alignment = BoxContainer.ALIGNMENT_CENTER
	legend.add_theme_constant_override("separation", 14)
	v.add_child(legend)
	_add_legend_chip(legend, TimingTrackView.COL_RED, "Merah: Gagal")
	_add_legend_chip(legend, TimingTrackView.COL_YELLOW, "Kuning: Lumayan")
	_add_legend_chip(legend, TimingTrackView.COL_GREEN, "Hijau: Bagus")
	_add_legend_chip(legend, TimingTrackView.COL_GOLD, "Emas: Sempurna!")

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 14)
	v.add_child(_status_lbl)

	_hit_btn = Button.new()
	_hit_btn.text = "TEKAN SEKARANG! [Spasi / E]"
	_hit_btn.custom_minimum_size = Vector2(290, 44)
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


func _add_legend_chip(parent: HBoxContainer, col: Color, text_str: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	var box := ColorRect.new()
	box.custom_minimum_size = Vector2(12, 12)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.color = col
	row.add_child(box)
	var lbl := Label.new()
	lbl.text = text_str
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(0.28, 0.27, 0.25))
	row.add_child(lbl)
	parent.add_child(row)
