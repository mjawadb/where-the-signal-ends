extends CanvasLayer
## Global / Scene Pause Menu — "Where the Signal Ends?"
## Tombol ESC (ui_cancel) untuk buka/tutup.
## Konsep: Diegetic Signal Interruption Overlay (selaras dengan MainMenu).

const MAIN_MENU_PATH := "res://scenes/ui/main_menu.tscn"

const FONT_BOLD := preload("res://assets/fonts/FredokaBold.ttf")
const FONT_MEDIUM := preload("res://assets/fonts/FredokaMedium.ttf")

const COL_INK_BLACK := Color(0.05, 0.05, 0.07, 1.0)
const COL_PANEL_DARK := Color(0.075, 0.08, 0.105, 0.96)
const COL_SURFACE := Color(0.12, 0.13, 0.16, 0.92)
const COL_SURFACE_HOVER := Color(0.18, 0.195, 0.245, 0.98)
const COL_PAPER_CREAM := Color(0.95, 0.93, 0.88, 1.0)
const COL_ACCENT_AMBER := Color(0.96, 0.78, 0.28, 1.0)
const COL_ACCENT_AMBER_HI := Color(1.0, 0.86, 0.44, 1.0)
const COL_ALERT_RED := Color(0.90, 0.28, 0.25, 1.0)
const COL_TEXT_MUTED := Color(0.66, 0.69, 0.75, 1.0)

const BTN_W := 356.0

var _root: Control
var _backdrop_fx: ColorRect
var _backdrop_mat: ShaderMaterial
var _menu_panel: PanelContainer
var _settings_panel: PanelContainer
var _confirm_panel: PanelContainer

var _bgm_slider: HSlider
var _bgm_val_lbl: Label
var _sfx_slider: HSlider
var _sfx_val_lbl: Label

var _day_badge_lbl: Label
var _signal_status_lbl: Label
var _standby_timer_lbl: Label
var _signal_bars: Array[ColorRect] = []

var _confirm_title_lbl: Label
var _confirm_desc_lbl: Label
var _pending_confirm_cb: Callable

var _title_letters: Array[Label] = []
var _btn_holders: Array[Control] = []
var _btn_buttons: Array[Button] = []

var _glitch_timer: float = 2.4
var _glitching: bool = false
var _fx_intensity: float = 0.0
var _pause_elapsed: float = 0.0

var _is_paused: bool = false
var _saved_ui_locked: bool = false


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_root.visible = false


func _process(delta: float) -> void:
	if not _is_paused:
		return

	_pause_elapsed += delta
	_fx_intensity = lerpf(_fx_intensity, 0.16, delta * 6.0)
	if is_instance_valid(_backdrop_mat):
		_backdrop_mat.set_shader_parameter("glitch_amt", _fx_intensity)

	# Update timer standby & kedipan bar sinyal lemah
	if is_instance_valid(_standby_timer_lbl):
		var mins := int(_pause_elapsed) / 60
		var secs := int(_pause_elapsed) % 60
		_standby_timer_lbl.text = "STANDBY %02d:%02d" % [mins, secs]

	var pulse := 0.35 + 0.65 * absf(sin(_pause_elapsed * 2.6))
	if not _signal_bars.is_empty() and is_instance_valid(_signal_bars[0]):
		_signal_bars[0].modulate.a = pulse

	if not _menu_panel.visible:
		return

	_glitch_timer -= delta
	if _glitch_timer <= 0.0 and not _glitching:
		_glitch_timer = randf_range(2.8, 5.4)
		_glitch_pause_title()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		var cur_scene := get_tree().current_scene
		if cur_scene != null and cur_scene is MainMenu:
			return

		if _is_paused and _confirm_panel.visible:
			get_viewport().set_input_as_handled()
			AudioManager.play_sfx("ui_click", -4.0, 0.04)
			_switch_panel(_confirm_panel, _menu_panel)
			return

		if _is_paused and _settings_panel.visible:
			get_viewport().set_input_as_handled()
			AudioManager.play_sfx("ui_click", -4.0, 0.04)
			_switch_panel(_settings_panel, _menu_panel)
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
	_pause_elapsed = 0.0
	_fx_intensity = 0.85
	_saved_ui_locked = GameManager.is_ui_locked
	GameManager.is_ui_locked = true

	_refresh_scene_telemetry()

	_bgm_slider.set_value_no_signal(AudioManager.get_bgm_volume())
	_bgm_val_lbl.text = "%d%%" % int(round(AudioManager.get_bgm_volume() * 100.0))
	_sfx_slider.set_value_no_signal(AudioManager.get_sfx_volume())
	_sfx_val_lbl.text = "%d%%" % int(round(AudioManager.get_sfx_volume() * 100.0))

	_settings_panel.visible = false
	_confirm_panel.visible = false
	_menu_panel.visible = true
	_root.visible = true

	_backdrop_fx.modulate.a = 0.0
	_menu_panel.scale = Vector2(0.93, 0.93)
	_menu_panel.modulate.a = 0.0

	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	tw.tween_property(_backdrop_fx, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_menu_panel, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_menu_panel, "modulate:a", 1.0, 0.18)

	# Animasi staggered tombol masuk satu per satu
	for i in range(_btn_holders.size()):
		var h := _btn_holders[i]
		var target_x := 0.0
		h.position.x = -18.0
		h.modulate.a = 0.0
		var btw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
		btw.tween_property(h, "position:x", target_x, 0.22).set_delay(0.05 + 0.04 * float(i)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		btw.tween_property(h, "modulate:a", 1.0, 0.18).set_delay(0.05 + 0.04 * float(i))

	if not _btn_buttons.is_empty():
		_btn_buttons[0].grab_focus()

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
	_confirm_panel.visible = false
	GameManager.is_ui_locked = _saved_ui_locked

	AudioManager.play_sfx("ui_click", -4.0, 0.03)
	AudioManager.duck_bgm(false)


func _refresh_scene_telemetry() -> void:
	var scene_label := "LOKASI TIDAK DIKETAHUI"
	var cur := get_tree().current_scene
	if cur != null:
		var path := cur.scene_file_path.to_lower()
		if "day1" in path:
			scene_label = "HARI 01 // KAMAR KOST RAKA"
		elif "day2" in path:
			scene_label = "HARI 02 // LEMBAH TANPA SINYAL"
		elif "day3" in path:
			scene_label = "HARI 03 // JEJAK YANG TERPUTUS"
		elif "day4" in path:
			scene_label = "HARI 04 // KABUT DI BUKIT"
		elif "day5" in path:
			scene_label = "HARI 05 // FREKUENSI ASING"
		elif "day6" in path:
			scene_label = "HARI 06 // AMBANG BATAS"
		elif "day7" in path:
			scene_label = "HARI 07 // AKHIR PERJALANAN"
		elif not cur.name.is_empty():
			scene_label = "SEKTOR // %s" % cur.name.to_upper()

	if is_instance_valid(_day_badge_lbl):
		_day_badge_lbl.text = scene_label
	if is_instance_valid(_signal_status_lbl):
		_signal_status_lbl.text = "NO SIGNAL"


func _ask_confirmation(title_txt: String, desc_txt: String, on_confirm: Callable) -> void:
	_confirm_title_lbl.text = title_txt
	_confirm_desc_lbl.text = desc_txt
	_pending_confirm_cb = on_confirm
	_switch_panel(_menu_panel, _confirm_panel)


func _on_restart_pressed() -> void:
	AudioManager.play_sfx("ui_click", -4.0, 0.04)
	_ask_confirmation(
		"ULANGI ADEGAN INI?",
		"Seluruh progres yang belum tersimpan pada adegan saat ini akan diulang dari awal.",
		_execute_restart
	)


func _execute_restart() -> void:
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
	_switch_panel(_menu_panel, _settings_panel)


func _on_main_menu_pressed() -> void:
	AudioManager.play_sfx("ui_click", -4.0, 0.04)
	_ask_confirmation(
		"KEMBALI KE MENU UTAMA?",
		"Perjalanan saat ini akan dihentikan. Pastikan progres penting sudah tersimpan sebelum keluar.",
		_execute_main_menu
	)


func _execute_main_menu() -> void:
	AudioManager.play_sfx("ui_click", -3.0, 0.03)
	AudioManager.duck_bgm(false)
	AudioManager.stop_fire_loop()
	AudioManager.stop_breath_sfx()
	_is_paused = false
	GameManager.is_ui_locked = false
	get_tree().paused = false
	_root.visible = false
	get_tree().change_scene_to_file(MAIN_MENU_PATH)


func _switch_panel(from_panel: Control, to_panel: Control) -> void:
	_fx_intensity = 0.55
	from_panel.visible = false
	to_panel.visible = true
	to_panel.scale = Vector2(0.93, 0.93)
	to_panel.modulate.a = 0.0
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	tw.tween_property(to_panel, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(to_panel, "modulate:a", 1.0, 0.16)


func _glitch_pause_title() -> void:
	_glitching = true
	_fx_intensity = maxf(_fx_intensity, 0.48)
	for l in _title_letters:
		if not is_instance_valid(l):
			continue
		var base: Vector2 = l.get_meta("base")
		l.position = base + Vector2(randf_range(-4.0, 4.0), randf_range(-1.5, 1.5))
		l.modulate = Color(1.0, 0.88, 0.52, 0.45 if randf() < 0.35 else 1.0)
	await get_tree().create_timer(0.10, true).timeout
	for l in _title_letters:
		if not is_instance_valid(l):
			continue
		l.position = l.get_meta("base")
		l.modulate = Color.WHITE
	_glitching = false


# ---------------------------------------------------------------- build UI

func _build_ui() -> void:
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = Vector2(1280, 720)

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	# 1. Backdrop Shader: mengolah screen gameplay di belakang menjadi suram & bersinyal
	_build_backdrop_shader()

	# 2. Top Status Strip (Telemetri Sinyal & Lokasi)
	_build_top_telemetry_bar()

	# 3. Panel Utama Pause
	_menu_panel = PanelContainer.new()
	var m_size := Vector2(416.0, 456.0)
	_menu_panel.size = m_size
	_menu_panel.position = (vp - m_size) * 0.5
	_menu_panel.pivot_offset = m_size * 0.5

	var mst := StyleBoxFlat.new()
	mst.bg_color = COL_PANEL_DARK
	mst.border_color = COL_ACCENT_AMBER
	mst.set_border_width_all(2)
	mst.border_width_left = 6
	mst.set_corner_radius_all(6)
	mst.shadow_color = Color(0.0, 0.0, 0.0, 0.72)
	mst.shadow_size = 18
	mst.shadow_offset = Vector2(0.0, 10.0)
	mst.set_content_margin_all(26)
	_menu_panel.add_theme_stylebox_override("panel", mst)
	_root.add_child(_menu_panel)

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 12)
	_menu_panel.add_child(mv)

	# Header Judul dengan aksen miring & glitch halus
	var hdr_box := Control.new()
	hdr_box.custom_minimum_size = Vector2(BTN_W, 66.0)
	hdr_box.pivot_offset = Vector2(0.0, 33.0)
	hdr_box.rotation = -0.02
	hdr_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mv.add_child(hdr_box)

	var kicker := Label.new()
	kicker.text = "WHERE THE SIGNAL ENDS?"
	kicker.position = Vector2(2.0, 0.0)
	kicker.add_theme_font_override("font", FONT_BOLD)
	kicker.add_theme_font_size_override("font_size", 12)
	kicker.add_theme_color_override("font_color", COL_ACCENT_AMBER)
	hdr_box.add_child(kicker)

	_title_letters.clear()
	var word := "JEDA"
	var lx := 0.0
	for ch in word:
		var l := Label.new()
		l.text = ch
		l.position = Vector2(lx, 16.0)
		l.set_meta("base", l.position)
		l.add_theme_font_override("font", FONT_BOLD)
		l.add_theme_font_size_override("font_size", 38)
		l.add_theme_color_override("font_color", COL_PAPER_CREAM)
		l.add_theme_color_override("font_outline_color", COL_INK_BLACK)
		l.add_theme_constant_override("outline_size", 5)
		hdr_box.add_child(l)
		_title_letters.append(l)
		lx += FONT_BOLD.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x + 2.0

	# Sub-bar lokasi & status jeda
	var meta_row := HBoxContainer.new()
	mv.add_child(meta_row)

	_day_badge_lbl = Label.new()
	_day_badge_lbl.text = "HARI 01 // KAMAR KOST RAKA"
	_day_badge_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_day_badge_lbl.add_theme_font_override("font", FONT_MEDIUM)
	_day_badge_lbl.add_theme_font_size_override("font_size", 12)
	_day_badge_lbl.add_theme_color_override("font_color", COL_TEXT_MUTED)
	meta_row.add_child(_day_badge_lbl)

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(0, 1)
	divider.color = Color(0.28, 0.30, 0.36, 0.85)
	mv.add_child(divider)

	var btn_holder := Control.new()
	btn_holder.custom_minimum_size = Vector2(BTN_W, 256.0)
	btn_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mv.add_child(btn_holder)

	_btn_holders.clear()
	_btn_buttons.clear()

	var btn_specs: Array[Dictionary] = [
		{"text": "LANJUTKAN", "sub": "ESC", "primary": true, "danger": false, "tilt": -1.1, "cb": resume_game},
		{"text": "ULANGI ADEGAN", "sub": "", "primary": false, "danger": false, "tilt": 0.7, "cb": _on_restart_pressed},
		{"text": "PENGATURAN", "sub": "", "primary": false, "danger": false, "tilt": -0.6, "cb": _on_settings_pressed},
		{"text": "MENU UTAMA", "sub": "", "primary": false, "danger": true, "tilt": 0.8, "cb": _on_main_menu_pressed},
	]
	var cy := 4.0
	for spec in btn_specs:
		var node := _create_stamp_button(
			str(spec["text"]),
			str(spec["sub"]),
			bool(spec["primary"]),
			bool(spec["danger"]),
			float(spec["tilt"]),
			spec["cb"]
		)
		node.position = Vector2(0.0, cy)
		btn_holder.add_child(node)
		_btn_holders.append(node)
		cy += node.size.y + 12.0

	# Footer petunjuk singkat
	var hint_lbl := Label.new()
	hint_lbl.text = "Tekan [ESC] kapan saja untuk melanjutkan"
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.add_theme_font_override("font", FONT_MEDIUM)
	hint_lbl.add_theme_font_size_override("font_size", 11)
	hint_lbl.add_theme_color_override("font_color", Color(0.55, 0.58, 0.64, 0.9))
	mv.add_child(hint_lbl)

	_build_settings_popup(vp)
	_build_confirm_popup(vp)


func _build_backdrop_shader() -> void:
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float glitch_amt : hint_range(0.0, 1.0) = 0.16;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float band = floor(uv.y * 85.0);
	float jitter = (hash21(vec2(band, floor(TIME * 20.0))) - 0.5) * 0.012 * glitch_amt;

	float r = texture(screen_tex, uv + vec2(jitter + 0.0025 * glitch_amt, 0.0)).r;
	float g = texture(screen_tex, uv + vec2(jitter, 0.0)).g;
	float b = texture(screen_tex, uv + vec2(jitter - 0.0025 * glitch_amt, 0.0)).b;
	vec3 col = vec3(r, g, b);

	// Desaturasi suram & tint dingin liminal
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, vec3(luma), 0.72);
	col *= vec3(0.32, 0.36, 0.44);

	// Vignette gelap di pinggir layar
	vec2 d = uv - vec2(0.5);
	float vig = smoothstep(0.88, 0.22, length(d));
	col *= mix(0.28, 1.0, vig);

	// Scanline & grain mikro
	float scan = sin(uv.y * 620.0) * 0.025;
	float grain = (hash21(uv * 540.0 + fract(TIME * 15.0)) - 0.5) * 0.035;
	col = clamp(col - scan + grain, 0.0, 1.0);

	COLOR = vec4(col, 0.92);
}
"""
	_backdrop_mat = ShaderMaterial.new()
	_backdrop_mat.shader = sh
	_backdrop_mat.set_shader_parameter("glitch_amt", 0.16)

	_backdrop_fx = ColorRect.new()
	_backdrop_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop_fx.material = _backdrop_mat
	_backdrop_fx.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop_fx.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			if visible:
				resume_game()
	)
	_root.add_child(_backdrop_fx)


func _build_top_telemetry_bar() -> void:
	var top_bar := MarginContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.add_theme_constant_override("margin_left", 36)
	top_bar.add_theme_constant_override("margin_right", 36)
	top_bar.add_theme_constant_override("margin_top", 24)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(top_bar)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(hbox)

	# Kiri: Indikator Sinyal Terputus
	var sig_box := HBoxContainer.new()
	sig_box.add_theme_constant_override("separation", 8)
	sig_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(sig_box)

	var bars_wrap := HBoxContainer.new()
	bars_wrap.alignment = BoxContainer.ALIGNMENT_END
	bars_wrap.add_theme_constant_override("separation", 3)
	sig_box.add_child(bars_wrap)

	_signal_bars.clear()
	for i in range(4):
		var bar := ColorRect.new()
		bar.custom_minimum_size = Vector2(4.0, 6.0 + float(i) * 3.5)
		bar.size_flags_vertical = Control.SIZE_SHRINK_END
		bar.color = COL_ALERT_RED if i == 0 else Color(0.32, 0.35, 0.42, 0.45)
		bars_wrap.add_child(bar)
		_signal_bars.append(bar)

	_signal_status_lbl = Label.new()
	_signal_status_lbl.text = "NO SIGNAL"
	_signal_status_lbl.add_theme_font_override("font", FONT_BOLD)
	_signal_status_lbl.add_theme_font_size_override("font_size", 12)
	_signal_status_lbl.add_theme_color_override("font_color", COL_ALERT_RED)
	sig_box.add_child(_signal_status_lbl)

	# Kanan: Standby Timer
	_standby_timer_lbl = Label.new()
	_standby_timer_lbl.text = "STANDBY 00:00"
	_standby_timer_lbl.add_theme_font_override("font", FONT_MEDIUM)
	_standby_timer_lbl.add_theme_font_size_override("font_size", 12)
	_standby_timer_lbl.add_theme_color_override("font_color", COL_TEXT_MUTED)
	hbox.add_child(_standby_timer_lbl)


func _create_stamp_button(label_text: String, key_hint: String, is_primary: bool, is_danger: bool, tilt_deg: float, callback: Callable) -> Control:
	var b_height := 54.0 if is_primary else 46.0
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(BTN_W, b_height)
	holder.size = Vector2(BTN_W, b_height)
	holder.pivot_offset = Vector2(BTN_W, b_height) * 0.5
	holder.rotation_degrees = tilt_deg

	var accent_col := COL_ALERT_RED if is_danger else COL_ACCENT_AMBER

	var st_norm := StyleBoxFlat.new()
	st_norm.bg_color = COL_ACCENT_AMBER if is_primary else COL_SURFACE
	st_norm.border_color = COL_INK_BLACK if is_primary else accent_col
	st_norm.set_border_width_all(3 if is_primary else 0)
	if not is_primary:
		st_norm.border_width_left = 6
	st_norm.set_corner_radius_all(4)
	st_norm.content_margin_left = 18.0
	st_norm.content_margin_right = 44.0
	st_norm.shadow_color = Color(0.0, 0.0, 0.0, 0.60)
	st_norm.shadow_size = 1
	st_norm.shadow_offset = Vector2(4.0, 5.0)

	var st_hover: StyleBoxFlat = st_norm.duplicate()
	st_hover.bg_color = COL_ACCENT_AMBER_HI if is_primary else COL_SURFACE_HOVER
	st_hover.shadow_offset = Vector2(7.0, 8.0)

	var btn := Button.new()
	btn.text = label_text
	btn.position = Vector2.ZERO
	btn.size = Vector2(BTN_W, b_height)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", FONT_BOLD)
	btn.add_theme_font_size_override("font_size", 21 if is_primary else 18)
	btn.add_theme_stylebox_override("normal", st_norm)
	btn.add_theme_stylebox_override("hover", st_hover)
	btn.add_theme_stylebox_override("focus", st_hover)
	btn.add_theme_stylebox_override("pressed", st_hover)
	btn.add_theme_color_override("font_color", COL_INK_BLACK if is_primary else COL_PAPER_CREAM)
	btn.add_theme_color_override("font_hover_color", COL_INK_BLACK if is_primary else accent_col)
	btn.add_theme_color_override("font_focus_color", COL_INK_BLACK if is_primary else accent_col)
	holder.add_child(btn)
	_btn_buttons.append(btn)

	var scan_line := ColorRect.new()
	scan_line.position = Vector2(0.0, b_height - 3.0)
	scan_line.size = Vector2(0.0, 3.0)
	scan_line.color = COL_INK_BLACK if is_primary else accent_col
	scan_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(scan_line)

	if not key_hint.is_empty():
		var badge := Label.new()
		badge.text = key_hint
		badge.position = Vector2(BTN_W - 88.0, 0.0)
		badge.size = Vector2(42.0, b_height)
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_theme_font_override("font", FONT_BOLD)
		badge.add_theme_font_size_override("font_size", 11)
		badge.add_theme_color_override("font_color", Color(0.12, 0.12, 0.15, 0.72) if is_primary else COL_TEXT_MUTED)
		holder.add_child(badge)

	var arrow := Label.new()
	arrow.text = "▸"
	arrow.position = Vector2(BTN_W - 38.0, 0.0)
	arrow.size = Vector2(22.0, b_height)
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.add_theme_font_override("font", FONT_BOLD)
	arrow.add_theme_font_size_override("font_size", 20)
	arrow.add_theme_color_override("font_color", COL_INK_BLACK if is_primary else accent_col)
	holder.add_child(arrow)

	var on_focus_in := func():
		_fx_intensity = maxf(_fx_intensity, 0.28)
		AudioManager.play_sfx("ui_click", -14.0, 0.14)
		var old = holder.get_meta("hover_tw", null)
		if old is Tween and old.is_valid():
			old.kill()
		var tw := holder.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(holder, "scale", Vector2(1.04, 1.04), 0.16)
		tw.tween_property(holder, "rotation_degrees", 0.0, 0.16)
		tw.tween_property(arrow, "position:x", BTN_W - 30.0, 0.16)
		tw.tween_property(scan_line, "size:x", BTN_W, 0.20)
		holder.set_meta("hover_tw", tw)

	var on_focus_out := func():
		var old = holder.get_meta("hover_tw", null)
		if old is Tween and old.is_valid():
			old.kill()
		var tw := holder.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(holder, "scale", Vector2.ONE, 0.14)
		tw.tween_property(holder, "rotation_degrees", tilt_deg, 0.14)
		tw.tween_property(arrow, "position:x", BTN_W - 38.0, 0.14)
		tw.tween_property(scan_line, "size:x", 0.0, 0.14)
		holder.set_meta("hover_tw", tw)

	btn.mouse_entered.connect(func():
		btn.grab_focus()
		on_focus_in.call()
	)
	btn.mouse_exited.connect(on_focus_out)
	btn.focus_entered.connect(on_focus_in)
	btn.focus_exited.connect(on_focus_out)
	btn.pressed.connect(callback)

	return holder


func _build_confirm_popup(vp: Vector2) -> void:
	_confirm_panel = PanelContainer.new()
	var c_size := Vector2(430.0, 248.0)
	_confirm_panel.size = c_size
	_confirm_panel.position = (vp - c_size) * 0.5
	_confirm_panel.pivot_offset = c_size * 0.5
	_confirm_panel.visible = false

	var st := StyleBoxFlat.new()
	st.bg_color = COL_PANEL_DARK
	st.border_color = COL_ALERT_RED
	st.set_border_width_all(2)
	st.border_width_left = 6
	st.set_corner_radius_all(6)
	st.set_content_margin_all(24)
	_confirm_panel.add_theme_stylebox_override("panel", st)
	_root.add_child(_confirm_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_confirm_panel.add_child(v)

	var k_lbl := Label.new()
	k_lbl.text = "KONFIRMASI TINDAKAN"
	k_lbl.add_theme_font_override("font", FONT_BOLD)
	k_lbl.add_theme_font_size_override("font_size", 12)
	k_lbl.add_theme_color_override("font_color", COL_ALERT_RED)
	v.add_child(k_lbl)

	_confirm_title_lbl = Label.new()
	_confirm_title_lbl.text = "KONFIRMASI?"
	_confirm_title_lbl.add_theme_font_override("font", FONT_BOLD)
	_confirm_title_lbl.add_theme_font_size_override("font_size", 21)
	_confirm_title_lbl.add_theme_color_override("font_color", COL_PAPER_CREAM)
	v.add_child(_confirm_title_lbl)

	_confirm_desc_lbl = Label.new()
	_confirm_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirm_desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_confirm_desc_lbl.add_theme_font_override("font", FONT_MEDIUM)
	_confirm_desc_lbl.add_theme_font_size_override("font_size", 14)
	_confirm_desc_lbl.add_theme_color_override("font_color", COL_TEXT_MUTED)
	v.add_child(_confirm_desc_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	v.add_child(btn_row)

	var cancel_btn := Button.new()
	cancel_btn.text = "BATAL"
	cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_btn.custom_minimum_size = Vector2(0, 42)
	cancel_btn.focus_mode = Control.FOCUS_NONE
	cancel_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cancel_btn.add_theme_font_override("font", FONT_BOLD)
	cancel_btn.add_theme_font_size_override("font_size", 14)
	var cn := StyleBoxFlat.new()
	cn.bg_color = COL_SURFACE
	cn.border_color = COL_TEXT_MUTED
	cn.set_border_width_all(1)
	cn.set_corner_radius_all(4)
	var ch := cn.duplicate()
	ch.bg_color = COL_SURFACE_HOVER
	cancel_btn.add_theme_stylebox_override("normal", cn)
	cancel_btn.add_theme_stylebox_override("hover", ch)
	cancel_btn.add_theme_color_override("font_color", COL_PAPER_CREAM)
	cancel_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0, 0.04)
		_switch_panel(_confirm_panel, _menu_panel)
	)
	btn_row.add_child(cancel_btn)

	var ok_btn := Button.new()
	ok_btn.text = "YA, LANJUTKAN"
	ok_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ok_btn.custom_minimum_size = Vector2(0, 42)
	ok_btn.focus_mode = Control.FOCUS_NONE
	ok_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	ok_btn.add_theme_font_override("font", FONT_BOLD)
	ok_btn.add_theme_font_size_override("font_size", 14)
	var on := StyleBoxFlat.new()
	on.bg_color = COL_ALERT_RED
	on.set_corner_radius_all(4)
	var oh := on.duplicate()
	oh.bg_color = Color(0.98, 0.36, 0.33, 1.0)
	ok_btn.add_theme_stylebox_override("normal", on)
	ok_btn.add_theme_stylebox_override("hover", oh)
	ok_btn.add_theme_color_override("font_color", COL_PAPER_CREAM)
	ok_btn.pressed.connect(func():
		if _pending_confirm_cb.is_valid():
			_pending_confirm_cb.call()
	)
	btn_row.add_child(ok_btn)


func _build_settings_popup(vp: Vector2) -> void:
	_settings_panel = PanelContainer.new()
	var p_size := Vector2(460.0, 330.0)
	_settings_panel.size = p_size
	_settings_panel.position = (vp - p_size) * 0.5
	_settings_panel.pivot_offset = p_size * 0.5
	_settings_panel.visible = false

	var st := StyleBoxFlat.new()
	st.bg_color = COL_PANEL_DARK
	st.border_color = COL_ACCENT_AMBER
	st.set_border_width_all(2)
	st.border_width_left = 6
	st.set_corner_radius_all(6)
	st.set_content_margin_all(24)
	_settings_panel.add_theme_stylebox_override("panel", st)
	_root.add_child(_settings_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	_settings_panel.add_child(v)

	var hdr_row := HBoxContainer.new()
	v.add_child(hdr_row)

	var hdr_left := VBoxContainer.new()
	hdr_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_left.add_theme_constant_override("separation", 2)
	hdr_row.add_child(hdr_left)

	var k_lbl := Label.new()
	k_lbl.text = "PREFERENSI KERJA"
	k_lbl.add_theme_font_override("font", FONT_BOLD)
	k_lbl.add_theme_font_size_override("font_size", 12)
	k_lbl.add_theme_color_override("font_color", COL_ACCENT_AMBER)
	hdr_left.add_child(k_lbl)

	var t_lbl := Label.new()
	t_lbl.text = "PENGATURAN"
	t_lbl.add_theme_font_override("font", FONT_BOLD)
	t_lbl.add_theme_font_size_override("font_size", 22)
	t_lbl.add_theme_color_override("font_color", COL_PAPER_CREAM)
	hdr_left.add_child(t_lbl)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(36, 36)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close_btn.add_theme_font_override("font", FONT_BOLD)
	close_btn.add_theme_font_size_override("font_size", 15)
	var c_n := StyleBoxFlat.new()
	c_n.bg_color = COL_SURFACE
	c_n.border_color = COL_TEXT_MUTED
	c_n.set_border_width_all(1)
	c_n.set_corner_radius_all(4)
	var c_h := c_n.duplicate()
	c_h.bg_color = COL_ACCENT_AMBER
	c_h.border_color = COL_ACCENT_AMBER
	close_btn.add_theme_stylebox_override("normal", c_n)
	close_btn.add_theme_stylebox_override("hover", c_h)
	close_btn.add_theme_color_override("font_color", COL_PAPER_CREAM)
	close_btn.add_theme_color_override("font_hover_color", COL_INK_BLACK)
	close_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0, 0.04)
		_switch_panel(_settings_panel, _menu_panel)
	)
	hdr_row.add_child(close_btn)

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(0, 1)
	divider.color = Color(0.28, 0.30, 0.36, 0.8)
	v.add_child(divider)

	var cell_st := StyleBoxFlat.new()
	cell_st.bg_color = COL_SURFACE
	cell_st.border_color = Color(0.25, 0.27, 0.33, 0.9)
	cell_st.set_border_width_all(1)
	cell_st.set_corner_radius_all(4)
	cell_st.set_content_margin_all(12)

	# BGM
	var bgm_box := PanelContainer.new()
	bgm_box.add_theme_stylebox_override("panel", cell_st)
	v.add_child(bgm_box)

	var bgm_v := VBoxContainer.new()
	bgm_v.add_theme_constant_override("separation", 6)
	bgm_box.add_child(bgm_v)

	var bgm_row := HBoxContainer.new()
	bgm_v.add_child(bgm_row)

	var bgm_lbl := Label.new()
	bgm_lbl.text = "Volume Musik (BGM)"
	bgm_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bgm_lbl.add_theme_font_override("font", FONT_MEDIUM)
	bgm_lbl.add_theme_font_size_override("font_size", 14)
	bgm_lbl.add_theme_color_override("font_color", COL_PAPER_CREAM)
	bgm_row.add_child(bgm_lbl)

	_bgm_val_lbl = Label.new()
	_bgm_val_lbl.text = "%d%%" % int(round(AudioManager.get_bgm_volume() * 100.0))
	_bgm_val_lbl.add_theme_font_override("font", FONT_BOLD)
	_bgm_val_lbl.add_theme_font_size_override("font_size", 14)
	_bgm_val_lbl.add_theme_color_override("font_color", COL_ACCENT_AMBER)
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
	bgm_v.add_child(_bgm_slider)

	# SFX
	var sfx_box := PanelContainer.new()
	sfx_box.add_theme_stylebox_override("panel", cell_st)
	v.add_child(sfx_box)

	var sfx_v := VBoxContainer.new()
	sfx_v.add_theme_constant_override("separation", 6)
	sfx_box.add_child(sfx_v)

	var sfx_row := HBoxContainer.new()
	sfx_v.add_child(sfx_row)

	var sfx_lbl := Label.new()
	sfx_lbl.text = "Volume Efek Suara (SFX)"
	sfx_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sfx_lbl.add_theme_font_override("font", FONT_MEDIUM)
	sfx_lbl.add_theme_font_size_override("font_size", 14)
	sfx_lbl.add_theme_color_override("font_color", COL_PAPER_CREAM)
	sfx_row.add_child(sfx_lbl)

	_sfx_val_lbl = Label.new()
	_sfx_val_lbl.text = "%d%%" % int(round(AudioManager.get_sfx_volume() * 100.0))
	_sfx_val_lbl.add_theme_font_override("font", FONT_BOLD)
	_sfx_val_lbl.add_theme_font_size_override("font_size", 14)
	_sfx_val_lbl.add_theme_color_override("font_color", COL_ACCENT_AMBER)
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
	sfx_v.add_child(_sfx_slider)

	var fs_btn := Button.new()
	fs_btn.text = "Ganti Mode Layar Penuh (Fullscreen)"
	fs_btn.custom_minimum_size = Vector2(0, 42)
	fs_btn.focus_mode = Control.FOCUS_NONE
	fs_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	fs_btn.add_theme_font_override("font", FONT_BOLD)
	fs_btn.add_theme_font_size_override("font_size", 14)
	var fs_n := StyleBoxFlat.new()
	fs_n.bg_color = COL_ACCENT_AMBER
	fs_n.set_corner_radius_all(4)
	var fs_h := fs_n.duplicate()
	fs_h.bg_color = COL_ACCENT_AMBER_HI
	fs_btn.add_theme_stylebox_override("normal", fs_n)
	fs_btn.add_theme_stylebox_override("hover", fs_h)
	fs_btn.add_theme_stylebox_override("pressed", fs_h)
	fs_btn.add_theme_color_override("font_color", COL_INK_BLACK)
	fs_btn.add_theme_color_override("font_hover_color", COL_INK_BLACK)
	fs_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0, 0.04)
		var is_fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_WINDOWED if is_fs else DisplayServer.WINDOW_MODE_FULLSCREEN
		)
	)
	v.add_child(fs_btn)
