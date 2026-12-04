class_name MainMenu
extends Control
## Main Menu bergaya Komik Panel 1 + Panel Miring ("Where the Signal Ends").
## Panel kanan miring memuat Judul + 3 tombol (PLAY, SETTINGS, CREDITS).
## Klik PLAY -> seluruh panel miring bergeser mulus keluar layar, lalu komik prolog langsung dimulai.

const BG_PANEL_1 := preload("res://assets/art/cutscenes/day_1_panel_1.jpg")
const DAY1_SCENE_PATH := "res://scenes/world/day1_room.tscn"

const FONT_BOLD := preload("res://assets/fonts/FredokaBold.ttf")
const FONT_MEDIUM := preload("res://assets/fonts/FredokaMedium.ttf")

var _bg_tex: TextureRect
var _slash_panel: Control
var _title_box: VBoxContainer
var _menu_buttons: Array[Control] = []
var _settings_panel: PanelContainer
var _credits_panel: PanelContainer
var _vp_size: Vector2 = Vector2(1280.0, 720.0)
var _started: bool = false


func _ready() -> void:
	var vp := get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = Vector2(1280.0, 720.0)
	_vp_size = vp

	_build_ui(vp)
	_play_entrance_transition(vp)
	AudioManager.set_world_stress_bgm(85)


func _play_entrance_transition(vp: Vector2) -> void:
	var fade_in := ColorRect.new()
	fade_in.position = Vector2.ZERO
	fade_in.size = vp
	fade_in.color = Color(0.04, 0.04, 0.05, 1.0)
	fade_in.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade_in)

	if is_instance_valid(_slash_panel):
		_slash_panel.position.x = vp.x * 0.55
		_slash_panel.modulate.a = 0.0

	var tw := create_tween().set_parallel(true)
	tw.tween_property(fade_in, "modulate:a", 0.0, 0.90).set_trans(Tween.TRANS_SINE)
	if is_instance_valid(_slash_panel):
		tw.tween_property(_slash_panel, "position:x", 0.0, 0.85).set_delay(0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(_slash_panel, "modulate:a", 1.0, 0.55).set_delay(0.18)
	tw.chain().tween_callback(fade_in.queue_free)


func _build_ui(vp: Vector2) -> void:
	# 1. Latar penuh gambar Raka di kereta (sama persis dengan Panel 1 komik)
	_bg_tex = TextureRect.new()
	_bg_tex.position = Vector2.ZERO
	_bg_tex.size = vp
	_bg_tex.texture = BG_PANEL_1
	_bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(_bg_tex)

	# 2. Panel Miring Kanan (Slash Panel) berisi Judul + PLAY / SETTINGS / CREDITS
	_slash_panel = Control.new()
	_slash_panel.position = Vector2.ZERO
	_slash_panel.size = vp
	_slash_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_slash_panel)

	var top_cut_x := vp.x * 0.71
	var bot_cut_x := vp.x * 0.44
	var far_x := vp.x + 160.0

	# Bayangan lembut di kiri garis potong miring
	var shadow_poly := Polygon2D.new()
	shadow_poly.polygon = PackedVector2Array([
		Vector2(top_cut_x - 22.0, -10.0),
		Vector2(far_x, -10.0),
		Vector2(far_x, vp.y + 10.0),
		Vector2(bot_cut_x - 22.0, vp.y + 10.0),
	])
	shadow_poly.color = Color(0.03, 0.04, 0.07, 0.45)
	_slash_panel.add_child(shadow_poly)

	# Badan panel miring gelap elegan
	var panel_poly := Polygon2D.new()
	panel_poly.polygon = PackedVector2Array([
		Vector2(top_cut_x, -10.0),
		Vector2(far_x, -10.0),
		Vector2(far_x, vp.y + 10.0),
		Vector2(bot_cut_x, vp.y + 10.0),
	])
	panel_poly.color = Color(0.09, 0.11, 0.16, 0.95)
	_slash_panel.add_child(panel_poly)

	# Aksen strip miring tipis di sisi dalam panel
	var inner_stripe := Polygon2D.new()
	inner_stripe.polygon = PackedVector2Array([
		Vector2(top_cut_x + 14.0, -10.0),
		Vector2(top_cut_x + 28.0, -10.0),
		Vector2(bot_cut_x + 28.0, vp.y + 10.0),
		Vector2(bot_cut_x + 14.0, vp.y + 10.0),
	])
	inner_stripe.color = Color(0.96, 0.84, 0.42, 0.22)
	_slash_panel.add_child(inner_stripe)

	# Garis batas miring emas-krem tegas
	var slash_line := Line2D.new()
	slash_line.points = PackedVector2Array([
		Vector2(top_cut_x, -10.0),
		Vector2(bot_cut_x, vp.y + 10.0),
	])
	slash_line.width = 6.0
	slash_line.default_color = Color(0.98, 0.86, 0.44, 1.0)
	_slash_panel.add_child(slash_line)

	# Blok Judul Game di bagian kanan atas panel miring
	_title_box = VBoxContainer.new()
	_title_box.position = Vector2(vp.x - 418.0, 68.0)
	_title_box.size = Vector2(378.0, 175.0)
	_title_box.add_theme_constant_override("separation", 4)
	_slash_panel.add_child(_title_box)

	var tag_lbl := Label.new()
	tag_lbl.text = "BACK TO BASIC  |  FOREACH() DEV."
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tag_lbl.add_theme_font_override("font", FONT_MEDIUM)
	tag_lbl.add_theme_font_size_override("font_size", 12)
	tag_lbl.add_theme_color_override("font_color", Color(0.96, 0.84, 0.44, 0.92))
	_title_box.add_child(tag_lbl)

	var title_top := Label.new()
	title_top.text = "WHERE THE"
	title_top.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title_top.add_theme_font_override("font", FONT_BOLD)
	title_top.add_theme_font_size_override("font_size", 32)
	title_top.add_theme_color_override("font_color", Color(0.95, 0.94, 0.90, 1.0))
	title_top.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.09, 1.0))
	title_top.add_theme_constant_override("outline_size", 6)
	_title_box.add_child(title_top)

	var title_main := Label.new()
	title_main.text = "SIGNAL ENDS"
	title_main.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title_main.add_theme_font_override("font", FONT_BOLD)
	title_main.add_theme_font_size_override("font_size", 46)
	title_main.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42, 1.0))
	title_main.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.09, 1.0))
	title_main.add_theme_constant_override("outline_size", 8)
	_title_box.add_child(title_main)

	# 3 Tombol Menu Utama berjajar rapi mengikuti kemiringan panel (PLAY, SETTINGS, CREDITS)
	var btn_specs: Array[Dictionary] = [
		{"text": "PLAY", "pos": Vector2(vp.x - 368.0, 292.0), "primary": true, "cb": _on_start_pressed},
		{"text": "SETTINGS", "pos": Vector2(vp.x - 412.0, 386.0), "primary": false, "cb": _on_settings_pressed},
		{"text": "CREDITS", "pos": Vector2(vp.x - 456.0, 480.0), "primary": false, "cb": _on_credits_pressed},
	]
	for spec in btn_specs:
		var btn_node := _create_slash_button(
			str(spec["text"]),
			spec["pos"],
			Vector2(318.0, 68.0),
			bool(spec["primary"]),
			spec["cb"]
		)
		_slash_panel.add_child(btn_node)
		_menu_buttons.append(btn_node)

	# 3. Popup Settings & Credits
	_build_settings_popup(vp)
	_build_credits_popup(vp)


func _create_slash_button(label_text: String, pos: Vector2, b_size: Vector2, is_primary: bool, callback: Callable) -> Control:
	var holder := Control.new()
	holder.position = pos
	holder.size = b_size
	holder.pivot_offset = b_size * 0.5

	var btn := Button.new()
	btn.text = label_text
	btn.position = Vector2.ZERO
	btn.size = b_size
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", FONT_BOLD)
	btn.add_theme_font_size_override("font_size", 25 if is_primary else 22)

	var st_norm := StyleBoxFlat.new()
	st_norm.set_border_width_all(3)
	st_norm.set_corner_radius_all(14)

	var st_hover := StyleBoxFlat.new()
	st_hover.set_border_width_all(4)
	st_hover.set_corner_radius_all(14)

	if is_primary:
		st_norm.bg_color = Color(0.98, 0.85, 0.36, 1.0)
		st_norm.border_color = Color(0.24, 0.17, 0.12, 1.0)
		st_hover.bg_color = Color(1.0, 0.91, 0.50, 1.0)
		st_hover.border_color = Color(1.0, 1.0, 1.0, 1.0)
		btn.add_theme_color_override("font_color", Color(0.16, 0.12, 0.09, 1.0))
		btn.add_theme_color_override("font_hover_color", Color(0.10, 0.08, 0.06, 1.0))
		btn.add_theme_color_override("font_pressed_color", Color(0.16, 0.12, 0.09, 1.0))
	else:
		st_norm.bg_color = Color(0.14, 0.17, 0.24, 0.96)
		st_norm.border_color = Color(0.95, 0.94, 0.88, 0.88)
		st_hover.bg_color = Color(0.20, 0.24, 0.33, 1.0)
		st_hover.border_color = Color(0.98, 0.86, 0.44, 1.0)
		btn.add_theme_color_override("font_color", Color(0.96, 0.95, 0.90, 1.0))
		btn.add_theme_color_override("font_hover_color", Color(1.0, 0.88, 0.42, 1.0))
		btn.add_theme_color_override("font_pressed_color", Color(0.95, 0.78, 0.28, 1.0))

	btn.add_theme_stylebox_override("normal", st_norm)
	btn.add_theme_stylebox_override("hover", st_hover)
	btn.add_theme_stylebox_override("pressed", st_hover)

	btn.mouse_entered.connect(func():
		if _started:
			return
		var tw := create_tween().set_parallel(true)
		tw.tween_property(holder, "scale", Vector2(1.04, 1.04), 0.10)
		tw.tween_property(holder, "position:x", pos.x - 10.0, 0.10)
	)
	btn.mouse_exited.connect(func():
		if _started:
			return
		var tw := create_tween().set_parallel(true)
		tw.tween_property(holder, "scale", Vector2.ONE, 0.10)
		tw.tween_property(holder, "position:x", pos.x, 0.10)
	)
	btn.pressed.connect(callback)
	holder.add_child(btn)

	return holder


func _on_start_pressed() -> void:
	if _started:
		return
	_started = true

	AudioManager.play_sfx("ui_click", -3.0, 0.03)
	_settings_panel.visible = false
	_credits_panel.visible = false

	# Animasi menggeser seluruh panel miring (garis potong, judul, dan 3 tombol) keluar ke kanan!
	var slide_tw := create_tween().set_parallel(true)
	slide_tw.tween_property(_slash_panel, "position:x", _vp_size.x * 0.72, 0.78).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	slide_tw.tween_property(_slash_panel, "modulate:a", 0.0, 0.45).set_delay(0.36).set_trans(Tween.TRANS_SINE)

	await slide_tw.finished
	_slash_panel.visible = false

	# Langsung mulai ComicCutscene di atas frame kereta yang sama (0 blank screen)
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
			"text": "Keringat dingin menetes di pelipis Raka. Di tengah himpitan kerumunan dan tatapan canggung orang-orang di sekitar, dada terasa sesak. Bahkan perjalanan pulang pun tidak lagi menjadi miliknya sendiri.",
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

	await GameManager.transition_to_scene(DAY1_SCENE_PATH, 0.0, 0.0, true)


func _on_settings_pressed() -> void:
	if _started:
		return
	AudioManager.play_sfx("ui_click", -4.0, 0.04)
	_credits_panel.visible = false
	_settings_panel.visible = not _settings_panel.visible


func _on_credits_pressed() -> void:
	if _started:
		return
	AudioManager.play_sfx("ui_click", -4.0, 0.04)
	_settings_panel.visible = false
	_credits_panel.visible = not _credits_panel.visible


func _build_settings_popup(vp: Vector2) -> void:
	_settings_panel = PanelContainer.new()
	var p_size := Vector2(440, 320)
	_settings_panel.size = p_size
	_settings_panel.position = (vp - p_size) * 0.5
	_settings_panel.visible = false

	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.07, 0.08, 0.11, 0.97)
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
	head.add_theme_font_override("font", FONT_BOLD)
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


func _build_credits_popup(vp: Vector2) -> void:
	_credits_panel = PanelContainer.new()
	var p_size := Vector2(600, 495)
	_credits_panel.size = p_size
	_credits_panel.position = (vp - p_size) * 0.5
	_credits_panel.visible = false

	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.07, 0.09, 0.13, 0.97)
	st.border_color = Color(0.95, 0.84, 0.42, 0.92)
	st.set_border_width_all(3)
	st.set_corner_radius_all(18)
	st.set_content_margin_all(24)
	_credits_panel.add_theme_stylebox_override("panel", st)
	add_child(_credits_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_credits_panel.add_child(v)

	var head := Label.new()
	head.text = "CREDITS  |  FOREACH() DEV."
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_override("font", FONT_BOLD)
	head.add_theme_font_size_override("font_size", 22)
	head.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	v.add_child(head)

	var team_hdr := Label.new()
	team_hdr.text = "Tim Pengembang"
	team_hdr.add_theme_font_override("font", FONT_BOLD)
	team_hdr.add_theme_font_size_override("font_size", 15)
	team_hdr.add_theme_color_override("font_color", Color(0.70, 0.88, 0.98))
	v.add_child(team_hdr)

	var members: Array[Array] = [
		["1. Muhammad Jawad Bufthem", "Game Programmer"],
		["2. Dean Satrio Arung Gesang", "Game Programmer"],
		["3. Abraham Calvin Paju", "Audio Designer"],
		["4. Hilmiya Royya", "Illustrator"],
		["5. Dini Ramadhani Az Zahra", "Illustrator"],
	]
	for pair in members:
		var row := HBoxContainer.new()
		v.add_child(row)

		var name_l := Label.new()
		name_l.text = str(pair[0])
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.add_theme_font_override("font", FONT_MEDIUM)
		name_l.add_theme_font_size_override("font_size", 14)
		name_l.add_theme_color_override("font_color", Color(0.96, 0.95, 0.92))
		row.add_child(name_l)

		var role_l := Label.new()
		role_l.text = str(pair[1])
		role_l.add_theme_font_override("font", FONT_BOLD)
		role_l.add_theme_font_size_override("font_size", 13)
		role_l.add_theme_color_override("font_color", Color(0.98, 0.86, 0.44))
		row.add_child(role_l)

	var sep := HSeparator.new()
	v.add_child(sep)

	var audio_hdr := Label.new()
	audio_hdr.text = "Sumber Musik & Efek Suara (SFX)"
	audio_hdr.add_theme_font_override("font", FONT_BOLD)
	audio_hdr.add_theme_font_size_override("font_size", 15)
	audio_hdr.add_theme_color_override("font_color", Color(0.70, 0.88, 0.98))
	v.add_child(audio_hdr)

	var audio_body := Label.new()
	audio_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	audio_body.add_theme_font_override("font", FONT_MEDIUM)
	audio_body.add_theme_font_size_override("font_size", 13)
	audio_body.add_theme_color_override("font_color", Color(0.86, 0.88, 0.92))
	audio_body.text = (
		"• Musik Latar (BGM) & Komposisi Tema: Dirancang oleh Abraham Calvin Paju (Audio Designer) bersama sintesis instrumen prosedural WAV dalam game.\n"
		+ "• Efek Suara (SFX) Interaksi, Napas, Api Unggun, Mancing, & Suara Warga: Dibuat secara prosedural khusus untuk Where the Signal Ends serta dipadukan dengan audio bebas royalti (CC0 / OpenGameArt / Freesound — termasuk SFX langkah rumput oleh swuing, CC-BY 3.0)."
	)
	v.add_child(audio_body)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)

	var close_btn := Button.new()
	close_btn.text = "Tutup"
	close_btn.custom_minimum_size = Vector2(0, 38)
	close_btn.add_theme_font_override("font", FONT_BOLD)
	close_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0, 0.04)
		_credits_panel.visible = false
	)
	v.add_child(close_btn)
