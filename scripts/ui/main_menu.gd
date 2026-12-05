class_name MainMenu
extends Control
## Main Menu: Uncanny Liminal Atmosphere.
## Shader color-grading suram aktif di menu, lalu meluruh mulus ke 0.0
## saat Mulai ditekan agar Panel 1 di ComicCutscene tetap murni tanpa patahan.

const BG_PANEL_1 := preload("res://assets/art/cutscenes/day_1_panel_1.jpg")
const DAY1_SCENE_PATH := "res://scenes/world/day1_room.tscn"

const FONT_BOLD := preload("res://assets/fonts/FredokaBold.ttf")
const FONT_MEDIUM := preload("res://assets/fonts/FredokaMedium.ttf")

const COL_INK_BLACK := Color(0.05, 0.05, 0.07, 1.0)
const COL_PANEL_DARK := Color(0.08, 0.085, 0.11, 0.95)
const COL_SURFACE := Color(0.12, 0.13, 0.16, 0.90)
const COL_SURFACE_HOVER := Color(0.18, 0.19, 0.24, 0.98)
const COL_PAPER_CREAM := Color(0.95, 0.93, 0.88, 1.0)
const COL_ACCENT_AMBER := Color(0.96, 0.78, 0.28, 1.0)
const COL_ACCENT_AMBER_HI := Color(1.0, 0.86, 0.44, 1.0)
const COL_TEXT_MUTED := Color(0.68, 0.70, 0.75, 1.0)

const MARGIN_X := 72.0
const TITLE_FONT := 96
const LINE_STEP := 86.0
const MENU_Y := 340.0
const BTN_W := 330.0

var _bg_tex: TextureRect
var _atmo_mat: ShaderMaterial
var _signal_fx_rect: ColorRect
var _signal_mat: ShaderMaterial
var _ui_layer: Control
var _modal_dimmer: ColorRect
var _settings_panel: Control
var _credits_panel: Control
var _vp_size: Vector2 = Vector2(1280.0, 720.0)
var _started: bool = false

var _title_letters: Array[Label] = []
var _signal_word_letters: Array[Label] = []
var _title_extras: Array[CanvasItem] = []

var _time: float = 0.0
var _rail_bump_timer: float = 2.2
var _rail_bump_offset: Vector2 = Vector2.ZERO
var _flicker_timer: float = 4.2
var _light_level: float = 1.0
var _glitching: bool = false
var _glitch_timer: float = 3.8
var _signal_intensity: float = 0.0
var _grade_strength: float = 1.0


func _ready() -> void:
	var vp := get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = Vector2(1280.0, 720.0)
	_vp_size = vp

	_build_ui(vp)
	_play_entrance_transition(vp)
	_play_title_slam()
	AudioManager.set_world_stress_bgm(85)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and is_instance_valid(_modal_dimmer) and _modal_dimmer.visible:
		AudioManager.play_sfx("ui_click", -4.0, 0.04)
		_close_all_popups()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if is_instance_valid(_atmo_mat):
		_atmo_mat.set_shader_parameter("grade_strength", _grade_strength)
		_atmo_mat.set_shader_parameter("light_level", _light_level)

	if _started:
		return

	_time += delta

	# 1. Ambient guncangan kereta (sway halus + hentakan sambungan rel periodik)
	_rail_bump_timer -= delta
	if _rail_bump_timer <= 0.0:
		_rail_bump_timer = randf_range(1.8, 3.4)
		_trigger_rail_clack()

	if is_instance_valid(_bg_tex):
		var sway_x := sin(_time * 1.35) * 4.5 + sin(_time * 3.1) * 1.2
		var sway_y := cos(_time * 2.1) * 2.5
		_bg_tex.position = Vector2(sway_x, sway_y) + _rail_bump_offset
		_bg_tex.rotation_degrees = sin(_time * 0.9) * 0.22

	# 2. Kedipan lampu neon kabin + gangguan sinyal atmosferik
	_flicker_timer -= delta
	if _flicker_timer <= 0.0:
		_flicker_timer = randf_range(4.5, 8.5)
		_trigger_cabin_flicker()

	# 3. Gangguan khusus pada kata "SIGNAL" & "?"
	_glitch_timer -= delta
	if _glitch_timer <= 0.0 and not _glitching:
		_glitch_timer = randf_range(3.2, 6.2)
		_glitch_signal_word()

	# Update shader interferensi halus
	_signal_intensity = lerpf(_signal_intensity, 0.0, delta * 9.0)
	if is_instance_valid(_signal_mat):
		_signal_mat.set_shader_parameter("intensity", _signal_intensity)


# ---------------------------------------------------------------- util

func _y(v: float) -> float:
	return v * _vp_size.y / 720.0


func _make_label(txt: String, font: Font, size: int, col: Color, outline: int = 0) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", COL_INK_BLACK)
		l.add_theme_constant_override("outline_size", outline)
	return l


# ---------------------------------------------------------------- atmosfer & motif sinyal

func _trigger_rail_clack() -> void:
	var tw := create_tween()
	tw.tween_property(self, "_rail_bump_offset", Vector2(0.0, -4.0), 0.05).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(self, "_rail_bump_offset", Vector2(0.0, 1.5), 0.07)
	tw.tween_interval(0.11)
	tw.tween_property(self, "_rail_bump_offset", Vector2(0.0, -3.0), 0.05)
	tw.tween_property(self, "_rail_bump_offset", Vector2.ZERO, 0.12).set_trans(Tween.TRANS_SINE)


func _trigger_cabin_flicker() -> void:
	_signal_intensity = 0.50
	var tw := create_tween()
	tw.tween_property(self, "_light_level", 0.52, 0.035)
	tw.tween_property(self, "_light_level", 0.94, 0.045)
	tw.tween_interval(0.07)
	tw.tween_property(self, "_light_level", 0.44, 0.03)
	tw.tween_property(self, "_light_level", 1.0, 0.16).set_trans(Tween.TRANS_SINE)


func _glitch_signal_word() -> void:
	_glitching = true
	_signal_intensity = maxf(_signal_intensity, 0.38)
	for l in _signal_word_letters:
		if not is_instance_valid(l):
			continue
		var base: Vector2 = l.get_meta("base")
		l.position = base + Vector2(randf_range(-6.0, 6.0), randf_range(-2.5, 2.5))
		l.modulate = Color(1.0, 0.88, 0.55, 0.45 if randf() < 0.35 else 1.0)
	await get_tree().create_timer(0.11).timeout
	for l in _signal_word_letters:
		if not is_instance_valid(l):
			continue
		l.position = l.get_meta("base")
		l.modulate = Color.WHITE
	_glitching = false


# ---------------------------------------------------------------- intro & animasi judul

func _play_entrance_transition(vp: Vector2) -> void:
	var fade_in := ColorRect.new()
	fade_in.position = Vector2.ZERO
	fade_in.size = vp
	fade_in.color = Color(0.02, 0.02, 0.03, 1.0)
	fade_in.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade_in)

	if is_instance_valid(_ui_layer):
		_ui_layer.modulate.a = 0.0

	var tw := create_tween().set_parallel(true)
	tw.tween_property(fade_in, "modulate:a", 0.0, 1.1).set_trans(Tween.TRANS_SINE)
	if is_instance_valid(_ui_layer):
		tw.tween_property(_ui_layer, "modulate:a", 1.0, 0.65).set_delay(0.25).set_trans(Tween.TRANS_SINE)
	tw.chain().tween_callback(fade_in.queue_free)


func _play_title_slam() -> void:
	var i := 0
	for l in _title_letters:
		var base: Vector2 = l.get_meta("base")
		l.modulate.a = 0.0
		var tw := create_tween().set_parallel(true)
		tw.tween_property(l, "position:y", base.y, 0.5).from(base.y - 260.0).set_delay(0.45 + 0.045 * float(i)).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_property(l, "modulate:a", 1.0, 0.12).set_delay(0.45 + 0.045 * float(i))
		i += 1

	var settle := 0.45 + 0.045 * float(_title_letters.size()) + 0.4
	for e in _title_extras:
		e.modulate.a = 0.0
		create_tween().tween_property(e, "modulate:a", 1.0, 0.3).set_delay(settle)

	get_tree().create_timer(settle + 0.25).timeout.connect(_glitch_signal_word)


# ---------------------------------------------------------------- build

func _build_ui(vp: Vector2) -> void:
	# 1. Background Panel 1 dengan Shader Uncanny/Gloomy Grading
	_bg_tex = TextureRect.new()
	_bg_tex.position = Vector2.ZERO
	_bg_tex.size = vp
	_bg_tex.pivot_offset = vp * 0.5
	_bg_tex.scale = Vector2(1.04, 1.04)
	_bg_tex.texture = BG_PANEL_1
	_bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_tex.material = _create_uncanny_bg_material()
	add_child(_bg_tex)

	# 2. Overlay Shader Interferensi Sinyal (aktif singkat saat flicker/glitch/hover)
	_build_signal_overlay(vp)

	# 3. Layer UI (Hanya Judul & Tombol)
	_ui_layer = Control.new()
	_ui_layer.position = Vector2.ZERO
	_ui_layer.size = vp
	_ui_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui_layer)

	# Gradasi gelap sisi kiri untuk kontras tipografi & tombol
	var side_grad := Gradient.new()
	side_grad.colors = PackedColorArray([
		Color(0.03, 0.035, 0.05, 0.86),
		Color(0.03, 0.035, 0.05, 0.38),
		Color(0.03, 0.035, 0.05, 0.0),
	])
	side_grad.offsets = PackedFloat32Array([0.0, 0.46, 0.78])
	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = side_grad
	grad_tex.fill_from = Vector2(0.0, 0.5)
	grad_tex.fill_to = Vector2(1.0, 0.5)

	var left_scrim := TextureRect.new()
	left_scrim.position = Vector2.ZERO
	left_scrim.size = vp
	left_scrim.texture = grad_tex
	left_scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	left_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(left_scrim)

	_build_title()
	_build_menu()

	# 4. Dimmer & Modal
	_modal_dimmer = ColorRect.new()
	_modal_dimmer.position = Vector2.ZERO
	_modal_dimmer.size = vp
	_modal_dimmer.color = Color(0.02, 0.02, 0.03, 0.76)
	_modal_dimmer.visible = false
	add_child(_modal_dimmer)

	_build_settings_popup(vp)
	_build_credits_popup(vp)


func _create_uncanny_bg_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform float grade_strength : hint_range(0.0, 1.0) = 1.0;
uniform float light_level : hint_range(0.0, 1.2) = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec4 orig = texture(TEXTURE, UV);
	vec3 col = orig.rgb;

	// 1. Tekan saturasi & ubah nuansa ke dingin/sickly fluorescent slate
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	vec3 desaturated = mix(col, vec3(luma), 0.48);
	// Bayangan ditarik ke biru-kehijauan suram, highlight sedikit pucat kehijauan
	vec3 shadow_tint = vec3(0.76, 0.84, 0.94);
	vec3 high_tint = vec3(0.90, 0.95, 0.92);
	vec3 graded = desaturated * mix(shadow_tint, high_tint, smoothstep(0.15, 0.85, luma));

	// 2. Perdalam bayangan & kurangi kecerahan keseluruhan
	graded = pow(max(graded, vec3(0.0)), vec3(1.24)) * 0.74;

	// 3. Vignette gelap yang menekan sudut kabin (isolasi emosional)
	vec2 centered = UV - vec2(0.55, 0.48);
	float dist = length(centered * vec2(1.15, 1.05));
	float vig = smoothstep(0.92, 0.28, dist);
	graded *= mix(0.32, 1.0, vig);

	// 4. Dengung lampu neon halus + film grain uncanny
	float hum = 0.97 + 0.03 * sin(TIME * 38.0);
	float grain = (hash21(UV * 640.0 + fract(TIME * 17.0)) - 0.5) * 0.045;
	graded = graded * hum * light_level + vec3(grain);

	// Campurkan berdasarkan grade_strength (1.0 di menu -> 0.0 mulus saat mulai)
	vec3 final_rgb = mix(orig.rgb, clamp(graded, 0.0, 1.0), grade_strength);
	COLOR = vec4(final_rgb, orig.a);
}
"""
	_atmo_mat = ShaderMaterial.new()
	_atmo_mat.shader = sh
	_atmo_mat.set_shader_parameter("grade_strength", 1.0)
	_atmo_mat.set_shader_parameter("light_level", 1.0)
	return _atmo_mat


func _build_signal_overlay(vp: Vector2) -> void:
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;

float hash(float n) {
	return fract(sin(n) * 43758.5453123);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	if (intensity <= 0.001) {
		COLOR = vec4(0.0);
	} else {
		float band = floor(uv.y * 90.0 + TIME * 18.0);
		float jitter = (hash(band + floor(TIME * 24.0)) - 0.5) * 0.018 * intensity;
		float scan = sin(uv.y * 650.0 + TIME * 12.0) * 0.04 * intensity;

		vec2 r_uv = uv + vec2(jitter + 0.004 * intensity, 0.0);
		vec2 g_uv = uv + vec2(jitter, 0.0);
		vec2 b_uv = uv + vec2(jitter - 0.004 * intensity, 0.0);

		float r = texture(screen_tex, r_uv).r;
		float g = texture(screen_tex, g_uv).g;
		float b = texture(screen_tex, b_uv).b;

		vec3 col = vec3(r, g, b) - scan;
		COLOR = vec4(col, intensity * 0.65);
	}
}
"""
	_signal_mat = ShaderMaterial.new()
	_signal_mat.shader = sh
	_signal_mat.set_shader_parameter("intensity", 0.0)

	_signal_fx_rect = ColorRect.new()
	_signal_fx_rect.position = Vector2.ZERO
	_signal_fx_rect.size = vp
	_signal_fx_rect.material = _signal_mat
	_signal_fx_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_signal_fx_rect)


func _spawn_title_word(parent: Control, word: String, origin: Vector2, col: Color, font_size: int = TITLE_FONT, track_as_signal: bool = false) -> float:
	var x := origin.x
	for ch in word:
		var l := _make_label(ch, FONT_BOLD, font_size, col, 8)
		l.position = Vector2(x, origin.y)
		l.set_meta("base", l.position)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(l)
		_title_letters.append(l)
		if track_as_signal:
			_signal_word_letters.append(l)
		x += FONT_BOLD.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 2.0
	return x - origin.x


func _build_title() -> void:
	var title_area := Control.new()
	title_area.position = Vector2(MARGIN_X, 56.0)
	title_area.size = Vector2(640.0, 250.0)
	title_area.pivot_offset = Vector2(0.0, 125.0)
	title_area.rotation = -0.025
	title_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(title_area)

	_title_extras.clear()
	_title_letters.clear()
	_signal_word_letters.clear()

	var pre := _make_label("WHERE THE", FONT_BOLD, 30, COL_PAPER_CREAM, 5)
	pre.position = Vector2(4.0, -4.0)
	title_area.add_child(pre)
	_title_extras.append(pre)

	_spawn_title_word(title_area, "SIGNAL", Vector2(0.0, 26.0), COL_PAPER_CREAM, TITLE_FONT, true)
	var ends_w := _spawn_title_word(title_area, "ENDS", Vector2(0.0, 26.0 + LINE_STEP), COL_ACCENT_AMBER)
	_spawn_title_word(title_area, "?", Vector2(ends_w + 6.0, 18.0 + LINE_STEP), COL_ACCENT_AMBER_HI, 108, true)


func _build_menu() -> void:
	var menu_col := Control.new()
	menu_col.position = Vector2(MARGIN_X, _y(MENU_Y))
	menu_col.size = Vector2(BTN_W + 20.0, 220.0)
	menu_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(menu_col)

	var btn_specs: Array[Dictionary] = [
		{
			"text": "MULAI PERJALANAN",
			"primary": true,
			"tilt": -1.4,
			"cb": _on_start_pressed
		},
		{
			"text": "PENGATURAN",
			"primary": false,
			"tilt": 0.9,
			"cb": _on_settings_pressed
		},
		{
			"text": "TIM & KREDIT",
			"primary": false,
			"tilt": -0.6,
			"cb": _on_credits_pressed
		},
	]
	var cy := 0.0
	for spec in btn_specs:
		var node := _create_stamp_button(
			str(spec["text"]),
			bool(spec["primary"]),
			float(spec["tilt"]),
			spec["cb"]
		)
		node.position = Vector2(0.0, cy)
		menu_col.add_child(node)
		cy += node.size.y + 14.0


# ---------------------------------------------------------------- tombol

func _create_stamp_button(label_text: String, is_primary: bool, tilt_deg: float, callback: Callable) -> Control:
	var b_height := 64.0 if is_primary else 50.0
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(BTN_W, b_height)
	holder.size = Vector2(BTN_W, b_height)
	holder.pivot_offset = Vector2(BTN_W, b_height) * 0.5
	holder.rotation_degrees = tilt_deg

	var st_norm := StyleBoxFlat.new()
	st_norm.bg_color = COL_ACCENT_AMBER if is_primary else COL_SURFACE
	st_norm.border_color = COL_INK_BLACK if is_primary else COL_ACCENT_AMBER
	st_norm.set_border_width_all(3 if is_primary else 0)
	if not is_primary:
		st_norm.border_width_left = 6
	st_norm.set_corner_radius_all(4)
	st_norm.content_margin_left = 20.0
	st_norm.content_margin_right = 44.0
	st_norm.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	st_norm.shadow_size = 1
	st_norm.shadow_offset = Vector2(5.0, 6.0)

	var st_hover: StyleBoxFlat = st_norm.duplicate()
	st_hover.bg_color = COL_ACCENT_AMBER_HI if is_primary else COL_SURFACE_HOVER
	st_hover.shadow_offset = Vector2(8.0, 9.0)

	var btn := Button.new()
	btn.text = label_text
	btn.position = Vector2.ZERO
	btn.size = Vector2(BTN_W, b_height)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", FONT_BOLD)
	btn.add_theme_font_size_override("font_size", 26 if is_primary else 20)
	btn.add_theme_stylebox_override("normal", st_norm)
	btn.add_theme_stylebox_override("hover", st_hover)
	btn.add_theme_stylebox_override("pressed", st_hover)
	btn.add_theme_color_override("font_color", COL_INK_BLACK if is_primary else COL_PAPER_CREAM)
	btn.add_theme_color_override("font_hover_color", COL_INK_BLACK if is_primary else COL_ACCENT_AMBER)
	holder.add_child(btn)

	var scan_line := ColorRect.new()
	scan_line.position = Vector2(0.0, b_height - 3.0)
	scan_line.size = Vector2(0.0, 3.0)
	scan_line.color = COL_INK_BLACK if is_primary else COL_ACCENT_AMBER
	scan_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(scan_line)

	var arrow := Label.new()
	arrow.text = "▸"
	arrow.position = Vector2(BTN_W - 44.0, 0.0)
	arrow.size = Vector2(24.0, b_height)
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.add_theme_font_override("font", FONT_BOLD)
	arrow.add_theme_font_size_override("font_size", 22)
	arrow.add_theme_color_override("font_color", COL_INK_BLACK if is_primary else COL_ACCENT_AMBER)
	holder.add_child(arrow)

	btn.mouse_entered.connect(func():
		if _started:
			return
		_signal_intensity = maxf(_signal_intensity, 0.22)
		AudioManager.play_sfx("ui_click", -14.0, 0.14)
		var old = holder.get_meta("hover_tw", null)
		if old is Tween and old.is_valid():
			old.kill()
		var tw := holder.create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(holder, "scale", Vector2(1.05, 1.05), 0.18)
		tw.tween_property(holder, "rotation_degrees", 0.0, 0.18)
		tw.tween_property(arrow, "position:x", BTN_W - 34.0, 0.18)
		tw.tween_property(scan_line, "size:x", BTN_W, 0.22)
		holder.set_meta("hover_tw", tw)
	)
	btn.mouse_exited.connect(func():
		if _started:
			return
		var old = holder.get_meta("hover_tw", null)
		if old is Tween and old.is_valid():
			old.kill()
		var tw := holder.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(holder, "scale", Vector2.ONE, 0.15)
		tw.tween_property(holder, "rotation_degrees", tilt_deg, 0.15)
		tw.tween_property(arrow, "position:x", BTN_W - 44.0, 0.15)
		tw.tween_property(scan_line, "size:x", 0.0, 0.15)
		holder.set_meta("hover_tw", tw)
	)
	btn.pressed.connect(callback)

	return holder


func _on_start_pressed() -> void:
	if _started:
		return
	_started = true

	AudioManager.play_sfx("ui_click", -3.0, 0.03)
	_close_all_popups()

	# Transisi mulus: UI memudar + filter suram meluruh ke 0.0 + kamera kembali ke posisi netral
	_signal_intensity = 0.75
	var out_tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	out_tw.tween_property(_ui_layer, "modulate:a", 0.0, 0.65)
	out_tw.tween_property(self, "_grade_strength", 0.0, 0.65)
	out_tw.tween_property(self, "_light_level", 1.0, 0.45)
	out_tw.tween_property(self, "_signal_intensity", 0.0, 0.50)
	out_tw.tween_property(_bg_tex, "position", Vector2.ZERO, 0.65)
	out_tw.tween_property(_bg_tex, "rotation_degrees", 0.0, 0.65)
	out_tw.tween_property(_bg_tex, "scale", Vector2.ONE, 0.65)

	await out_tw.finished
	_ui_layer.visible = false
	_bg_tex.material = null
	if is_instance_valid(_signal_fx_rect):
		_signal_fx_rect.visible = false

	var panels: Array[Dictionary] = [
		{
			"text": "Pukul 21.40 malam. Setelah seharian menatap layar hingga mata perih, Raka berdiri berdesak-desakan di dalam gerbong transportasi umum yang pengap. Bahu saling bersinggungan, semua orang sama-sama kelelahan ingin segera pulang.",
			"texture": "res://assets/art/cutscenes/day_1_panel_1.jpg"
		},
		{
			"text": "TING! TING! TING! Ponsel di saku Raka bergetar keras tanpa jeda. Pesan dari Pak Hendra terus masuk menanyakan revisi dadakan. Layar ponsel yang terang dan suara notifikasi berulang membuat penumpang di sebelah mulai melirik tidak nyaman.",
			"texture": "res://assets/art/cutscenes/day_1_panel_2.jpg"
		},
		{
			"text": "Keringat dingin menetes di pelipis Raka. Di tengah himpitan kerumunan dan tatapan canggung orang-orang di sekitar, dada terasa sesak. Bahkan perjalanan pulang pun tidak lagi menjadi miliknya sendiri.",
			"texture": "res://assets/art/cutscenes/day_1_panel_3.jpg"
		},
		{
			"text": "Dengan tangan sedikit gemetar, Raka membuka layar ponsel dan mengetik pesan pengajuan cuti 7 hari penuh kepada bosnya. Begitu tombol kirim ditekan dan balasan persetujuan muncul, Raka menghela napas panjang...",
			"texture": "res://assets/art/cutscenes/day_1_panel_4.jpg"
		}
	]

	var cutscene := ComicCutscene.new()
	add_child(cutscene)
	await cutscene.play_sequence(panels, true, true)

	await GameManager.transition_to_scene(DAY1_SCENE_PATH, 0.0, 0.0, true)


# ---------------------------------------------------------------- modal popups

func _open_popup(target: Control) -> void:
	_modal_dimmer.visible = true
	_settings_panel.visible = (target == _settings_panel)
	_credits_panel.visible = (target == _credits_panel)
	target.scale = Vector2(0.92, 0.92)
	target.modulate.a = 0.0
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(target, "scale", Vector2.ONE, 0.20)
	tw.tween_property(target, "modulate:a", 1.0, 0.16)


func _close_all_popups() -> void:
	if is_instance_valid(_modal_dimmer):
		_modal_dimmer.visible = false
	if is_instance_valid(_settings_panel):
		_settings_panel.visible = false
	if is_instance_valid(_credits_panel):
		_credits_panel.visible = false


func _on_settings_pressed() -> void:
	if _started:
		return
	AudioManager.play_sfx("ui_click", -4.0, 0.04)
	if _settings_panel.visible:
		_close_all_popups()
	else:
		_open_popup(_settings_panel)


func _on_credits_pressed() -> void:
	if _started:
		return
	AudioManager.play_sfx("ui_click", -4.0, 0.04)
	if _credits_panel.visible:
		_close_all_popups()
	else:
		_open_popup(_credits_panel)


func _create_modal_box(vp: Vector2, w_size: Vector2, kicker_txt: String, title_txt: String) -> Dictionary:
	var frame := PanelContainer.new()
	frame.size = w_size
	frame.position = (vp - w_size) * 0.5
	frame.pivot_offset = w_size * 0.5
	frame.visible = false

	var st := StyleBoxFlat.new()
	st.bg_color = COL_PANEL_DARK
	st.border_color = COL_ACCENT_AMBER
	st.set_border_width_all(2)
	st.border_width_left = 6
	st.set_corner_radius_all(6)
	st.set_content_margin_all(24)
	frame.add_theme_stylebox_override("panel", st)
	add_child(frame)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	frame.add_child(v)

	var hdr_row := HBoxContainer.new()
	v.add_child(hdr_row)

	var hdr_left := VBoxContainer.new()
	hdr_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_left.add_theme_constant_override("separation", 2)
	hdr_row.add_child(hdr_left)

	var k_lbl := Label.new()
	k_lbl.text = kicker_txt
	k_lbl.add_theme_font_override("font", FONT_BOLD)
	k_lbl.add_theme_font_size_override("font_size", 12)
	k_lbl.add_theme_color_override("font_color", COL_ACCENT_AMBER)
	hdr_left.add_child(k_lbl)

	var t_lbl := Label.new()
	t_lbl.text = title_txt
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
		_close_all_popups()
	)
	hdr_row.add_child(close_btn)

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(0, 1)
	divider.color = Color(0.28, 0.30, 0.36, 0.8)
	v.add_child(divider)

	return {"root": frame, "body": v}


func _build_settings_popup(vp: Vector2) -> void:
	var modal := _create_modal_box(vp, Vector2(460, 330), "PREFERENSI KERJA", "PENGATURAN")
	_settings_panel = modal["root"]
	var v: VBoxContainer = modal["body"]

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

	var bgm_val := Label.new()
	bgm_val.text = "%d%%" % int(round(AudioManager.get_bgm_volume() * 100.0))
	bgm_val.add_theme_font_override("font", FONT_BOLD)
	bgm_val.add_theme_font_size_override("font_size", 14)
	bgm_val.add_theme_color_override("font_color", COL_ACCENT_AMBER)
	bgm_row.add_child(bgm_val)

	var bgm_slider := HSlider.new()
	bgm_slider.min_value = 0.0
	bgm_slider.max_value = 1.0
	bgm_slider.step = 0.05
	bgm_slider.value = AudioManager.get_bgm_volume()
	bgm_slider.value_changed.connect(func(val: float):
		AudioManager.set_bgm_volume(val)
		bgm_val.text = "%d%%" % int(round(val * 100.0))
	)
	bgm_v.add_child(bgm_slider)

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

	var sfx_val := Label.new()
	sfx_val.text = "%d%%" % int(round(AudioManager.get_sfx_volume() * 100.0))
	sfx_val.add_theme_font_override("font", FONT_BOLD)
	sfx_val.add_theme_font_size_override("font_size", 14)
	sfx_val.add_theme_color_override("font_color", COL_ACCENT_AMBER)
	sfx_row.add_child(sfx_val)

	var sfx_slider := HSlider.new()
	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 1.0
	sfx_slider.step = 0.05
	sfx_slider.value = AudioManager.get_sfx_volume()
	sfx_slider.value_changed.connect(func(val: float):
		AudioManager.set_sfx_volume(val)
		sfx_val.text = "%d%%" % int(round(val * 100.0))
		AudioManager.play_sfx("ui_click", -4.0, 0.02)
	)
	sfx_v.add_child(sfx_slider)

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


func _build_credits_popup(vp: Vector2) -> void:
	var modal := _create_modal_box(vp, Vector2(620, 495), "FOREACH() DEV.", "TIM & KREDIT")
	_credits_panel = modal["root"]
	var v: VBoxContainer = modal["body"]

	var row_st := StyleBoxFlat.new()
	row_st.bg_color = COL_SURFACE
	row_st.border_color = COL_ACCENT_AMBER
	row_st.set_border_width_all(1)
	row_st.border_width_left = 4
	row_st.set_corner_radius_all(4)
	row_st.set_content_margin_all(8)

	var members: Array[Array] = [
		["1. Muhammad Jawad Bufthem", "Game Programmer"],
		["2. Dean Satrio Arung Gesang", "Game Programmer"],
		["3. Abraham Calvin Paju", "Audio Designer"],
		["4. Hilmiya Royya", "Illustrator"],
		["5. Dini Ramadhani Az Zahra", "Illustrator"],
	]
	for pair in members:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", row_st)
		v.add_child(card)

		var row := HBoxContainer.new()
		card.add_child(row)

		var name_l := Label.new()
		name_l.text = str(pair[0])
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.add_theme_font_override("font", FONT_MEDIUM)
		name_l.add_theme_font_size_override("font_size", 14)
		name_l.add_theme_color_override("font_color", COL_PAPER_CREAM)
		row.add_child(name_l)

		var role_l := Label.new()
		role_l.text = str(pair[1])
		role_l.add_theme_font_override("font", FONT_BOLD)
		role_l.add_theme_font_size_override("font_size", 13)
		role_l.add_theme_color_override("font_color", COL_ACCENT_AMBER)
		row.add_child(role_l)

	var audio_hdr := Label.new()
	audio_hdr.text = "Sumber Musik & Efek Suara (SFX)"
	audio_hdr.add_theme_font_override("font", FONT_BOLD)
	audio_hdr.add_theme_font_size_override("font_size", 14)
	audio_hdr.add_theme_color_override("font_color", COL_PAPER_CREAM)
	v.add_child(audio_hdr)

	var audio_card := PanelContainer.new()
	audio_card.add_theme_stylebox_override("panel", row_st)
	v.add_child(audio_card)

	var audio_body := Label.new()
	audio_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	audio_body.add_theme_font_override("font", FONT_MEDIUM)
	audio_body.add_theme_font_size_override("font_size", 12)
	audio_body.add_theme_color_override("font_color", Color(0.84, 0.85, 0.89))
	audio_body.text = (
		"• Musik Latar (BGM) & Komposisi Tema: Dirancang oleh Abraham Calvin Paju (Audio Designer) bersama sintesis instrumen prosedural WAV dalam game.\n"
		+ "• Efek Suara (SFX) Interaksi, Napas, Api Unggun, Mancing, & Suara Warga: Dibuat secara prosedural khusus untuk Where the Signal Ends serta dipadukan dengan audio bebas royalti (CC0 / OpenGameArt / Freesound — termasuk SFX langkah rumput oleh swuing, CC-BY 3.0)."
	)
	audio_card.add_child(audio_body)
