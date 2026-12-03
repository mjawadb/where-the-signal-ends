class_name MainMenu
extends Control
## Main Menu bergaya Komik Panel 1 — "Where the Signal Ends"
## Klik START -> Judul & balon chat memudar keluar dengan smooth, lalu komik prolog langsung berjalan mulus.

const BG_PANEL_1 := preload("res://assets/art/cutscenes/day_1_panel_1.jpg")
const DAY1_SCENE_PATH := "res://scenes/world/day1_room.tscn"

var _bg_tex: TextureRect
var _ui_overlay: Control
var _title_lbl: Label
var _start_bubble: Control
var _settings_bubble: Control
var _settings_panel: PanelContainer
var _bob_tweens: Array[Tween] = []
var _started: bool = false


func _ready() -> void:
	var vp := get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = Vector2(1280, 720)
	position = Vector2.ZERO
	size = vp

	_build_ui(vp)
	AudioManager.set_world_stress_bgm(85)


func _build_ui(vp: Vector2) -> void:
	# 1. Latar penuh gambar Raka di kereta (sama persis dengan Panel 1 komik)
	_bg_tex = TextureRect.new()
	_bg_tex.position = Vector2.ZERO
	_bg_tex.size = vp
	_bg_tex.texture = BG_PANEL_1
	_bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(_bg_tex)

	# 2. Wadah UI Judul + 2 Balon Chat
	_ui_overlay = Control.new()
	_ui_overlay.position = Vector2.ZERO
	_ui_overlay.size = vp
	add_child(_ui_overlay)

	# Judul Game di jendela kereta
	_title_lbl = Label.new()
	_title_lbl.text = "WHERE THE SIGNAL ENDS"
	_title_lbl.position = Vector2(160, 148)
	_title_lbl.size = Vector2(960, 88)
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 54)
	_title_lbl.add_theme_color_override("font_color", Color.WHITE)
	_title_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.07, 0.10, 1.0))
	_title_lbl.add_theme_constant_override("outline_size", 10)
	_ui_overlay.add_child(_title_lbl)

	# Balon Chat Kiri: START -> ekor mengarah ke wanita di sebelah kiri
	_start_bubble = _create_chat_bubble(
		"START",
		Vector2(292, 315),
		Vector2(224, 92),
		"down_left",
		_on_start_pressed
	)
	_ui_overlay.add_child(_start_bubble)

	# Balon Chat Kanan Bawah: SETTINGS -> ekor mengarah ke wanita di sebelah kanan
	_settings_bubble = _create_chat_bubble(
		"SETTINGS",
		Vector2(738, 438),
		Vector2(246, 92),
		"up_right",
		_on_settings_pressed
	)
	_ui_overlay.add_child(_settings_bubble)

	# Animasi melayang halus pada balon chat
	var bob1 := create_tween().set_loops()
	bob1.tween_property(_start_bubble, "position:y", 309.0, 1.4).set_trans(Tween.TRANS_SINE)
	bob1.tween_property(_start_bubble, "position:y", 315.0, 1.4).set_trans(Tween.TRANS_SINE)
	_bob_tweens.append(bob1)

	var bob2 := create_tween().set_loops()
	bob2.tween_property(_settings_bubble, "position:y", 444.0, 1.55).set_trans(Tween.TRANS_SINE)
	bob2.tween_property(_settings_bubble, "position:y", 438.0, 1.55).set_trans(Tween.TRANS_SINE)
	_bob_tweens.append(bob2)

	# 3. Popup Settings Ringkas
	_build_settings_popup(vp)


func _create_chat_bubble(label_text: String, pos: Vector2, b_size: Vector2, tail_dir: String, callback: Callable) -> Control:
	var holder := Control.new()
	holder.position = pos
	holder.size = b_size
	holder.pivot_offset = b_size * 0.5

	var fill_col := Color(0.06, 0.07, 0.09, 0.96)
	var stroke_col := Color(0.95, 0.96, 0.98, 0.92)

	# Ekor balon chat komik + stroke luarnya
	var tail_pts := PackedVector2Array()
	var tail_stroke_pts := PackedVector2Array()

	if tail_dir == "down_left":
		tail_pts = PackedVector2Array([
			Vector2(26, b_size.y - 4),
			Vector2(4, b_size.y + 22),
			Vector2(54, b_size.y - 4)
		])
		tail_stroke_pts = PackedVector2Array([
			Vector2(22, b_size.y - 4),
			Vector2(0, b_size.y + 27),
			Vector2(59, b_size.y - 4)
		])
	else:
		tail_pts = PackedVector2Array([
			Vector2(b_size.x - 54, 4),
			Vector2(b_size.x - 4, -22),
			Vector2(b_size.x - 26, 4)
		])
		tail_stroke_pts = PackedVector2Array([
			Vector2(b_size.x - 59, 4),
			Vector2(b_size.x, -27),
			Vector2(b_size.x - 22, 4)
		])

	var tail_stroke := Polygon2D.new()
	tail_stroke.polygon = tail_stroke_pts
	tail_stroke.color = stroke_col
	holder.add_child(tail_stroke)

	# Badan kotak balon chat dengan stroke tebal
	var btn := Button.new()
	btn.text = label_text
	btn.position = Vector2.ZERO
	btn.size = b_size
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 28)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.88, 0.36))
	btn.add_theme_color_override("font_pressed_color", Color(0.95, 0.72, 0.22))

	var st_norm := StyleBoxFlat.new()
	st_norm.bg_color = fill_col
	st_norm.border_color = stroke_col
	st_norm.set_border_width_all(3)
	st_norm.set_corner_radius_all(22)

	var st_hover := st_norm.duplicate()
	st_hover.bg_color = Color(0.11, 0.13, 0.18, 0.98)
	st_hover.border_color = Color(1.0, 0.88, 0.36, 1.0)
	st_hover.set_border_width_all(4)

	btn.add_theme_stylebox_override("normal", st_norm)
	btn.add_theme_stylebox_override("hover", st_hover)
	btn.add_theme_stylebox_override("pressed", st_hover)

	btn.mouse_entered.connect(func():
		if _started:
			return
		tail_stroke.color = Color(1.0, 0.88, 0.36, 1.0)
		create_tween().tween_property(holder, "scale", Vector2(1.05, 1.05), 0.10)
	)
	btn.mouse_exited.connect(func():
		if _started:
			return
		tail_stroke.color = stroke_col
		create_tween().tween_property(holder, "scale", Vector2.ONE, 0.10)
	)
	btn.pressed.connect(callback)
	holder.add_child(btn)

	# Isi ekor ditaruh di atas border kotak agar menyatu mulus seperti balon komik asli
	var tail_fill := Polygon2D.new()
	tail_fill.polygon = tail_pts
	tail_fill.color = fill_col
	holder.add_child(tail_fill)

	return holder


func _on_start_pressed() -> void:
	if _started:
		return
	_started = true

	AudioManager.play_sfx("ui_click", -3.0, 0.03)

	# Hentikan animasi melayang & blokir klik susulan
	_ui_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for tw in _bob_tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_bob_tweens.clear()

	# 1. Transisi keluar smooth untuk judul & kedua balon chat (background kereta tetap diam utuh)
	var exit_tw := create_tween().set_parallel(true)

	if _settings_panel.visible:
		exit_tw.tween_property(_settings_panel, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_SINE)

	# Judul memudar sambil sedikit melayang naik
	exit_tw.tween_property(_title_lbl, "modulate:a", 0.0, 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	exit_tw.tween_property(_title_lbl, "position:y", _title_lbl.position.y - 22.0, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Kedua balon chat pop-out mengecil lembut & memudar
	exit_tw.tween_property(_start_bubble, "scale", Vector2(0.82, 0.82), 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	exit_tw.tween_property(_start_bubble, "modulate:a", 0.0, 0.32).set_trans(Tween.TRANS_SINE)

	exit_tw.tween_property(_settings_bubble, "scale", Vector2(0.82, 0.82), 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	exit_tw.tween_property(_settings_bubble, "modulate:a", 0.0, 0.34).set_trans(Tween.TRANS_SINE)

	await exit_tw.finished
	_settings_panel.visible = false
	_ui_overlay.visible = false

	# 2. Langsung tempel & jalankan ComicCutscene di atas frame kereta yang sama (0 blank screen)
	var panels: Array[Dictionary] = [
		{
			"tag": "PANEL 1 • MALAM DI KERETA KOMUTER",
			"text": "Pukul 21.40 malam. Setelah seharian menatap layar hingga mata perih, Raka berdiri berdesak-desakan di dalam gerbong transportasi umum yang pengap. Bahu saling bersinggungan, semua orang sama-sama kelelahan ingin segera pulang.",
			"texture": "res://assets/art/cutscenes/day_1_panel_1.jpg"
		},
		{
			"tag": "PANEL 2 • NOTIFIKASI YANG TAK PERNAH BERHENTI",
			"text": "TING! TING! TING! Ponsel di saku Raka bergetar keras tanpa jeda. Pesan dari Pak Hendra terus masuk menanyakan revisi dadakan. Layar ponsel yang terang dan suara notifikasi berulang membuat penumpang di sebelah mulai melirik tidak nyaman.",
			"texture": "res://assets/art/cutscenes/day_1_panel_2.jpg"
		},
		{
			"tag": "PANEL 3 • KESABARAN YANG SUDAH SIRNA",
			"text": "Keringat dingin menetes di pelipis Raka. Di tengah himpitan kerumunan dan tatapan canggung orang-orang di sekitar, dada terasa sesak—bahkan perjalanan pulang pun tidak lagi menjadi miliknya sendiri.",
			"texture": "res://assets/art/cutscenes/day_1_panel_3.jpg"
		},
		{
			"tag": "PANEL 4 • KU INGIN KEMBALI KE MASA-MASA YANG TENANG",
			"text": "Dengan tangan sedikit gemetar, Raka membuka layar ponsel dan mengetik pesan pengajuan cuti 7 hari penuh kepada bosnya. Begitu tombol kirim ditekan dan balasan persetujuan muncul, Raka menghela napas panjang...",
			"texture": "res://assets/art/cutscenes/day_1_panel_4.jpg"
		}
	]

	var cutscene := ComicCutscene.new()
	add_child(cutscene)
	await cutscene.play_sequence(panels, true, true)

	get_tree().change_scene_to_file(DAY1_SCENE_PATH)


func _on_settings_pressed() -> void:
	if _started:
		return
	AudioManager.play_sfx("ui_click", -4.0, 0.04)
	_settings_panel.visible = not _settings_panel.visible


func _build_settings_popup(vp: Vector2) -> void:
	_settings_panel = PanelContainer.new()
	var p_size := Vector2(440, 320)
	_settings_panel.size = p_size
	_settings_panel.position = (vp - p_size) * 0.5
	_settings_panel.visible = false

	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.07, 0.08, 0.11, 0.96)
	st.border_color = Color(0.95, 0.84, 0.42, 0.90)
	st.set_border_width_all(3)
	st.set_corner_radius_all(16)
	st.set_content_margin_all(22)
	_settings_panel.add_theme_stylebox_override("panel", st)
	add_child(_settings_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_settings_panel.add_child(v)

	var head := Label.new()
	head.text = "SETTINGS"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", 22)
	head.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	v.add_child(head)

	var bgm_row := HBoxContainer.new()
	v.add_child(bgm_row)

	var bgm_lbl := Label.new()
	bgm_lbl.text = "Musik (BGM)"
	bgm_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bgm_lbl.add_theme_font_size_override("font_size", 14)
	bgm_row.add_child(bgm_lbl)

	var bgm_val_lbl := Label.new()
	bgm_val_lbl.text = "%d%%" % int(round(AudioManager.get_bgm_volume() * 100.0))
	bgm_val_lbl.add_theme_font_size_override("font_size", 14)
	bgm_val_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	bgm_row.add_child(bgm_val_lbl)

	var bgm_slider := HSlider.new()
	bgm_slider.min_value = 0.0
	bgm_slider.max_value = 1.0
	bgm_slider.step = 0.05
	bgm_slider.value = AudioManager.get_bgm_volume()
	bgm_slider.value_changed.connect(func(val: float):
		AudioManager.set_bgm_volume(val)
		bgm_val_lbl.text = "%d%%" % int(round(val * 100.0))
	)
	v.add_child(bgm_slider)

	var sfx_row := HBoxContainer.new()
	v.add_child(sfx_row)

	var sfx_lbl := Label.new()
	sfx_lbl.text = "Efek Suara (SFX)"
	sfx_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sfx_lbl.add_theme_font_size_override("font_size", 14)
	sfx_row.add_child(sfx_lbl)

	var sfx_val_lbl := Label.new()
	sfx_val_lbl.text = "%d%%" % int(round(AudioManager.get_sfx_volume() * 100.0))
	sfx_val_lbl.add_theme_font_size_override("font_size", 14)
	sfx_val_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	sfx_row.add_child(sfx_val_lbl)

	var sfx_slider := HSlider.new()
	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 1.0
	sfx_slider.step = 0.05
	sfx_slider.value = AudioManager.get_sfx_volume()
	sfx_slider.value_changed.connect(func(val: float):
		AudioManager.set_sfx_volume(val)
		sfx_val_lbl.text = "%d%%" % int(round(val * 100.0))
		AudioManager.play_sfx("ui_click", -4.0, 0.02)
	)
	v.add_child(sfx_slider)

	var fs_btn := Button.new()
	fs_btn.text = "Mode Layar Penuh (Fullscreen)"
	fs_btn.custom_minimum_size = Vector2(0, 36)
	fs_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0, 0.04)
		var is_fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_WINDOWED if is_fs else DisplayServer.WINDOW_MODE_FULLSCREEN
		)
	)
	v.add_child(fs_btn)

	var close_btn := Button.new()
	close_btn.text = "Tutup"
	close_btn.custom_minimum_size = Vector2(0, 36)
	close_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0, 0.04)
		_settings_panel.visible = false
	)
	v.add_child(close_btn)
