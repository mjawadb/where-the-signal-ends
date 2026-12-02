class_name DevDebugMenu
extends CanvasLayer
## Panel Quick-Test khusus debug (tekan F9 untuk buka/tutup).
## Otomatis hanya aktif saat berjalan di Godot Editor / debug build (OS.is_debug_build()).

var _world: Node
var _panel: PanelContainer
var _toggle_btn: Button


func setup(world_node: Node) -> void:
	_world = world_node
	layer = 60
	_build_ui()
	_panel.visible = false


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var kev := event as InputEventKey
		if kev.pressed and not kev.echo and (kev.keycode == KEY_F9 or kev.keycode == KEY_F8):
			get_viewport().set_input_as_handled()
			_toggle_panel()


func _toggle_panel() -> void:
	_panel.visible = not _panel.visible


func _build_ui() -> void:
	# Tombol kecil di pojok kanan atas supaya bisa diklik langsung tanpa harus cari tombol Fn+F9!
	_toggle_btn = Button.new()
	_toggle_btn.text = "DEV [F9]"
	_toggle_btn.anchor_left = 1.0
	_toggle_btn.anchor_right = 1.0
	_toggle_btn.anchor_top = 0.0
	_toggle_btn.anchor_bottom = 0.0
	_toggle_btn.offset_left = -104.0
	_toggle_btn.offset_right = -12.0
	_toggle_btn.offset_top = 12.0
	_toggle_btn.offset_bottom = 42.0
	var bstyle := StyleBoxFlat.new()
	bstyle.bg_color = Color(0.14, 0.16, 0.22, 0.92)
	bstyle.border_color = Color(0.95, 0.80, 0.34)
	bstyle.set_border_width_all(2)
	bstyle.set_corner_radius_all(8)
	_toggle_btn.add_theme_stylebox_override("normal", bstyle)
	_toggle_btn.add_theme_color_override("font_color", Color(0.98, 0.88, 0.48))
	_toggle_btn.add_theme_font_size_override("font_size", 12)
	_toggle_btn.pressed.connect(_toggle_panel)
	add_child(_toggle_btn)

	_panel = PanelContainer.new()
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 0.0
	_panel.anchor_bottom = 0.0
	_panel.offset_left = -330.0
	_panel.offset_right = -12.0
	_panel.offset_top = 48.0
	_panel.offset_bottom = 570.0

	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.11, 0.13, 0.17, 0.94)
	st.border_color = Color(0.95, 0.80, 0.34)
	st.set_border_width_all(3)
	st.set_corner_radius_all(10)
	st.set_content_margin_all(12)
	_panel.add_theme_stylebox_override("panel", st)
	add_child(_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_panel.add_child(v)

	var title := Label.new()
	title.text = "DEV QUICK-TEST [F9 Tutup]"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color(0.98, 0.86, 0.42))
	v.add_child(title)

	var in_main_world: bool = _world != null and _world.get("timing_minigame") != null
	if not in_main_world:
		_panel.offset_bottom = 220.0

	if not in_main_world:
		_add_section(v, "Pindah Scene:")
		var nav_row := HBoxContainer.new()
		nav_row.add_theme_constant_override("separation", 6)
		v.add_child(nav_row)
		_add_btn(nav_row, "Langsung ke Main World (Hari 2)", func():
			GameManager.start_village_journey()
			get_tree().change_scene_to_file("res://scenes/world/main_world.tscn")
		)

	# 1. Tes Minigame Langsung
	_add_section(v, "Tes Minigame:")
	if in_main_world:
		var mg1 := HBoxContainer.new()
		mg1.add_theme_constant_override("separation", 6)
		v.add_child(mg1)
		_add_btn(mg1, "Mancing 4-Zona", func():
			_panel.visible = false
			_world.timing_minigame.start_minigame(
				"TES MANCING 4-ZONA",
				"Bidik Hijau/Emas, hindari Merah!",
				3,
				func(): pass
			)
		)
		_add_btn(mg1, "Timing (Sulit)", func():
			_panel.visible = false
			_world.timing_minigame.start_minigame(
				"TES TIMING EKSTREM",
				"Kecepatan tinggi & zona sempit!",
				5,
				func(): pass
			)
		)

	var mg2 := HBoxContainer.new()
	mg2.add_theme_constant_override("separation", 5)
	v.add_child(mg2)
	for pair in [["Mudah", "easy"], ["Sedang", "medium"], ["Sulit", "hard"], ["Ekstrem", "extreme"]]:
		var lbl_txt: String = pair[0]
		var diff_id: String = pair[1]
		_add_btn(mg2, lbl_txt, func():
			_panel.visible = false
			GameManager.trigger_boss_typing(diff_id, Callable())
		)

	if not in_main_world:
		return

	# 2. Lompat Hari
	_add_section(v, "Lompat ke Hari:")
	var day_row := HBoxContainer.new()
	day_row.add_theme_constant_override("separation", 5)
	v.add_child(day_row)
	for d in [2, 3, 4, 5, 6, 7]:
		var day_num: int = d
		_add_btn(day_row, "H%d" % day_num, func():
			GameManager.advance_to_day(day_num)
			_world._setup_day_state(day_num)
		)

	# 3. Fase Waktu & Shader
	_add_section(v, "Fase Waktu & Pencahayaan:")
	var ph_row := HBoxContainer.new()
	ph_row.add_theme_constant_override("separation", 5)
	v.add_child(ph_row)
	for pair in [["Pagi", "PAGI", "07:30"], ["Siang", "SIANG", "12:15"], ["Sore", "SORE", "16:45"], ["Malam", "MALAM", "21:00"]]:
		var b_lbl: String = pair[0]
		var ph: String = pair[1]
		var clk: String = pair[2]
		_add_btn(ph_row, b_lbl, func():
			GameManager.set_day_phase(ph, clk, "Test Fase " + b_lbl)
			_world._apply_phase_lighting(ph)
		)

	# 4. Tes Musik & Mood Sumpek (3 Tingkat Stres)
	_add_section(v, "Stres (Musik 3 Tingkat & Sumpek):")
	var md_row := HBoxContainer.new()
	md_row.add_theme_constant_override("separation", 5)
	v.add_child(md_row)
	_add_btn(md_row, "Rendah (15)", func():
		AudioManager.set_cheerful_world_override(false)
		GameManager.change_stress(15 - GameManager.stress)
	)
	_add_btn(md_row, "Sedang (45)", func():
		AudioManager.set_cheerful_world_override(false)
		GameManager.change_stress(45 - GameManager.stress)
	)
	_add_btn(md_row, "Tinggi (88)", func():
		AudioManager.set_cheerful_world_override(false)
		GameManager.change_stress(88 - GameManager.stress)
	)

	# 5. Teleport Lokasi
	_add_section(v, "Teleport Cepat:")
	var tp1 := HBoxContainer.new()
	tp1.add_theme_constant_override("separation", 5)
	v.add_child(tp1)
	_add_btn(tp1, "Van", func(): _tp(Vector3(-11.0, 0.0, 51.5)))
	_add_btn(tp1, "Alun-Alun", func(): _tp(Vector3(0.0, 0.0, 39.0)))
	_add_btn(tp1, "Kabin", func(): _tp(Vector3(-23.0, 0.0, -4.5)))

	var tp2 := HBoxContainer.new()
	tp2.add_theme_constant_override("separation", 5)
	v.add_child(tp2)
	_add_btn(tp2, "Dermaga Danau", func(): _tp(Vector3(17.0, 0.0, -32.0)))
	_add_btn(tp2, "Gubuk Hutan", func(): _tp(Vector3(-35.0, 0.0, -43.0)))

	# 6. Tes Kabin, Jurnal, Napas & 3 Ending
	_add_section(v, "Kabin & Refleksi:")
	var cab_row := HBoxContainer.new()
	cab_row.add_theme_constant_override("separation", 5)
	v.add_child(cab_row)
	_add_btn(cab_row, "Masuk Kabin", func():
		_panel.visible = false
		_world.enter_cabin_interior()
	)
	_add_btn(cab_row, "Buka Jurnal", func():
		_panel.visible = false
		_world._cabin_interior.open_journal_direct()
	)
	_add_btn(cab_row, "Napas Teh", func():
		_panel.visible = false
		_world._cabin_interior.open_breathing_direct()
	)
	_add_btn(cab_row, "Tangkap Maling", func():
		_panel.visible = false
		var whack := ThiefWhackMinigame.new()
		_world.add_child(whack)
		whack.start_minigame(44, 85.0, func(): whack.queue_free(), func(): whack.queue_free())
	)

	var mg_extra := HBoxContainer.new()
	mg_extra.add_theme_constant_override("separation", 5)
	v.add_child(mg_extra)
	_add_btn(mg_extra, "Api Unggun & Bakar (H6)", func():
		_panel.visible = false
		var cf := CampfireMinigame.new()
		_world.add_child(cf)
		cf.start_minigame(func(relief: int, _grade: String, _used_fish: bool):
			GameManager.change_stress(-relief)
			cf.queue_free()
		)
	)

	_add_section(v, "Tes 3 Ending (Hari 7):")
	var end_row := HBoxContainer.new()
	end_row.add_theme_constant_override("separation", 5)
	v.add_child(end_row)
	_add_btn(end_row, "Good (<25)", func():
		_panel.visible = false
		_world.trigger_ending_sequence(15)
	)
	_add_btn(end_row, "Biasa (42)", func():
		_panel.visible = false
		_world.trigger_ending_sequence(42)
	)
	_add_btn(end_row, "Bad (82)", func():
		_panel.visible = false
		_world.trigger_ending_sequence(82)
	)


func _tp(pos: Vector3) -> void:
	if is_instance_valid(_world) and is_instance_valid(_world.player):
		_world.player.global_position = pos


func _add_section(parent: VBoxContainer, text_str: String) -> void:
	var l := Label.new()
	l.text = text_str
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", Color(0.76, 0.80, 0.86))
	parent.add_child(l)


func _add_btn(parent: HBoxContainer, label_txt: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = label_txt
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 12)
	b.pressed.connect(cb)
	parent.add_child(b)
