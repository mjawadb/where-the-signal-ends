class_name CampfireMinigame
extends CanvasLayer
## Minigame 2-Tahap Hari ke-6: Nyalakan Api Unggun & Bakar Ikan/Jagung Bareng Warga!
## Tahap 1 (Kipas Bara): Tekan SPASI/Klik sesuai ritme zona Hijau/Emas sampai api 100% menyala.
## Tahap 2 (Bakar Ikan): Tahan/lepas SPASI agar suhu tetap di zona Matang Sempurna (jangan gosong!)
## Semakin sempurna masakannya, semakin besar bonus penurunan Stres (membantu kejar Good Ending <25%).

var _active: bool = false
var _stage: int = 1
var _stage_transition: bool = false
var _finished: bool = false

# State Tahap 1 (Kipas Bara)
var _fire_level: float = 0.0
var _rhythm_pos: float = 0.0
var _rhythm_dir: float = 1.0
var _rhythm_speed: float = 0.95

# State Tahap 2 (Bakar Ikan/Jagung)
var _heat: float = 0.35
var _cook_progress: float = 0.0
var _burn_level: float = 0.0
var _wind_gust: float = 0.0
var _wind_timer: float = 2.0
var _holding_fan: bool = false
var _using_fish: bool = false

var _on_complete: Callable = Callable()
var _rng := RandomNumberGenerator.new()

var _root: Control
var _title_lbl: Label
var _sub_lbl: Label
var _view: CampfireStageView
var _primary_lbl: Label
var _primary_bar: ProgressBar
var _primary_fill: StyleBoxFlat
var _burn_row: HBoxContainer
var _burn_lbl: Label
var _burn_bar: ProgressBar
var _feedback_lbl: Label
var _action_btn: Button
var _done_btn: Button


func _ready() -> void:
	layer = 58
	_rng.randomize()
	_build_ui()
	_root.visible = false


func start_minigame(on_complete: Callable) -> void:
	_on_complete = on_complete
	_active = true
	_stage = 1
	_stage_transition = false
	_finished = false

	_fire_level = 0.08
	_rhythm_pos = 0.15
	_rhythm_dir = 1.0
	_rhythm_speed = 0.92

	_heat = 0.32
	_cook_progress = 0.0
	_burn_level = 0.0
	_wind_gust = 0.0
	_wind_timer = 1.8
	_holding_fan = false

	_using_fish = GameManager.inventory.has("Ikan Segar Danau") or GameManager.total_fish_caught > 0

	_view.stage = 1
	_view.fire_level = _fire_level
	_view.marker_pos = _rhythm_pos
	_view.sweet_center = 0.50
	_view.sweet_green_half = 0.15
	_view.sweet_gold_half = 0.055
	_view.cooking_fish = _using_fish
	_view.cook_progress = 0.0
	_view.burn_level = 0.0

	_title_lbl.text = "TAHAP 1: NYALAKAN API UNGGUN (KIPAS BARA)"
	_sub_lbl.text = "Tekan [SPASI] atau Klik saat jarum di zona HIJAU / EMAS agar bara membesar!"
	_burn_row.visible = false
	_action_btn.visible = true
	_action_btn.text = "  KIPAS BARA SEKARANG! [SPASI]  "
	_done_btn.visible = false
	_feedback_lbl.text = "Kipas pelan sesuai ritme — hindari zona merah agar abu tidak beterbangan!"
	_feedback_lbl.add_theme_color_override("font_color", Color(0.96, 0.88, 0.56))
	_update_bars()

	GameManager.is_ui_locked = true
	_root.visible = true
	AudioManager.start_fire_loop(-15.0)


func _process(delta: float) -> void:
	if not _active:
		return

	_view.tick_visual(delta)
	if _stage_transition or _finished:
		return

	if _stage == 1:
		_tick_stage1(delta)
	else:
		_tick_stage2(delta)


func _tick_stage1(delta: float) -> void:
	_rhythm_pos += _rhythm_dir * _rhythm_speed * delta
	if _rhythm_pos >= 1.0:
		_rhythm_pos = 1.0
		_rhythm_dir = -1.0
	elif _rhythm_pos <= 0.0:
		_rhythm_pos = 0.0
		_rhythm_dir = 1.0

	# Bara perlahan meredup sedikit jika dibiarkan lama
	_fire_level = maxf(0.05, _fire_level - 0.025 * delta)
	_view.marker_pos = _rhythm_pos
	_view.fire_level = _fire_level
	_update_bars()


func _tick_stage2(delta: float) -> void:
	var pressing := _holding_fan or Input.is_key_pressed(KEY_SPACE) or Input.is_action_pressed("ui_accept")

	# Angin malam sesekali menghembus mengubah stabilitas suhu
	_wind_timer -= delta
	if _wind_timer <= 0.0:
		_wind_timer = _rng.randf_range(1.6, 3.0)
		_wind_gust = _rng.randf_range(-0.18, 0.22)
		if _wind_gust > 0.12:
			_feedback_lbl.text = "Angin malam kencang! Api mendadak membesar — lepas SPASI sebentar!"
			_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.66, 0.30))
		elif _wind_gust < -0.10:
			_feedback_lbl.text = "Angin sejuk berhembus! Tahan SPASI agar bara tetap hangat!"
			_feedback_lbl.add_theme_color_override("font_color", Color(0.62, 0.86, 1.0))

	if pressing:
		_heat += (0.58 + _wind_gust) * delta
	else:
		_heat -= (0.38 - _wind_gust) * delta
	_heat = clampf(_heat, 0.02, 0.99)

	# Evaluasi zona suhu
	var dist := absf(_heat - _view.sweet_center)
	if dist <= _view.sweet_gold_half:
		_cook_progress = minf(1.0, _cook_progress + 0.165 * delta)
		_feedback_lbl.text = "SEMPURNA! Harum bakaran bikin warga ngiler! Pertahankan suhu emas!"
		_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.32))
	elif dist <= _view.sweet_green_half:
		_cook_progress = minf(1.0, _cook_progress + 0.115 * delta)
		_feedback_lbl.text = "Mantap! Suhu pas di zona hijau — matang merata!"
		_feedback_lbl.add_theme_color_override("font_color", Color(0.42, 0.96, 0.56))
	elif _heat >= _view.heat_danger_start:
		_cook_progress = minf(1.0, _cook_progress + 0.06 * delta)
		_burn_level = minf(1.0, _burn_level + 0.28 * delta)
		_feedback_lbl.text = "AWAS GOSONG!! Api terlalu panas! Lepas SPASI sekarang!"
		_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.36, 0.30))
	elif _heat > _view.sweet_center + _view.sweet_green_half:
		_cook_progress = minf(1.0, _cook_progress + 0.08 * delta)
		_burn_level = minf(1.0, _burn_level + 0.08 * delta)
	else:
		_cook_progress = minf(1.0, _cook_progress + 0.015 * delta)

	_view.marker_pos = _heat
	_view.fire_level = clampf(0.45 + _heat * 0.65, 0.35, 1.1)
	_view.cook_progress = _cook_progress
	_view.burn_level = _burn_level
	_update_bars()

	if _cook_progress >= 1.0 or _burn_level >= 1.0:
		_finish_minigame()


func _unhandled_input(event: InputEvent) -> void:
	if not _active or _stage_transition or _finished:
		return
	if _stage == 1 and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
			get_viewport().set_input_as_handled()
			_on_stage1_fan_press()


func _on_stage1_fan_press() -> void:
	if _stage != 1 or _stage_transition or _finished:
		return

	AudioManager.play_sfx("fire_fan", -1.5, 0.08)
	var dist := absf(_rhythm_pos - _view.sweet_center)
	if dist <= _view.sweet_gold_half:
		_fire_level = minf(1.0, _fire_level + 0.28)
		_view.trigger_flash(Color(1.0, 0.90, 0.28))
		AudioManager.play_sfx("pickup", -2.0, 0.08)
		_feedback_lbl.text = "SEMPURNA! Bara menyala terang! (+28%)"
		_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.32))
	elif dist <= _view.sweet_green_half:
		_fire_level = minf(1.0, _fire_level + 0.19)
		_view.trigger_flash(Color(0.28, 0.90, 0.46))
		AudioManager.play_sfx("pickup", -3.0, 0.03)
		_feedback_lbl.text = "BAGUS! Lidah api mulai membesar! (+19%)"
		_feedback_lbl.add_theme_color_override("font_color", Color(0.42, 0.96, 0.56))
	elif dist <= _view.sweet_green_half + 0.12:
		_fire_level = minf(1.0, _fire_level + 0.08)
		_view.trigger_flash(Color(0.95, 0.76, 0.22))
		AudioManager.play_sfx("ui_click", -3.0, 0.05)
		_feedback_lbl.text = "Lumayan! Asap menipis (+8%), incar zona hijau/emas!"
		_feedback_lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.36))
	else:
		_fire_level = maxf(0.05, _fire_level - 0.10)
		_view.trigger_flash(Color(0.95, 0.24, 0.20))
		AudioManager.play_sfx("boss_notif", -3.0, 0.10)
		_feedback_lbl.text = "Waduh, terlalu kencang! Abu beterbangan, bara mengecil (-10%)!"
		_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.42, 0.36))

	# Geser target ritme sedikit & tingkatkan tempo biar makin seru
	_view.sweet_center = _rng.randf_range(0.30, 0.70)
	_rhythm_speed = lerpf(0.92, 1.42, _fire_level)
	_view.fire_level = _fire_level
	_update_bars()

	if _fire_level >= 1.0:
		_begin_stage2()


func _begin_stage2() -> void:
	_stage_transition = true
	AudioManager.play_sfx("pickup", -1.5, 0.02)
	_feedback_lbl.text = "API UNGGUN MENYALA HANGAT!! Bersiap memanggang bareng warga..."
	_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.36))

	get_tree().create_timer(1.15).timeout.connect(func():
		_stage_transition = false
		_stage = 2
		AudioManager.start_fire_loop(-9.5)
		_view.stage = 2
		_view.sweet_center = 0.48
		_view.sweet_green_half = 0.15
		_view.sweet_gold_half = 0.06
		_view.heat_danger_start = 0.74
		_heat = 0.32

		var dish_name := "IKAN BAKAR DANAU RANU ASRI" if _using_fish else "JAGUNG BAKAR MANIS DESA"
		_title_lbl.text = "TAHAP 2: MEMANGGANG " + dish_name
		_sub_lbl.text = "TAHAN [SPASI] / Tombol untuk membesarkan api, LEPAS untuk mendinginkan. Jaga di zona HIJAU/EMAS — jangan gosong!"
		_burn_row.visible = true
		_action_btn.text = "  TAHAN UNTUK BESARKAN API [SPASI]  "
		_feedback_lbl.text = "Tahan & lepas SPASI dengan lembut agar matang merata!"
		_feedback_lbl.add_theme_color_override("font_color", Color(0.96, 0.88, 0.56))
		_update_bars()
	)


func _finish_minigame() -> void:
	_finished = true
	_holding_fan = false
	_action_btn.visible = false
	_done_btn.visible = true

	var dish := "Ikan Bakar Danau" if _using_fish else "Jagung Bakar Desa"
	var relief: int = 6
	var grade := "LEZAT"

	if _burn_level >= 0.99:
		relief = 4
		grade = "AGAK GOSONG"
		_feedback_lbl.text = "Haha! %s agak gosong pinggirannya, tapi warga tetap ketawa hangat bareng! (Stres -%d)" % [dish, relief]
		_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.76, 0.36))
	elif _burn_level < 0.30:
		relief = 10 if _using_fish else 8
		grade = "MATANG SEMPURNA!"
		var bonus_str := " (+Bonus Ikan Mancing Sendiri!)" if _using_fish else ""
		_feedback_lbl.text = "LUAR BIASA! %s %s%s Semua warga bersorak! (Stres -%d)" % [dish, grade, bonus_str, relief]
		_feedback_lbl.add_theme_color_override("font_color", Color(0.42, 0.98, 0.56))
	elif _burn_level < 0.70:
		relief = 7 if _using_fish else 6
		grade = "HARUM & LEZAT!"
		_feedback_lbl.text = "Mantap! %s %s Aroma asap kayu bikin hati adem banget! (Stres -%d)" % [dish, grade, relief]
		_feedback_lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.42))
	else:
		relief = 5
		grade = "CUKUP MATANG"
		_feedback_lbl.text = "%s matang meski sedikit gosong! Tetap nikmat dimakan hangat di bawah bintang! (Stres -%d)" % [dish, relief]
		_feedback_lbl.add_theme_color_override("font_color", Color(0.98, 0.80, 0.42))

	AudioManager.stop_fire_loop()
	AudioManager.play_sfx("fire_sizzle_done", -1.0, 0.03)
	GameManager.change_energy(20)
	_done_btn.text = "  NIKMATI MALAM API UNGGUN (Stres -%d)  " % relief
	_done_btn.set_meta("relief", relief)
	_done_btn.set_meta("grade", grade)


func _on_done_pressed() -> void:
	var relief: int = int(_done_btn.get_meta("relief", 15))
	var grade: String = str(_done_btn.get_meta("grade", "LEZAT"))
	_active = false
	_root.visible = false
	GameManager.is_ui_locked = false
	if _on_complete.is_valid():
		_on_complete.call(relief, grade, _using_fish)


func _update_bars() -> void:
	if _stage == 1:
		var pct := int(round(_fire_level * 100.0))
		_primary_lbl.text = "Kestabilan Api Unggun: %d%%" % pct
		_primary_bar.value = pct
		_primary_fill.bg_color = Color(0.98, 0.54, 0.14)
	else:
		var cook_pct := int(round(_cook_progress * 100.0))
		var burn_pct := int(round(_burn_level * 100.0))
		_primary_lbl.text = "Tingkat Kematangan: %d%%" % cook_pct
		_primary_bar.value = cook_pct
		_primary_fill.bg_color = Color(0.28, 0.84, 0.44)
		_burn_lbl.text = "Risiko Gosong: %d%%" % burn_pct
		_burn_bar.value = burn_pct


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.04, 0.08, 0.86)
	_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(740, 560)
	var pst := StyleBoxFlat.new()
	pst.bg_color = Color(0.10, 0.11, 0.15, 0.98)
	pst.border_color = Color(0.98, 0.66, 0.24)
	pst.set_border_width_all(3)
	pst.set_corner_radius_all(16)
	pst.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", pst)
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 21)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.38))
	v.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_lbl.add_theme_font_size_override("font_size", 13)
	_sub_lbl.add_theme_color_override("font_color", Color(0.86, 0.89, 0.94))
	v.add_child(_sub_lbl)

	_view = CampfireStageView.new()
	_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_view)

	# Bar Utama (Api / Kematangan)
	var p_row := HBoxContainer.new()
	p_row.add_theme_constant_override("separation", 12)
	v.add_child(p_row)
	_primary_lbl = Label.new()
	_primary_lbl.custom_minimum_size = Vector2(215, 0)
	_primary_lbl.add_theme_font_size_override("font_size", 14)
	_primary_lbl.add_theme_color_override("font_color", Color(0.96, 0.94, 0.88))
	p_row.add_child(_primary_lbl)
	_primary_bar = ProgressBar.new()
	_primary_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_primary_bar.custom_minimum_size = Vector2(0, 14)
	_primary_bar.max_value = 100.0
	_primary_bar.show_percentage = false
	var pbg := StyleBoxFlat.new()
	pbg.bg_color = Color(0.18, 0.20, 0.24)
	pbg.set_corner_radius_all(6)
	_primary_bar.add_theme_stylebox_override("background", pbg)
	_primary_fill = StyleBoxFlat.new()
	_primary_fill.bg_color = Color(0.98, 0.54, 0.14)
	_primary_fill.set_corner_radius_all(6)
	_primary_bar.add_theme_stylebox_override("fill", _primary_fill)
	p_row.add_child(_primary_bar)

	# Bar Risiko Gosong (Tahap 2)
	_burn_row = HBoxContainer.new()
	_burn_row.add_theme_constant_override("separation", 12)
	v.add_child(_burn_row)
	_burn_lbl = Label.new()
	_burn_lbl.custom_minimum_size = Vector2(215, 0)
	_burn_lbl.add_theme_font_size_override("font_size", 14)
	_burn_lbl.add_theme_color_override("font_color", Color(1.0, 0.54, 0.48))
	_burn_row.add_child(_burn_lbl)
	_burn_bar = ProgressBar.new()
	_burn_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_burn_bar.custom_minimum_size = Vector2(0, 14)
	_burn_bar.max_value = 100.0
	_burn_bar.show_percentage = false
	_burn_bar.add_theme_stylebox_override("background", pbg.duplicate())
	var bfill := StyleBoxFlat.new()
	bfill.bg_color = Color(0.92, 0.22, 0.18)
	bfill.set_corner_radius_all(6)
	_burn_bar.add_theme_stylebox_override("fill", bfill)
	_burn_row.add_child(_burn_bar)

	_feedback_lbl = Label.new()
	_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_lbl.add_theme_font_size_override("font_size", 14)
	v.add_child(_feedback_lbl)

	# Tombol Aksi (Klik untuk Tahap 1, Tahan untuk Tahap 2)
	_action_btn = Button.new()
	_action_btn.custom_minimum_size = Vector2(0, 44)
	_action_btn.focus_mode = Control.FOCUS_NONE
	_action_btn.add_theme_font_size_override("font_size", 16)
	_action_btn.button_down.connect(func():
		if _stage == 1:
			_on_stage1_fan_press()
		else:
			_holding_fan = true
	)
	_action_btn.button_up.connect(func():
		_holding_fan = false
	)
	v.add_child(_action_btn)

	_done_btn = Button.new()
	_done_btn.custom_minimum_size = Vector2(0, 46)
	_done_btn.visible = false
	_done_btn.add_theme_font_size_override("font_size", 16)
	_done_btn.pressed.connect(_on_done_pressed)
	v.add_child(_done_btn)
