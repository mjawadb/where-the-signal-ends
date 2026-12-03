extends CanvasLayer
## Global / Scene Pause Menu — "Where the Signal Ends"
## Tombol ESC (ui_cancel) untuk buka/tutup.
## Pilihan: Resume, Restart, Settings (identik dengan MainMenu), Main Menu.

const MAIN_MENU_PATH := "res://scenes/ui/main_menu.tscn"

var _root: Control
var _menu_panel: PanelContainer
var _settings_panel: PanelContainer
var _bgm_slider: HSlider
var _bgm_val_lbl: Label
var _sfx_slider: HSlider
var _sfx_val_lbl: Label

var _is_paused: bool = false
var _saved_ui_locked: bool = false


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_root.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return

	var cur_scene := get_tree().current_scene
	if cur_scene != null and cur_scene is MainMenu:
		return

	if _is_paused and _settings_panel.visible:
		get_viewport().set_input_as_handled()
		AudioManager.play_sfx("ui_click", -4.0, 0.04)
		_settings_panel.visible = false
		_menu_panel.visible = true
		return

	if not _is_paused and GameManager.is_ui_locked:
		return

	get_viewport().set_input_as_handled()
	if _is_paused:
		resume_game()
	else:
		pause_game()


func pause_game() -> void:
	if _is_paused:
		return
	_is_paused = true
	_saved_ui_locked = GameManager.is_ui_locked
	GameManager.is_ui_locked = true

	# Sinkronkan nilai slider dengan kondisi AudioManager terkini
	_bgm_slider.set_value_no_signal(AudioManager.get_bgm_volume())
	_bgm_val_lbl.text = "%d%%" % int(round(AudioManager.get_bgm_volume() * 100.0))
	_sfx_slider.set_value_no_signal(AudioManager.get_sfx_volume())
	_sfx_val_lbl.text = "%d%%" % int(round(AudioManager.get_sfx_volume() * 100.0))

	_settings_panel.visible = false
	_menu_panel.visible = true
	_root.visible = true

	AudioManager.play_sfx("ui_click", -4.0, 0.03)
	AudioManager.duck_bgm(true)
	get_tree().paused = true


func resume_game() -> void:
	if not _is_paused:
		return
	_is_paused = false
	get_tree().paused = false
	_root.visible = false
	_settings_panel.visible = false
	GameManager.is_ui_locked = _saved_ui_locked

	AudioManager.play_sfx("ui_click", -4.0, 0.03)
	AudioManager.duck_bgm(false)


func _on_restart_pressed() -> void:
	AudioManager.play_sfx("ui_click", -3.0, 0.03)
	AudioManager.duck_bgm(false)
	AudioManager.stop_fire_loop()
	AudioManager.stop_breath_sfx()
	_is_paused = false
	GameManager.is_ui_locked = false
	get_tree().paused = false
	_root.visible = false
	get_tree().reload_current_scene()


func _on_settings_pressed() -> void:
	AudioManager.play_sfx("ui_click", -4.0, 0.04)
	_menu_panel.visible = false
	_settings_panel.visible = true


func _on_main_menu_pressed() -> void:
	AudioManager.play_sfx("ui_click", -3.0, 0.03)
	AudioManager.duck_bgm(false)
	AudioManager.stop_fire_loop()
	AudioManager.stop_breath_sfx()
	_is_paused = false
	GameManager.is_ui_locked = false
	get_tree().paused = false
	_root.visible = false
	get_tree().change_scene_to_file(MAIN_MENU_PATH)


func _build_ui() -> void:
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = Vector2(1280, 720)

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.04, 0.07, 0.78)
	_root.add_child(dim)

	_menu_panel = PanelContainer.new()
	var m_size := Vector2(380, 350)
	_menu_panel.size = m_size
	_menu_panel.position = (vp - m_size) * 0.5

	var mst := StyleBoxFlat.new()
	mst.bg_color = Color(0.07, 0.08, 0.11, 0.96)
	mst.border_color = Color(0.95, 0.84, 0.42, 0.90)
	mst.set_border_width_all(3)
	mst.set_corner_radius_all(16)
	mst.set_content_margin_all(24)
	_menu_panel.add_theme_stylebox_override("panel", mst)
	_root.add_child(_menu_panel)

	var mv := VBoxContainer.new()
	mv.alignment = BoxContainer.ALIGNMENT_CENTER
	mv.add_theme_constant_override("separation", 12)
	_menu_panel.add_child(mv)

	var title := Label.new()
	title.text = "JEDA PERMAINAN"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	mv.add_child(title)

	var sub := Label.new()
	sub.text = "Where the Signal Ends"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", Color(0.72, 0.76, 0.84))
	mv.add_child(sub)

	var sep := Control.new()
	sep.custom_minimum_size = Vector2(0, 4)
	mv.add_child(sep)

	mv.add_child(_make_menu_button("Resume", resume_game))
	mv.add_child(_make_menu_button("Restart", _on_restart_pressed))
	mv.add_child(_make_menu_button("Settings", _on_settings_pressed))
	mv.add_child(_make_menu_button("Main Menu", _on_main_menu_pressed))

	_build_settings_popup(vp)


func _make_menu_button(label_text: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(0, 42)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.88, 0.36))
	btn.add_theme_color_override("font_pressed_color", Color(0.95, 0.72, 0.22))

	var st_norm := StyleBoxFlat.new()
	st_norm.bg_color = Color(0.11, 0.13, 0.18, 0.96)
	st_norm.border_color = Color(0.92, 0.94, 0.98, 0.30)
	st_norm.set_border_width_all(2)
	st_norm.set_corner_radius_all(10)

	var st_hover := st_norm.duplicate()
	st_hover.bg_color = Color(0.16, 0.19, 0.26, 0.98)
	st_hover.border_color = Color(1.0, 0.88, 0.36, 0.95)
	st_hover.set_border_width_all(2)

	btn.add_theme_stylebox_override("normal", st_norm)
	btn.add_theme_stylebox_override("hover", st_hover)
	btn.add_theme_stylebox_override("pressed", st_hover)
	btn.pressed.connect(callback)
	return btn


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
	_root.add_child(_settings_panel)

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

	_bgm_val_lbl = Label.new()
	_bgm_val_lbl.text = "%d%%" % int(round(AudioManager.get_bgm_volume() * 100.0))
	_bgm_val_lbl.add_theme_font_size_override("font_size", 14)
	_bgm_val_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	bgm_row.add_child(_bgm_val_lbl)

	_bgm_slider = HSlider.new()
	_bgm_slider.min_value = 0.0
	_bgm_slider.max_value = 1.0
	_bgm_slider.step = 0.05
	_bgm_slider.value = AudioManager.get_bgm_volume()
	_bgm_slider.value_changed.connect(func(val: float):
		AudioManager.set_bgm_volume(val)
		_bgm_val_lbl.text = "%d%%" % int(round(val * 100.0))
	)
	v.add_child(_bgm_slider)

	var sfx_row := HBoxContainer.new()
	v.add_child(sfx_row)

	var sfx_lbl := Label.new()
	sfx_lbl.text = "Efek Suara (SFX)"
	sfx_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sfx_lbl.add_theme_font_size_override("font_size", 14)
	sfx_row.add_child(sfx_lbl)

	_sfx_val_lbl = Label.new()
	_sfx_val_lbl.text = "%d%%" % int(round(AudioManager.get_sfx_volume() * 100.0))
	_sfx_val_lbl.add_theme_font_size_override("font_size", 14)
	_sfx_val_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	sfx_row.add_child(_sfx_val_lbl)

	_sfx_slider = HSlider.new()
	_sfx_slider.min_value = 0.0
	_sfx_slider.max_value = 1.0
	_sfx_slider.step = 0.05
	_sfx_slider.value = AudioManager.get_sfx_volume()
	_sfx_slider.value_changed.connect(func(val: float):
		AudioManager.set_sfx_volume(val)
		_sfx_val_lbl.text = "%d%%" % int(round(val * 100.0))
		AudioManager.play_sfx("ui_click", -4.0, 0.02)
	)
	v.add_child(_sfx_slider)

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
		_menu_panel.visible = true
	)
	v.add_child(close_btn)
